extends Node

signal state_changed
signal rudi_slept(night_time: bool)
signal bedtime_reminder(level: int)
signal night_event(message: String)

const SAVE_PATH := "user://rudi_save.json"
const ITEM_CATALOG = preload("res://scripts/item_catalog.gd")
const MAX_CONCURRENT_CONSTRUCTIONS := 3
const MAX_CONSTRUCTION_STARTS_PER_PERIOD := 3

var player_name: String = "Rudi Rędziniak"
var apples: int = 0
var daily_quests: Dictionary = {}
var resident_memories: Dictionary = {}
var daily_quest_date: String = ""
var tedi_quest: Dictionary = {}
var tedi_quests_completed: int = 0
var tedi_friend_quests_completed: int = 0
var tedi_last_template_id: String = ""
var tedi_last_quest_period: String = ""
var tedi_recruited: bool = false
var world_regions: Dictionary = {}
var placed_buildings: Array[Dictionary] = []
var construction_projects: Array[Dictionary] = []
var construction_daily_period: String = ""
var construction_starts_today: int = 0
const INVENTORY_SLOT_LIMIT := 24
const ITEM_STACK_LIMIT := 99
var inventory: Dictionary = {}
var discovered_item_ids: Array[String] = []
var world_discoveries: Dictionary = {}
var tool_durability: Dictionary = {}
var equipped_tool: String = ""
const DAY_START_MINUTE := 360
const BEDTIME_MINUTE := 1260
var game_minute: float = 0.0
var fatigue: float = 0.0
var player_is_moving: bool = false
var is_sleeping: bool = false
var _last_bedtime_reminder_level: int = 0
var last_auto_sleep_date: String = ""
var sick_until_unix: int = 0
var _clock_save_accumulator: float = 0.0
var _last_ui_minute: int = -1

func _ready() -> void:
    _sync_real_clock()

func _process(delta: float) -> void:
    _sync_real_clock()
    var minute_of_day := int(game_minute)
    var reminder_level := 0
    if minute_of_day >= 21 * 60:
        reminder_level = 2
    elif minute_of_day >= 20 * 60:
        reminder_level = 1
    if reminder_level > _last_bedtime_reminder_level:
        _last_bedtime_reminder_level = reminder_level
        bedtime_reminder.emit(reminder_level)
    elif minute_of_day < 20 * 60:
        _last_bedtime_reminder_level = 0
    var today_key := _get_today_key()
    if not is_sleeping and minute_of_day >= 23 * 60 and last_auto_sleep_date != today_key:
        last_auto_sleep_date = today_key
        is_sleeping = true
        player_is_moving = false
        _resolve_sleeping_outside()
        rudi_slept.emit(true)
        save_game()
    if is_sleeping and minute_of_day >= DAY_START_MINUTE and minute_of_day < BEDTIME_MINUTE:
        is_sleeping = false
        fatigue = 0.0
        rudi_slept.emit(false)
        save_game()
    if not is_sleeping:
        var rate := 0.004
        if player_is_moving:
            rate += 0.012
        fatigue = clampf(fatigue + rate * delta, 0.0, 100.0)
    _clock_save_accumulator += delta
    if _clock_save_accumulator >= 60.0:
        _clock_save_accumulator = 0.0
        save_game()
    var current_ui_minute := int(game_minute)
    if current_ui_minute != _last_ui_minute:
        _last_ui_minute = current_ui_minute
        state_changed.emit()

func _get_today_key() -> String:
    var now := GameClock.get_datetime()
    return "%04d-%02d-%02d" % [now.year, now.month, now.day]

func _resolve_sleeping_outside() -> void:
    var rng := RandomNumberGenerator.new()
    rng.randomize()
    var roll := rng.randi_range(0, 99)
    if roll < 12:
        sick_until_unix = GameClock.now_unix() + 24 * 60 * 60
        night_event.emit("Rudi zasnął na dworze i się przeziębił. Przez najbliższy dzień będzie osłabiony.")
    elif roll < 25 and not inventory.is_empty():
        var item_ids: Array = inventory.keys()
        var stolen_id := str(item_ids[rng.randi_range(0, item_ids.size() - 1)])
        remove_item(stolen_id, 1)
        night_event.emit("Ktoś okradł śpiącego Rudiego! Z plecaka zniknął przedmiot: " + stolen_id + ".")
    else:
        night_event.emit("Rudi zasnął na ziemi pod gołym niebem. Następnym razem lepiej wrócić do domu.")

func _sync_real_clock() -> void:
    var now := GameClock.get_datetime()
    game_minute = float(int(now.hour) * 60 + int(now.minute))

func set_player_moving(moving: bool) -> void:
    player_is_moving = moving and not is_sleeping and fatigue < 100.0

func get_time_text() -> String:
    var minute_of_day := int(game_minute)
    return "%02d:%02d" % [minute_of_day / 60, minute_of_day % 60]

func get_fatigue() -> float:
    return fatigue

func get_movement_multiplier() -> float:
    var base_multiplier := 1.0
    if is_sleeping or fatigue >= 100.0:
        return 0.0
    if fatigue >= 80.0:
        base_multiplier = 0.55
    elif fatigue >= 60.0:
        base_multiplier = 0.75
    elif fatigue >= 40.0:
        base_multiplier = 0.90
    if int(GameClock.now_unix()) < sick_until_unix:
        base_multiplier *= 0.8
    return base_multiplier
func sleep_until_morning() -> void:
    is_sleeping = true
    player_is_moving = false
    fatigue = 0.0
    save_game()
    state_changed.emit()

func ensure_daily_quests(day_key: String, ids: Array, templates: Dictionary) -> void:
    if day_key.is_empty():
        return
    var previous_quests: Dictionary = daily_quests.duplicate(true)
    var changed := false
    if daily_quest_date != day_key:
        daily_quests.clear()
        daily_quest_date = day_key
        changed = true

    # Dodawaj zadania dla kolejnych odwiedzanych regionów, nie kasując
    # zadań mieszkańców z regionów już poznanych tego samego dnia.
    for raw_id in ids:
        var resident_id := str(raw_id)
        if resident_id.is_empty() or daily_quests.has(resident_id):
            continue
        var options: Array = templates.get(resident_id, [])
        if options.is_empty():
            continue
        var rng := RandomNumberGenerator.new()
        rng.seed = absi(hash(day_key + ":" + resident_id))
        var selected_index := rng.randi_range(0, options.size() - 1)
        if options.size() > 1 and previous_quests.has(resident_id):
            var previous: Dictionary = previous_quests[resident_id]
            if str(options[selected_index].get("title", "")) == str(previous.get("title", "")):
                selected_index = (selected_index + 1) % options.size()
        var quest: Dictionary = options[selected_index].duplicate(true)
        quest["status"] = "available"
        quest["collected"] = false
        daily_quests[resident_id] = quest
        changed = true

    if changed:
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

func record_building_placement(kit_id: String) -> int:
    if kit_id.is_empty():
        return 0
    var completed_count := 0
    for resident_id in daily_quests.keys():
        var quest: Dictionary = daily_quests[resident_id]
        if str(quest.get("status", "")) != "started":
            continue
        if str(quest.get("target_building_kit", "")) != kit_id:
            continue
        if bool(quest.get("collected", false)):
            continue
        quest["collected"] = true
        quest["built_kit"] = kit_id
        daily_quests[resident_id] = quest
        completed_count += 1
    if completed_count > 0:
        save_game()
        state_changed.emit()
    return completed_count

func _sync_construction_daily_limit() -> void:
    var current_period := GameClock.daily_period_key()
    if construction_daily_period != current_period:
        construction_daily_period = current_period
        construction_starts_today = 0

func get_construction_starts_today() -> int:
    _sync_construction_daily_limit()
    return construction_starts_today

func get_remaining_construction_starts_today() -> int:
    return maxi(0, MAX_CONSTRUCTION_STARTS_PER_PERIOD - get_construction_starts_today())

func get_active_construction_count() -> int:
    # Każdy niezakończony projekt zajmuje jedno z trzech miejsc budowy.
    return construction_projects.size()

func start_construction_project(kit_id: String, position: Array, duration_seconds: int) -> String:
    if kit_id.is_empty() or position.size() < 2 or duration_seconds <= 0:
        return ""
    # Limit egzekwujemy centralnie, niezależnie od tego, skąd wywołano budowę.
    _sync_construction_daily_limit()
    if get_active_construction_count() >= MAX_CONCURRENT_CONSTRUCTIONS:
        return ""
    if construction_starts_today >= MAX_CONSTRUCTION_STARTS_PER_PERIOD:
        return ""
    var started_unix := GameClock.now_unix()
    var project_id := "%s-%d-%d" % [kit_id, started_unix, construction_projects.size()]
    construction_projects.append({
        "project_id": project_id,
        "kit": kit_id,
        "position": position.duplicate(),
        "started_unix": started_unix,
        "duration_seconds": duration_seconds
    })
    construction_starts_today += 1
    save_game()
    state_changed.emit()
    return project_id

func get_ready_construction_projects() -> Array[Dictionary]:
    var ready: Array[Dictionary] = []
    for project in construction_projects:
        var started_unix := int(project.get("started_unix", 0))
        var duration := int(project.get("duration_seconds", 0))
        if started_unix > 0 and duration > 0 and GameClock.elapsed_since(started_unix, 86400) >= duration:
            ready.append(project.duplicate(true))
    return ready

func finish_construction_project(project_id: String) -> bool:
    for index in range(construction_projects.size()):
        var project: Dictionary = construction_projects[index]
        if str(project.get("project_id", "")) != project_id:
            continue
        var kit_id := str(project.get("kit", ""))
        if GameClock.elapsed_since(int(project.get("started_unix", 0)), 86400) < int(project.get("duration_seconds", 0)):
            return false
        placed_buildings.append({"kit": kit_id, "position": project.get("position", [])})
        construction_projects.remove_at(index)
        StatsManager.record_stat("buildings_built", 1)
        record_building_placement(kit_id)
        save_game()
        state_changed.emit()
        return true
    return false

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

func is_tool_item(item_id: String) -> bool:
    return bool(ITEM_CATALOG.get_item(item_id).get("tool", false))

func get_tool_max_durability(item_id: String) -> int:
    if not is_tool_item(item_id):
        return 0
    return int(ITEM_CATALOG.get_item(item_id).get("durability", 60))

func get_tool_durability(item_id: String) -> int:
    if not is_tool_item(item_id) or not has_item(item_id):
        return 0
    return int(tool_durability.get(item_id, get_tool_max_durability(item_id)))

func equip_tool(item_id: String) -> bool:
    if not is_tool_item(item_id) or not has_item(item_id) or get_tool_durability(item_id) <= 0:
        return false
    equipped_tool = item_id
    save_game()
    state_changed.emit()
    return true

func consume_tool_use(required_tool: String, amount: int = 1) -> bool:
    if amount <= 0 or equipped_tool != required_tool or not has_item(required_tool):
        return false
    var remaining := get_tool_durability(required_tool) - amount
    if remaining <= 0:
        remove_item(required_tool, 1)
        return true
    tool_durability[required_tool] = remaining
    save_game()
    state_changed.emit()
    return true

func repair_tool(item_id: String) -> bool:
    if not is_tool_item(item_id) or not has_item(item_id):
        return false
    var item_data: Dictionary = ITEM_CATALOG.get_item(item_id)
    var maximum := get_tool_max_durability(item_id)
    var current := get_tool_durability(item_id)
    var repair_cost: Dictionary = item_data.get("repair_cost", {"wood": 1, "stone": 1})
    if current >= maximum:
        return false
    for material_id in repair_cost.keys():
        if not has_item(str(material_id), int(repair_cost[material_id])):
            return false
    for material_id in repair_cost.keys():
        remove_item(str(material_id), int(repair_cost[material_id]))
    tool_durability[item_id] = maximum
    save_game()
    state_changed.emit()
    return true

func add_item(item_id: String, amount: int = 1) -> bool:
    if item_id.is_empty() or amount <= 0:
        return false
    var current := int(inventory.get(item_id, 0))
    if is_tool_item(item_id) and (current > 0 or amount != 1):
        return false
    if current == 0 and inventory.size() >= INVENTORY_SLOT_LIMIT:
        return false
    if current + amount > ITEM_STACK_LIMIT:
        return false
    inventory[item_id] = current + amount
    if is_tool_item(item_id):
        tool_durability[item_id] = get_tool_max_durability(item_id)
    if item_id not in discovered_item_ids:
        discovered_item_ids.append(item_id)
    if item_id == "apple":
        apples = int(inventory[item_id])
    state_changed.emit()
    save_game()
    return true

func has_item(item_id: String, amount: int = 1) -> bool:
    if amount <= 0:
        return true
    return int(inventory.get(item_id, 0)) >= amount

func remove_item(item_id: String, amount: int = 1) -> bool:
    if amount <= 0 or not has_item(item_id, amount):
        return false
    var remaining := int(inventory.get(item_id, 0)) - amount
    if remaining <= 0:
        inventory.erase(item_id)
    else:
        inventory[item_id] = remaining
    if item_id == "apple":
        apples = remaining
    if is_tool_item(item_id) and remaining <= 0:
        tool_durability.erase(item_id)
        if equipped_tool == item_id:
            equipped_tool = ""
    state_changed.emit()
    save_game()
    return true

func get_discovered_item_ids() -> Array[String]:
    return discovered_item_ids.duplicate()

func get_inventory_count() -> int:
    return inventory.size()

func get_inventory_items() -> Dictionary:
    return inventory.duplicate(true)

func get_item_total() -> int:
    var total := 0
    for quantity in inventory.values():
        total += int(quantity)
    return total

func get_inventory_capacity() -> int:
    return INVENTORY_SLOT_LIMIT

func can_add_item(item_id: String, amount: int = 1) -> bool:
    if item_id.is_empty() or amount <= 0:
        return false
    var current := int(inventory.get(item_id, 0))
    return (current > 0 or inventory.size() < INVENTORY_SLOT_LIMIT) and current + amount <= ITEM_STACK_LIMIT

func save_game() -> bool:
    GameClock.persist_checkpoint()
    var data := {
        "version": 1,
        "player_name": player_name,
        "apples": apples,
        "daily_quests": daily_quests,
        "resident_memories": resident_memories,
        "daily_quest_date": daily_quest_date,
        "tedi_quest": tedi_quest,
        "tedi_quests_completed": tedi_quests_completed,
        "tedi_friend_quests_completed": tedi_friend_quests_completed,
        "tedi_last_template_id": tedi_last_template_id,
        "tedi_last_quest_period": tedi_last_quest_period,
        "tedi_recruited": tedi_recruited,
        "world_regions": world_regions,
        "placed_buildings": placed_buildings,
        "construction_projects": construction_projects,
        "construction_daily_period": construction_daily_period,
        "construction_starts_today": construction_starts_today,
        "inventory": inventory,
        "discovered_item_ids": discovered_item_ids,
        "world_discoveries": world_discoveries,
        "tool_durability": tool_durability,
        "equipped_tool": equipped_tool,
        "game_minute": game_minute,
        "fatigue": fatigue,
        "is_sleeping": is_sleeping,
        "last_auto_sleep_date": last_auto_sleep_date,
        "sick_until_unix": sick_until_unix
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
    daily_quests = parsed.get("daily_quests", {})
    resident_memories = parsed.get("resident_memories", {})
    daily_quest_date = str(parsed.get("daily_quest_date", ""))
    tedi_quest = parsed.get("tedi_quest", {})
    tedi_quests_completed = int(parsed.get("tedi_quests_completed", 0))
    tedi_friend_quests_completed = int(parsed.get("tedi_friend_quests_completed", 0))
    tedi_last_template_id = str(parsed.get("tedi_last_template_id", ""))
    tedi_last_quest_period = str(parsed.get("tedi_last_quest_period", ""))
    # Migracja starszych zapisów: aktywna lub ukończona misja oznacza,
    # że gracz poznał już Tedię i nie powinien tracić towarzyszki.
    tedi_recruited = bool(parsed.get(
        "tedi_recruited",
        tedi_quests_completed > 0 or not tedi_quest.is_empty()
    ))
    # Starsze aktywne zadania mogły nie zapisywać okresu dziennego.
    if not tedi_quest.is_empty() and tedi_last_quest_period.is_empty():
        tedi_last_quest_period = str(tedi_quest.get("created_period", GameClock.daily_period_key()))
    world_regions = parsed.get("world_regions", {})
    placed_buildings.clear()
    for building in parsed.get("placed_buildings", []):
        if typeof(building) == TYPE_DICTIONARY:
            placed_buildings.append(building)
    construction_projects.clear()
    for project in parsed.get("construction_projects", []):
        if typeof(project) == TYPE_DICTIONARY:
            construction_projects.append(project)
    construction_daily_period = str(parsed.get("construction_daily_period", ""))
    construction_starts_today = clampi(int(parsed.get("construction_starts_today", 0)), 0, MAX_CONSTRUCTION_STARTS_PER_PERIOD)
    _sync_construction_daily_limit()
    inventory = parsed.get("inventory", {})
    tool_durability = parsed.get("tool_durability", {})
    equipped_tool = str(parsed.get("equipped_tool", ""))
    for tool_id in ITEM_CATALOG.get_tool_ids():
        if int(inventory.get(tool_id, 0)) > 0 and not tool_durability.has(tool_id):
            tool_durability[tool_id] = get_tool_max_durability(tool_id)
    if not is_tool_item(equipped_tool) or int(inventory.get(equipped_tool, 0)) <= 0:
        equipped_tool = ""
    discovered_item_ids.clear()
    world_discoveries = parsed.get("world_discoveries", {})
    if typeof(world_discoveries) != TYPE_DICTIONARY:
        world_discoveries = {}
    for discovered_id in parsed.get("discovered_item_ids", []):
        var discovered_key := str(discovered_id)
        if not discovered_key.is_empty() and discovered_key not in discovered_item_ids:
            discovered_item_ids.append(discovered_key)
    # Migracja: przedmioty znajdujące się w starym zapisie uznajemy za odkryte.
    for owned_id in inventory.keys():
        if str(owned_id) not in discovered_item_ids:
            discovered_item_ids.append(str(owned_id))
    if inventory.is_empty() and apples > 0:
        inventory["apple"] = apples
    apples = int(inventory.get("apple", apples))
    fatigue = clampf(float(parsed.get("fatigue", 0.0)), 0.0, 100.0)
    _sync_real_clock()
    is_sleeping = bool(parsed.get("is_sleeping", false))
    last_auto_sleep_date = str(parsed.get("last_auto_sleep_date", ""))
    sick_until_unix = int(parsed.get("sick_until_unix", 0))
    _last_ui_minute = int(game_minute)
    state_changed.emit()
    return true

func reset_demo() -> void:
    player_name = "Rudi Rędziniak"
    apples = 0
    daily_quests.clear()
    resident_memories.clear()
    daily_quest_date = ""
    tedi_quest.clear()
    tedi_quests_completed = 0
    StatsManager.reset_statistics()
    tedi_friend_quests_completed = 0
    tedi_last_template_id = ""
    tedi_last_quest_period = ""
    tedi_recruited = false
    world_regions.clear()
    placed_buildings.clear()
    construction_projects.clear()
    construction_daily_period = GameClock.daily_period_key()
    construction_starts_today = 0
    inventory.clear()
    discovered_item_ids.clear()
    world_discoveries.clear()
    tool_durability.clear()
    equipped_tool = ""
    _sync_real_clock()
    fatigue = 0.0
    player_is_moving = false
    is_sleeping = false
    _last_bedtime_reminder_level = 0
    last_auto_sleep_date = ""
    sick_until_unix = 0
    _clock_save_accumulator = 0.0
    _last_ui_minute = int(game_minute)
    # Nowa gra resetuje również osobne pliki postępu RPG i potrzeb Rudiego.
    # Zegar systemowy i jego zabezpieczenie pozostają nietknięte.
    CharacterProgressionManager.reset_progress_for_new_game()
    NeedsManager.reset_needs()
    QuestManager.reset_runtime_state()
    save_game()
    state_changed.emit()
