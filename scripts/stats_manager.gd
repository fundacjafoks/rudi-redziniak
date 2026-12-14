extends Node
## Kronika Rudiego: trwałe statystyki całej rozgrywki, niezależne od dziennych resetów.

signal statistics_changed

const SAVE_PATH := "user://rudi_statistics.json"
const RECENT_LIMIT := 30

const DEFINITIONS := {
    "missions_completed": {"label": "Wykonane misje", "category": "Misje"},
    "daily_missions_completed": {"label": "Wykonane misje dzienne", "category": "Misje"},
    "tedi_missions_completed": {"label": "Wykonane misje Tediego", "category": "Misje"},
    "friend_missions_completed": {"label": "Misje poznawania przyjaciół", "category": "Misje"},
    "residents_met": {"label": "Poznani mieszkańcy", "category": "Przyjaźnie"},
    "conversations": {"label": "Odbyte rozmowy", "category": "Przyjaźnie"},
    "friendship_points_gained": {"label": "Zdobyte punkty przyjaźni", "category": "Przyjaźnie"},
    "water_drinks": {"label": "Wypite porcje wody", "category": "Przetrwanie"},
    "water_ml": {"label": "Wypita woda (ml)", "category": "Przetrwanie"},
    "meals_eaten": {"label": "Zjedzone posiłki", "category": "Przetrwanie"},
    "food_items_eaten": {"label": "Zjedzone produkty", "category": "Przetrwanie"},
    "trees_felled": {"label": "Ścięte drzewa", "category": "Przyroda i surowce"},
    "wood_collected": {"label": "Zebrane drewno", "category": "Przyroda i surowce"},
    "resources_collected": {"label": "Zebrane surowce", "category": "Przyroda i surowce"},
    "items_crafted": {"label": "Wytworzone przedmioty", "category": "Rzemiosło"},
    "items_crafted_total": {"label": "Łączna liczba wytworzonych sztuk", "category": "Rzemiosło"},
    "buildings_built": {"label": "Zbudowane budynki", "category": "Rzemiosło"},
    "regions_discovered": {"label": "Odkryte regiony", "category": "Odkrywanie"},
    "experience_earned": {"label": "Zdobyte punkty XP", "category": "Rozwój"}
}

var statistics_path := SAVE_PATH
var totals: Dictionary = {}
var recent_events: Array[Dictionary] = []
var _processed_event_ids: Dictionary = {}

func _ready() -> void:
    _load_statistics()

func record_stat(stat_id: String, amount: int = 1, event_id: String = "") -> void:
    if not DEFINITIONS.has(stat_id) or amount <= 0:
        return
    if not event_id.is_empty():
        if _processed_event_ids.has(event_id):
            return
        _processed_event_ids[event_id] = true
    totals[stat_id] = maxi(0, int(totals.get(stat_id, 0))) + amount
    var definition: Dictionary = DEFINITIONS[stat_id]
    recent_events.push_front({
        "stat_id": stat_id,
        "amount": amount,
        "label": str(definition.get("label", stat_id)),
        "unix": int(Time.get_unix_time_from_system())
    })
    while recent_events.size() > RECENT_LIMIT:
        recent_events.pop_back()
    _save_statistics()
    statistics_changed.emit()

func record_mission_completed(event_id: String, kind: String = "general") -> void:
    if event_id.is_empty() or _processed_event_ids.has("mission:" + event_id):
        return
    _processed_event_ids["mission:" + event_id] = true
    record_stat("missions_completed", 1, "mission-total:" + event_id)
    match kind:
        "daily":
            record_stat("daily_missions_completed", 1, "mission-daily:" + event_id)
        "tedi":
            record_stat("tedi_missions_completed", 1, "mission-tedi:" + event_id)
        "friend":
            record_stat("tedi_missions_completed", 1, "mission-tedi:" + event_id)
            record_stat("friend_missions_completed", 1, "mission-friend:" + event_id)

func get_stat(stat_id: String) -> int:
    return maxi(0, int(totals.get(stat_id, 0)))

func get_all_statistics() -> Dictionary:
    return totals.duplicate(true)

func get_sections() -> Dictionary:
    var sections: Dictionary = {}
    for stat_id in DEFINITIONS:
        var definition: Dictionary = DEFINITIONS[stat_id]
        var category := str(definition.get("category", "Inne"))
        if not sections.has(category):
            sections[category] = []
        sections[category].append({
            "id": stat_id,
            "label": str(definition.get("label", stat_id)),
            "value": get_stat(stat_id)
        })
    return sections

func reset_statistics() -> void:
    totals.clear()
    recent_events.clear()
    _processed_event_ids.clear()
    _save_statistics()
    statistics_changed.emit()

func _save_statistics() -> void:
    var file := FileAccess.open(statistics_path, FileAccess.WRITE)
    if file == null:
        push_warning("Nie udało się zapisać Kroniki Rudiego.")
        return
    file.store_string(JSON.stringify({
        "version": 1,
        "totals": totals,
        "recent_events": recent_events,
        "processed_event_ids": _processed_event_ids.keys()
    }))

func _load_statistics() -> void:
    if not FileAccess.file_exists(statistics_path):
        return
    var file := FileAccess.open(statistics_path, FileAccess.READ)
    if file == null:
        return
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    if typeof(parsed) != TYPE_DICTIONARY:
        push_warning("Plik statystyk ma nieprawidłowy format.")
        return
    var loaded_totals: Variant = parsed.get("totals", {})
    if typeof(loaded_totals) == TYPE_DICTIONARY:
        totals = loaded_totals
    recent_events.clear()
    for entry in parsed.get("recent_events", []):
        if typeof(entry) == TYPE_DICTIONARY:
            recent_events.append(entry)
    _processed_event_ids.clear()
    for event_id in parsed.get("processed_event_ids", []):
        _processed_event_ids[str(event_id)] = true
