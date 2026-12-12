extends Node

signal state_changed

const SAVE_PATH := "user://rudi_save.json"

var player_name: String = "Rudi Rędziniak"
var apples: int = 0
var jagoda_quest_started: bool = false
var jagoda_quest_completed: bool = false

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
        "jagoda_quest_completed": jagoda_quest_completed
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
    state_changed.emit()
    return true

func reset_demo() -> void:
    apples = 0
    jagoda_quest_started = false
    jagoda_quest_completed = false
    save_game()
    state_changed.emit()
