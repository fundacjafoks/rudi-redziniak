extends SceneTree

const CATALOG = preload("res://scripts/character_progression_catalog.gd")
const PROGRESSION_MANAGER = preload("res://scripts/character_progression_manager.gd")

func _initialize() -> void:
	var classes: Dictionary = CATALOG.CLASS_DEFINITIONS
	if classes.size() != 3:
		push_error("System RPG musi zawierać trzy drzewka Rudiego.")
		quit(1)
		return
	for tree_id in ["explorer", "sage", "friend"]:
		if classes[tree_id].get("nodes", []).size() < 5:
			push_error("Drzewko ma niekompletną listę zdolności: " + tree_id)
			quit(1)
			return

	# Trzy ścieżki RPG mają osobne emblematy.
	for tree_id in ["explorer", "sage", "friend"]:
		var emblem_path := "res://assets/ui/skills/tree_%s.svg" % tree_id
		if not ResourceLoader.exists(emblem_path):
			push_error("Brak emblematu ścieżki rozwoju: " + emblem_path)
			quit(1)
			return
		var emblem_texture := load(emblem_path) as Texture2D
		if emblem_texture == null or emblem_texture.get_width() != 128 or emblem_texture.get_height() != 128:
			push_error("Niepoprawny import emblematu ścieżki: " + emblem_path)
			quit(1)
			return

	# Każda z 15 zdolności musi mieć własną, poprawnie importowaną ikonę SVG.
	for tree_id in ["explorer", "sage", "friend"]:
		for node in classes[tree_id].get("nodes", []):
			var icon_path := "res://assets/ui/skills/%s.svg" % str(node.get("id", ""))
			if not ResourceLoader.exists(icon_path):
				push_error("Brak ikony umiejętności: " + icon_path)
				quit(1)
				return
			var icon_texture := load(icon_path) as Texture2D
			if icon_texture == null or icon_texture.get_width() != 128 or icon_texture.get_height() != 128:
				push_error("Niepoprawny import ikony umiejętności: " + icon_path)
				quit(1)
				return

	var manager = PROGRESSION_MANAGER.new()
	manager.player_progress = {
		"total_experience": 1300,
		"claimed_rewards": [],
		"skill_levels": {"explorer": 0, "sage": 0, "friend": 0},
		"legacy_spent_points": 0,
		"skill_experience": {"gathering": 150},
		"unlocked_abilities": [],
		"skill_points_spent": 0
	}
	if manager.get_character_level() != 4 or manager.get_available_skill_points() != 1:
		push_error("Nieprawidłowe naliczanie poziomu lub punktów umiejętności.")
		manager.free()
		quit(1)
		return

	# Koszt kolejnego poziomu nadal rośnie ×3 także po przekroczeniu 2 mld XP.
	var xp_for_level_17 := 0
	var expected_next_cost := 100
	for _level_index in range(16):
		xp_for_level_17 += expected_next_cost
		expected_next_cost *= 3
	manager.player_progress["total_experience"] = xp_for_level_17
	var high_level_progress: Dictionary = manager.get_level_progress()
	if int(high_level_progress.get("level", 0)) != 17 or int(high_level_progress.get("required_xp", 0)) != expected_next_cost:
		push_error("Koszt XP przestał rosnąć trzykrotnie na wysokich poziomach.")
		manager.free()
		quit(1)
		return
	manager.player_progress["total_experience"] = 1300
	if manager.get_skill_level("rudi", "gathering") != 2:
		push_error("Doświadczenie umiejętności nie przekłada się na poziom.")
		manager.free()
		quit(1)
		return
	var explorer_nodes: Array[Dictionary] = manager.get_tree_nodes("explorer")
	if not bool(explorer_nodes[0].get("available", false)) or bool(explorer_nodes[1].get("available", false)):
		push_error("Wymagania i zależności w drzewku zdolności nie działają.")
		manager.free()
		quit(1)
		return
	var rank := CATALOG.profession_rank_for_xp(300)
	if int(rank.get("rank", 0)) != 3 or str(rank.get("name", "")) != "Fachowiec":
		push_error("Nieprawidłowy system pięciu stopni zawodowych.")
		manager.free()
		quit(1)
		return
	if CATALOG.profession_id_for_occupation("STOLARZ") != "carpenter":
		push_error("Nie działa mapowanie dotychczasowych zawodów na nowe definicje.")
		manager.free()
		quit(1)
		return
	var workshop_professions: Array[String] = manager.get_professions_for_building("workshop")
	if not workshop_professions.has("carpenter"):
		push_error("Zawody nie są powiązane z odpowiednimi budynkami.")
		manager.free()
		quit(1)
		return
	manager.free()
	print("CHARACTER_PROGRESSION_SMOKE_TEST_OK")
	quit(0)
