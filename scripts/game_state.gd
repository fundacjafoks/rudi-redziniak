extends Node

signal state_changed

const SAVE_PATH := "user://rudi_save.json"

var player_name: String = "Rudi Rędziniak"
var apples: int = 0
var jagoda_quest_started: bool = false
var jagoda_quest_completed: bool = false
var daily_quests: Dictionary = {}
var daily_quest_date: String = ""
var world_regions: Dictionary = {}

func ensure_daily_quests(day_key: String, ids: Array, templates: Dictionary) -> void:
    if daily_quest_date == day_key and not daily_quests.is_empty():
        return
    var previous_quests: Dictionary = daily_quests.duplicate(true)
    daily_quest_date = day_key
    daily_quests.clear()
    for cid in ids:
        var options: Array = templates.get(cid, [])
        if options.is_empty():
            continue
        var rng := RandomNumberGenerator.new()
        rng.seed = absi(hash(day_key + ":" + str(cid)))
        var selected_index := rng.randi_range(0, options.size() - 1)
        if options.size() > 1 and previous_quests.has(cid):
            var previous: Dictionary = previous_quests[cid]
            if str(options[selected_index].get("title", "")) == str(previous.get("title", "")):
                selected_index = (selected_index + 1) % options.size()
        var quest: Dictionary = options[selected_index].duplicate(true)
        quest["status"] = "available"
        quest["collected"] = false
        daily_quests[str(cid)] = quest
    save_game()
    state_changed.emit()

func get_daily_quest(cid: String) -> Dictionary:
    return daily_quests.get(cid, {}).duplicate(true)

func set_daily_quest_status(cid: String, status: String) -> void:
    if daily_quests.has(cid):
        var quest: Dictionary = daily_quests[cid]
        quest["status"] = status
        daily_quests[cid] = quest
        save_game()
        state_changed.emit()

func collect_daily_quest_item(cid: String) -> bool:
    if not daily_quests.has(cid):
        return false
    var quest: Dictionary = daily_quests[cid]
    if quest.get("status", "") != "started" or bool(quest.get("collected", false)):
        return false
    quest["collected"] = true
    daily_quests[cid] = quest
    save_game()
    state_changed.emit()
    return true

func has_region(region_id: String) -> bool:
	return world_regions.has(region_id)

func get_region(region_id: String) -> Dictionary:
	return world_regions.get(region_id, {}).duplicate(true)

func save_region(region_id: String, region_data: Dictionary) -> void:
	if region_id.is_empty():
		return
	world_regions[region_id] = region_data.duplicate(true)
	save_game()
	state_changed.emit()

func update_region(region_id: String, region_data: Dictionary) -> void:
	save_region(region_id, region_data)

func add_item(item_id: String, amount: int = 1) -> void:
    if item_id == "apple":
        apples += amount
        state_changed.emit()

func has_item(item_id: String, amount: int = 1) -> bool:
    if item_id == "apple":
        return apples >= amount
    return false

func remove_item(item_id: String, amount: int = 1) -> bool:
    if not has_item(item_id, amount):
        return false
    if item_id == "apple":
        apples -= amount
        state_changed.emit()
        return true
    return false

func save_game() -> bool:
    var data := {
        "version": 1,
        "player_name": player_name,
        "apples": apples,
        "jagoda_quest_started": jagoda_quest_started,
        "jagoda_quest_completed": jagoda_quest_completed,
        "daily_quests": daily_quests,
        "daily_quest_date": daily_quest_date,
		"world_regions": world_regions
    }
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file == null:
        push_error("Nie można zapisać gry: " + error_string(FileAccess.get_open_error()))
        return false
    file.store_string(JSON.stringify(data))
    return true

func load_game() -> bool:
    if not FileAccess.file_exists(SAVE_PATH):
        return false
    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file == null:
        return false
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    if typeof(parsed) != TYPE_DICTIONARY:
        push_warning("Plik zapisu ma nieprawidłowy format.")
        return false
    player_name = str(parsed.get("player_name", "Rudi Rędziniak"))
    apples = int(parsed.get("apples", 0))
    jagoda_quest_started = bool(parsed.get("jagoda_quest_started", false))
    jagoda_quest_completed = bool(parsed.get("jagoda_quest_completed", false))
    daily_quests = parsed.get("daily_quests", {})
    daily_quest_date = str(parsed.get("daily_quest_date", ""))
	world_regions = parsed.get("world_regions", {})
    state_changed.emit()
    return true

func reset_demo() -> void:
    apples = 0
    jagoda_quest_started = false
    jagoda_quest_completed = false
    daily_quests.clear()
    daily_quest_date = ""
    save_game()
    state_changed.emit()
