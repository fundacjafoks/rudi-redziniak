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
    "trees_discovered": {"label": "Odkryte drzewa", "category": "Odkrywanie"},
    "plants_discovered": {"label": "Odkryte rośliny i krzewy", "category": "Odkrywanie"},
    "resident_types_discovered": {"label": "Odkryte typy mieszkańców", "category": "Odkrywanie"},
    "items_discovered": {"label": "Odkryte przedmioty i surowce", "category": "Odkrywanie"},
    "places_discovered": {"label": "Odkryte miejsca i budynki", "category": "Odkrywanie"},
    "experience_earned": {"label": "Zdobyte punkty XP", "category": "Rozwój"}
}

const ACHIEVEMENTS := {
    "lumberjack_10": {"stat": "trees_felled", "target": 10, "title": "Pierwsze zręby", "description": "Ścięto 10 drzew."},
    "lumberjack_50": {"stat": "trees_felled", "target": 50, "title": "Leśny drwal", "description": "Ścięto 50 drzew."},
    "lumberjack_100": {"stat": "trees_felled", "target": 100, "title": "Mistrz siekiery", "description": "Ścięto 100 drzew."},
    "lumberjack_500": {"stat": "trees_felled", "target": 500, "title": "Legenda lasu", "description": "Ścięto 500 drzew."},
    "traveler_10": {"stat": "regions_discovered", "target": 10, "title": "Ciekawski wędrowiec", "description": "Odkryto 10 regionów."},
    "traveler_50": {"stat": "regions_discovered", "target": 50, "title": "Odkrywca krain", "description": "Odkryto 50 regionów."},
    "traveler_100": {"stat": "regions_discovered", "target": 100, "title": "Kartograf świata", "description": "Odkryto 100 regionów."},
    "tree_scout_100": {"stat": "trees_discovered", "target": 100, "title": "Leśny obserwator", "description": "Zbadano 100 drzew."},
    "plant_scout_100": {"stat": "plants_discovered", "target": 100, "title": "Znawca roślin", "description": "Zbadano 100 roślin i krzewów."},
    "friend_10": {"stat": "residents_met", "target": 10, "title": "Nowe znajomości", "description": "Poznano 10 mieszkańców."},
    "friend_25": {"stat": "residents_met", "target": 25, "title": "Przyjaciel osady", "description": "Poznano 25 mieszkańców."},
    "friend_50": {"stat": "residents_met", "target": 50, "title": "Znany w okolicy", "description": "Poznano 50 mieszkańców."},
    "friend_100": {"stat": "residents_met", "target": 100, "title": "Przyjaciel wszystkich", "description": "Poznano 100 mieszkańców."},
    "helper_10": {"stat": "missions_completed", "target": 10, "title": "Pomocna łapka", "description": "Wykonano 10 misji."},
    "helper_50": {"stat": "missions_completed", "target": 50, "title": "Niezawodny pomocnik", "description": "Wykonano 50 misji."},
    "helper_100": {"stat": "missions_completed", "target": 100, "title": "Bohater mieszkańców", "description": "Wykonano 100 misji."}
}

var statistics_path := SAVE_PATH
var unlocked_achievements: Array[String] = []
var legacy_progress_seeded := false
var totals: Dictionary = {}
var recent_events: Array[Dictionary] = []
var _processed_event_ids: Dictionary = {}

func _ready() -> void:
    _load_statistics()

func seed_legacy_progress(resident_memories: Dictionary, world_regions: Dictionary, placed_buildings: Array, tedi_completed: int, friend_missions_completed: int, total_experience: int) -> void:
    if legacy_progress_seeded:
        return
    var known_residents := 0
    for resident_id in resident_memories:
        var memory: Dictionary = resident_memories[resident_id]
        if int(memory.get("meetings", 0)) > 0:
            known_residents += 1
    totals["residents_met"] = maxi(get_stat("residents_met"), known_residents)
    totals["regions_discovered"] = maxi(get_stat("regions_discovered"), world_regions.size())
    totals["buildings_built"] = maxi(get_stat("buildings_built"), placed_buildings.size())
    totals["tedi_missions_completed"] = maxi(get_stat("tedi_missions_completed"), tedi_completed)
    totals["friend_missions_completed"] = maxi(get_stat("friend_missions_completed"), friend_missions_completed)
    totals["missions_completed"] = maxi(get_stat("missions_completed"), tedi_completed)
    totals["experience_earned"] = maxi(get_stat("experience_earned"), total_experience)
    legacy_progress_seeded = true
    _check_achievements()
    _save_statistics()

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
    _check_achievements()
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

func _check_achievements() -> void:
    for achievement_id in ACHIEVEMENTS:
        if achievement_id in unlocked_achievements:
            continue
        var achievement: Dictionary = ACHIEVEMENTS[achievement_id]
        if get_stat(str(achievement.get("stat", ""))) >= int(achievement.get("target", 0)):
            unlocked_achievements.append(str(achievement_id))

func get_achievements() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for achievement_id in ACHIEVEMENTS:
        var achievement: Dictionary = ACHIEVEMENTS[achievement_id].duplicate(true)
        achievement["id"] = str(achievement_id)
        achievement["progress"] = mini(get_stat(str(achievement.get("stat", ""))), int(achievement.get("target", 0)))
        achievement["unlocked"] = achievement_id in unlocked_achievements
        result.append(achievement)
    return result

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
    unlocked_achievements.clear()
    legacy_progress_seeded = false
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
        "processed_event_ids": _processed_event_ids.keys(),
        "unlocked_achievements": unlocked_achievements,
        "legacy_progress_seeded": legacy_progress_seeded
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
    legacy_progress_seeded = bool(parsed.get("legacy_progress_seeded", false))
    _processed_event_ids.clear()
    for event_id in parsed.get("processed_event_ids", []):
        _processed_event_ids[str(event_id)] = true
    unlocked_achievements.clear()
    for achievement_id in parsed.get("unlocked_achievements", []):
        if ACHIEVEMENTS.has(str(achievement_id)) and str(achievement_id) not in unlocked_achievements:
            unlocked_achievements.append(str(achievement_id))
    _check_achievements()
