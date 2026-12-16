extends Node
## Centralny, lekki menedżer rozwoju Rudiego i mieszkańców.
## Nie uruchamia pętli dla NPC — rozwój aktualizowany jest zdarzeniowo.

signal progression_changed(character_id: String)
signal ability_unlocked(tree_id: String, ability_id: String)
signal profession_changed(resident_id: String, profession_id: String, rank: int)

const CATALOG = preload("res://scripts/character_progression_catalog.gd")
const SAVE_PATH := "user://rudi_character_progress.json"
const FIRST_LEVEL_XP_COST := 100
const LEVEL_XP_MULTIPLIER := 3
const MAX_LEVEL_CALCULATION_STEPS := 1000
const MAX_LEVEL_XP_COST := 9000000000000000000
const MAX_LEVEL_XP_COST_BEFORE_MULTIPLY := 3000000000000000000
const SKILL_XP_THRESHOLDS := [0, 50, 150, 300, 500, 800, 1200, 1700, 2300, 3000]

var player_progress: Dictionary = {
	"total_experience": 0,
	"claimed_rewards": [],
	"skill_levels": {"explorer": 0, "sage": 0, "friend": 0},
	"legacy_spent_points": 0,
	"skill_experience": {},
	"skill_reward_ids": {},
	"unlocked_abilities": [],
	"skill_points_spent": 0
}

func _ready() -> void:
	_load_progress()

func _game_state() -> Variant:
	# Odwołanie przez ścieżkę runtime pozwala także preładować menedżer w testach --script,
	# gdzie autoloady nie są rejestrowane jako identyfikatory kompilatora.
	return get_node_or_null("/root/GameState")

func _game_clock() -> Variant:
	# Autoload pobierany w runtime, aby skrypt dało się kompilować w testach --script.
	return get_node_or_null("/root/GameClock")

func get_class_definitions() -> Dictionary:
	return CATALOG.CLASS_DEFINITIONS.duplicate(true)

func get_skill_definitions() -> Dictionary:
	return CATALOG.SKILL_DEFINITIONS.duplicate(true)

func get_profession_definitions() -> Dictionary:
	return CATALOG.PROFESSION_DEFINITIONS.duplicate(true)

func get_total_experience() -> int:
	return maxi(0, int(player_progress.get("total_experience", 0)))

func get_level_progress() -> Dictionary:
	var remaining := get_total_experience()
	var level := 1
	var next_cost := FIRST_LEVEL_XP_COST
	for _step in range(MAX_LEVEL_CALCULATION_STEPS):
		if remaining < next_cost:
			break
		remaining -= next_cost
		level += 1
		if next_cost > MAX_LEVEL_XP_COST_BEFORE_MULTIPLY:
			next_cost = MAX_LEVEL_XP_COST
		else:
			next_cost *= LEVEL_XP_MULTIPLIER
	return {"level": level, "current_xp": remaining, "required_xp": next_cost}

func get_character_level() -> int:
	return int(get_level_progress()["level"])

func get_available_skill_points() -> int:
	var earned := int((get_character_level() - 1) / 3)
	var spent := int(player_progress.get("skill_points_spent", 0))
	return maxi(0, earned - spent)

func get_tree_level(tree_id: String) -> int:
	var levels: Dictionary = player_progress.get("skill_levels", {})
	var unlocked: Array = player_progress.get("unlocked_abilities", [])
	var count := int(levels.get(tree_id, 0))
	for ability_id in unlocked:
		var ability := _find_ability(str(ability_id))
		if str(ability.get("tree_id", "")) == tree_id:
			count += 1
	return count

func get_unlocked_abilities(tree_id: String = "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for ability_id in player_progress.get("unlocked_abilities", []):
		var ability := _find_ability(str(ability_id))
		if ability.is_empty():
			continue
		if tree_id.is_empty() or str(ability.get("tree_id", "")) == tree_id:
			result.append(ability)
	return result

func get_tree_nodes(tree_id: String) -> Array[Dictionary]:
	var definition: Dictionary = CATALOG.CLASS_DEFINITIONS.get(tree_id, {})
	var unlocked: Array = player_progress.get("unlocked_abilities", [])
	var result: Array[Dictionary] = []
	for raw_node in definition.get("nodes", []):
		var node: Dictionary = raw_node.duplicate(true)
		node["unlocked"] = str(node.get("id", "")) in unlocked
		node["available"] = _can_unlock_node(tree_id, node)
		result.append(node)
	return result

func _find_ability(ability_id: String) -> Dictionary:
	for tree_id in CATALOG.CLASS_DEFINITIONS:
		for node in CATALOG.CLASS_DEFINITIONS[tree_id].get("nodes", []):
			if str(node.get("id", "")) == ability_id:
				var result: Dictionary = node.duplicate(true)
				result["tree_id"] = str(tree_id)
				return result
	return {}

func _can_unlock_node(tree_id: String, node: Dictionary) -> bool:
	if str(node.get("id", "")) in player_progress.get("unlocked_abilities", []):
		return false
	if get_available_skill_points() < int(node.get("cost", 1)):
		return false
	if get_character_level() < int(node.get("level", 1)):
		return false
	var unlocked: Array = player_progress.get("unlocked_abilities", [])
	for required_id in node.get("requires", []):
		if str(required_id) not in unlocked:
			return false
	return CATALOG.CLASS_DEFINITIONS.has(tree_id)

func unlock_ability(tree_id: String, ability_id: String) -> bool:
	var definition: Dictionary = CATALOG.CLASS_DEFINITIONS.get(tree_id, {})
	for raw_node in definition.get("nodes", []):
		var node: Dictionary = raw_node
		if str(node.get("id", "")) != ability_id:
			continue
		if not _can_unlock_node(tree_id, node):
			return false
		var unlocked: Array = player_progress.get("unlocked_abilities", []).duplicate()
		unlocked.append(ability_id)
		player_progress["unlocked_abilities"] = unlocked
		player_progress["skill_points_spent"] = int(player_progress.get("skill_points_spent", 0)) + int(node.get("cost", 1))
		_save_progress()
		ability_unlocked.emit(tree_id, ability_id)
		progression_changed.emit("rudi")
		return true
	return false

func unlock_next_ability(tree_id: String) -> String:
	var definition: Dictionary = CATALOG.CLASS_DEFINITIONS.get(tree_id, {})
	for node in definition.get("nodes", []):
		if _can_unlock_node(tree_id, node):
			var ability_id := str(node.get("id", ""))
			if unlock_ability(tree_id, ability_id):
				return ability_id
	return ""

func award_experience(amount: int, source_id: String = "") -> bool:
	if amount <= 0:
		return false
	var rewards: Array = player_progress.get("claimed_rewards", []).duplicate()
	if not source_id.is_empty():
		if source_id in rewards:
			return false
		rewards.append(source_id)
		while rewards.size() > 2000:
			rewards.pop_front()
		player_progress["claimed_rewards"] = rewards
	var current_experience := get_total_experience()
	player_progress["total_experience"] = MAX_LEVEL_XP_COST if amount > MAX_LEVEL_XP_COST - current_experience else current_experience + amount
	var stats_event_id := ""
	if not source_id.is_empty():
		stats_event_id = "xp:" + source_id
	if is_inside_tree():
		var stats_manager := get_node_or_null("/root/StatsManager")
		if stats_manager != null:
			stats_manager.record_stat("experience_earned", amount, stats_event_id)
	_save_progress()
	progression_changed.emit("rudi")
	return true

func add_skill_experience(character_id: String, skill_id: String, amount: int, source_id: String = "") -> int:
	if amount <= 0 or not CATALOG.SKILL_DEFINITIONS.has(skill_id):
		return get_skill_level(character_id, skill_id)
	if character_id == "rudi":
		var xp: Dictionary = player_progress.get("skill_experience", {}).duplicate(true)
		var reward_ids: Dictionary = player_progress.get("skill_reward_ids", {}).duplicate(true)
		var used_ids: Array = reward_ids.get(skill_id, []).duplicate()
		if not source_id.is_empty() and source_id in used_ids:
			return get_skill_level(character_id, skill_id)
		if not source_id.is_empty():
			used_ids.append(source_id)
			while used_ids.size() > 5000:
				used_ids.pop_front()
			reward_ids[skill_id] = used_ids
			player_progress["skill_reward_ids"] = reward_ids
		xp[skill_id] = int(xp.get(skill_id, 0)) + amount
		player_progress["skill_experience"] = xp
		_save_progress()
	else:
		var memory: Dictionary = _game_state().resident_memories.get(character_id, {}).duplicate(true)
		var skills: Dictionary = memory.get("skill_experience", {}).duplicate(true)
		var resident_reward_ids: Dictionary = memory.get("skill_reward_ids", {}).duplicate(true)
		var resident_used_ids: Array = resident_reward_ids.get(skill_id, []).duplicate()
		if not source_id.is_empty() and source_id in resident_used_ids:
			return get_skill_level(character_id, skill_id)
		if not source_id.is_empty():
			resident_used_ids.append(source_id)
			while resident_used_ids.size() > 1000:
				resident_used_ids.pop_front()
			resident_reward_ids[skill_id] = resident_used_ids
			memory["skill_reward_ids"] = resident_reward_ids
		skills[skill_id] = int(skills.get(skill_id, 0)) + amount
		memory["skill_experience"] = skills
		_game_state().resident_memories[character_id] = memory
		_game_state().save_game()
	progression_changed.emit(character_id)
	return get_skill_level(character_id, skill_id)

func get_skill_level(character_id: String, skill_id: String) -> int:
	var xp := 0
	if character_id == "rudi":
		xp = int(player_progress.get("skill_experience", {}).get(skill_id, 0))
	else:
		xp = int(_game_state().resident_memories.get(character_id, {}).get("skill_experience", {}).get(skill_id, 0))
	var level := 0
	for threshold in CATALOG.SKILL_XP_THRESHOLDS:
		if xp >= int(threshold):
			level += 1
	return maxi(0, level - 1)

func get_skill_experience(character_id: String, skill_id: String) -> int:
	if character_id == "rudi":
		return int(player_progress.get("skill_experience", {}).get(skill_id, 0))
	return int(_game_state().resident_memories.get(character_id, {}).get("skill_experience", {}).get(skill_id, 0))

func assign_profession(resident_id: String, profession_id: String) -> bool:
	if resident_id.is_empty() or not CATALOG.PROFESSION_DEFINITIONS.has(profession_id):
		return false
	var memory: Dictionary = _game_state().resident_memories.get(resident_id, {}).duplicate(true)
	if str(memory.get("profession_id", "")) == profession_id:
		return true
	memory["profession_id"] = profession_id
	memory["profession_xp"] = 0
	memory["profession_rank"] = 1
	memory["profession_reward_ids"] = []
	_game_state().resident_memories[resident_id] = memory
	_game_state().save_game()
	profession_changed.emit(resident_id, profession_id, 1)
	return true

func ensure_resident_profession(resident_id: String, occupation: String) -> Dictionary:
	if resident_id.is_empty():
		return {}
	var memory: Dictionary = _game_state().resident_memories.get(resident_id, {}).duplicate(true)
	var profession_id := str(memory.get("profession_id", ""))
	if profession_id.is_empty():
		profession_id = CATALOG.profession_id_for_occupation(occupation)
		memory["profession_id"] = profession_id
		memory["profession_xp"] = int(memory.get("profession_xp", 0))
		memory["profession_rank"] = int(CATALOG.profession_rank_for_xp(int(memory["profession_xp"])).get("rank", 1))
		_game_state().resident_memories[resident_id] = memory
		_game_state().save_game()
	return get_profession_data(resident_id)

func add_profession_experience(resident_id: String, amount: int, source_id: String = "") -> int:
	if resident_id.is_empty() or amount <= 0:
		return 1
	var memory: Dictionary = _game_state().resident_memories.get(resident_id, {}).duplicate(true)
	var rewards: Array = memory.get("profession_reward_ids", []).duplicate()
	if not source_id.is_empty():
		if source_id in rewards:
			return int(memory.get("profession_rank", 1))
		rewards.append(source_id)
		while rewards.size() > 500:
			rewards.pop_front()
		memory["profession_reward_ids"] = rewards
	var old_rank := int(memory.get("profession_rank", 1))
	var total := int(memory.get("profession_xp", 0)) + amount
	var rank_data := CATALOG.profession_rank_for_xp(total)
	var new_rank := int(rank_data.get("rank", 1))
	memory["profession_xp"] = total
	memory["profession_rank"] = new_rank
	_game_state().resident_memories[resident_id] = memory
	_game_state().save_game()
	if new_rank != old_rank:
		profession_changed.emit(resident_id, str(memory.get("profession_id", "generalist")), new_rank)
	progression_changed.emit(resident_id)
	return new_rank

func get_profession_data(resident_id: String) -> Dictionary:
	var memory: Dictionary = _game_state().resident_memories.get(resident_id, {})
	var resident_record: Dictionary = {}
	var profession_id := str(memory.get("profession_id", ""))
	if profession_id.is_empty():
		for region_id in _game_state().world_regions:
			var region: Dictionary = _game_state().world_regions[region_id]
			for resident in region.get("residents", []):
				if str(resident.get("resident_id", "")) == resident_id:
					resident_record = resident
					profession_id = str(resident.get("profession_id", CATALOG.profession_id_for_occupation(str(resident.get("occupation", "")))))
					break
			if not profession_id.is_empty():
				break
	if profession_id.is_empty():
		profession_id = "generalist"
	var definition := CATALOG.profession_definition(profession_id)
	var xp := int(memory.get("profession_xp", resident_record.get("profession_xp", 0)))
	var rank_data := CATALOG.profession_rank_for_xp(xp)
	return {
		"id": profession_id,
		"name": str(definition.get("name", "Mieszkaniec")),
		"category": str(definition.get("category", "general")),
		"experience": xp,
		"rank": int(rank_data.get("rank", 1)),
		"rank_name": str(rank_data.get("name", "Praktykant")),
		"workplaces": definition.get("workplaces", []).duplicate(),
		"skills": definition.get("skills", []).duplicate(),
		"outputs": definition.get("outputs", []).duplicate()
	}

func get_profession_rank(resident_id: String) -> int:
	return int(get_profession_data(resident_id).get("rank", 1))

func train_resident(mentor_id: String, trainee_id: String, skill_id: String, amount: int = 10) -> bool:
	if trainee_id.is_empty() or amount <= 0 or not CATALOG.SKILL_DEFINITIONS.has(skill_id):
		return false
	if mentor_id == trainee_id:
		return false
	var mentor_rank := 5
	if mentor_id != "rudi":
		mentor_rank = get_profession_rank(mentor_id)
	elif not has_ability("friend", "mentor"):
		return false
	if mentor_rank < 3:
		return false
	var training_amount := amount
	if mentor_id == "rudi":
		training_amount = int(ceil(float(amount) * (1.0 + get_ability_effect("friend", "training_bonus"))))
	add_skill_experience(trainee_id, skill_id, training_amount)
	var trainee_memory: Dictionary = _game_state().resident_memories.get(trainee_id, {}).duplicate(true)
	trainee_memory["last_training"] = {"mentor_id": mentor_id, "skill_id": skill_id, "day": _game_clock().day_key()}
	_game_state().resident_memories[trainee_id] = trainee_memory
	_game_state().save_game()
	return true

func has_ability(tree_id: String, ability_id: String) -> bool:
	var node := _find_ability(ability_id)
	return not node.is_empty() and str(node.get("tree_id", "")) == tree_id and ability_id in player_progress.get("unlocked_abilities", [])

func get_ability_effect(tree_id: String, effect_key: String) -> float:
	var total := 0.0
	for node in get_unlocked_abilities(tree_id):
		var effects: Dictionary = node.get("effect", {})
		total += float(effects.get(effect_key, 0.0))
	return total

func get_professions_for_building(building_type: String) -> Array[String]:
	var result: Array[String] = []
	for profession_id in CATALOG.PROFESSION_DEFINITIONS:
		var definition: Dictionary = CATALOG.PROFESSION_DEFINITIONS[profession_id]
		if building_type in definition.get("workplaces", []):
			result.append(str(profession_id))
	return result

func can_work_in_building(resident_id: String, building_type: String) -> bool:
	var data := get_profession_data(resident_id)
	return building_type in data.get("workplaces", [])

func record_profession_work(resident_id: String, work_units: int = 1, source_id: String = "") -> int:
	if resident_id.is_empty() or work_units <= 0:
		return get_profession_rank(resident_id)
	var memory: Dictionary = _game_state().resident_memories.get(resident_id, {})
	var reward_ids: Array = memory.get("profession_reward_ids", [])
	if not source_id.is_empty() and source_id in reward_ids:
		return get_profession_rank(resident_id)
	var rank := add_profession_experience(resident_id, work_units * 5, source_id)
	var profession := get_profession_data(resident_id)
	var skills: Array = profession.get("skills", [])
	if not skills.is_empty():
		add_skill_experience(resident_id, str(skills[0]), work_units * 2)
	return rank

func get_building_workforce(region_id: String, building_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if region_id.is_empty() or building_id.is_empty():
		return result
	var region: Dictionary = _game_state().get_region(region_id)
	for resident in region.get("residents", []):
		if str(resident.get("work_building_id", "")) != building_id:
			continue
		var resident_id := str(resident.get("resident_id", ""))
		if resident_id.is_empty():
			continue
		var memory: Dictionary = _game_state().resident_memories.get(resident_id, {})
		var profession_id := str(memory.get("profession_id", resident.get("profession_id", "generalist")))
		var definition := CATALOG.profession_definition(profession_id)
		var rank_data := CATALOG.profession_rank_for_xp(int(memory.get("profession_xp", resident.get("profession_xp", 0))))
		var rank := int(rank_data.get("rank", 1))
		result.append({
			"resident_id": resident_id,
			"profession_id": profession_id,
			"profession_name": str(definition.get("name", "Mieszkaniec")),
			"rank": rank,
			"rank_name": str(rank_data.get("name", "Praktykant")),
			"production_multiplier": 1.0 + float(maxi(0, rank - 1)) * 0.1,
			"outputs": definition.get("outputs", []).duplicate()
		})
	return result

func get_building_production_profile(region_id: String, building_id: String) -> Dictionary:
	var workforce := get_building_workforce(region_id, building_id)
	var outputs: Dictionary = {}
	var multiplier := 0.0
	for worker in workforce:
		multiplier += float(worker.get("production_multiplier", 1.0))
		for output_id in worker.get("outputs", []):
			outputs[str(output_id)] = int(outputs.get(str(output_id), 0)) + 1
	return {
		"building_id": building_id,
		"workers": workforce,
		"worker_count": workforce.size(),
		"production_multiplier": multiplier,
		"available_outputs": outputs
	}

func get_trade_price_multiplier(resident_id: String) -> float:
	var profession := get_profession_data(resident_id)
	if str(profession.get("id", "")) not in ["merchant", "shopkeeper"]:
		return 1.0
	return clampf(1.0 - float(maxi(0, int(profession.get("rank", 1)) - 1)) * 0.03, 0.88, 1.0)

func get_production_multiplier(resident_id: String) -> float:
	var rank := get_profession_rank(resident_id)
	return 1.0 + float(maxi(0, rank - 1)) * 0.1

func get_character_profile(character_id: String) -> Dictionary:
	if character_id == "rudi":
		var level := get_level_progress()
		return {
			"id":"rudi","name":"Rudi Rędziniak","species":"Lis","level":level["level"],
			"experience":get_total_experience(),"skill_points":get_available_skill_points(),
			"trees":get_class_definitions(),"unlocked_abilities":get_unlocked_abilities(),
			"skills":player_progress.get("skill_experience", {}).duplicate(true)
		}
	var memory: Dictionary = _game_state().resident_memories.get(character_id, {})
	var profession := get_profession_data(character_id)
	return {
		"id":character_id,"name":str(memory.get("name", "Mieszkaniec")),
		"occupation":profession.get("name", "Mieszkaniec"),"profession":profession,
		"friendship":int(memory.get("friendship", 0)),
		"meetings":int(memory.get("meetings", 0)),
		"skills":memory.get("skill_experience", {}).duplicate(true),
		"backstory":str(memory.get("backstory", ""))
	}

func save_progress() -> void:
	_save_progress()

func _save_progress() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Nie można zapisać postępu RPG.")
		return
	var data := player_progress.duplicate(true)
	data["version"] = 2
	file.store_string(JSON.stringify(data))

func _load_progress() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	player_progress["total_experience"] = maxi(0, int(parsed.get("total_experience", 0)))
	player_progress["claimed_rewards"] = parsed.get("claimed_rewards", []).duplicate()
	var loaded_skills: Dictionary = parsed.get("skill_levels", {})
	player_progress["skill_levels"] = {
		"explorer": maxi(0, int(loaded_skills.get("Odkrywca", loaded_skills.get("explorer", 0)))),
		"sage": maxi(0, int(loaded_skills.get("Mędrzec", loaded_skills.get("sage", 0)))),
		"friend": maxi(0, int(loaded_skills.get("Przyjaciel", loaded_skills.get("friend", 0))))
	}
	var legacy_spent := 0
	for value in player_progress["skill_levels"].values():
		legacy_spent += int(value)
	player_progress["legacy_spent_points"] = legacy_spent
	player_progress["skill_points_spent"] = maxi(legacy_spent, int(parsed.get("skill_points_spent", legacy_spent)))
	player_progress["skill_experience"] = parsed.get("skill_experience", {}).duplicate(true)
	player_progress["skill_reward_ids"] = parsed.get("skill_reward_ids", {}).duplicate(true)
	player_progress["unlocked_abilities"] = parsed.get("unlocked_abilities", []).duplicate()

func reset_progress_for_new_game() -> void:
	player_progress = {
		"total_experience":0,"claimed_rewards":[],
		"skill_levels":{"explorer":0,"sage":0,"friend":0},
		"legacy_spent_points":0,"skill_experience":{},"skill_reward_ids":{},
		"unlocked_abilities":[],"skill_points_spent":0
	}
	_save_progress()
	progression_changed.emit("rudi")
