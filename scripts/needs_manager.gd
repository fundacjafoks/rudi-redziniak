extends Node
## Potrzeby Rudiego: kalorie, sytość, nawodnienie i nuda.
## Symulacja korzysta z czasu rzeczywistego i rozlicza również nieobecność gracza.

signal needs_changed
signal notification(message: String)

const SAVE_PATH := "user://rudi_needs.json"
const MAX_CALORIES := 2400.0
const MEAL_HOURS := [7, 12, 16, 19]
const FOOD := {
    "apple": {"name": "jabłko", "kcal": 78.0, "satiety": 14.0, "water_ml": 125.0, "nutrients": {"protein_g": 0.4, "carbs_g": 20.7, "fat_g": 0.3, "vitamin_c_mg": 8.4, "calcium_mg": 9.0, "iron_mg": 0.2}},
    "berries": {"name": "jagody", "kcal": 57.0, "satiety": 10.0, "water_ml": 80.0, "nutrients": {"protein_g": 0.7, "carbs_g": 14.5, "fat_g": 0.3, "vitamin_c_mg": 32.0, "calcium_mg": 25.0, "iron_mg": 0.7}},
    "carrot": {"name": "marchew", "kcal": 41.0, "satiety": 9.0, "water_ml": 88.0, "nutrients": {"protein_g": 0.9, "carbs_g": 9.6, "fat_g": 0.2, "vitamin_c_mg": 5.9, "calcium_mg": 33.0, "iron_mg": 0.3}},
    "bread": {"name": "porcja chleba (100 g)", "kcal": 250.0, "satiety": 24.0, "water_ml": 35.0, "nutrients": {"protein_g": 8.5, "carbs_g": 49.0, "fat_g": 3.2, "vitamin_c_mg": 0.0, "calcium_mg": 100.0, "iron_mg": 2.5}},
    "bread_loaf": {"name": "bochenek chleba", "kcal": 650.0, "satiety": 58.0, "water_ml": 90.0, "nutrients": {"protein_g": 22.0, "carbs_g": 127.0, "fat_g": 8.0, "vitamin_c_mg": 0.0, "calcium_mg": 260.0, "iron_mg": 6.5}},
    "sandwich": {"name": "kanapka", "kcal": 320.0, "satiety": 32.0, "water_ml": 150.0, "nutrients": {"protein_g": 13.0, "carbs_g": 34.0, "fat_g": 12.0, "vitamin_c_mg": 12.0, "calcium_mg": 110.0, "iron_mg": 2.0}},
    "soup": {"name": "porcja zupy", "kcal": 180.0, "satiety": 38.0, "water_ml": 250.0, "nutrients": {"protein_g": 7.0, "carbs_g": 22.0, "fat_g": 6.0, "vitamin_c_mg": 18.0, "calcium_mg": 65.0, "iron_mg": 1.8}},
    "nuts": {"name": "orzechy (30 g)", "kcal": 180.0, "satiety": 20.0, "water_ml": 2.0, "nutrients": {"protein_g": 6.0, "carbs_g": 6.0, "fat_g": 16.0, "vitamin_c_mg": 0.3, "calcium_mg": 45.0, "iron_mg": 1.3}},
    "water": {"name": "woda", "kcal": 0.0, "satiety": 0.0, "water_ml": 500.0, "nutrients": {"protein_g": 0.0, "carbs_g": 0.0, "fat_g": 0.0, "vitamin_c_mg": 0.0, "calcium_mg": 0.0, "iron_mg": 0.0}}
}

var calories: float = 1800.0
var satiety: float = 78.0
var hydration: float = 90.0
var boredom: float = 8.0
var last_update_unix: int = 0
var recent_activities: Array[String] = []
var recent_foods: Array[String] = []
var pending_return_message: String = ""
var _save_accumulator: float = 0.0
var _initialized_after_game_load: bool = false

func _ready() -> void:
    _load_needs()
    if last_update_unix <= 0:
        last_update_unix = GameClock.now_unix()
    _save_needs()

func initialize_after_game_load() -> void:
    if _initialized_after_game_load:
        return
    _initialized_after_game_load = true
    var now := int(GameClock.now_unix())
    var elapsed := GameClock.elapsed_since(last_update_unix)
    if elapsed > 0:
        _advance_elapsed(elapsed, true)
    # Nie przesuwamy punktu rozliczenia podczas wykrytego cofnięcia zegara.
    # Dzięki temu manipulacja czasem nie resetuje bezpiecznego punktu odniesienia.
    if GameClock.is_time_trusted():
        last_update_unix = now
    if elapsed > 0:
        GameState.save_game()
    if elapsed >= 60:
        pending_return_message = _build_return_message(elapsed)
    _save_needs()
    needs_changed.emit()

func _process(delta: float) -> void:
    var now := int(GameClock.now_unix())
    var elapsed := GameClock.elapsed_since(last_update_unix)
    if elapsed > 0:
        _advance_elapsed(elapsed)
        if GameClock.is_time_trusted():
            last_update_unix = now
        needs_changed.emit()
    _save_accumulator += delta
    if _save_accumulator >= 30.0:
        _save_accumulator = 0.0
        _save_needs()

func _advance_elapsed(elapsed_seconds: int, apply_offline_fatigue: bool = false) -> void:
    var remaining := elapsed_seconds
    var cursor := last_update_unix
    # Przetwarzamy godziny osobno, aby nie pominąć stałych pór posiłków.
    while remaining > 0:
        var step := mini(remaining, 3600 - (cursor % 3600))
        if step <= 0:
            step = mini(remaining, 3600)
        var hours := float(step) / 3600.0
        if apply_offline_fatigue:
            var interval_clock := GameClock.datetime_from_unix(cursor)
            var interval_hour := int(interval_clock.hour)
            if interval_hour >= 6 and interval_hour < 23:
                GameState.is_sleeping = false
                GameState.fatigue = clampf(GameState.fatigue + 3.0 * hours, 0.0, 100.0)
            else:
                GameState.is_sleeping = true
        var calorie_rate := 85.0
        var hydration_rate := 4.2
        if GameState.player_is_moving:
            calorie_rate += 35.0
            hydration_rate += 1.8
        calories = maxf(0.0, calories - calorie_rate * hours)
        satiety = maxf(0.0, satiety - 4.0 * hours)
        hydration = maxf(0.0, hydration - hydration_rate * hours)
        cursor += step
        remaining -= step
        var clock := GameClock.datetime_from_unix(cursor)
        if apply_offline_fatigue and int(clock.minute) == 0 and int(clock.second) < 2:
            if int(clock.hour) == 6:
                GameState.is_sleeping = false
                GameState.fatigue = 0.0
            elif int(clock.hour) == 23:
                GameState.is_sleeping = true
        if int(clock.minute) == 0 and int(clock.second) < 2 and int(clock.hour) in MEAL_HOURS:
            _try_scheduled_meal(int(clock.hour))
    # Potrzeby nie rosną w nieskończoność; nuda wynika z powtarzalności, nie z samej nieobecności.
    calories = clampf(calories, 0.0, MAX_CALORIES)
    satiety = clampf(satiety, 0.0, 100.0)
    hydration = clampf(hydration, 0.0, 100.0)
    boredom = clampf(boredom, 0.0, 100.0)

func _try_scheduled_meal(hour: int) -> void:
    if hydration < 45.0 and GameState.has_item("water"):
        _consume("water")
        notification.emit("Rudi sam napił się wody.")
    if satiety > 82.0 and calories > 1500.0:
        return
    var inventory: Dictionary = GameState.get_inventory_items()
    var best_id := ""
    var best_score := -999999.0
    for item_id in inventory:
        if not FOOD.has(str(item_id)) or str(item_id) == "water":
            continue
        var food: Dictionary = FOOD[str(item_id)]
        var score := minf(float(food.kcal), MAX_CALORIES - calories) + float(food.satiety) * 8.0
        if score > best_score:
            best_score = score
            best_id = str(item_id)
    if best_id != "":
        _consume(best_id)
        notification.emit(_meal_message(hour, best_id))
    elif hour == 7 or hour == 12 or hour == 19:
        notification.emit("Rudi zgłodniał. W plecaku nie ma nic do jedzenia. Warto uzupełnić zapasy.")

func _consume(item_id: String) -> bool:
    if not FOOD.has(item_id) or not GameState.has_item(item_id):
        return false
    var food: Dictionary = FOOD[item_id]
    if not GameState.remove_item(item_id, 1):
        return false
    calories = minf(MAX_CALORIES, calories + float(food.kcal))
    satiety = minf(100.0, satiety + float(food.satiety))
    var water_ml := float(food.water_ml)
    hydration = minf(100.0, hydration + water_ml / 10.0)
    recent_foods.append(item_id)
    while recent_foods.size() > 8:
        recent_foods.pop_front()
    if item_id == "water":
        StatsManager.record_stat("water_drinks", 1)
        StatsManager.record_stat("water_ml", int(water_ml))
    else:
        StatsManager.record_stat("meals_eaten", 1)
        StatsManager.record_stat("food_items_eaten", 1)
    record_activity("meal:" + item_id)
    _save_needs()
    needs_changed.emit()
    return true

func _meal_message(hour: int, item_id: String) -> String:
    var food_name := str(FOOD[item_id].name)
    var meal_name := "śniadanie" if hour == 7 else ("obiad" if hour == 12 else ("podwieczorek" if hour == 16 else "kolację"))
    return "Rudi sam zjadł %s na %s." % [food_name, meal_name]

func try_drink_water() -> bool:
    if hydration >= 92.0:
        return false
    if _consume("water"):
        notification.emit("Rudi napił się wody.")
        return true
    return false

func record_activity(activity_id: String) -> void:
    if activity_id.is_empty():
        return
    var boredom_before := boredom
    var previous_count := 0
    for entry in recent_activities:
        if entry == activity_id:
            previous_count += 1
    if previous_count >= 2:
        boredom = minf(100.0, boredom + 7.0)
    elif previous_count == 1:
        boredom = minf(100.0, boredom + 3.0)
    else:
        boredom = maxf(0.0, boredom - 4.0)
    if boredom_before < 60.0 and boredom >= 60.0:
        notification.emit("Rudi zaczyna się nudzić. Może czas na coś innego?")
    elif boredom_before < 85.0 and boredom >= 85.0:
        notification.emit("Rudi naprawdę potrzebuje odmiany. Poszukajcie nowego zajęcia lub miejsca.")
    recent_activities.append(activity_id)
    while recent_activities.size() > 12:
        recent_activities.pop_front()
    _save_needs()
    needs_changed.emit()

func get_food_catalog() -> Dictionary:
    return FOOD.duplicate(true)

func get_calories() -> float:
    return calories

func get_satiety() -> float:
    return satiety

func get_hydration() -> float:
    return hydration

func get_boredom() -> float:
    return boredom

func consume_return_message() -> String:
    var result := pending_return_message
    pending_return_message = ""
    return result

func _build_return_message(elapsed: int) -> String:
    var hours := int(elapsed / 3600)
    var messages: Array[String] = []
    if satiety < 35.0 or calories < 500.0:
        messages.append("Rudi jest głodny po Twojej nieobecności.")
    if hydration < 35.0:
        messages.append("Rudi potrzebuje wody.")
    if GameState.fatigue > 65.0:
        messages.append("Rudi jest zmęczony i potrzebuje odpoczynku.")
    if messages.is_empty():
        return "Witaj z powrotem! Rudi spokojnie czekał na Twój powrót."
    return "Witaj z powrotem! " + " ".join(messages) + " (Minęło około %d godz.)" % hours

func _save_needs() -> void:
    GameClock.persist_checkpoint()
    var data := {
        "version": 1,
        "calories": calories,
        "satiety": satiety,
        "hydration": hydration,
        "boredom": boredom,
        "last_update_unix": last_update_unix,
        "recent_activities": recent_activities,
        "recent_foods": recent_foods
    }
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file:
        file.store_string(JSON.stringify(data))

func _load_needs() -> void:
    if not FileAccess.file_exists(SAVE_PATH):
        last_update_unix = int(GameClock.now_unix())
        return
    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file == null:
        return
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    if typeof(parsed) != TYPE_DICTIONARY:
        return
    calories = clampf(float(parsed.get("calories", calories)), 0.0, MAX_CALORIES)
    satiety = clampf(float(parsed.get("satiety", satiety)), 0.0, 100.0)
    hydration = clampf(float(parsed.get("hydration", hydration)), 0.0, 100.0)
    boredom = clampf(float(parsed.get("boredom", boredom)), 0.0, 100.0)
    last_update_unix = int(parsed.get("last_update_unix", 0))
    recent_activities.clear()
    for value in parsed.get("recent_activities", []):
        recent_activities.append(str(value))
    recent_foods.clear()
    for value in parsed.get("recent_foods", []):
        recent_foods.append(str(value))


func reset_needs() -> void:
    calories = 1800.0
    satiety = 78.0
    hydration = 90.0
    boredom = 8.0
    last_update_unix = int(GameClock.now_unix())
    recent_activities.clear()
    recent_foods.clear()
    pending_return_message = ""
    _save_accumulator = 0.0
    _initialized_after_game_load = false
    _save_needs()
    needs_changed.emit()
