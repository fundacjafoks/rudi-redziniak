extends Node2D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const TEDI_COMPANION_CONTROLLER = preload("res://scripts/tedi_companion_controller.gd")
const MYSZ_RIG_SCENE = preload("res://assets/characters/mysz/animations/rig/mysz_rig.tscn")
const TEDI_RIG_CONTROLLER = preload("res://scripts/tedi_rig_controller.gd")
const CHARACTER_SIZE_MANAGER = preload("res://scripts/character_size_manager.gd")
const CHARACTER_CATALOG = preload("res://scripts/character_catalog.gd")
const ITEM_CATALOG = preload("res://scripts/item_catalog.gd")
const DISCOVERY_KNOWLEDGE = preload("res://scripts/discovery_knowledge_catalog.gd")
const ATLAS_ILLUSTRATIONS = preload("res://scripts/atlas_illustration_manager.gd")
const BUILDING_MANAGER_SCRIPT = preload("res://scripts/building_manager.gd")
const WORLD_RENDERER = preload("res://scripts/world_renderer.gd")
const WORLD_CHUNK_MANAGER = preload("res://scripts/world_chunk_manager.gd")
const RESIDENT_PROFILE_GENERATOR = preload("res://scripts/resident_profile_generator.gd")
const RESIDENT_DIALOGUE_MANAGER = preload("res://scripts/resident_dialogue_manager.gd")
const LISEK_RIG_SCENE = preload("res://assets/characters/lisek/animations/rig/lisek_rig.tscn")
const LISEK_RIG_CONTROLLER = preload("res://scripts/lisek_rig_controller.gd")
const NPC_RIG_CONTROLLER = preload("res://scripts/npc_rig_controller.gd")
const MAX_ACTIVE_TRAVELERS := 1
# Rudi korzysta teraz z riga warstwowego; animacje są sterowane prędkością gracza.

var rudi_reference_height: float = 82.0
var player: CharacterBody2D
var player_camera: Camera2D
const CAMERA_ZOOM_MIN := 0.85
const CAMERA_ZOOM_MAX := 4.0
const CAMERA_ZOOM_STEP := 0.15
var _pinch_touch_points: Dictionary = {}
var _pinch_last_distance: float = 0.0
var map_area_control: Control
var map_canvas: Control
var _map_touch_points: Dictionary = {}
var _map_touch_start_points: Dictionary = {}
var _map_last_pinch_distance: float = 0.0
var _map_zoom: float = 1.0
var _map_pan: Vector2 = Vector2.ZERO
var _map_mouse_down_position: Vector2 = Vector2.ZERO
var map_discovery_mode: bool = false
var atlas_selected_id: String = ""
var atlas_category_filter: String = "all"
var atlas_entries_container: VBoxContainer
var atlas_search_query: String = ""
var map_discovery_hint: Label
var resident: Area2D
var apple: Area2D
var message_label: Label
var status_label: Label
var fatigue_bar: ProgressBar
var calories_bar: ProgressBar
var satiety_bar: ProgressBar
var hydration_bar: ProgressBar
var boredom_bar: ProgressBar
var time_label: Label
var clock_hud_label: Label
var map_hud_button: BaseButton
var clock_map_hud: HBoxContainer
var prompt_label: Label
var dialogue_overlay: Control
var dialogue_body: Label
var dialogue_heading: Label
var dialogue_options_column: VBoxContainer
var dialogue_resident_id := ""
var save_button: Button
var reset_button: Button
var touch_controls_enabled := false
var touch_controls_root: Control
var touch_buttons: Dictionary = {}
var zoom_buttons: Dictionary = {}
var animal_positions: Dictionary = {}
var animal_profiles: Dictionary = {}
var current_region: Dictionary = {}
var world_chunk_manager: Node2D
var building_manager: Node2D
var map_panel: PanelContainer
var journal_panel: PanelContainer
var inventory_panel: PanelContainer
var crafting_panel: PanelContainer
var item_book_panel: PanelContainer
var statistics_overlay: ColorRect
var interface_layer: CanvasLayer
var statistics_panel: PanelContainer
var item_book_category := "all"
var pause_menu_overlay: ColorRect
var pause_menu_panel: PanelContainer
var pause_menu_message: Label
var _pause_menu_open := false
var _escape_key_latched := false
var _book_key_latched := false
var _inventory_key_latched := false
var _map_key_latched := false
var _journal_key_latched := false

func _ready() -> void:
    GameState.load_game()
    StatsManager.seed_legacy_progress(GameState.resident_memories, GameState.world_regions, GameState.placed_buildings, GameState.tedi_quests_completed, GameState.tedi_friend_quests_completed, CharacterProgressionManager.get_total_experience())
    NeedsManager.initialize_after_game_load()
    _build_player()
    _build_world()
    _build_building_manager()
    _build_resident()
    _build_apple()
    _build_interface()
    GameState.state_changed.connect(_refresh_status)
    GameState.rudi_slept.connect(_on_rudi_slept)
    GameState.bedtime_reminder.connect(_on_bedtime_reminder)
    GameState.night_event.connect(_on_night_event)
    NeedsManager.needs_changed.connect(_refresh_status)
    NeedsManager.notification.connect(_show_message)
    _refresh_status()
    var return_message := NeedsManager.consume_return_message()
    if return_message != "":
        _show_message(return_message)
    else:
        if GameState.tedi_recruited:
            _show_message("Witaj ponownie w Rędzinach! Myszka Tedi jest Twoją towarzyszką.")
        else:
            _show_message("Witaj w Rędzinach! Zwiedzaj okolicę i odnajdź Myszkę Tedi.")

func _process(_delta: float) -> void:
    if is_instance_valid(world_chunk_manager) and is_instance_valid(player):
        world_chunk_manager.update_player_position(player.global_position)
    if Input.is_key_pressed(KEY_ESCAPE) and not _escape_key_latched:
        _escape_key_latched = true
        if is_instance_valid(dialogue_overlay):
            _close_resident_dialogue()
        elif _pause_menu_open:
            _close_pause_menu()
        else:
            _open_pause_menu()
    if not Input.is_key_pressed(KEY_ESCAPE):
        _escape_key_latched = false
    if Input.is_key_pressed(KEY_M) and not _map_key_latched:
        _map_key_latched = true
        _toggle_map()
    if not Input.is_key_pressed(KEY_M):
        _map_key_latched = false
    if Input.is_key_pressed(KEY_I) and not _inventory_key_latched:
        _inventory_key_latched = true
        _toggle_inventory()
    if not Input.is_key_pressed(KEY_I):
        _inventory_key_latched = false
    if Input.is_key_pressed(KEY_K) and not _book_key_latched:
        _book_key_latched = true
        _toggle_item_book()
    if not Input.is_key_pressed(KEY_K):
        _book_key_latched = false
    if Input.is_key_pressed(KEY_J) and not _journal_key_latched:
        _journal_key_latched = true
        _toggle_journal()
    if not Input.is_key_pressed(KEY_J):
        _journal_key_latched = false
    if Input.is_action_just_pressed("interact") and not is_instance_valid(dialogue_overlay):
        var target := _nearest_interactable()
        if target == "resident":
            _talk_to_resident()
        elif target == "apple":
            _collect_apple()
        elif target == "tedi_pickup":
            _collect_tedi_item()
        elif target.begins_with("animal:"):
            _talk_to_animal(target.trim_prefix("animal:"))
        elif target.begins_with("pickup:"):
            _collect_daily_item(target.trim_prefix("pickup:"))
        elif target.begins_with("resource:"):
            _collect_world_resource(target.trim_prefix("resource:"))

    var target := _nearest_interactable()
    if target == "resident":
        prompt_label.text = "E / AKCJA – Porozmawiaj z Myszką Tedi"
    elif target == "apple":
        prompt_label.text = "E / AKCJA – Zbierz jabłko"
    elif target == "tedi_pickup":
        prompt_label.text = "E / AKCJA – Odbierz rzeczy dla Tedi"
    elif target.begins_with("animal:"):
        prompt_label.text = "E / AKCJA – Porozmawiaj z mieszkańcem"
    elif target.begins_with("pickup:"):
        prompt_label.text = "E / AKCJA – Podnieś przedmiot zadania"
    elif target.begins_with("resource:"):
        var resource_node := _find_world_resource(target.trim_prefix("resource:"))
        prompt_label.text = "E / AKCJA – " + str(resource_node.get_meta("prompt", "Zbierz surowiec")) if is_instance_valid(resource_node) else " "
    else:
        prompt_label.text = "Dotknij przycisków ruchu, aby zwiedzać okolicę." if touch_controls_enabled else "WASD / strzałki – poruszanie się"

func _ensure_daily_quests_for_region(region_data: Dictionary) -> void:
    if region_data.is_empty():
        return
    var day_key := GameClock.daily_period_key()
    var ids: Array = []
    for resident_data in region_data.get("residents", []):
        ids.append(str(resident_data.get("resident_id", "")))

    # Jednorazowa migracja starych zapisów, w których kluczem był gatunek,
    # a nie unikalny identyfikator mieszkańca.
    var has_legacy_keys := false
    if GameState.daily_quest_date == day_key:
        for quest_id in GameState.daily_quests.keys():
            if not str(quest_id).contains(":"):
                has_legacy_keys = true
                break
    if has_legacy_keys:
        GameState.daily_quests.clear()
        GameState.daily_quest_date = ""

    GameState.ensure_daily_quests(day_key, ids, _daily_quest_templates(region_data))

func _ensure_daily_quests() -> void:
    _ensure_daily_quests_for_region(current_region)

func _daily_quest_templates(region_data: Dictionary = {}) -> Dictionary:
    var templates := {}
    var source_region := region_data if not region_data.is_empty() else current_region
    var task_sets := {
        "bobr": ["Naprawa tamy|DREWNO", "Wzmocnienie brzegu|KAMIENIE", "Zaginiony młotek|MŁOTEK"],
        "bobr_dodatkowy": ["Warsztat stolarski|DESKI", "Nowa półka|GWOŹDZIE", "Belka do stolarni|BELKA"],
        "borsuk": ["Garncarskie zamówienie|GLINA", "Wypał naczyń|DREWNO", "Zdobienie garnka|BARWNIK"],
        "chomik": ["Świeży chleb|ZIARNO", "Słodka bułka|MIÓD", "Poranny wypiek|JAGODY"],
        "dzik": ["Warzywny ogródek|MARCHEW", "Czas zbiorów|ZIEMNIAKI", "Nasiona na jutro|NASIONA"],
        "jez": ["Nowe sadzonki|SADZONKA", "Kolorowa rabata|KWIATY", "Podlewanie ogrodu|WIADRO"],
        "kret": ["Praca w kopalni|SKAŁA", "Oświetlenie tunelu|LATARNIA", "Zaginiony kilof|KILOF"],
        "krolik": ["Ubranie na miarę|MATERIAŁ", "Kolorowy szalik|WŁÓCZKA", "Zgubiona igła|IGŁA"],
        "los": ["Drewno do tartaku|DREWNO", "Naprawa siekiery|OSEŁKA", "Leśna ścieżka|GAŁĘZIE"],
        "lisek": ["Mapa leśnych ścieżek|MAPA", "Zaginiony drogowskaz|TABLICZKA", "Leśna przesyłka|LIST"],
        "mysz": ["Książka do biblioteki|KSIĄŻKA", "Zioła dla sąsiada|ZIOŁA", "Materiał na ubranie|MATERIAŁ"],
        "niedzwiedz": ["Miód dla osady|MIÓD", "Nowy ul|DESKI", "Pomoc pszczołom|KWIATY"],
        "rys": ["Warta na wzgórzu|LUNETA", "Wiadomość ze szlaku|MAPA", "Zapas do strażnicy|LATARNIA"],
        "sarna": ["Ziołowa mikstura|ZIOŁA", "Leśna herbata|MIĘTA", "Apteczka polany|RUMIANEK"],
        "sowa": ["Książka do biblioteki|KSIĄŻKA", "Lekcja przyrody|LIŚCIE", "Zaginiona mapa|MAPA"],
        "pig_cetkowany": ["Obiad dla osady|GARNEK", "Zupa warzywna|WARZYWA", "Słodki deser|JABŁKA"],
        "pig_kardigan": ["Dostawa na targ|SKRZYNKA", "Nowy szyld|DESKI", "Towar na półkę|CERAMIKA"],
        "pig_ogrodniczki": ["Narzędzia rzemieślnika|NARZĘDZIA", "Naprawa stołu|GWOŹDZIE", "Zamówienie|KOŁO"],
        "pig_sweter": ["Próba zespołu|INSTRUMENT", "Koncert na rynku|NUTY", "Dekoracja sceny|LAMPION"],
        "szop": ["Naprawa wózka|KOŁO", "Warsztat mechanika|KLUCZ", "Dostawa smaru|OLEJ"],
        "wiewiorka": ["Zapasy na zimę|ORZECHY", "Leśna spiżarnia|ŻOŁĘDZIE", "Zgubiony koszyk|KOSZYK"],
        "wilk": ["Mapa wędrowców|MAPA", "Oznaczenie szlaku|TABLICZKA", "Wieści z drogi|LIST"],
        "wydra": ["Ryby na targ|RYBY", "Naprawa sieci|SIEĆ", "Przynęta na połów|PRZYNĘTA"],
        "zajac": ["Zagubiony list|LIST", "Poczta na czas|TORBA", "Przesyłka dla szkoły|PACZKA"],
        "zubr": ["Odnowa łąki|KWIATY", "Zielona polana|NASIONA", "Czysta łąka|WOREK"],
        "zyrafa": ["Punkt obserwacyjny|LORNETKA", "Obserwacja ptaków|NOTATNIK", "Pogoda nad osadą|WIATROMIERZ"]
    }
    for resident_data in source_region.get("residents", []):
        var resident_id := str(resident_data.get("resident_id", ""))
        var cid := str(resident_data.get("character_id", ""))
        var task_names: Array = task_sets.get(cid, ["Pomoc mieszkańcowi|PRZEDMIOT", "Zagubiona rzecz|MAPA", "Dostawa do osady|SKRZYNKA"])
        var profile: Dictionary = animal_profiles.get(resident_id, {})
        var job := str(profile.get("occupation", "mieszkaniec")).to_lower()
        var mission_item := str(profile.get("work_item", "PRZEDMIOT"))
        var options: Array = []
        for entry in task_names:
            var parts: PackedStringArray = entry.split("|")
            var task_item := str(parts[1]) if parts.size() > 1 else mission_item
            options.append({
                "title": parts[0],
                "item": task_item,
                "description": "Jako " + job + " potrzebuję: " + task_item + ". Pomożesz mi?"
            })
        # Zadania budowlane są dostępne u mieszkańców każdej osady.
        # Postęp zalicza się dopiero po faktycznym postawieniu wskazanego budynku.
        options.append_array([
            {"title": "Zbuduj małą chatkę", "item": "ZESTAW: MAŁA CHATKA", "description": "Potrzebujemy nowego domu w osadzie. Wytwórz zestaw chatki i postaw ją w bezpiecznym, wolnym miejscu.", "target_building_kit": "cottage_kit"},
            {"title": "Postaw szopę na zapasy", "item": "ZESTAW: SZOPA", "description": "Brakuje nam miejsca na narzędzia i zapasy. Wytwórz zestaw szopy i postaw budynek.", "target_building_kit": "shed_kit"},
            {"title": "Zbuduj warsztat", "item": "ZESTAW: WARSZTAT", "description": "Osada potrzebuje warsztatu. Przygotuj zestaw warsztatu i postaw go na wolnym terenie.", "target_building_kit": "workshop_kit"},
            {"title": "Postaw stodołę", "item": "ZESTAW: STODOŁA", "description": "Pomóż osadzie zyskać miejsce na plony. Wytwórz zestaw stodoły i ją postaw.", "target_building_kit": "barn_kit"},
            {"title": "Zbuduj kurnik", "item": "ZESTAW: KURNIK", "description": "Przyda się bezpieczne miejsce dla kur. Wytwórz zestaw kurnika i go postaw.", "target_building_kit": "coop_kit"},
            {"title": "Zbuduj studnię", "item": "ZESTAW: STUDNIA", "description": "Osada potrzebuje dodatkowego źródła wody. Wytwórz zestaw studni i postaw ją.", "target_building_kit": "well_kit"}
        ])
        templates[resident_id] = options
    return templates

func _build_world() -> void:
    # Przy wejściu do gry generujemy region automatycznie.
    # Pula mieszkańców jest wspólna dla świata, ale w pojedynczym regionie
    # generator umieszcza mieszkańców regionu startowego w zasięgu kamery.
    var resident_pool: Array[String] = []
    for character in CHARACTER_CATALOG.list_characters():
        var character_id := str(character.get("id", ""))
        if character_id in ["lisek", "myszka_tedi"]:
            continue
        # The catalog also contains concept-only bases (jez, krolik, los, zubr)
        # and legacy pig aliases (swinia_1..4). Spawn only the 21 species
        # that have a complete, matching Skeleton2D rig and animation set.
        var rig_path := "res://assets/characters/%s/animations/rig/%s_rig.tscn" % [character_id, character_id]
        if ResourceLoader.exists(rig_path):
            resident_pool.append(character_id)

    current_region = WorldGenerator.generate_region("redziny_start", resident_pool)
    if current_region.is_empty() or not current_region.has("terrain"):
        push_error("Nie udało się wygenerować regionu startowego Rudiego.")
        var fallback := ColorRect.new()
        fallback.color = Color("#75a85c")
        fallback.size = Vector2(1536, 1024)
        add_child(fallback)
        var error_label := Label.new()
        error_label.text = "Nie udało się wygenerować świata. Spróbuj ponownie uruchomić grę."
        error_label.position = Vector2(30, 30)
        error_label.add_theme_color_override("font_color", Color("#7d1717"))
        error_label.add_theme_font_size_override("font_size", 22)
        add_child(error_label)
        return

    current_region = WorldGenerator.ensure_region_residents(current_region, resident_pool)
    print("Mieszkańcy: pula rigów=", resident_pool.size(),
        ", zapisani w regionie startowym=", current_region.get("residents", []).size())

    world_chunk_manager = WORLD_CHUNK_MANAGER.new()
    world_chunk_manager.name = "WorldChunkManager"
    add_child(world_chunk_manager)
    world_chunk_manager.region_attached.connect(_on_world_region_attached)
    world_chunk_manager.region_detaching.connect(_on_world_region_detaching)
    world_chunk_manager.player_chunk_changed.connect(_on_player_chunk_changed)
    world_chunk_manager.initialize(current_region, resident_pool)

    var title := Label.new()
    title.text = "RĘDZINY – ŚWIAT RUDIEGO"
    title.position = Vector2(24, 92)
    title.add_theme_font_size_override("font_size", 22)
    title.add_theme_color_override("font_color", Color("#20351d"))
    title.z_index = 5
    add_child(title)

func _build_building_manager() -> void:
    building_manager = BUILDING_MANAGER_SCRIPT.new()
    building_manager.name = "BuildingManager"
    add_child(building_manager)
    building_manager.initialize(world_chunk_manager, player)

func _build_player() -> void:
    player = CharacterBody2D.new()
    player.name = "Rudi"
    player.position = Vector2(220, 280)
    player.set_script(PLAYER_SCRIPT)
    add_child(player)

    # Wczytaj pełny rig Liska zamiast pojedynczej grafiki bazowej.
    # Szkielet ma osobne kości i animacje idle/walk.
    var rig_instance := LISEK_RIG_SCENE.instantiate() as Node2D
    if rig_instance != null:
        rig_instance.name = "RudiRig"
        rig_instance.set_script(LISEK_RIG_CONTROLLER)
        # Warstwy riga są przygotowane w dużej rozdzielczości; zmniejszamy
        # je do rozmiaru postaci używanego w świecie gry.
        rig_instance.scale = Vector2(0.08, 0.08)
        player.add_child(rig_instance)
        var measured_rudi_height := CHARACTER_SIZE_MANAGER.measure_height(rig_instance)
        if measured_rudi_height > 0.0:
            rudi_reference_height = measured_rudi_height * 0.08
    else:
        # Awaryjnie użyj grafiki bazowej, gdyby scena riga nie dała się utworzyć.
        var fox_texture := CHARACTER_CATALOG.find_texture("lisek")
        if fox_texture != null:
            var fox_sprite := Sprite2D.new()
            fox_sprite.name = "LisekGrafika"
            fox_sprite.texture = fox_texture
            fox_sprite.set_script(load("res://scripts/character_visual.gd"))
            var source_height := maxf(fox_texture.get_size().y, 1.0)
            fox_sprite.scale = Vector2.ONE * (58.0 / source_height)
            player.add_child(fox_sprite)
        else:
            push_error("Nie znaleziono riga ani grafiki bazowej Liska.")
            var body := Polygon2D.new()
            body.polygon = PackedVector2Array([
                Vector2(-13, -10), Vector2(13, -10), Vector2(16, 7),
                Vector2(0, 16), Vector2(-16, 7)
            ])
            body.color = Color("#e98235")
            player.add_child(body)

    var collision := CollisionShape2D.new()
    var shape := CircleShape2D.new()
    shape.radius = 14.0
    collision.shape = shape
    player.add_child(collision)

    player_camera = Camera2D.new()
    player_camera.name = "PlayerCamera"
    player_camera.zoom = Vector2(1.5, 1.5)
    player_camera.position_smoothing_enabled = true
    player_camera.position_smoothing_speed = 5.0
    player.add_child(player_camera)

func _build_resident() -> void:
    resident = Area2D.new()
    resident.name = "Myszka Tedi"
    resident.set_script(TEDI_COMPANION_CONTROLLER)
    # Tedi czeka w oddalonej części regionu startowego. Nie podąża za
    # Rudim, dopóki gracz nie wykona jej pierwszego zadania.
    resident.position = Vector2(390, 320)
    # Samo odblokowanie Tedi jako przyjaciółki nie uruchamia podążania.
    # Towarzyszką zostaje dopiero po wybraniu komendy w rozmowie.
    resident.z_index = 2
    add_child(resident)

    # Tedi korzysta z nowego riga warstwowego z animacjami idle/walk.
    var tedi_rig := MYSZ_RIG_SCENE.instantiate() as Node2D
    if tedi_rig != null:
        tedi_rig.name = "MyszkaTediRig"
        tedi_rig.set_script(TEDI_RIG_CONTROLLER)
        tedi_rig.z_index = 1
        # Skalowanie przed dodaniem uruchamia kontroler już z prawidłową skalą bazową.
        CHARACTER_SIZE_MANAGER.fit_to_height(tedi_rig, rudi_reference_height, 0.58)
        resident.add_child(tedi_rig)
    else:
        # Awaryjna grafika bazowa, gdyby scena riga nie mogła zostać utworzona.
        var tedi_texture := CHARACTER_CATALOG.find_texture("myszka_tedi")
        if tedi_texture != null:
            var tedi_sprite := Sprite2D.new()
            tedi_sprite.name = "MyszkaTediGrafika"
            tedi_sprite.texture = tedi_texture
            tedi_sprite.set_script(load("res://scripts/character_visual.gd"))
            tedi_sprite.z_index = 1
            CHARACTER_SIZE_MANAGER.fit_sprite_to_height(tedi_sprite, rudi_reference_height, 0.58)
            resident.add_child(tedi_sprite)
        else:
            push_warning("Nie udało się wczytać riga ani grafiki bazowej Myszki Tedi.")

    # Czytelna etykieta nad postacią, aby Tedię łatwo było odnaleźć na mapie.
    var name_tag := Label.new()
    name_tag.name = "EtykietaMyszkaTedi"
    name_tag.text = "MYSZKA TEDI"
    name_tag.position = Vector2(-70, -104)
    name_tag.size = Vector2(140, 30)
    name_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    name_tag.add_theme_font_size_override("font_size", 17)
    name_tag.add_theme_color_override("font_color", Color("#ffffff"))
    name_tag.add_theme_color_override("font_shadow_color", Color("#26351f"))
    name_tag.add_theme_constant_override("shadow_offset_x", 2)
    name_tag.add_theme_constant_override("shadow_offset_y", 2)
    name_tag.add_theme_color_override("font_outline_color", Color("#26351f"))
    name_tag.add_theme_constant_override("outline_size", 4)
    resident.add_child(name_tag)

    # Wyraźny znacznik miejsca, w którym stoi Tedi, oraz obszar interakcji.
    var interaction_shape := CollisionShape2D.new()
    var interaction_circle := CircleShape2D.new()
    interaction_circle.radius = 24.0
    interaction_shape.shape = interaction_circle
    resident.add_child(interaction_shape)


func _get_character_size_factor(character_id: String) -> float:
    # Współczynniki określają proporcje gatunku względem wzrostu Rudiego.
    var species_factors := {
        "mysz": 0.58,
        "myszka_tedi": 0.58,
        "chomik": 0.62,
        "zajac": 0.92,
        "sarna": 1.08,
        "wilk": 1.12,
        "niedzwiedz": 1.35,
        "zyrafa": 1.55
    }
    return float(species_factors.get(character_id, 1.0))


func _on_world_region_attached(region_renderer: Node2D, region_data: Dictionary, coordinate: Vector2i) -> void:
    # Samo załadowanie renderera nie oznacza odkrycia regionu.
    # Streaming wczytuje także sąsiednie regiony, zanim Rudi do nich dotrze.
    _build_animal_friends(region_data, region_renderer, coordinate)

func _record_region_discovery(region_id: String) -> void:
    if region_id.is_empty():
        return
    var reward_id := "region_discovery:" + region_id
    CharacterProgressionManager.award_experience(10, reward_id)
    StatsManager.record_stat("regions_discovered", 1, "region:" + region_id)
    CharacterProgressionManager.add_skill_experience("rudi", "navigation", 10, reward_id)

func _on_player_chunk_changed(coordinate: Vector2i) -> void:
    # Tylko wędrowcy w regionie Rudiego mają aktywne rigi i proces ruchu.
    # Pozostali są zapamiętani w danych regionu i nie tworzą węzłów sceny.
    if not is_instance_valid(world_chunk_manager):
        return
    var current_renderer: Node2D = null
    for key in world_chunk_manager.loaded_renderers.keys():
        var renderer: Node2D = world_chunk_manager.loaded_renderers[key]
        if not is_instance_valid(renderer):
            continue
        var parts := str(key).split(",")
        if parts.size() != 2:
            continue
        var region_coordinate := Vector2i(int(parts[0]), int(parts[1]))
        if region_coordinate == coordinate:
            current_renderer = renderer
            continue

        var region_value: Variant = renderer.get("region_data")
        if not region_value is Dictionary:
            continue
        var region: Dictionary = region_value.duplicate(true)
        var residents: Array = region.get("residents", [])
        var changed := false
        for npc in renderer.get_children():
            if not npc.is_in_group("animal_npcs") or not bool(npc.get_meta("is_traveler", false)):
                continue
            var resident_id := str(npc.get_meta("resident_id", ""))
            for resident_data in residents:
                if str(resident_data.get("resident_id", "")) == resident_id:
                    resident_data["position"] = [npc.position.x, npc.position.y]
                    resident_data["last_active_unix"] = int(Time.get_unix_time_from_system())
                    changed = true
                    break
            animal_positions.erase(resident_id)
            animal_profiles.erase(resident_id)
            npc.remove_from_group("animal_npcs")
            npc.queue_free()
        if changed:
            region["residents"] = residents
            renderer.set("region_data", region.duplicate(true))
            GameState.save_region(str(region.get("region_id", "")), region)

    if is_instance_valid(current_renderer):
        var current_data: Variant = current_renderer.get("region_data")
        if current_data is Dictionary:
            _record_region_discovery(str(current_data.get("region_id", "")))
            _build_animal_friends(current_data, current_renderer, coordinate, true)
            _ensure_daily_quests_for_region(current_data)

func _get_player_region_coordinate() -> Vector2i:
    if is_instance_valid(world_chunk_manager):
        return world_chunk_manager.current_chunk
    if is_instance_valid(player):
        return Vector2i(floori(player.global_position.x / 1536.0), floori(player.global_position.y / 1024.0))
    return Vector2i.ZERO

func _active_traveler_count() -> int:
    var count := 0
    for npc in get_tree().get_nodes_in_group("animal_npcs"):
        if is_instance_valid(npc) and not npc.is_queued_for_deletion() and bool(npc.get_meta("is_traveler", false)):
            count += 1
    return count

func _on_world_region_detaching(region_renderer: Node2D) -> void:
    if not is_instance_valid(region_renderer):
        return
    var region_value: Variant = region_renderer.get("region_data")
    if not region_value is Dictionary:
        return
    var region: Dictionary = region_value.duplicate(true)
    var residents: Array = region.get("residents", [])
    var changed := false
    for npc in region_renderer.get_children():
        if not npc.is_in_group("animal_npcs"):
            continue
        var resident_id := str(npc.get_meta("resident_id", ""))
        if resident_id.is_empty():
            continue
        for resident_data in residents:
            if str(resident_data.get("resident_id", "")) == resident_id:
                resident_data["position"] = [npc.position.x, npc.position.y]
                changed = true
                break
        # Zwolnij również referencje do profili i pozycji NPC, których
        # renderer regionu zaraz zostanie usunięty przez streaming świata.
        animal_positions.erase(resident_id)
        animal_profiles.erase(resident_id)
        npc.remove_from_group("animal_npcs")
    if changed:
        region["residents"] = residents
        GameState.save_region(str(region.get("region_id", "")), region)

func _build_animal_friends(region_data: Dictionary, region_renderer: Node2D, coordinate: Vector2i, travelers_only: bool = false) -> void:
    # Jeden punkt tworzenia NPC dla wszystkich regionów; bez równoległego
    # spawnowania z dawnych list postaci lub osobnych generatorów.
    var used_names: Array[String] = []
    var created_count := 0
    var rig_count := 0
    var fallback_count := 0
    for resident_data in region_data.get("residents", []):
        var resident_id := str(resident_data.get("resident_id", ""))
        var character_id := str(resident_data.get("character_id", ""))
        var resident_type := str(resident_data.get("resident_type", "settler"))
        if resident_id.is_empty() or character_id.is_empty():
            continue
        if travelers_only and resident_type != "traveler":
            continue
        if resident_type == "traveler":
            if coordinate != _get_player_region_coordinate():
                continue
            var already_active := false
            for active_npc in get_tree().get_nodes_in_group("animal_npcs"):
                if str(active_npc.get_meta("resident_id", "")) == resident_id:
                    already_active = true
                    break
            if already_active or _active_traveler_count() >= MAX_ACTIVE_TRAVELERS:
                continue

        var profile_seed := int(resident_data.get("resident_seed", hash(resident_id)))
        var profile: Dictionary = RESIDENT_PROFILE_GENERATOR.generate_profile(character_id, profile_seed, used_names)
        var generated_name := str(resident_data.get("name", profile.get("name", "Mieszkaniec")))
        profile["name"] = generated_name
        profile["resident_id"] = resident_id
        profile["character_id"] = character_id
        profile["workplace"] = str(resident_data.get("workplace", ""))
        profile = ResidentSocial.ensure_resident(profile, profile_seed)
        animal_profiles[resident_id] = profile
        used_names.append(generated_name)

        # Pozycja mieszkańca wynika z aktualnego cell; home_cell opisuje dom,
        # a nie miejsce, w którym postać ma się pojawić po załadowaniu regionu.
        var cell: Array = resident_data.get("cell", [1, 1])
        if cell.size() < 2:
            continue
        var world_position := Vector2((int(cell[0]) + 0.5) * 64.0, (int(cell[1]) + 0.5) * 64.0)
        var saved_position: Array = resident_data.get("position", [])
        if saved_position.size() >= 2:
            world_position = Vector2(float(saved_position[0]), float(saved_position[1]))

        var npc := Area2D.new()
        npc.name = "Mieszkaniec_" + resident_id.replace(":", "_")
        npc.add_to_group("animal_npcs")
        npc.set_meta("resident_id", resident_id)
        npc.set_meta("character_id", character_id)
        npc.set_meta("resident_name", generated_name)
        npc.set_meta("occupation", str(profile.get("occupation", "MIESZKANIEC")))
        npc.set_meta("work_item", str(profile.get("work_item", "PRZEDMIOTY")))
        npc.set_meta("personality", str(profile.get("personality", "spokojny")))
        npc.set_meta("resident_type", resident_type)
        npc.set_meta("is_traveler", resident_type == "traveler")
        npc.set_meta("community_event", ResidentSocial.get_region_event(str(region_data.get("region_id", "")), GameClock.day_key()))
        npc.position = world_position
        npc.z_index = 2
        npc.z_as_relative = false
        region_renderer.add_child(npc)
        animal_positions[resident_id] = npc.global_position

        # Najpierw próbujemy załadować pełny rig z warstw PNG i animacjami.
        var rig_path := "res://assets/characters/%s/animations/rig/%s_rig.tscn" % [character_id, character_id]
        var rig_scene := load(rig_path) as PackedScene
        var rig_instance: Node2D
        if rig_scene != null:
            rig_instance = rig_scene.instantiate() as Node2D
        if rig_instance != null:
            rig_count += 1
            rig_instance.name = "Rig_" + character_id
            rig_instance.set_script(NPC_RIG_CONTROLLER)
            var species_factor := _get_character_size_factor(character_id)
            CHARACTER_SIZE_MANAGER.fit_to_height(rig_instance, rudi_reference_height, species_factor)
            rig_instance.set("patrol_radius_cells", 5.0 if resident_type == "traveler" else 2.0)
            rig_instance.call("configure_patrol", region_data.get("terrain", []), 64.0, world_position)
            var work_cell: Array = resident_data.get("work_cell", [])
            var work_position := world_position + Vector2(12, 9)
            if resident_type == "settler" and work_cell.size() >= 2:
                work_position = Vector2((int(work_cell[0]) + 0.5) * 64.0, (int(work_cell[1]) + 0.5) * 64.0)
            rig_instance.call("configure_daily_routine", str(profile.get("workplace", "warsztat")), resident_id, profile_seed, work_position, resident_type)
            npc.add_child(rig_instance)
        else:
            # Awaryjny wariant chroni grę, jeśli któregoś riga brakuje.
            var texture := CHARACTER_CATALOG.find_texture(character_id)
            if texture == null:
                push_warning("Brak riga i grafiki mieszkańca: " + character_id)
            else:
                fallback_count += 1
                push_warning("Brak sceny riga: " + rig_path + ". Używam grafiki bazowej.")
                var sprite := Sprite2D.new()
                sprite.name = "Grafika_" + character_id
                sprite.texture = texture
                # Grafika zastępcza również otrzymuje kontroler ruchu.
                # Kontroler na dziecku porusza nadrzędnym Area2D mieszkańca.
                sprite.set_script(NPC_RIG_CONTROLLER)
                CHARACTER_SIZE_MANAGER.fit_sprite_to_height(sprite, rudi_reference_height, _get_character_size_factor(character_id))
                sprite.set("patrol_radius_cells", 5.0 if resident_type == "traveler" else 2.0)
                sprite.call("configure_patrol", region_data.get("terrain", []), 64.0, world_position)
                var fallback_work_cell: Array = resident_data.get("work_cell", [])
                var fallback_work_position := world_position + Vector2(12, 9)
                if resident_type == "settler" and fallback_work_cell.size() >= 2:
                    fallback_work_position = Vector2((int(fallback_work_cell[0]) + 0.5) * 64.0, (int(fallback_work_cell[1]) + 0.5) * 64.0)
                sprite.call("configure_daily_routine", str(profile.get("workplace", "warsztat")), resident_id, profile_seed, fallback_work_position, resident_type)
                npc.add_child(sprite)

        var name_tag := Label.new()
        name_tag.text = generated_name.to_upper()
        name_tag.position = Vector2(-62, -72)
        name_tag.size = Vector2(124, 22)
        name_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        name_tag.add_theme_font_size_override("font_size", 12)
        name_tag.add_theme_color_override("font_color", Color("#ffffff"))
        name_tag.add_theme_color_override("font_outline_color", Color("#26351f"))
        name_tag.add_theme_constant_override("outline_size", 3)
        npc.add_child(name_tag)

        var work_item := str(profile.get("work_item", "PRZEDMIOTY"))
        var role_tag := Label.new()
        role_tag.text = "WĘDROWIEC" if resident_type == "traveler" else str(profile.get("occupation", "MIESZKANIEC"))
        role_tag.position = Vector2(-72, -49)
        role_tag.size = Vector2(144, 18)
        role_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        role_tag.add_theme_font_size_override("font_size", 10)
        role_tag.add_theme_color_override("font_color", Color("#fff4c9"))
        role_tag.add_theme_color_override("font_outline_color", Color("#26351f"))
        role_tag.add_theme_constant_override("outline_size", 3)
        npc.add_child(role_tag)
        var npc_collision := CollisionShape2D.new()
        var npc_circle := CircleShape2D.new()
        npc_circle.radius = 24.0
        npc_collision.shape = npc_circle
        npc.add_child(npc_collision)
        created_count += 1

    print("NPC regionu ", region_data.get("region_id", ""), ": utworzono=",
        created_count, ", pełne rigi=", rig_count, ", grafiki awaryjne=", fallback_count)

func _add_animal_workshop(region_renderer: Node2D, resident_position: Vector2, item_name: String, variant: int) -> void:
    # Małe, czytelne stanowisko pracy: drewniana budka, daszek i skrzynia.
    # Elementy są rysowane z prymitywów Godota, więc nie wymagają nowych plików.
    var station := Node2D.new()
    station.name = "Stanowisko_" + item_name
    station.position = resident_position + Vector2(43, 9)
    station.z_index = -1
    region_renderer.add_child(station)

    var counter := Polygon2D.new()
    counter.polygon = PackedVector2Array([
        Vector2(-16, -2), Vector2(16, -2), Vector2(16, 15),
        Vector2(-16, 15)
    ])
    counter.color = Color("#9b6338") if variant % 2 == 0 else Color("#8b7650")
    station.add_child(counter)

    var roof := Polygon2D.new()
    roof.polygon = PackedVector2Array([
        Vector2(-20, -3), Vector2(0, -17), Vector2(20, -3)
    ])
    roof.color = Color("#75452d") if variant % 2 == 0 else Color("#536f42")
    station.add_child(roof)

    var item := Polygon2D.new()
    item.polygon = PackedVector2Array([
        Vector2(-6, -8), Vector2(6, -8), Vector2(8, 1),
        Vector2(0, 7), Vector2(-8, 1)
    ])
    item.color = [Color("#d7a33d"), Color("#75a9c9"), Color("#8ab66a"), Color("#c77b72")][variant % 4]
    station.add_child(item)

    var item_tag := Label.new()
    item_tag.text = item_name
    item_tag.position = Vector2(-38, 17)
    item_tag.size = Vector2(76, 15)
    item_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    item_tag.add_theme_font_size_override("font_size", 9)
    item_tag.add_theme_color_override("font_color", Color("#fff4c9"))
    item_tag.add_theme_color_override("font_outline_color", Color("#26351f"))
    item_tag.add_theme_constant_override("outline_size", 3)
    station.add_child(item_tag)

func _build_apple() -> void:
    apple = Area2D.new()
    apple.name = "Jabłko"
    apple.position = Vector2(710, 300)
    add_child(apple)

    var fruit := Polygon2D.new()
    fruit.polygon = PackedVector2Array([
        Vector2(0, -13), Vector2(12, -6), Vector2(10, 8),
        Vector2(0, 13), Vector2(-10, 8), Vector2(-12, -6)
    ])
    fruit.color = Color("#d93636")
    apple.add_child(fruit)

func _build_interface() -> void:
    var layer := CanvasLayer.new()
    interface_layer = layer
    add_child(layer)

    # Statusy i potrzeby są dostępne w menu, a nie stale na ekranie.
    status_label = Label.new()

    message_label = Label.new()
    message_label.position = Vector2(18, 14)
    message_label.size = Vector2(440, 54)
    message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    message_label.add_theme_font_size_override("font_size", 15)
    message_label.add_theme_color_override("font_color", Color("#ffffff"))
    message_label.add_theme_color_override("font_shadow_color", Color("#26351f"))
    message_label.add_theme_constant_override("shadow_offset_x", 1)
    message_label.add_theme_constant_override("shadow_offset_y", 1)
    message_label.add_theme_color_override("font_outline_color", Color("#26351f"))
    message_label.add_theme_constant_override("outline_size", 3)
    layer.add_child(message_label)

    prompt_label = Label.new()
    prompt_label.position = Vector2(240, 470)
    prompt_label.size = Vector2(480, 38)
    prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    prompt_label.add_theme_font_size_override("font_size", 14)
    prompt_label.add_theme_color_override("font_color", Color("#ffffff"))
    prompt_label.add_theme_color_override("font_outline_color", Color("#26351f"))
    prompt_label.add_theme_constant_override("outline_size", 3)
    layer.add_child(prompt_label)

    _build_touch_controls(layer)
    _build_journal_and_map(layer)
    _build_clock_map_hud(layer)
    _build_pause_menu(layer)
    get_viewport().size_changed.connect(_layout_hud)
    _layout_hud()

func _layout_hud() -> void:
    var view_size := get_viewport().get_visible_rect().size
    if is_instance_valid(message_label):
        var message_width := clampf(view_size.x * 0.48, 240.0, 520.0)
        message_label.position = Vector2(18.0, 14.0)
        message_label.size = Vector2(message_width, 58.0)
    if is_instance_valid(prompt_label):
        var prompt_width := clampf(view_size.x * 0.46, 220.0, 500.0)
        prompt_label.size = Vector2(prompt_width, 40.0)
        prompt_label.position = Vector2((view_size.x - prompt_width) * 0.5, view_size.y - 54.0)
    if is_instance_valid(clock_map_hud):
        var hud_scale := clampf(minf(view_size.x / 900.0, view_size.y / 540.0), 0.72, 1.0)
        clock_map_hud.scale = Vector2(hud_scale, hud_scale)
        clock_map_hud.position = Vector2(-125.0, 14.0)

func _build_clock_map_hud(layer: CanvasLayer) -> void:
    clock_map_hud = HBoxContainer.new()
    clock_map_hud.name = "ClockMapHUD"
    clock_map_hud.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    clock_map_hud.position = Vector2(-14.0, 14.0)
    clock_map_hud.alignment = BoxContainer.ALIGNMENT_END
    clock_map_hud.add_theme_constant_override("separation", 8)
    clock_map_hud.mouse_filter = Control.MOUSE_FILTER_STOP
    layer.add_child(clock_map_hud)

    var backpack_button := _make_hud_icon_button(
        "res://assets/items/backpack.jpg",
        "Menu gry i plecak (I / Escape)",
        _open_pause_menu
    )
    backpack_button.name = "BackpackMenuButton"
    clock_map_hud.add_child(backpack_button)

    var inventory_hud_button := _make_hud_icon_button(
        "res://assets/items/backpack.jpg",
        "Ekwipunek Rudiego (I)",
        _toggle_inventory,
        Vector2(38.0, 38.0)
    )
    inventory_hud_button.name = "InventoryShortcutButton"
    clock_map_hud.add_child(inventory_hud_button)

    var journal_hud_button := _make_hud_icon_button(
        "res://assets/ui/icons/books.svg",
        "Księga zadań (J)",
        _toggle_journal,
        Vector2(38.0, 38.0)
    )
    journal_hud_button.name = "QuestJournalShortcutButton"
    clock_map_hud.add_child(journal_hud_button)

    var stats_hud_button := _make_hud_icon_button(
        "res://assets/ui/skills/analysis.svg",
        "Statystyki i osiągnięcia",
        _open_statistics,
        Vector2(38.0, 38.0)
    )
    stats_hud_button.name = "StatisticsShortcutButton"
    clock_map_hud.add_child(stats_hud_button)

    var discovery_hud_button := _make_hud_icon_button(
        "res://assets/items/magnifying_glass.jpg",
        "Lupa – badaj i odkrywaj obiekty na mapie",
        _open_map_discovery,
        Vector2(38.0, 38.0)
    )
    discovery_hud_button.name = "MapDiscoveryShortcutButton"
    clock_map_hud.add_child(discovery_hud_button)

    var clock_panel := PanelContainer.new()
    var clock_style := StyleBoxFlat.new()
    clock_style.bg_color = Color(0.08, 0.12, 0.09, 0.72)
    clock_style.border_color = Color(0.78, 0.72, 0.55, 0.65)
    clock_style.set_border_width_all(1)
    clock_style.set_corner_radius_all(9)
    clock_style.content_margin_left = 9
    clock_style.content_margin_right = 9
    clock_style.content_margin_top = 5
    clock_style.content_margin_bottom = 5
    clock_panel.add_theme_stylebox_override("panel", clock_style)
    clock_map_hud.add_child(clock_panel)

    clock_hud_label = Label.new()
    clock_hud_label.text = GameState.get_time_text()
    clock_hud_label.add_theme_font_size_override("font_size", 17)
    clock_hud_label.add_theme_color_override("font_color", Color("#fff4d6"))
    clock_hud_label.tooltip_text = "Aktualna godzina w świecie Rudiego"
    clock_panel.add_child(clock_hud_label)

    map_hud_button = _make_hud_icon_button(
        "res://assets/items/compass.jpg",
        "Mapa świata (M)",
        _toggle_map
    )
    map_hud_button.name = "CompassMapButton"
    clock_map_hud.add_child(map_hud_button)


func _make_hud_icon_button(texture_path: String, description: String, callback: Callable, button_size: Vector2 = Vector2(48.0, 48.0)) -> TextureButton:
    var button := TextureButton.new()
    button.tooltip_text = description
    button.custom_minimum_size = button_size
    button.ignore_texture_size = true
    button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
    button.focus_mode = Control.FOCUS_NONE
    button.mouse_filter = Control.MOUSE_FILTER_STOP
    button.modulate = Color(1.0, 1.0, 1.0, 0.92)
    if ResourceLoader.exists(texture_path):
        button.texture_normal = load(texture_path) as Texture2D
    else:
        push_warning("Brak ikony HUD: " + texture_path)
    button.pressed.connect(callback)
    return button



func _make_need_bar(parent: HBoxContainer, caption: String, maximum: float, width: float) -> ProgressBar:
    var group := VBoxContainer.new()
    parent.add_child(group)
    var label := Label.new()
    label.text = caption
    label.add_theme_font_size_override("font_size", 11)
    group.add_child(label)
    var bar := ProgressBar.new()
    bar.min_value = 0.0
    bar.max_value = maximum
    bar.show_percentage = true
    bar.custom_minimum_size = Vector2(width, 17)
    group.add_child(bar)
    return bar

func _build_journal_and_map(layer: CanvasLayer) -> void:
    # Panele otwierane są z MENU i nie zajmują miejsca na ekranie gry.
    journal_panel = PanelContainer.new()
    journal_panel.position = Vector2(500, 90)
    journal_panel.custom_minimum_size = Vector2(430, 360)
    journal_panel.visible = false
    layer.add_child(journal_panel)

    item_book_panel = PanelContainer.new()
    item_book_panel.position = Vector2(245, 70)
    item_book_panel.custom_minimum_size = Vector2(500, 410)
    item_book_panel.visible = false
    layer.add_child(item_book_panel)

    inventory_panel = PanelContainer.new()
    inventory_panel.position = Vector2(260, 85)
    inventory_panel.custom_minimum_size = Vector2(440, 350)
    inventory_panel.visible = false
    layer.add_child(inventory_panel)

    crafting_panel = PanelContainer.new()
    crafting_panel.position = Vector2(220, 55)
    crafting_panel.custom_minimum_size = Vector2(520, 430)
    crafting_panel.visible = false
    layer.add_child(crafting_panel)

    map_panel = PanelContainer.new()
    map_panel.position = Vector2(120, 55)
    map_panel.custom_minimum_size = Vector2(720, 420)
    map_panel.visible = false
    layer.add_child(map_panel)

func _add_panel_header(parent: VBoxContainer, title: String, close_callback: Callable) -> void:
    var header := HBoxContainer.new()
    parent.add_child(header)
    var heading := Label.new()
    heading.text = title
    heading.add_theme_font_size_override("font_size", 20)
    heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(heading)
    var close_button := Button.new()
    close_button.text = "✕"
    close_button.tooltip_text = "Zamknij (Esc)"
    close_button.custom_minimum_size = Vector2(42, 34)
    close_button.pressed.connect(close_callback)
    header.add_child(close_button)


func _close_journal_panel() -> void:
    journal_panel.hide()


func _close_map_panel() -> void:
    map_panel.hide()


func _close_inventory_panel() -> void:
    inventory_panel.hide()


func _close_item_book_panel() -> void:
    item_book_panel.hide()


func _toggle_journal() -> void:
    journal_panel.visible = not journal_panel.visible
    if journal_panel.visible:
        map_panel.visible = false
        inventory_panel.visible = false
        item_book_panel.visible = false
        crafting_panel.visible = false
        _refresh_journal()


func _toggle_crafting() -> void:
    crafting_panel.visible = not crafting_panel.visible
    if crafting_panel.visible:
        journal_panel.visible = false
        map_panel.visible = false
        inventory_panel.visible = false
        item_book_panel.visible = false
        _refresh_crafting()


func _refresh_crafting() -> void:
    for child in crafting_panel.get_children():
        child.queue_free()
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 8)
    crafting_panel.add_child(column)
    _add_panel_header(column, "WARSZTAT RUDIEGO — CRAFTING", _close_crafting_panel)
    var intro := Label.new()
    intro.text = "Wybierz recepturę. Składniki zostaną pobrane z plecaka."
    intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(intro)
    var recipes := [
        {"id": "plank", "name": "Deska", "description": "Podstawowy materiał do budowy.", "ingredients": {"wood": 2}, "output": 1},
        {"id": "cottage_kit", "name": "Mała chatka", "description": "Przytulny dom dla Rudiego. Zajmuje 3×3 pola.", "ingredients": {"plank": 24, "stone": 12}, "output": 1},
        {"id": "shed_kit", "name": "Szopa", "description": "Niewielki budynek gospodarczy. Zajmuje 2×3 pola.", "ingredients": {"plank": 12, "stone": 6}, "output": 1},
        {"id": "workshop_kit", "name": "Warsztat", "description": "Miejsce do pracy i rzemiosła. Zajmuje 3×3 pola.", "ingredients": {"plank": 20, "stone": 10}, "output": 1},
        {"id": "barn_kit", "name": "Stodoła", "description": "Duży budynek gospodarczy. Zajmuje 4×3 pola.", "ingredients": {"plank": 30, "stone": 16}, "output": 1},
        {"id": "coop_kit", "name": "Kurnik", "description": "Mały budynek dla kur. Zajmuje 2×2 pola.", "ingredients": {"plank": 10, "stone": 4}, "output": 1},
        {"id": "well_kit", "name": "Studnia", "description": "Źródło wody dla osady. Zajmuje 1×1 pole.", "ingredients": {"plank": 4, "stone": 8}, "output": 1}
    ]
    recipes.append_array(ITEM_CATALOG.get_tool_recipes())
    var scroll := ScrollContainer.new()
    scroll.custom_minimum_size = Vector2(480, 300)
    column.add_child(scroll)
    var list := VBoxContainer.new()
    list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(list)
    var owned_items: Dictionary = GameState.get_inventory_items()
    for recipe in recipes:
        var card := PanelContainer.new()
        list.add_child(card)
        var recipe_column := VBoxContainer.new()
        recipe_column.add_theme_constant_override("separation", 4)
        card.add_child(recipe_column)
        var title := Label.new()
        title.text = str(recipe["name"])
        title.add_theme_font_size_override("font_size", 17)
        recipe_column.add_child(title)
        var description := Label.new()
        description.text = str(recipe["description"])
        description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        recipe_column.add_child(description)
        var enough := true
        var parts: Array[String] = []
        var ingredients: Dictionary = recipe["ingredients"]
        for ingredient_id in ingredients.keys():
            var amount := int(ingredients[ingredient_id])
            var owned := int(owned_items.get(ingredient_id, 0))
            if owned < amount:
                enough = false
            parts.append("%s %d/%d" % [_item_display_name(str(ingredient_id)), owned, amount])
        var materials := Label.new()
        materials.text = "Potrzebne: " + ", ".join(parts)
        materials.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        recipe_column.add_child(materials)
        var craft_button := Button.new()
        craft_button.text = "Wytwórz"
        craft_button.disabled = not enough or not GameState.can_add_item(str(recipe["id"]), int(recipe["output"]))
        craft_button.pressed.connect(_craft_item.bind(recipe))
        recipe_column.add_child(craft_button)
    var build_button := Button.new()
    build_button.text = "Wybierz i postaw budynek"
    build_button.pressed.connect(_open_building_menu)
    column.add_child(build_button)
    var close_button := Button.new()
    close_button.text = "Zamknij"
    close_button.pressed.connect(_close_crafting_panel)
    column.add_child(close_button)


func _craft_item(recipe: Dictionary) -> void:
    var recipe_id := str(recipe.get("id", ""))
    var ingredients: Dictionary = recipe.get("ingredients", {})
    var output_amount := int(recipe.get("output", 1))
    for ingredient_id in ingredients.keys():
        if not GameState.has_item(str(ingredient_id), int(ingredients[ingredient_id])):
            _show_message("Brakuje składników do wytworzenia: " + str(recipe.get("name", recipe_id)))
            _refresh_crafting()
            return
    if not GameState.can_add_item(recipe_id, output_amount):
        _show_message("Brak miejsca w plecaku na gotowy przedmiot.")
        _refresh_crafting()
        return
    for ingredient_id in ingredients.keys():
        GameState.remove_item(str(ingredient_id), int(ingredients[ingredient_id]))
    if GameState.add_item(recipe_id, output_amount):
        CharacterProgressionManager.add_skill_experience("rudi", "crafting", maxi(1, output_amount * 10))
        StatsManager.record_stat("items_crafted", 1)
        StatsManager.record_stat("items_crafted_total", output_amount)
        _show_message("Wytworzono: " + str(recipe.get("name", recipe_id)) + ".")
    else:
        _show_message("Nie udało się dodać przedmiotu do plecaka.")
    _refresh_crafting()


func _open_building_menu() -> void:
    crafting_panel.hide()
    if is_instance_valid(building_manager):
        building_manager.open_menu()

func _close_crafting_panel() -> void:
    crafting_panel.hide()


func _toggle_inventory() -> void:
    inventory_panel.visible = not inventory_panel.visible
    if inventory_panel.visible:
        journal_panel.visible = false
        map_panel.visible = false
        item_book_panel.visible = false
        crafting_panel.visible = false
        _refresh_inventory()

func _refresh_inventory() -> void:
    for child in inventory_panel.get_children():
        child.queue_free()
    var column := VBoxContainer.new()
    inventory_panel.add_child(column)
    _add_panel_header(column, "PLECAK RUDIEGO", _close_inventory_panel)
    var items: Dictionary = GameState.get_inventory_items()
    var summary := Label.new()
    summary.text = "Zajęte miejsca: %d / %d    |    Łącznie przedmiotów: %d" % [GameState.get_inventory_count(), GameState.get_inventory_capacity(), GameState.get_item_total()]
    column.add_child(summary)
    var scroll := ScrollContainer.new()
    scroll.custom_minimum_size = Vector2(410, 245)
    column.add_child(scroll)
    var list := VBoxContainer.new()
    scroll.add_child(list)
    if items.is_empty():
        var empty := Label.new()
        empty.text = "Plecak jest pusty. Zbieraj przedmioty podczas wypraw!"
        list.add_child(empty)
    else:
        var item_ids: Array = items.keys()
        item_ids.sort()
        for item_id in item_ids:
            var item_row := HBoxContainer.new()
            var tool_id := str(item_id)
            var item_data: Dictionary = ITEM_CATALOG.get_item(tool_id)
            item_row.add_child(_create_item_icon(tool_id, Vector2(44, 44)))
            var item_text := VBoxContainer.new()
            item_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            item_row.add_child(item_text)
            var label_text := "%s     × %d" % [_item_display_name(tool_id), int(items[item_id])]
            if GameState.is_tool_item(tool_id):
                label_text += "   •   trwałość %d/%d" % [GameState.get_tool_durability(tool_id), GameState.get_tool_max_durability(tool_id)]
                if GameState.equipped_tool == tool_id:
                    label_text += "   •   W RĘKU"
            var item_label := Label.new()
            item_label.text = label_text
            item_text.add_child(item_label)
            var item_description := Label.new()
            item_description.text = str(item_data.get("description", ""))
            item_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            item_description.add_theme_font_size_override("font_size", 11)
            item_description.add_theme_color_override("font_color", Color("#6f685e"))
            item_text.add_child(item_description)
            if GameState.is_tool_item(tool_id):
                var equip_button := Button.new()
                equip_button.text = "Wyposaż" if GameState.equipped_tool != tool_id else "Wyposażono"
                equip_button.disabled = GameState.equipped_tool == tool_id or GameState.get_tool_durability(tool_id) <= 0
                equip_button.pressed.connect(_equip_inventory_tool.bind(tool_id))
                item_row.add_child(equip_button)
                var repair_button := Button.new()
                repair_button.text = "Napraw"
                repair_button.disabled = not _can_repair_tool(tool_id)
                repair_button.pressed.connect(_repair_inventory_tool.bind(tool_id))
                item_row.add_child(repair_button)
            else:
                var use_button := Button.new()
                use_button.text = "Użyj 1"
                use_button.pressed.connect(_use_inventory_item.bind(tool_id))
                item_row.add_child(use_button)
            list.add_child(item_row)
    var close_button := Button.new()
    close_button.text = "Zamknij"
    close_button.pressed.connect(_toggle_inventory)
    column.add_child(close_button)

func _create_item_icon(item_id: String, icon_size: Vector2 = Vector2(48, 48)) -> Control:
    var item_data: Dictionary = ITEM_CATALOG.get_item(item_id)
    var icon_value: Variant = item_data.get("icon", null)
    var icon_texture: Texture2D = icon_value as Texture2D
    if icon_texture == null and icon_value is String and FileAccess.file_exists(str(icon_value)):
        var svg_image := Image.new()
        var svg_error: Error = svg_image.load_svg_from_string(FileAccess.get_file_as_string(str(icon_value)), 2.0)
        if svg_error == OK:
            icon_texture = ImageTexture.create_from_image(svg_image)
    if icon_texture == null:
        var category := str(item_data.get("category", "other"))
        var category_icon := str(ITEM_CATALOG.get_category(category).get("icon", ""))
        if not category_icon.is_empty() and FileAccess.file_exists(category_icon):
            var category_image := Image.new()
            if category_image.load_svg_from_string(FileAccess.get_file_as_string(category_icon), 1.0) == OK:
                icon_texture = ImageTexture.create_from_image(category_image)
    if icon_texture != null:
        var texture_rect := TextureRect.new()
        texture_rect.texture = icon_texture
        texture_rect.custom_minimum_size = icon_size
        texture_rect.size = icon_size
        texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        return texture_rect
    var fallback := Label.new()
    fallback.text = "✦"
    fallback.custom_minimum_size = icon_size
    fallback.add_theme_font_size_override("font_size", int(icon_size.y * 0.62))
    fallback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    fallback.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    return fallback

func _item_display_name(item_id: String) -> String:
    var item_data: Dictionary = ITEM_CATALOG.get_item(item_id)
    return str(item_data.get("name", item_id.replace("_", " ").capitalize()))

func _equip_inventory_tool(tool_id: String) -> void:
    if GameState.equip_tool(tool_id):
        _show_message("Rudi wyposażył: " + _item_display_name(tool_id) + ".")
    _refresh_inventory()

func _can_repair_tool(tool_id: String) -> bool:
    if not GameState.is_tool_item(tool_id):
        return false
    if GameState.get_tool_durability(tool_id) >= GameState.get_tool_max_durability(tool_id):
        return false
    var item_data: Dictionary = ITEM_CATALOG.get_item(tool_id)
    var repair_cost: Dictionary = item_data.get("repair_cost", {"wood": 1, "stone": 1})
    for material_id in repair_cost.keys():
        if not GameState.has_item(str(material_id), int(repair_cost[material_id])):
            return false
    return true

func _repair_inventory_tool(tool_id: String) -> void:
    if GameState.repair_tool(tool_id):
        _show_message("Narzędzie naprawione. Trwałość: %d/%d." % [GameState.get_tool_durability(tool_id), GameState.get_tool_max_durability(tool_id)])
    else:
        _show_message("Brakuje materiałów potrzebnych do naprawy.")
    _refresh_inventory()

func _use_inventory_item(item_id: String) -> void:
    if GameState.remove_item(item_id, 1):
        _show_message("Użyto przedmiotu: " + _item_display_name(item_id))
    _refresh_inventory()


func _toggle_item_book() -> void:
    item_book_panel.visible = not item_book_panel.visible
    if item_book_panel.visible:
        journal_panel.visible = false
        map_panel.visible = false
        inventory_panel.visible = false
        crafting_panel.visible = false
        _refresh_item_book()

func _refresh_item_book() -> void:
    for child in item_book_panel.get_children():
        child.queue_free()
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 8)
    item_book_panel.add_child(column)
    _add_panel_header(column, "KSIĘGA PRZEDMIOTÓW RUDIEGO", _close_item_book_panel)

    var discovered: Array[String] = GameState.get_discovered_item_ids()
    var category_row := HFlowContainer.new()
    column.add_child(category_row)
    var all_button := Button.new()
    all_button.text = "Wszystkie  ·  %d" % discovered.size()
    all_button.pressed.connect(_select_item_book_category.bind("all"))
    category_row.add_child(all_button)

    var category_ids: Array = ITEM_CATALOG.CATEGORIES.keys()
    for category_id in category_ids:
        var count := _count_discovered_in_category(str(category_id), discovered)
        var category_data: Dictionary = ITEM_CATALOG.get_category(str(category_id))
        var category_button := Button.new()
        category_button.text = "%s  ·  %d" % [str(category_data.get("name", "")), count]
        var category_icon: Variant = category_data.get("icon", null)
        if category_icon is Texture2D:
            category_button.icon = category_icon
        elif category_icon is String and FileAccess.file_exists(category_icon):
            var svg_image := Image.new()
            var svg_error: Error = svg_image.load_svg_from_string(FileAccess.get_file_as_string(category_icon), 1.0)
            if svg_error == OK:
                category_button.icon = ImageTexture.create_from_image(svg_image)
            else:
                push_warning("Nie udało się wczytać ikony kategorii: " + category_icon)
        category_button.pressed.connect(_select_item_book_category.bind(str(category_id)))
        category_row.add_child(category_button)

    var scroll := ScrollContainer.new()
    scroll.custom_minimum_size = Vector2(465, 275)
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    column.add_child(scroll)
    var list := VBoxContainer.new()
    list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(list)

    var visible_ids: Array[String] = []
    for item_id in discovered:
        var item_data: Dictionary = ITEM_CATALOG.get_item(item_id)
        if item_book_category == "all" or str(item_data.get("category", "other")) == item_book_category:
            visible_ids.append(item_id)
    visible_ids.sort()

    if visible_ids.is_empty():
        var empty := Label.new()
        empty.text = "Ta karta jest jeszcze pusta. Odkrywaj świat, aby poznawać nowe przedmioty!"
        empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        list.add_child(empty)
    else:
        for item_id in visible_ids:
            var item_data: Dictionary = ITEM_CATALOG.get_item(item_id)
            var entry := PanelContainer.new()
            var entry_row := HBoxContainer.new()
            entry.add_child(entry_row)
            entry_row.add_child(_create_item_icon(item_id, Vector2(56, 56)))
            var text_column := VBoxContainer.new()
            text_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            entry_row.add_child(text_column)
            var item_name := Label.new()
            item_name.text = str(item_data.get("name", item_id))
            item_name.add_theme_font_size_override("font_size", 16)
            text_column.add_child(item_name)
            var description := Label.new()
            description.text = str(item_data.get("description", ""))
            description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            description.add_theme_font_size_override("font_size", 12)
            description.add_theme_color_override("font_color", Color("#6f685e"))
            text_column.add_child(description)
    var footer := HBoxContainer.new()
    column.add_child(footer)
    var count_label := Label.new()
    count_label.text = "Odkryte przedmioty: %d" % discovered.size()
    count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    footer.add_child(count_label)
    var close_button := Button.new()
    close_button.text = "Zamknij"
    close_button.pressed.connect(_toggle_item_book)
    footer.add_child(close_button)

func _count_discovered_in_category(category_id: String, discovered: Array[String]) -> int:
    var count := 0
    for item_id in discovered:
        var item_data: Dictionary = ITEM_CATALOG.get_item(item_id)
        if str(item_data.get("category", "other")) == category_id:
            count += 1
    return count

func _select_item_book_category(category_id: String) -> void:
    item_book_category = category_id
    _refresh_item_book()

func _refresh_journal() -> void:
    for child in journal_panel.get_children():
        child.queue_free()
    var root := VBoxContainer.new()
    root.add_theme_constant_override("separation", 6)
    journal_panel.add_child(root)
    _add_panel_header(root, "DZIENNIK ZADAŃ – DZISIAJ", _close_journal_panel)
    var scroll := ScrollContainer.new()
    scroll.custom_minimum_size = Vector2(410, 320)
    root.add_child(scroll)
    var column := VBoxContainer.new()
    scroll.add_child(column)

    if not GameState.tedi_quest.is_empty():
        var tedi_quest: Dictionary = GameState.tedi_quest
        var tedi_item := ITEM_CATALOG.get_item(str(tedi_quest.get("item_id", "apple")))
        var tedi_label := Label.new()
        var tedi_status := "GOTOWE DO ODDANIA" if bool(tedi_quest.get("collected", false)) else "W TOKU"
        tedi_label.text = "MYSZKA TEDI – " + str(tedi_quest.get("title", "Zadanie")) + "\nCel: " + str(tedi_quest.get("required_amount", 1)) + " × " + str(tedi_item.get("name", "przedmiot")) + "\n" + tedi_status
        tedi_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        tedi_label.custom_minimum_size = Vector2(380, 58)
        column.add_child(tedi_label)
        column.add_child(HSeparator.new())
    elif GameState.tedi_quests_completed > 0:
        var tedi_done := Label.new()
        tedi_done.text = "MYSZKA TEDI – wykonane zadania: " + str(GameState.tedi_quests_completed) + ". Porozmawiaj z Tedi, aby otrzymać kolejne."
        tedi_done.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        column.add_child(tedi_done)
        column.add_child(HSeparator.new())

    for cid in GameState.daily_quests:
        var quest: Dictionary = GameState.daily_quests[cid]
        var state := str(quest.get("status", "available"))
        var state_text := "DOSTĘPNE" if state == "available" else ("W TOKU" if state == "started" else "UKOŃCZONE")
        var label := Label.new()
        var profile: Dictionary = animal_profiles.get(str(cid), {})
        var resident_label := str(profile.get("name", str(cid).to_upper())) + " – " + str(profile.get("occupation", "MIESZKANIEC"))
        label.text = resident_label + "\n" + str(quest.get("title", "Zadanie")) + ": " + str(quest.get("description", "")) + "\n" + state_text
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        label.custom_minimum_size = Vector2(380, 58)
        column.add_child(label)
        column.add_child(HSeparator.new())

func _open_map_discovery() -> void:
    map_discovery_mode = true
    if not map_panel.visible:
        map_panel.visible = true
    journal_panel.visible = false
    inventory_panel.visible = false
    item_book_panel.visible = false
    crafting_panel.visible = false
    _refresh_map()

func _toggle_map_discovery_mode() -> void:
    map_discovery_mode = not map_discovery_mode
    _refresh_map()

func _inspect_map_position(area_position: Vector2) -> void:
    if not map_discovery_mode or not is_instance_valid(map_area_control) or not is_instance_valid(map_canvas):
        return
    var canvas_position: Vector2 = map_canvas.to_local(map_area_control.to_global(area_position))
    var map_x: float = (canvas_position.x - 90.0) / 510.0 * 1536.0
    var map_y: float = canvas_position.y / 340.0 * 1024.0
    if map_x < 0.0 or map_y < 0.0 or map_x >= 1536.0 or map_y >= 1024.0:
        _show_message("Poza obszarem badanego regionu.")
        return
    var tile := Vector2i(floori(map_x / 64.0), floori(map_y / 64.0))
    var region_data := _get_active_region_data_for_discovery()
    if region_data.is_empty():
        _show_message("Nie udało się odczytać danych tego regionu.")
        return
    var region_id := str(region_data.get("region_id", "unknown_region"))
    var discovered := _find_discovery_at_tile(region_data, tile)
    if discovered.is_empty():
        _show_message("Tu nie ma jeszcze rozpoznanego obiektu. Spróbuj wskazać drzewo, roślinę, mieszkańca lub budynek.")
        return
    var object_id := str(discovered.get("id", ""))
    var category := str(discovered.get("category", "place"))
    var subtype := str(discovered.get("subtype", category))
    var label := str(discovered.get("label", "Nieznany obiekt"))
    # Gatunki mieszkańców liczą się globalnie po typie, a nie po liczbie
    # spotkanych osobników ani po regionach.
    var discovery_key := "resident_type:" + subtype if category == "resident" else region_id + ":" + object_id
    if GameState.world_discoveries.has(discovery_key):
        _show_message("To już odkryte: " + label + ".")
        return
    GameState.world_discoveries[discovery_key] = {
        "region_id": region_id,
        "object_id": object_id,
        "category": category,
        "subtype": subtype,
        "label": label,
        "description": _get_discovery_description(category, subtype, label),
        "knowledge_id": str(DISCOVERY_KNOWLEDGE.get_entry_for_discovery(category, subtype).get("id", "")),
        "tile": [tile.x, tile.y],
        "discovered_unix": int(Time.get_unix_time_from_system())
    }
    var stat_id := "plants_discovered"
    match category:
        "tree": stat_id = "trees_discovered"
        "plant": stat_id = "plants_discovered"
        "resident": stat_id = "resident_types_discovered"
        "item": stat_id = "items_discovered"
        "place": stat_id = "places_discovered"
    StatsManager.record_stat(stat_id, 1, "world-discovery:" + discovery_key)
    GameState.save_game()
    if is_instance_valid(map_discovery_hint):
        map_discovery_hint.text = "Odkryto: " + label + " · " + category
    _show_message("Nowe odkrycie: " + label + "! Zapisano w atlasie Rudiego.")

func _open_discovery_atlas() -> void:
    map_panel.visible = true
    map_discovery_mode = false
    journal_panel.visible = false
    inventory_panel.visible = false
    item_book_panel.visible = false
    crafting_panel.visible = false
    _refresh_discovery_atlas()

func _refresh_discovery_atlas() -> void:
    for child in map_panel.get_children():
        child.queue_free()
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 7)
    map_panel.add_child(column)
    var header := HBoxContainer.new()
    column.add_child(header)
    var title := Label.new()
    title.text = "ATLAS WIEDZY RUDIEGO"
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.add_theme_font_size_override("font_size", 18)
    header.add_child(title)
    var back_button := Button.new()
    back_button.text = "WRÓĆ"
    back_button.pressed.connect(func():
        atlas_selected_id = ""
        _refresh_map()
    )
    header.add_child(back_button)

    if not atlas_selected_id.is_empty():
        _build_atlas_entry_detail(column, atlas_selected_id)
        return

    var discovered_count := GameState.world_discoveries.size()
    var all_entries := DISCOVERY_KNOWLEDGE.get_entries()
    var total_count := all_entries.size()
    var starter_count := 0
    for atlas_entry in all_entries:
        if bool(atlas_entry.get("starter", false)):
            starter_count += 1
    var summary := Label.new()
    summary.text = "Wiedza na start: %d · Odkrycia w świecie: %d · Haseł w Atlasie: %d · Dostęp offline" % [starter_count, discovered_count, total_count]
    summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    summary.add_theme_font_size_override("font_size", 12)
    column.add_child(summary)

    var search := LineEdit.new()
    search.placeholder_text = "Szukaj gatunku, rośliny lub przedmiotu…"
    search.text = atlas_search_query
    search.clear_button_enabled = true
    search.text_changed.connect(_set_atlas_search_query)
    column.add_child(search)

    var category_row := HFlowContainer.new()
    category_row.add_theme_constant_override("h_separation", 5)
    category_row.add_theme_constant_override("v_separation", 4)
    column.add_child(category_row)
    var categories := [
        {"id":"all","label":"Wszystko"},
        {"id":"tree","label":"Drzewa"},
        {"id":"plant","label":"Rośliny"},
        {"id":"fungus","label":"Grzyby"},
        {"id":"resident","label":"Zwierzęta"},
        {"id":"item","label":"Przedmioty"},
        {"id":"place","label":"Miejsca"},
        {"id":"knowledge","label":"Podstawy wiedzy"}
    ]
    for category_data in categories:
        var category_button := Button.new()
        category_button.text = str(category_data.label)
        category_button.toggle_mode = true
        category_button.button_pressed = atlas_category_filter == str(category_data.id)
        category_button.pressed.connect(_set_atlas_category_filter.bind(str(category_data.id)))
        category_row.add_child(category_button)

    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.add_child(scroll)
    var entries_column := VBoxContainer.new()
    atlas_entries_container = entries_column
    entries_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    entries_column.add_theme_constant_override("separation", 6)
    scroll.add_child(entries_column)

    _populate_atlas_entry_list(entries_column)

func _get_atlas_entries() -> Array[Dictionary]:
    var entries := DISCOVERY_KNOWLEDGE.get_entries()
    var known_ids: Dictionary = {}
    for entry in entries:
        known_ids[str(entry.get("id", ""))] = true
    for discovery_value in GameState.world_discoveries.values():
        if not (discovery_value is Dictionary):
            continue
        var discovery: Dictionary = discovery_value
        var category := str(discovery.get("category", ""))
        var subtype := str(discovery.get("subtype", ""))
        var mapped := DISCOVERY_KNOWLEDGE.get_entry_for_discovery(category, subtype)
        if not mapped.is_empty() and not known_ids.has(str(mapped.get("id", ""))):
            entries.append(mapped)
            known_ids[str(mapped.get("id", ""))] = true
        elif mapped.is_empty():
            var dynamic_id := category + ":" + subtype
            if known_ids.has(dynamic_id):
                continue
            var fallback_name := str(discovery.get("label", "Nieznane odkrycie"))
            var fallback_summary := "Odkrycie zapisane podczas wyprawy. Szczegółowe opracowanie tego gatunku lub obiektu będzie uzupełnione w kolejnej aktualizacji atlasu."
            entries.append({
                "id": dynamic_id,
                "category": category,
                "name": fallback_name,
                "latin": "",
                "summary": fallback_summary,
                "description": fallback_summary,
                "habitat": "Miejsce odkrycia zapisane na mapie świata gry.",
                "curiosity": "Każde odkrycie pomaga rozbudowywać wiedzę Rudiego.",
                "care": "Obserwuj przyrodę bez niszczenia siedlisk.",
                "source_ids": []
            })
            known_ids[dynamic_id] = true
    entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        return str(a.get("name", "")).naturalnocasecmp_to(str(b.get("name", ""))) < 0
    )
    return entries

func _populate_atlas_entry_list(entries_column: VBoxContainer) -> void:
    for child in entries_column.get_children():
        child.queue_free()
    var matching_count := 0
    for entry in _get_atlas_entries():
        var category := str(entry.get("category", ""))
        if atlas_category_filter != "all" and category != atlas_category_filter:
            continue
        var entry_name := str(entry.get("name", ""))
        var search_text := (entry_name + " " + str(entry.get("latin", "")) + " " + str(entry.get("summary", ""))).to_lower()
        if not atlas_search_query.strip_edges().is_empty() and not search_text.contains(atlas_search_query.to_lower().strip_edges()):
            continue
        matching_count += 1
        var is_discovered := _is_atlas_entry_discovered(entry)
        var entry_row := HBoxContainer.new()
        entry_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        entry_row.add_theme_constant_override("separation", 8)
        entries_column.add_child(entry_row)
        var thumbnail_frame := PanelContainer.new()
        thumbnail_frame.custom_minimum_size = Vector2(58, 58)
        entry_row.add_child(thumbnail_frame)
        var thumbnail := ATLAS_ILLUSTRATIONS.get_texture(entry)
        if thumbnail != null:
            var thumbnail_view := TextureRect.new()
            thumbnail_view.texture = thumbnail
            thumbnail_view.custom_minimum_size = Vector2(52, 52)
            thumbnail_view.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
            thumbnail_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
            thumbnail_frame.add_child(thumbnail_view)
        else:
            var thumbnail_placeholder := CenterContainer.new()
            thumbnail_frame.add_child(thumbnail_placeholder)
            var thumbnail_label := Label.new()
            thumbnail_label.text = ATLAS_ILLUSTRATIONS.get_category_label(category)
            thumbnail_placeholder.add_child(thumbnail_label)
        var entry_button := Button.new()
        entry_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        entry_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        entry_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
        entry_button.custom_minimum_size = Vector2(0, 58)
        var entry_status := "[WIEDZA STARTOWA]  " if bool(entry.get("starter", false)) else ("[ODKRYTO]  " if is_discovered else "[ZABLOKOWANE]  ")
        entry_button.text = entry_status + entry_name
        entry_button.pressed.connect(_open_atlas_entry.bind(str(entry.get("id", ""))))
        entry_row.add_child(entry_button)
        var summary_label := Label.new()
        summary_label.text = str(entry.get("summary", "")) if is_discovered else "Odszukaj ten obiekt w świecie i zbadaj go lupą, aby odblokować wiedzę."
        summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        summary_label.add_theme_font_size_override("font_size", 11)
        summary_label.add_theme_color_override("font_color", Color("#756b5e"))
        entries_column.add_child(summary_label)
    if matching_count == 0:
        var empty := Label.new()
        empty.text = "Brak haseł pasujących do wyszukiwania."
        entries_column.add_child(empty)


func _set_atlas_search_query(value: String) -> void:
    atlas_search_query = value
    if is_instance_valid(atlas_entries_container):
        _populate_atlas_entry_list(atlas_entries_container)

func _set_atlas_category_filter(value: String) -> void:
    atlas_category_filter = value
    _refresh_discovery_atlas()

func _find_atlas_entry(entry_id: String) -> Dictionary:
    for entry in _get_atlas_entries():
        if str(entry.get("id", "")) == entry_id:
            return entry
    return {}

func _open_atlas_entry(entry_id: String) -> void:
    var entry := _find_atlas_entry(entry_id)
    if entry.is_empty():
        return
    if not _is_atlas_entry_discovered(entry):
        _show_message("To hasło jest jeszcze zablokowane. Odszukaj obiekt w świecie i zbadaj go lupą.")
        return
    atlas_selected_id = entry_id
    _refresh_discovery_atlas()

func _is_atlas_entry_discovered(entry: Dictionary) -> bool:
    # Hasła oznaczone jako starter są dostępne od pierwszego uruchomienia gry.
    if bool(entry.get("starter", false)):
        return true
    var entry_id := str(entry.get("id", ""))
    for discovery_value in GameState.world_discoveries.values():
        if not (discovery_value is Dictionary):
            continue
        var discovery: Dictionary = discovery_value
        var knowledge_id := str(discovery.get("knowledge_id", ""))
        if not knowledge_id.is_empty() and knowledge_id == entry_id:
            return true
        var category := str(discovery.get("category", ""))
        var subtype := str(discovery.get("subtype", ""))
        var mapped := DISCOVERY_KNOWLEDGE.get_entry_for_discovery(category, subtype)
        if not mapped.is_empty() and str(mapped.get("id", "")) == entry_id:
            return true
        if mapped.is_empty() and category + ":" + subtype == entry_id:
            return true
    return false

func _build_atlas_entry_detail(parent: VBoxContainer, entry_id: String) -> void:
    var entry := _find_atlas_entry(entry_id)
    if entry.is_empty():
        return
    var name_label := Label.new()
    name_label.text = str(entry.get("name", "Hasło atlasu"))
    name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    name_label.add_theme_font_size_override("font_size", 19)
    name_label.add_theme_color_override("font_color", Color("#426b43"))
    parent.add_child(name_label)
    var illustration := ATLAS_ILLUSTRATIONS.get_texture(entry)
    var illustration_row := HBoxContainer.new()
    illustration_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    parent.add_child(illustration_row)
    var illustration_frame := PanelContainer.new()
    illustration_frame.custom_minimum_size = Vector2(148, 148)
    illustration_frame.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    illustration_frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    illustration_row.add_child(illustration_frame)
    if illustration != null:
        var illustration_view := TextureRect.new()
        illustration_view.texture = illustration
        illustration_view.custom_minimum_size = Vector2(136, 136)
        illustration_view.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
        illustration_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        illustration_frame.add_child(illustration_view)
    else:
        var illustration_placeholder := CenterContainer.new()
        illustration_frame.add_child(illustration_placeholder)
        var placeholder_label := Label.new()
        placeholder_label.text = ATLAS_ILLUSTRATIONS.get_category_label(str(entry.get("category", "")))
        placeholder_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        placeholder_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        placeholder_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        placeholder_label.custom_minimum_size = Vector2(124, 124)
        illustration_placeholder.add_child(placeholder_label)
    var illustration_note := Label.new()
    illustration_note.text = "Ilustracja atlasowa" if illustration != null else "Ilustracja zostanie dodana"
    illustration_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    illustration_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    illustration_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    illustration_row.add_child(illustration_note)
    var latin := str(entry.get("latin", ""))
    if not latin.is_empty():
        var latin_label := Label.new()
        latin_label.text = latin
        latin_label.add_theme_font_size_override("font_size", 12)
        latin_label.add_theme_color_override("font_color", Color("#756b5e"))
        parent.add_child(latin_label)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    parent.add_child(scroll)
    var content := VBoxContainer.new()
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation", 8)
    scroll.add_child(content)
    _add_atlas_detail_section(content, "W SKRÓCIE", str(entry.get("summary", "")))
    _add_atlas_detail_section(content, "OPIS", str(entry.get("description", "")))
    _add_atlas_detail_section(content, "GDZIE WYSTĘPUJE", str(entry.get("habitat", "")))
    _add_atlas_detail_section(content, "CIEKAWOSTKA", str(entry.get("curiosity", "")))
    _add_atlas_detail_section(content, "JAK DBAĆ / BEZPIECZEŃSTWO", str(entry.get("care", "")))
    var source_heading := Label.new()
    source_heading.text = "ŹRÓDŁA I DALSZA LEKTURA"
    source_heading.add_theme_font_size_override("font_size", 15)
    source_heading.add_theme_color_override("font_color", Color("#805b35"))
    content.add_child(source_heading)
    for source_id in entry.get("source_ids", []):
        var source: Dictionary = DISCOVERY_KNOWLEDGE.SOURCES.get(str(source_id), {})
        if source.is_empty():
            continue
        var source_button := Button.new()
        source_button.text = "OTWÓRZ: " + str(source.get("title", "Źródło"))
        source_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        source_button.pressed.connect(_open_atlas_source.bind(str(source.get("url", ""))))
        content.add_child(source_button)
    var note := Label.new()
    note.text = "Treść w Atlasie jest autorskim, skróconym opracowaniem edukacyjnym. Odnośniki prowadzą do materiałów źródłowych. Informacje o ochronie gatunkowej mogą się zmieniać – sprawdzaj aktualne przepisy."
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    note.add_theme_font_size_override("font_size", 10)
    note.add_theme_color_override("font_color", Color("#756b5e"))
    content.add_child(note)

func _add_atlas_detail_section(parent: VBoxContainer, heading_text: String, body_text: String) -> void:
    if body_text.is_empty():
        return
    var heading := Label.new()
    heading.text = heading_text
    heading.add_theme_font_size_override("font_size", 14)
    heading.add_theme_color_override("font_color", Color("#805b35"))
    parent.add_child(heading)
    var body := Label.new()
    body.text = body_text
    body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    body.add_theme_font_size_override("font_size", 12)
    parent.add_child(body)

func _open_atlas_source(url: String) -> void:
    if not url.begins_with("https://"):
        return
    OS.shell_open(url)

func _get_discovery_description(category: String, subtype: String, label: String) -> String:
    var entry := DISCOVERY_KNOWLEDGE.get_entry_for_discovery(category, subtype)
    if not entry.is_empty():
        return str(entry.get("summary", ""))
    match category:
        "resident":
            return "Mieszkaniec świata Rudiego. Odkrycie zapisano w atlasie."
        "item":
            return "Przedmiot lub surowiec zauważony podczas wyprawy."
        "place":
            return "Miejsce lub budynek osady zapisany na mapie."
    return "Odkrycie zapisane w atlasie Rudiego: " + label + "."

func _get_active_region_data_for_discovery() -> Dictionary:
    if is_instance_valid(world_chunk_manager):
        var key := str(world_chunk_manager.current_chunk.x) + "," + str(world_chunk_manager.current_chunk.y)
        var renderer: Node2D = world_chunk_manager.loaded_renderers.get(key)
        if is_instance_valid(renderer):
            var value: Variant = renderer.get("region_data")
            if value is Dictionary:
                return value
    return current_region

func _find_discovery_at_tile(region_data: Dictionary, tile: Vector2i) -> Dictionary:
    for resource_data in region_data.get("resources", []):
        var cell: Array = resource_data.get("cell", [])
        if cell.size() < 2 or int(cell[0]) != tile.x or int(cell[1]) != tile.y:
            continue
        var resource_type := str(resource_data.get("type", "resource"))
        var item_id := str(resource_data.get("item_id", ""))
        var category := "tree" if resource_type == "tree" else ("plant" if resource_type in ["berries", "herb", "flower", "mushroom"] else "item")
        var label := str(resource_data.get("prompt", item_id if not item_id.is_empty() else "Surowiec"))
        return {"id": str(resource_data.get("id", "resource_%d_%d" % [tile.x, tile.y])), "category": category, "subtype": resource_type, "label": label}
    for building_data in region_data.get("buildings", []):
        var building_cell: Array = building_data.get("cell", [])
        if building_cell.size() >= 2 and int(building_cell[0]) == tile.x and int(building_cell[1]) == tile.y:
            return {"id": str(building_data.get("building_id", "building_%d_%d" % [tile.x, tile.y])), "category": "place", "subtype": str(building_data.get("type", "building")), "label": str(building_data.get("name", "Budynek"))}
    for resident_data in region_data.get("residents", []):
        var cell_value: Array = resident_data.get("cell", [])
        var position_value: Array = resident_data.get("position", [])
        var resident_tile := Vector2i(-999, -999)
        if cell_value.size() >= 2:
            resident_tile = Vector2i(int(cell_value[0]), int(cell_value[1]))
        elif position_value.size() >= 2:
            resident_tile = Vector2i(floori(float(position_value[0]) / 64.0), floori(float(position_value[1]) / 64.0))
        if resident_tile == tile:
            return {"id": str(resident_data.get("resident_id", "resident_%d_%d" % [tile.x, tile.y])), "category": "resident", "subtype": str(resident_data.get("character_id", "resident")), "label": str(resident_data.get("name", resident_data.get("character_id", "Mieszkaniec")))}
    var terrain: Array = region_data.get("terrain", [])
    if tile.y >= 0 and tile.y < terrain.size():
        var row: Array = terrain[tile.y]
        if tile.x >= 0 and tile.x < row.size() and str(row[tile.x]) == "forest":
            return {"id": "tree_%d_%d" % [tile.x, tile.y], "category": "tree", "subtype": "forest_tree", "label": "Drzewo leśne"}
    return {}

func _toggle_map() -> void:
    map_panel.visible = not map_panel.visible
    if map_panel.visible:
        journal_panel.visible = false
        inventory_panel.visible = false
        item_book_panel.visible = false
        crafting_panel.visible = false
        _refresh_map()

func _refresh_map() -> void:
    for child in map_panel.get_children():
        child.queue_free()

    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 6)
    map_panel.add_child(column)
    var map_header_region := _get_active_region_data_for_discovery()
    var map_header_text := "MAPA OKOLICY"
    if not map_header_region.is_empty():
        map_header_text += " · " + str(map_header_region.get("display_name", "Nieznana kraina"))
        map_header_text += " · " + str(map_header_region.get("catalog_number", ""))
    _add_panel_header(column, map_header_text, _close_map_panel)
    var atlas_button := Button.new()
    atlas_button.text = "OTWÓRZ ATLAS ODKRYĆ"
    atlas_button.custom_minimum_size = Vector2(0, 38)
    atlas_button.pressed.connect(_open_discovery_atlas)
    column.add_child(atlas_button)
    var discovery_toggle := Button.new()
    discovery_toggle.text = "LUPA: " + ("TRYB BADANIA WŁĄCZONY" if map_discovery_mode else "WŁĄCZ BADANIE")
    discovery_toggle.custom_minimum_size = Vector2(0, 38)
    discovery_toggle.pressed.connect(_toggle_map_discovery_mode)
    column.add_child(discovery_toggle)
    map_discovery_hint = Label.new()
    map_discovery_hint.text = "Przesuwaj mapę i dotknij obiektu, aby go zbadać." if map_discovery_mode else "Włącz lupę, aby badać obiekty na mapie."
    map_discovery_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    map_discovery_hint.add_theme_font_size_override("font_size", 12)
    column.add_child(map_discovery_hint)

    map_area_control = Control.new()
    map_area_control.custom_minimum_size = Vector2(690, 340)
    map_area_control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    map_area_control.clip_contents = true
    map_area_control.mouse_filter = Control.MOUSE_FILTER_STOP
    column.add_child(map_area_control)
    map_area_control.gui_input.connect(_on_map_gui_input)
    _map_zoom = 1.0
    _map_pan = Vector2.ZERO
    map_canvas = Control.new()
    map_canvas.position = Vector2.ZERO
    map_canvas.size = Vector2(690, 340)
    map_canvas.pivot_offset = Vector2(345, 170)
    map_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
    map_area_control.add_child(map_canvas)

    # Region ma 1536 × 1024 jednostek świata. Zachowujemy jego proporcje
    # i centrujemy mapę, zamiast dzielić pozycje przez stałe 1200 × 700.
    var map_size := Vector2(510, 340)
    var map_origin := Vector2(90, 0)
    var region_coordinate := Vector2i.ZERO
    if is_instance_valid(world_chunk_manager):
        region_coordinate = world_chunk_manager.current_chunk
    var region_origin := Vector2(
        float(region_coordinate.x) * 1536.0,
        float(region_coordinate.y) * 1024.0
    )

    var background := ColorRect.new()
    background.position = map_origin
    background.size = map_size
    background.color = Color("#a8c88a")
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    map_canvas.add_child(background)

    # Leśne kafle są widoczne na mapie jako małe korony drzew, które można
    # wskazać lupą. Nie tworzymy osobnych ciężkich węzłów dla całego świata.
    var active_region_for_map := _get_active_region_data_for_discovery()
    var terrain_grid: Array = active_region_for_map.get("terrain", [])
    for tile_y in range(terrain_grid.size()):
        var terrain_row: Array = terrain_grid[tile_y]
        for tile_x in range(terrain_row.size()):
            if str(terrain_row[tile_x]) != "forest":
                continue
            var forest_mark := ColorRect.new()
            forest_mark.position = map_origin + Vector2(
                float(tile_x) / 24.0 * map_size.x,
                float(tile_y) / 16.0 * map_size.y
            )
            forest_mark.size = Vector2(maxf(3.0, map_size.x / 24.0 - 1.0), maxf(3.0, map_size.y / 16.0 - 1.0))
            forest_mark.color = Color("#477b48")
            forest_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
            map_canvas.add_child(forest_mark)

    # Zasoby i budynki otrzymują osobne znaczniki, aby lupa miała czytelne
    # cele badań również poza obszarami leśnymi.
    for resource_data in active_region_for_map.get("resources", []):
        var resource_cell: Array = resource_data.get("cell", [])
        if resource_cell.size() < 2:
            continue
        var resource_mark := ColorRect.new()
        resource_mark.position = map_origin + Vector2(
            (float(resource_cell[0]) + 0.5) / 24.0 * map_size.x - 3.5,
            (float(resource_cell[1]) + 0.5) / 16.0 * map_size.y - 3.5
        )
        resource_mark.size = Vector2(7, 7)
        var resource_kind := str(resource_data.get("type", ""))
        resource_mark.color = Color("#d34f83") if resource_kind == "berries" else (Color("#4b9b52") if resource_kind in ["herb", "flower", "mushroom"] else Color("#9b805b"))
        resource_mark.tooltip_text = str(resource_data.get("prompt", "Zasób"))
        resource_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
        map_canvas.add_child(resource_mark)

    for building_data in active_region_for_map.get("buildings", []):
        var building_cell: Array = building_data.get("cell", [])
        if building_cell.size() < 2 or not bool(building_data.get("built", true)):
            continue
        var building_mark := ColorRect.new()
        building_mark.position = map_origin + Vector2(
            float(building_cell[0]) / 24.0 * map_size.x,
            float(building_cell[1]) / 16.0 * map_size.y
        )
        building_mark.size = Vector2(9, 8)
        building_mark.color = Color("#8b5a3c")
        building_mark.tooltip_text = str(building_data.get("name", "Budynek"))
        building_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
        map_canvas.add_child(building_mark)

    var horizontal_road := ColorRect.new()
    horizontal_road.position = map_origin + Vector2(0, 164)
    horizontal_road.size = Vector2(map_size.x, 13)
    horizontal_road.color = Color("#c5a477")
    horizontal_road.mouse_filter = Control.MOUSE_FILTER_IGNORE
    map_canvas.add_child(horizontal_road)

    var vertical_road := ColorRect.new()
    vertical_road.position = map_origin + Vector2(250, 0)
    vertical_road.size = Vector2(13, map_size.y)
    vertical_road.color = Color("#c5a477")
    vertical_road.mouse_filter = Control.MOUSE_FILTER_IGNORE
    map_canvas.add_child(vertical_road)

    # Tedi jest osobnym węzłem, a mieszkańcy są pobierani z aktywnych NPC.
    # Dzięki temu znaczniki używają rzeczywistych pozycji, a nie starych
    # współrzędnych zapisanych przy generowaniu regionu.
    if is_instance_valid(resident):
        _add_map_marker(map_canvas, resident.global_position, region_origin, map_origin, map_size, "T", Color("#2457b2"), "Myszka Tedi", 20)

    for npc in get_tree().get_nodes_in_group("animal_npcs"):
        if not is_instance_valid(npc) or npc.is_queued_for_deletion():
            continue
        var resident_id := str(npc.get_meta("resident_id", ""))
        var resident_name := str(npc.get_meta("resident_name", "Mieszkaniec"))
        var quest: Dictionary = GameState.get_daily_quest(resident_id)
        var symbol := "✓" if str(quest.get("status", "")) == "completed" else "★"
        var marker_color := Color("#397443") if symbol == "★" else Color("#64735e")
        _add_map_marker(map_canvas, npc.global_position, region_origin, map_origin, map_size, symbol, marker_color, resident_name, 18)

    if is_instance_valid(player):
        _add_map_marker(map_canvas, player.global_position, region_origin, map_origin, map_size, "R", Color("#c52d2d"), "Rudi – Twoja pozycja", 22)

    # Odkryte obiekty pozostają oznaczone na mapie po ponownym uruchomieniu.
    for discovery_value in GameState.world_discoveries.values():
        if typeof(discovery_value) != TYPE_DICTIONARY:
            continue
        if str(discovery_value.get("region_id", "")) != str(active_region_for_map.get("region_id", "")):
            continue
        var discovered_tile: Array = discovery_value.get("tile", [])
        if discovered_tile.size() < 2:
            continue
        var discovered_world_position := Vector2(
            (float(discovered_tile[0]) + 0.5) * 64.0,
            (float(discovered_tile[1]) + 0.5) * 64.0
        ) + region_origin
        _add_map_marker(map_canvas, discovered_world_position, region_origin, map_origin, map_size, "✓", Color("#f2c94c"), "Odkryto: " + str(discovery_value.get("label", "Obiekt")), 15)

    var footer := Label.new()
    footer.text = "R – Rudi   T – Tedi   ★ – mieszkaniec z zadaniem   ✓ – odkryty obiekt"
    footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    footer.add_theme_font_size_override("font_size", 13)
    column.add_child(footer)


func _add_map_marker(map_area: Control, world_position: Vector2, region_origin: Vector2, map_origin: Vector2, map_size: Vector2, symbol: String, marker_color: Color, marker_tooltip: String, font_size: int) -> void:
    var local_position := world_position - region_origin
    if local_position.x < 0.0 or local_position.y < 0.0 or local_position.x > 1536.0 or local_position.y > 1024.0:
        return

    var marker := Label.new()
    marker.text = symbol
    marker.position = map_origin + Vector2(
        local_position.x / 1536.0 * map_size.x,
        local_position.y / 1024.0 * map_size.y
    ) - Vector2(10, 12)
    marker.custom_minimum_size = Vector2(22, 26)
    marker.tooltip_text = marker_tooltip
    marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
    marker.add_theme_color_override("font_color", marker_color)
    marker.add_theme_color_override("font_outline_color", Color("#fff9e8"))
    marker.add_theme_constant_override("outline_size", 3)
    marker.add_theme_font_size_override("font_size", font_size)
    map_area.add_child(marker)

func _on_map_gui_input(event: InputEvent) -> void:
    if map_discovery_mode and event is InputEventMouseButton:
        var click_event := event as InputEventMouseButton
        if click_event.button_index == MOUSE_BUTTON_LEFT:
            if click_event.pressed:
                _map_mouse_down_position = click_event.position
            elif _map_mouse_down_position.distance_to(click_event.position) <= 18.0:
                _inspect_map_position(click_event.position)
            map_area_control.accept_event()
            return
    if map_discovery_mode and event is InputEventScreenTouch:
        var touch_event := event as InputEventScreenTouch
        if touch_event.pressed:
            _inspect_map_position(touch_event.position)
            map_area_control.accept_event()
            return
    if event is InputEventMouseButton:
        var mouse_event := event as InputEventMouseButton
        if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP:
            _set_map_zoom(_map_zoom * 1.12)
            map_area_control.accept_event()
        elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            _set_map_zoom(_map_zoom / 1.12)
            map_area_control.accept_event()
    elif event is InputEventMouseMotion:
        var motion := event as InputEventMouseMotion
        if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
            _map_pan += motion.relative
            _apply_map_transform()
            map_area_control.accept_event()

func _set_map_zoom(value: float) -> void:
    _map_zoom = clampf(value, 0.85, 3.5)
    _apply_map_transform()

func _apply_map_transform() -> void:
    if not is_instance_valid(map_canvas) or not is_instance_valid(map_area_control):
        return
    var pivot := map_area_control.size * 0.5
    map_canvas.pivot_offset = pivot
    # Ogranicz przesuwanie do obszaru mapy, aby nie dało się zgubić terenu
    # poza krawędzią okna. Pozostawiamy niewielki przesuw przy skali 1×.
    var left_edge := 90.0 * _map_zoom
    var right_edge := 600.0 * _map_zoom
    var top_edge := 0.0
    var bottom_edge := 340.0 * _map_zoom
    var pivot_shift := pivot * (Vector2.ONE - Vector2.ONE * _map_zoom)
    var min_pan := Vector2(
        map_area_control.size.x - right_edge - pivot_shift.x,
        map_area_control.size.y - bottom_edge - pivot_shift.y
    )
    var max_pan := Vector2(-left_edge - pivot_shift.x, -top_edge - pivot_shift.y)
    _map_pan.x = clampf(_map_pan.x, min_pan.x, max_pan.x)
    _map_pan.y = clampf(_map_pan.y, min_pan.y, max_pan.y)
    map_canvas.scale = Vector2(_map_zoom, _map_zoom)
    map_canvas.position = _map_pan

func _build_touch_controls(layer: CanvasLayer) -> void:
    var has_touch := DisplayServer.is_touchscreen_available() or OS.has_feature("web_android") or OS.has_feature("web_ios")
    if not has_touch:
        return

    touch_controls_enabled = true
    touch_controls_root = Control.new()
    touch_controls_root.name = "TouchControls"
    touch_controls_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    touch_controls_root.mouse_filter = Control.MOUSE_FILTER_PASS
    layer.add_child(touch_controls_root)

    # Lewa strefa: krzyżak kierunkowy. Pozycje i rozmiary
    # są wyliczane ponownie po każdej zmianie rozdzielczości.
    _add_touch_button(touch_controls_root, "W", Vector2.ZERO, Vector2(64, 64), "move_up")
    _add_touch_button(touch_controls_root, "S", Vector2.ZERO, Vector2(64, 64), "move_down")
    _add_touch_button(touch_controls_root, "A", Vector2.ZERO, Vector2(64, 64), "move_left")
    _add_touch_button(touch_controls_root, "D", Vector2.ZERO, Vector2(64, 64), "move_right")

    # Prawa strefa: cztery niezależne przyciski akcji w jednej kolumnie.
    _add_touch_button(touch_controls_root, "BIEG", Vector2.ZERO, Vector2(108, 50), "run")
    _add_touch_button(touch_controls_root, "SKOK", Vector2.ZERO, Vector2(108, 50), "jump")
    _add_touch_button(touch_controls_root, "AKCJA", Vector2.ZERO, Vector2(108, 50), "interact", true)
    _add_touch_button(touch_controls_root, "BUDUJ", Vector2.ZERO, Vector2(108, 50), "build", true)

    # Zoom ma własną strefę u góry po prawej, bez kolizji z akcjami.
    zoom_buttons["in"] = _add_zoom_button(touch_controls_root, "+", true)
    zoom_buttons["out"] = _add_zoom_button(touch_controls_root, "−", false)
    get_viewport().size_changed.connect(_layout_touch_controls)
    _layout_touch_controls()

func _layout_touch_controls() -> void:
    if not is_instance_valid(touch_controls_root):
        return
    var view_size := get_viewport().get_visible_rect().size
    var scale_factor := clampf(minf(view_size.y / 540.0, view_size.x / 900.0), 0.88, 1.12)
    var direction_size := Vector2(76.0, 76.0) * scale_factor
    var direction_gap := 9.0 * scale_factor
    var left_margin := 20.0 * scale_factor
    var bottom_margin := 20.0 * scale_factor
    var center_x := left_margin + direction_size.x + direction_gap

    _set_touch_button_rect(touch_buttons.get("move_up"), false,
        Vector2(center_x, -(bottom_margin + direction_size.y * 3.0 + direction_gap * 2.0)),
        direction_size)
    _set_touch_button_rect(touch_buttons.get("move_down"), false,
        Vector2(center_x, -(bottom_margin + direction_size.y)),
        direction_size)
    _set_touch_button_rect(touch_buttons.get("move_left"), false,
        Vector2(left_margin, -(bottom_margin + direction_size.y * 2.0 + direction_gap)),
        direction_size)
    _set_touch_button_rect(touch_buttons.get("move_right"), false,
        Vector2(left_margin + (direction_size.x + direction_gap) * 2.0, -(bottom_margin + direction_size.y * 2.0 + direction_gap)),
        direction_size)

    var action_width := 126.0 * scale_factor
    var action_height := 62.0 * scale_factor
    var action_gap := 12.0 * scale_factor
    var action_right_margin := 20.0 * scale_factor
    var action_bottom := 20.0 * scale_factor
    var action_names := ["run", "jump", "interact", "build"]
    for index in range(action_names.size()):
        var action_name: String = action_names[index]
        var bottom_offset := action_bottom + action_height + float(3 - index) * (action_height + action_gap)
        _set_touch_button_rect(touch_buttons.get(action_name), true,
            Vector2(-action_right_margin - action_width, -bottom_offset),
            Vector2(action_width, action_height))

    _set_zoom_button_rect(zoom_buttons.get("in"), 78.0, scale_factor)
    _set_zoom_button_rect(zoom_buttons.get("out"), 138.0, scale_factor)

func _set_touch_button_rect(button: Variant, anchor_right: bool, offset: Vector2, button_size: Vector2) -> void:
    if not is_instance_valid(button) or not button is Control:
        return
    var control := button as Control
    control.anchor_left = 1.0 if anchor_right else 0.0
    control.anchor_right = control.anchor_left
    control.anchor_top = 1.0
    control.anchor_bottom = 1.0
    control.offset_left = offset.x
    control.offset_top = offset.y
    control.offset_right = offset.x + button_size.x
    control.offset_bottom = offset.y + button_size.y
    control.custom_minimum_size = button_size

func _add_zoom_button(parent: Control, caption: String, zoom_in: bool) -> Button:
    var button := Button.new()
    button.text = caption
    button.tooltip_text = "Przybliż widok" if zoom_in else "Oddal widok"
    button.focus_mode = Control.FOCUS_NONE
    button.custom_minimum_size = Vector2(52, 52)
    button.add_theme_font_size_override("font_size", 27)
    button.modulate = Color(1, 1, 1, 0.58)
    button.mouse_filter = Control.MOUSE_FILTER_STOP
    button.pressed.connect(_zoom_camera_in if zoom_in else _zoom_camera_out)
    parent.add_child(button)
    return button

func _set_zoom_button_rect(button: Variant, top_offset: float, scale_factor: float) -> void:
    if not is_instance_valid(button) or not button is Control:
        return
    var control := button as Control
    var size := 52.0 * scale_factor
    var right_margin := 18.0 * scale_factor
    control.anchor_left = 1.0
    control.anchor_right = 1.0
    control.anchor_top = 0.0
    control.anchor_bottom = 0.0
    control.offset_left = -right_margin - size
    control.offset_right = -right_margin
    control.offset_top = top_offset
    control.offset_bottom = top_offset + size
    control.custom_minimum_size = Vector2(size, size)

func _set_camera_zoom(value: float) -> void:
    if not is_instance_valid(player_camera):
        return
    var zoom_value := clampf(value, CAMERA_ZOOM_MIN, CAMERA_ZOOM_MAX)
    player_camera.zoom = Vector2(zoom_value, zoom_value)

func _zoom_camera_in() -> void:
    if is_instance_valid(player_camera):
        _set_camera_zoom(player_camera.zoom.x + CAMERA_ZOOM_STEP)

func _zoom_camera_out() -> void:
    if is_instance_valid(player_camera):
        _set_camera_zoom(player_camera.zoom.x - CAMERA_ZOOM_STEP)

func _input(event: InputEvent) -> void:
    # Gdy mapa jest otwarta, gesty sterują mapą, a nie kamerą Rudiego.
    if is_instance_valid(map_panel) and map_panel.visible and is_instance_valid(map_area_control):
        if event is InputEventScreenTouch:
            var touch := event as InputEventScreenTouch
            if touch.pressed:
                if map_area_control.get_global_rect().has_point(touch.position):
                    _map_touch_points[touch.index] = touch.position
                    _map_touch_start_points[touch.index] = touch.position
                    if _map_touch_points.size() == 2:
                        var map_points: Array = _map_touch_points.values()
                        _map_last_pinch_distance = map_points[0].distance_to(map_points[1])
                    get_viewport().set_input_as_handled()
            else:
                if map_discovery_mode and _map_touch_start_points.has(touch.index):
                    var touch_start: Vector2 = _map_touch_start_points[touch.index]
                    if touch_start.distance_to(touch.position) <= 18.0 and map_area_control.get_global_rect().has_point(touch.position):
                        var local_touch := map_area_control.get_global_transform_with_canvas().affine_inverse() * touch.position
                        _inspect_map_position(local_touch)
                _map_touch_points.erase(touch.index)
                _map_touch_start_points.erase(touch.index)
                if _map_touch_points.size() < 2:
                    _map_last_pinch_distance = 0.0
                if _map_touch_points.size() > 0 or map_area_control.get_global_rect().has_point(touch.position):
                    get_viewport().set_input_as_handled()
        elif event is InputEventScreenDrag:
            var map_drag := event as InputEventScreenDrag
            if _map_touch_points.has(map_drag.index):
                _map_touch_points[map_drag.index] = map_drag.position
                if _map_touch_points.size() >= 2:
                    var map_points: Array = _map_touch_points.values()
                    var distance: float = map_points[0].distance_to(map_points[1])
                    if _map_last_pinch_distance > 0.0 and distance > 0.0:
                        _set_map_zoom(_map_zoom * distance / _map_last_pinch_distance)
                    _map_last_pinch_distance = distance
                else:
                    _map_pan += map_drag.relative
                    _apply_map_transform()
                get_viewport().set_input_as_handled()
        return

    # Poza mapą gest dwóch palców nadal przybliża widok świata.
    if event is InputEventScreenTouch:
        var touch := event as InputEventScreenTouch
        if touch.pressed:
            _pinch_touch_points[touch.index] = touch.position
            if _pinch_touch_points.size() == 2:
                var points: Array = _pinch_touch_points.values()
                _pinch_last_distance = points[0].distance_to(points[1])
        else:
            _pinch_touch_points.erase(touch.index)
            if _pinch_touch_points.size() < 2:
                _pinch_last_distance = 0.0
        if _pinch_touch_points.size() >= 2:
            get_viewport().set_input_as_handled()
    elif event is InputEventScreenDrag:
        var drag := event as InputEventScreenDrag
        if _pinch_touch_points.has(drag.index):
            _pinch_touch_points[drag.index] = drag.position
            if _pinch_touch_points.size() >= 2:
                var points: Array = _pinch_touch_points.values()
                var distance: float = points[0].distance_to(points[1])
                if _pinch_last_distance > 0.0 and distance > 0.0:
                    var zoom_ratio: float = distance / _pinch_last_distance
                    _set_camera_zoom(player_camera.zoom.x * zoom_ratio)
                _pinch_last_distance = distance
                get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed:
        var mouse_event := event as InputEventMouseButton
        if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP:
            _zoom_camera_in()
            get_viewport().set_input_as_handled()
        elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            _zoom_camera_out()
            get_viewport().set_input_as_handled()
    elif event is InputEventMagnifyGesture:
        var magnify_event := event as InputEventMagnifyGesture
        _set_camera_zoom(player_camera.zoom.x * magnify_event.factor)
        get_viewport().set_input_as_handled()


func _add_touch_button(parent: Control, caption: String, offset: Vector2, button_size: Vector2, action: String, is_action_button := false) -> void:
    var button := Button.new()
    button.text = caption
    button.focus_mode = Control.FOCUS_NONE
    button.custom_minimum_size = button_size
    button.add_theme_font_size_override("font_size", 25 if not is_action_button else 18)
    button.modulate = Color(1, 1, 1, 0.5)
    parent.add_child(button)
    touch_buttons[action] = button

    button.mouse_filter = Control.MOUSE_FILTER_STOP
    button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
    if action == "build":
        button.button_down.connect(func() -> void:
            button.modulate.a = 0.9
        )
        button.button_up.connect(func() -> void:
            button.modulate.a = 0.5
        )
        button.pressed.connect(_toggle_crafting)
        return
    button.button_down.connect(func() -> void:
        button.modulate.a = 0.9
        if action in ["interact", "run", "jump"]:
            Input.action_press(action)
        elif is_instance_valid(player):
            player.set_touch_action(action, true)
    )
    button.button_up.connect(func() -> void:
        button.modulate.a = 0.5
        if action in ["interact", "run", "jump"]:
            Input.action_release(action)
        elif is_instance_valid(player):
            player.set_touch_action(action, false)
    )
    button.tree_exiting.connect(func() -> void:
        if action in ["interact", "run", "jump"]:
            Input.action_release(action)
        elif is_instance_valid(player):
            player.set_touch_action(action, false)
    )

func _nearest_interactable() -> String:
    if not is_instance_valid(player):
        return ""
    var best_target := ""
    var best_distance := 66.0
    if is_instance_valid(resident):
        var resident_distance := player.global_position.distance_to(resident.global_position)
        if resident_distance < best_distance:
            best_distance = resident_distance
            best_target = "resident"
    if is_instance_valid(apple):
        var apple_distance := player.global_position.distance_to(apple.global_position)
        if apple_distance < best_distance:
            best_distance = apple_distance
            best_target = "apple"
    for npc in get_tree().get_nodes_in_group("animal_npcs"):
        var npc_distance := player.global_position.distance_to(npc.global_position)
        if npc_distance < best_distance:
            best_distance = npc_distance
            best_target = "animal:" + str(npc.get_meta("resident_id", ""))
    for pickup in get_tree().get_nodes_in_group("tedi_pickups"):
        var tedi_distance := player.global_position.distance_to(pickup.global_position)
        if tedi_distance < best_distance:
            best_distance = tedi_distance
            best_target = "tedi_pickup"
    for pickup in get_tree().get_nodes_in_group("daily_pickups"):
        var pickup_distance := player.global_position.distance_to(pickup.global_position)
        if pickup_distance < best_distance:
            best_distance = pickup_distance
            best_target = "pickup:" + str(pickup.get_meta("resident_id", ""))
    for resource_node in get_tree().get_nodes_in_group("world_resources"):
        var resource_distance := player.global_position.distance_to(resource_node.global_position)
        if resource_distance < best_distance:
            best_distance = resource_distance
            best_target = "resource:" + str(resource_node.get_meta("resource_id", ""))
    return best_target

func _talk_to_animal(cid: String) -> void:
    var profile: Dictionary = animal_profiles.get(cid, {})
    if profile.is_empty():
        _show_message("Nie mogę teraz porozmawiać z tym mieszkańcem.")
        return
    if is_instance_valid(dialogue_overlay):
        return
    dialogue_resident_id = cid
    NeedsManager.record_activity("conversation:" + cid)
    var previous_memory: Dictionary = GameState.resident_memories.get(cid, {})
    var was_known := int(previous_memory.get("meetings", 0)) > 0
    StatsManager.record_stat("conversations", 1)
    if not was_known:
        StatsManager.record_stat("residents_met", 1, "resident-met:" + cid)
    var memory := ResidentSocial.record_rudi_meeting(cid)
    if not was_known:
        _complete_tedi_friend_discovery(cid)
    var activity_label := _get_resident_activity(cid)
    var greeting := ResidentSocial.get_rudi_dialogue(profile)
    var promise_feedback := str(memory.get("promise_feedback", ""))
    if not promise_feedback.is_empty():
        greeting += " " + promise_feedback
        memory.erase("promise_feedback")
        GameState.resident_memories[cid] = memory
        GameState.save_game()
    _create_resident_dialogue(str(profile.get("name", "Mieszkaniec")), greeting, activity_label, memory)

func _complete_tedi_friend_discovery(resident_id: String) -> void:
    var quest: Dictionary = GameState.tedi_quest
    if quest.is_empty() or str(quest.get("kind", "")) != "meet_friend":
        return
    if str(quest.get("status", "")) != "started" or resident_id.is_empty():
        return
    var discovered_ids: Array = quest.get("discovered_resident_ids", []).duplicate()
    if resident_id in discovered_ids:
        return
    discovered_ids.append(resident_id)
    quest["discovered_resident_ids"] = discovered_ids
    var target_count := maxi(1, int(quest.get("target_count", 1)))
    var progress_count := discovered_ids.size()
    if progress_count < target_count:
        GameState.tedi_quest = quest
        GameState.save_game()
        _show_message("Tedi: Świetnie! Poznałeś już " + str(progress_count) + " z " + str(target_count) + " nowych mieszkańców. Poznaj kolejnych!")
        return
    GameState.tedi_last_template_id = "tedi_meet_friend"
    GameState.tedi_quest.clear()
    GameState.tedi_last_quest_period = GameClock.daily_period_key()
    GameState.tedi_quests_completed += 1
    _recruit_tedi()
    GameState.tedi_friend_quests_completed += 1
    StatsManager.record_mission_completed(str(quest.get("progression_reward_id", "tedi_friend:" + str(GameState.tedi_friend_quests_completed))), "friend")
    CharacterProgressionManager.award_experience(50, str(quest.get("progression_reward_id", "tedi_friend:" + str(GameState.tedi_friend_quests_completed))))
    GameState.save_game()
    _show_message("Wspaniale! Poznałeś " + str(target_count) + " nowych przyjaciół. Otrzymujesz 50 XP.")

func _recruit_tedi() -> void:
    if GameState.tedi_recruited:
        return
    GameState.tedi_recruited = true
    # Rekrutacja odblokowuje możliwość zaproszenia Tedi do wyprawy,
    # ale nie włącza automatycznego podążania bez decyzji gracza.
    GameState.save_game()
    _show_message("Tedi została Twoją przyjaciółką! Możesz zaprosić ją do wspólnej wyprawy, wydając komendę „Podążaj za mną”.")


func _get_resident_activity(cid: String) -> String:
    for npc in get_tree().get_nodes_in_group("animal_npcs"):
        if str(npc.get_meta("resident_id", "")) == cid:
            match str(npc.get_meta("daily_activity", "morning")):
                "work":
                    return "jestem w pracy"
                "break":
                    return "mam przerwę"
                "social":
                    return "spotykam się z sąsiadami"
                "morning":
                    return "zaczynam dzień"
                _:
                    return "odpoczywam"
    return "odpoczywam"

func _create_resident_dialogue(resident_name: String, greeting: String, activity_label: String, memory: Dictionary) -> void:
    dialogue_overlay = Control.new()
    dialogue_overlay.name = "ResidentDialogue"
    dialogue_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    dialogue_overlay.z_index = 100
    dialogue_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
    # Dialog musi należeć do CanvasLayer, a nie do świata Node2D.
    # Dzięki temu kamera gracza nie przesuwa okna poza ekran.
    if is_instance_valid(interface_layer):
        interface_layer.add_child(dialogue_overlay)
    else:
        add_child(dialogue_overlay)
    get_tree().paused = true

    var shade := ColorRect.new()
    shade.color = Color(0.025, 0.045, 0.03, 0.78)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.mouse_filter = Control.MOUSE_FILTER_STOP
    dialogue_overlay.add_child(shade)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    center.mouse_filter = Control.MOUSE_FILTER_PASS
    dialogue_overlay.add_child(center)

    var view_size := get_viewport().get_visible_rect().size
    var panel_width := maxf(260.0, minf(420.0, view_size.x - 24.0))
    var panel_height := maxf(240.0, minf(500.0, view_size.y - 24.0))
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(panel_width, panel_height)
    panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    center.add_child(panel)

    var style := StyleBoxFlat.new()
    style.bg_color = Color("#f4eddd")
    style.border_color = Color("#80613d")
    style.set_border_width_all(3)
    style.set_corner_radius_all(14)
    style.content_margin_left = 14
    style.content_margin_right = 14
    style.content_margin_top = 12
    style.content_margin_bottom = 12
    panel.add_theme_stylebox_override("panel", style)

    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 7)
    panel.add_child(column)

    dialogue_heading = Label.new()
    dialogue_heading.text = resident_name + "  ·  " + _get_friendship_stage(int(memory.get("friendship", 0)))
    dialogue_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    dialogue_heading.add_theme_font_size_override("font_size", 20)
    dialogue_heading.add_theme_color_override("font_color", Color("#68472d"))
    column.add_child(dialogue_heading)

    dialogue_body = Label.new()
    dialogue_body.text = greeting + "\n\nCo chcesz zrobić?"
    dialogue_body.custom_minimum_size = Vector2(0, 54)
    dialogue_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    dialogue_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    dialogue_body.add_theme_color_override("font_color", Color("#3d342a"))
    column.add_child(dialogue_body)

    var scroll := ScrollContainer.new()
    scroll.custom_minimum_size = Vector2(0, clampf(view_size.y * 0.34, 96.0, 230.0))
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.add_child(scroll)
    dialogue_options_column = VBoxContainer.new()
    dialogue_options_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    dialogue_options_column.add_theme_constant_override("separation", 6)
    scroll.add_child(dialogue_options_column)
    _populate_resident_dialogue_options(memory)

    var close_button := Button.new()
    close_button.text = "Do zobaczenia!"
    close_button.custom_minimum_size.y = 42
    close_button.pressed.connect(_close_resident_dialogue)
    column.add_child(close_button)

func _populate_resident_dialogue_options(memory: Dictionary) -> void:
    if not is_instance_valid(dialogue_options_column):
        return
    for child in dialogue_options_column.get_children():
        child.queue_free()
    _add_resident_dialogue_option(dialogue_options_column, "Jak masz na imię?", "name")
    _add_resident_dialogue_option(dialogue_options_column, "Jak się masz?", "mood")
    _add_resident_dialogue_option(dialogue_options_column, "Czym się zajmujesz?", "job")
    _add_resident_dialogue_option(dialogue_options_column, "Opowiedz coś o sobie", "story")
    for interaction in RESIDENT_DIALOGUE_MANAGER.get_interaction_options(memory):
        var category := str(interaction.get("category", "Przyjazne"))
        var caption := "[" + category + "] " + str(interaction.get("label", "Porozmawiaj"))
        _add_resident_dialogue_option(dialogue_options_column, caption, "social:" + str(interaction.get("id", "")))
    var pending_promises := ResidentSocial.get_pending_promises(dialogue_resident_id)
    if pending_promises.is_empty():
        _add_resident_dialogue_option(dialogue_options_column, "Obiecuję odwiedzić cię jutro", "promise_visit")
    else:
        var promise_note := Label.new()
        promise_note.text = "Obietnica do spełnienia: odwiedź mnie w ciągu 24 godzin."
        promise_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        promise_note.add_theme_font_size_override("font_size", 12)
        promise_note.add_theme_color_override("font_color", Color("#76552e"))
        dialogue_options_column.add_child(promise_note)
    _add_resident_dialogue_option(dialogue_options_column, "Masz dla mnie zadanie?", "quest")

func _get_friendship_stage(friendship: int) -> String:
    if friendship >= 75:
        return "Najlepsi przyjaciele"
    if friendship >= 50:
        return "Bliscy przyjaciele"
    if friendship >= 25:
        return "Przyjaciele"
    if friendship >= 10:
        return "Dobra znajomość"
    return "Nowa znajomość"

func _add_resident_dialogue_option(parent: VBoxContainer, caption: String, topic: String) -> void:
    var option := Button.new()
    option.text = caption
    option.custom_minimum_size.y = 40
    option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    option.pressed.connect(_on_resident_dialogue_option.bind(topic))
    parent.add_child(option)

func _on_resident_dialogue_option(topic: String) -> void:
    if dialogue_resident_id.is_empty() or not is_instance_valid(dialogue_body):
        return
    if topic == "quest":
        var target_id := dialogue_resident_id
        _close_resident_dialogue()
        _handle_animal_quest(target_id)
        return
    if topic == "promise_visit":
        var promise_result: Dictionary = ResidentSocial.make_visit_promise(dialogue_resident_id)
        dialogue_body.text = str(promise_result.get("message", ""))
        _populate_resident_dialogue_options(GameState.resident_memories.get(dialogue_resident_id, {}))
        return
    var profile: Dictionary = animal_profiles.get(dialogue_resident_id, {})
    var memory: Dictionary = GameState.resident_memories.get(dialogue_resident_id, {})
    var response_topic := topic
    var relationship_note := ""
    if topic.begins_with("social:"):
        response_topic = topic.trim_prefix("social:")
        var result: Dictionary = ResidentSocial.apply_dialogue_choice(dialogue_resident_id, response_topic)
        memory = result.get("memory", memory)
        var delta := int(result.get("delta", 0))
        if delta == 0:
            relationship_note = "\n\nTen temat był już dziś poruszany. Spróbuj innej rozmowy."
        else:
            relationship_note = "\n\nPrzyjaźń: +" + str(delta) + " · " + _get_friendship_stage(int(result.get("friendship", 0)))
        if is_instance_valid(dialogue_heading):
            dialogue_heading.text = str(profile.get("name", "Mieszkaniec")) + "  ·  " + _get_friendship_stage(int(result.get("friendship", 0)))
        _populate_resident_dialogue_options(memory)
    dialogue_body.text = RESIDENT_DIALOGUE_MANAGER.get_response(response_topic, profile, memory, _get_resident_activity(dialogue_resident_id)) + relationship_note

func _close_resident_dialogue() -> void:
    var old_overlay := dialogue_overlay
    dialogue_overlay = null
    dialogue_body = null
    dialogue_heading = null
    dialogue_options_column = null
    dialogue_resident_id = ""
    if is_instance_valid(old_overlay):
        old_overlay.queue_free()
    get_tree().paused = false

func _handle_animal_quest(cid: String) -> void:
    NeedsManager.record_activity("conversation:" + cid)
    var profile: Dictionary = animal_profiles.get(cid, {})
    var resident_name := str(profile.get("name", "Mieszkaniec"))
    var occupation := str(profile.get("occupation", "mieszkaniec"))
    var activity_label := "odpoczywam"
    for npc in get_tree().get_nodes_in_group("animal_npcs"):
        if str(npc.get_meta("resident_id", "")) == cid:
            match str(npc.get_meta("daily_activity", "morning")):
                "work":
                    activity_label = "jestem w pracy"
                "break":
                    activity_label = "mam przerwę"
                "social":
                    activity_label = "spotykam się z sąsiadami"
                "morning":
                    activity_label = "zaczynam dzień"
                _:
                    activity_label = "odpoczywam"
            break
    var memory := ResidentSocial.record_rudi_meeting(cid)
    var personality_label := str(profile.get("personality_label", "Spokojny"))
    var community_event: Dictionary = {}
    for npc in get_tree().get_nodes_in_group("animal_npcs"):
        if str(npc.get_meta("resident_id", "")) == cid:
            community_event = npc.get_meta("community_event", {})
            break
    var event_text := ""
    if not community_event.is_empty() and int(GameState.game_minute) % 1440 >= 17 * 60 and int(GameState.game_minute) % 1440 < 19 * 60:
        event_text = " Dziś odbywa się wydarzenie: " + str(community_event.get("name", "spotkanie mieszkańców")) + ". "
    var greeting := resident_name + " (" + occupation.to_lower() + ", " + personality_label.to_lower() + "): " + ResidentSocial.get_rudi_dialogue(profile) + " Właśnie " + activity_label + ". " + event_text
    var story_task: Dictionary = ResidentSocial.get_story_task(profile)
    var story_hint := " Moja osobista prośba: " + str(story_task.get("description", "Poznajmy się lepiej."))
    var quest := GameState.get_daily_quest(cid)
    if quest.is_empty():
        _show_message(greeting + "Poznaliśmy się już " + str(memory.get("meetings", 1)) + " razy. " + str(story_task.get("title", "Mam dla ciebie zadanie")) + ": " + str(story_task.get("description", "Poznajmy się lepiej.")))
        return
    var status := str(quest.get("status", "available"))
    if status == "completed":
        var friendship := int(memory.get("friendship", 0))
        var thanks := "Dziękuję za dzisiejszą pomoc! Wróć jutro po nowe zadanie."
        if friendship >= 30:
            thanks = "Dobrze mieć takiego przyjaciela! " + thanks
        _show_message(greeting + thanks)
    elif status == "available":
        GameState.set_daily_quest_status(cid, "started")
        if str(quest.get("target_building_kit", "")).is_empty():
            _spawn_daily_pickup(cid)
        var mission_text := str(quest.get("description", ""))
        mission_text = mission_text.replace("{name}", resident_name).replace("{job}", occupation.to_lower())
        if not mission_text.contains("Jako "):
            mission_text = "Jako " + occupation.to_lower() + " potrzebuję: " + str(quest.get("item", "pomocy")) + ". " + mission_text
        if not str(quest.get("target_building_kit", "")).is_empty():
            mission_text += " Po postawieniu właściwego budynku wróć do mnie, aby odebrać podziękowanie."
        _show_message(greeting + str(quest.get("title", "Zadanie")) + ": " + mission_text + story_hint)
    elif bool(quest.get("collected", false)):
        GameState.set_daily_quest_status(cid, "completed")
        CharacterProgressionManager.record_profession_work(cid, 5, "daily_quest:" + GameState.daily_quest_date + ":" + cid)
        StatsManager.record_mission_completed("daily_quest:" + GameState.daily_quest_date + ":" + cid, "daily")
        _show_message(greeting + "Świetnie! Zadanie wykonane. Dziękuję za pomoc!")
    else:
        if str(quest.get("target_building_kit", "")).is_empty():
            _spawn_daily_pickup(cid)
        var followup_text := str(quest.get("description", ""))
        followup_text = followup_text.replace("{name}", resident_name).replace("{job}", occupation.to_lower())
        if not followup_text.contains("Jako "):
            followup_text = "Jako " + occupation.to_lower() + " potrzebuję: " + str(quest.get("item", "pomocy")) + ". " + followup_text
        var followup_suffix := " Przedmiot czeka przy moim stanowisku."
        if not str(quest.get("target_building_kit", "")).is_empty():
            followup_suffix = " Gdy postawisz wskazany budynek, wróć do mnie."
        _show_message(greeting + followup_text + followup_suffix + story_hint)
    _refresh_status()
    if is_instance_valid(journal_panel) and journal_panel.visible:
        _refresh_journal()

func _spawn_daily_pickup(cid: String) -> void:
    var quest := GameState.get_daily_quest(cid)
    if quest.is_empty() or bool(quest.get("collected", false)) or not animal_positions.has(cid):
        return
    for existing in get_tree().get_nodes_in_group("daily_pickups"):
        if str(existing.get_meta("resident_id", "")) == cid:
            return
    var pickup := Area2D.new()
    pickup.position = animal_positions[cid] + Vector2(62, 38)
    pickup.add_to_group("daily_pickups")
    pickup.set_meta("resident_id", cid)
    add_child(pickup)
    var token := Polygon2D.new()
    token.polygon = PackedVector2Array([Vector2(0,-10),Vector2(9,0),Vector2(0,10),Vector2(-9,0)])
    token.color = Color("#f4d35e")
    pickup.add_child(token)
    var label := Label.new()
    label.text = str(quest.get("item", "PRZEDMIOT"))
    label.position = Vector2(-42, 12)
    label.size = Vector2(84, 16)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size", 9)
    label.add_theme_color_override("font_color", Color("#ffffff"))
    label.add_theme_color_override("font_outline_color", Color("#26351f"))
    label.add_theme_constant_override("outline_size", 3)
    pickup.add_child(label)

func _collect_daily_item(cid: String) -> void:
    NeedsManager.record_activity("quest_item:" + cid)
    if GameState.collect_daily_quest_item(cid):
        for pickup in get_tree().get_nodes_in_group("daily_pickups"):
            if str(pickup.get_meta("resident_id", "")) == cid:
                pickup.queue_free()
        _show_message("Znaleziono przedmiot zadania. Wróć do mieszkańca po nagrodę.")
    _refresh_status()
    if is_instance_valid(journal_panel) and journal_panel.visible:
        _refresh_journal()

func _find_world_resource(resource_id: String) -> Node2D:
    for resource_node in get_tree().get_nodes_in_group("world_resources"):
        if str(resource_node.get_meta("resource_id", "")) == resource_id:
            return resource_node as Node2D
    return null

func _collect_world_resource(resource_id: String) -> void:
    var node := _find_world_resource(resource_id)
    if not is_instance_valid(node):
        return
    var required_tool := str(node.get_meta("required_tool", ""))
    if not required_tool.is_empty():
        if GameState.equipped_tool != required_tool:
            _show_message("Do tej pracy potrzebujesz wyposażonego narzędzia: " + _item_display_name(required_tool) + ".")
            return
        if GameState.get_tool_durability(required_tool) <= 0:
            _show_message("Narzędzie jest zużyte. Napraw je w plecaku.")
            return
    var item_id := str(node.get_meta("item_id", ""))
    var amount := int(node.get_meta("amount", 1))
    if item_id.is_empty() or not GameState.can_add_item(item_id, amount):
        _show_message("Brak miejsca w plecaku. Zrób miejsce przed zbiorem.")
        return
    if not required_tool.is_empty() and not GameState.consume_tool_use(required_tool):
        _show_message("Nie udało się użyć narzędzia. Sprawdź jego stan.")
        return
    if not GameState.add_item(item_id, amount):
        _show_message("Nie udało się dodać surowca do plecaka.")
        return

    var region_id := str(node.get_meta("region_id", ""))
    var region := GameState.get_region(region_id)
    var resources: Array = region.get("resources", [])
    for index in range(resources.size()):
        if str(resources[index].get("id", "")) == resource_id:
            resources[index]["collected"] = true
            break
    region["resources"] = resources
    GameState.save_region(region_id, region)
    var renderer := node.get_parent()
    if is_instance_valid(renderer):
        renderer.set("region_data", region)

    NeedsManager.record_activity("gather:" + item_id)
    var skill_id := "gathering"
    if required_tool == "axe":
        skill_id = "logging"
    elif required_tool == "pickaxe":
        skill_id = "mining"
    CharacterProgressionManager.add_skill_experience("rudi", skill_id, maxi(1, amount * 5))
    StatsManager.record_stat("resources_collected", amount)
    if item_id == "wood":
        StatsManager.record_stat("wood_collected", amount)
    if required_tool == "axe":
        StatsManager.record_stat("trees_felled", 1, "tree:" + region_id + ":" + resource_id)
    node.queue_free()
    _show_message("Zebrano: " + _item_display_name(item_id) + " × " + str(amount) + ".")
    _refresh_status()
    if is_instance_valid(inventory_panel) and inventory_panel.visible:
        _refresh_inventory()

func _legacy_nearest_interactable() -> String:
    if not is_instance_valid(player):
        return ""
    var resident_distance := player.global_position.distance_to(resident.global_position)
    var apple_distance := player.global_position.distance_to(apple.global_position) if is_instance_valid(apple) else 99999.0
    if resident_distance <= 65.0 and resident_distance <= apple_distance:
        return "resident"
    if apple_distance <= 65.0:
        return "apple"
    return ""

func _talk_to_resident() -> void:
    if is_instance_valid(dialogue_overlay):
        return
    NeedsManager.record_activity("conversation:myszka_tedi")
    StatsManager.record_stat("conversations", 1)
    var greeting := "Cześć Rudi! Co chciałbyś zrobić?"
    if not GameState.tedi_recruited:
        greeting = "Cześć! Jestem Myszka Tedi. Najpierw porozmawiajmy. Jeśli chcesz, możesz też przyjąć ode mnie zadanie."
    elif not GameState.tedi_quest.is_empty():
        greeting = "Miło Cię widzieć! Możemy porozmawiać, sprawdzić zadanie albo wydać komendę."
    else:
        greeting = "Miło Cię widzieć, Rudi! Jeśli masz ochotę, mam dla Ciebie nowe zadanie."
    _create_resident_dialogue("Myszka Tedi", greeting, "", {})
    _populate_tedi_dialogue_options()


func _populate_tedi_dialogue_options() -> void:
    if not is_instance_valid(dialogue_options_column):
        return
    for child in dialogue_options_column.get_children():
        child.queue_free()
    _add_tedi_dialogue_option("Porozmawiaj", "talk")
    if not GameState.tedi_quest.is_empty():
        _add_tedi_dialogue_option("Sprawdź zadanie", "check_quest")
    elif GameClock.is_time_trusted() and GameState.tedi_last_quest_period != GameClock.daily_period_key():
        _add_tedi_dialogue_option("Przyjmij misję", "accept_quest")
    if GameState.tedi_recruited:
        _add_tedi_dialogue_option("Wydaj komendę", "commands")


func _add_tedi_dialogue_option(caption: String, action: String) -> void:
    var option := Button.new()
    option.text = caption
    option.custom_minimum_size.y = 42
    option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    option.pressed.connect(_on_tedi_dialogue_choice.bind(action))
    dialogue_options_column.add_child(option)


func _on_tedi_dialogue_choice(action: String) -> void:
    if action == "talk":
        dialogue_body.text = "Lubię nasze wspólne wyprawy, Rudi! Gdy będziesz gotowy, możesz przyjąć ode mnie zadanie."
        _populate_tedi_dialogue_options()
    elif action == "accept_quest":
        _close_resident_dialogue()
        _handle_tedi_conversation()
    elif action == "check_quest":
        _close_resident_dialogue()
        if GameState.tedi_quest.is_empty():
            _show_message("Myszka Tedi: Nie masz teraz aktywnej misji. Jeśli chcesz, możesz przyjąć nową podczas rozmowy.")
        else:
            _handle_tedi_conversation()
    elif action == "commands":
        _show_tedi_command_options()
    elif action in ["follow", "stay", "come"]:
        _execute_tedi_command(action)
    elif action == "back":
        dialogue_body.text = "Cześć Rudi! Co chciałbyś zrobić?"
        _populate_tedi_dialogue_options()


func _show_tedi_command_options() -> void:
    if not is_instance_valid(dialogue_options_column) or not GameState.tedi_recruited:
        return
    dialogue_body.text = "Jaką komendę mam wykonać?"
    for child in dialogue_options_column.get_children():
        child.queue_free()
    _add_tedi_dialogue_option("Podążaj za mną", "follow")
    _add_tedi_dialogue_option("Zostań tutaj", "stay")
    _add_tedi_dialogue_option("Podejdź do mnie", "come")
    _add_tedi_dialogue_option("Wróć do rozmowy", "back")


func _execute_tedi_command(command: String) -> void:
    if not GameState.tedi_recruited or not is_instance_valid(resident):
        return
    match command:
        "follow":
            resident.configure(player)
            resident.command_follow()
            dialogue_body.text = "Jasne! Będę za Tobą podążać."
        "stay":
            resident.command_stay()
            dialogue_body.text = "Dobrze, poczekam tutaj."
        "come":
            resident.configure(player)
            resident.command_come()
            dialogue_body.text = "Już do Ciebie idę!"
    _populate_tedi_command_confirmation()


func _populate_tedi_command_confirmation() -> void:
    for child in dialogue_options_column.get_children():
        child.queue_free()
    _add_tedi_dialogue_option("Wydaj kolejną komendę", "commands")
    _add_tedi_dialogue_option("Wróć do rozmowy", "back")


func _handle_tedi_conversation() -> void:
    NeedsManager.record_activity("conversation:myszka_tedi")
    StatsManager.record_stat("conversations", 1)
    var quest: Dictionary = GameState.tedi_quest
    var current_period := GameClock.daily_period_key()
    if quest.is_empty():
        if GameState.tedi_last_quest_period == current_period:
            _show_message("Myszka Tedi: Na dziś to już wszystko. Wróć po kolejne zadanie po godzinie 12:00.")
            return
        if not GameClock.is_time_trusted():
            _show_message("Myszka Tedi: Zanim przydzielę nowe zadanie, musimy ponownie zsynchronizować zegar gry.")
            return
        var generated: Dictionary = {}
        var has_unknown_resident := false
        for known_candidate_id in animal_profiles.keys():
            var known_candidate_memory: Dictionary = GameState.resident_memories.get(str(known_candidate_id), {})
            if int(known_candidate_memory.get("meetings", 0)) <= 0:
                has_unknown_resident = true
                break
        var rng := RandomNumberGenerator.new()
        rng.randomize()
        if rng.randf() < 0.33 and has_unknown_resident:
            var friend_mission_number := GameState.tedi_friend_quests_completed
            var requested_friend_count := 1 if friend_mission_number == 0 else friend_mission_number + 2
            var available_friend_count := 0
            for candidate_id in animal_profiles.keys():
                var candidate_memory: Dictionary = GameState.resident_memories.get(str(candidate_id), {})
                if int(candidate_memory.get("meetings", 0)) <= 0:
                    available_friend_count += 1
            var target_friend_count := mini(requested_friend_count, available_friend_count)
            generated = {
                "id": "tedi_meet_friend_" + str(GameClock.now_unix()),
                "template_id": "tedi_meet_friend",
                "kind": "meet_friend",
                "title": "Poznaj " + str(target_friend_count) + (" nowego przyjaciela" if target_friend_count == 1 else " nowych przyjaciół"),
                "category": "Poznawanie mieszkańców",
                "description": "Odszukaj " + str(target_friend_count) + (" mieszkańca" if target_friend_count == 1 else " nowych mieszkańców") + ", których Rudi jeszcze nie zna, i porozmawiaj z nimi po raz pierwszy.",
                "target_count": target_friend_count,
                "discovered_resident_ids": [],
                "status": "started",
                "created_period": current_period,
                "progression_reward_id": "tedi_friend:" + str(GameClock.now_unix()) + ":" + str(GameState.tedi_quests_completed)
            }
        else:
            generated = QuestManager.generate_task({"category": "Pomoc Tedi", "exclude_template_id": GameState.tedi_last_template_id}, randi(), "myszka_tedi")
            if generated.is_empty():
                _show_message("Myszka Tedi: Na razie nie mam dla Ciebie zadania. Wróć później!")
                return
            var item_id := str(generated.get("target", "apple"))
            var item_data := ITEM_CATALOG.get_item(item_id)
            generated["item_id"] = item_id
            generated["required_amount"] = int(generated.get("amount", 1))
            generated["title"] = str(generated.get("title", "Nowe zadanie")).replace(item_id, str(item_data.get("name", item_id)))
            generated["kind"] = "collect_for_tedi"
            generated["status"] = "started"
            generated["collected"] = false
            generated["created_period"] = current_period
            generated["progression_reward_id"] = "tedi:" + str(GameClock.now_unix()) + ":" + str(GameState.tedi_quests_completed)
        GameState.tedi_last_quest_period = current_period
        GameState.tedi_quest = generated
        GameState.save_game()
        if str(generated.get("kind", "")) == "meet_friend":
            _show_message("Myszka Tedi: Mam dla Ciebie wyjątkowe zadanie! " + str(generated["description"]) + " Postęp: 0/" + str(generated.get("target_count", 1)) + ". Jedyna nagroda: 50 XP.")
        else:
            _spawn_tedi_pickup()
            _show_message("Myszka Tedi: Mam dla Ciebie zadanie! " + str(generated["title"]) + ". Znajdź przygotowaną paczkę w okolicy i wróć do mnie.")
    elif str(quest.get("kind", "")) == "meet_friend":
        var friend_progress: Array = quest.get("discovered_resident_ids", [])
        _show_message("Myszka Tedi: " + str(quest.get("description", "Poznaj nowych mieszkańców.")) + " Postęp: " + str(friend_progress.size()) + "/" + str(quest.get("target_count", 1)) + ". Jedyna nagroda: 50 XP.")
    elif bool(quest.get("collected", false)):
        GameState.tedi_last_template_id = str(quest.get("template_id", ""))
        GameState.tedi_quest.clear()
        GameState.tedi_last_quest_period = GameClock.daily_period_key()
        GameState.tedi_quests_completed += 1
        _recruit_tedi()
        StatsManager.record_mission_completed(str(quest.get("progression_reward_id", "tedi_quest:" + str(GameState.tedi_quests_completed))), "tedi")
        CharacterProgressionManager.award_experience(25, str(quest.get("progression_reward_id", "tedi_quest:" + str(GameState.tedi_quests_completed))))
        CharacterProgressionManager.add_skill_experience("rudi", "communication", 5)
        var reward_text := "Zadanie wykonane! Tedi jest bardzo wdzięczna."
        if GameState.can_add_item("apple"):
            GameState.add_item("apple")
            reward_text += " W nagrodę otrzymujesz jabłko."
        GameState.save_game()
        _show_message("Myszka Tedi: Wspaniale! " + reward_text + " Kolejne zadanie będzie dostępne po 12:00.")
    else:
        if str(quest.get("kind", "")) == "collect_for_tedi":
            _spawn_tedi_pickup()
            _show_message("Myszka Tedi: Twoje zadanie nadal czeka. Znajdź przedmiot w okolicy i wróć do mnie.")
        else:
            _show_message("Myszka Tedi: Twoje zadanie nadal czeka. Wykonaj je, a potem wróć do mnie.")
    _refresh_status()
    if is_instance_valid(journal_panel) and journal_panel.visible:
        _refresh_journal()

func _spawn_tedi_pickup() -> void:
    var quest: Dictionary = GameState.tedi_quest
    if quest.is_empty() or bool(quest.get("collected", false)) or str(quest.get("kind", "")) != "collect_for_tedi":
        return
    for existing in get_tree().get_nodes_in_group("tedi_pickups"):
        return
    var pickup := Area2D.new()
    pickup.name = "TediQuestPickup"
    var saved_position: Variant = quest.get("pickup_position", null)
    if typeof(saved_position) == TYPE_DICTIONARY and saved_position.has("x") and saved_position.has("y"):
        pickup.position = Vector2(float(saved_position.x), float(saved_position.y))
    else:
        var rng := RandomNumberGenerator.new()
        rng.randomize()
        var angle := rng.randf_range(0.0, TAU)
        var distance := rng.randf_range(500.0, 900.0)
        pickup.position = resident.position + Vector2(cos(angle), sin(angle)) * distance
        quest["pickup_position"] = {"x": pickup.position.x, "y": pickup.position.y}
        GameState.tedi_quest = quest
        GameState.save_game()
    pickup.add_to_group("tedi_pickups")
    add_child(pickup)
    var token := Polygon2D.new()
    token.polygon = PackedVector2Array([Vector2(0,-12),Vector2(11,0),Vector2(0,12),Vector2(-11,0)])
    token.color = Color("#f4d35e")
    pickup.add_child(token)
    var item_data := ITEM_CATALOG.get_item(str(quest.get("item_id", "apple")))
    var label := Label.new()
    label.text = str(quest.get("required_amount", 1)) + " × " + str(item_data.get("name", "przedmiot"))
    label.position = Vector2(-54, 14)
    label.size = Vector2(108, 18)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size", 10)
    label.add_theme_color_override("font_color", Color("#ffffff"))
    label.add_theme_color_override("font_outline_color", Color("#26351f"))
    label.add_theme_constant_override("outline_size", 3)
    pickup.add_child(label)

func _collect_tedi_item() -> void:
    var quest: Dictionary = GameState.tedi_quest
    if quest.is_empty() or bool(quest.get("collected", false)):
        return
    quest["collected"] = true
    GameState.tedi_quest = quest
    GameState.save_game()
    for pickup in get_tree().get_nodes_in_group("tedi_pickups"):
        pickup.queue_free()
    NeedsManager.record_activity("quest_item:tedi")
    _show_message("Odebrano paczkę dla Tedi. Wróć do niej, aby zakończyć zadanie i odebrać nagrodę.")
    _refresh_status()
    if is_instance_valid(journal_panel) and journal_panel.visible:
        _refresh_journal()
func _collect_apple() -> void:
    NeedsManager.record_activity("gather:apple")
    if not is_instance_valid(apple):
        _show_message("Jabłko zostało już zebrane.")
        return
    if not GameState.add_item("apple"):
        _show_message("Plecak jest pełny albo stos jabłek osiągnął limit 99.")
        return
    apple.queue_free()
    apple = null
    GameState.save_game()
    _show_message("Zebrano jabłko i dodano je do plecaka.")
    _refresh_status()

func _refresh_status() -> void:
    var quest_count := GameState.daily_quests.size() + (1 if not GameState.tedi_quest.is_empty() else 0)
    status_label.text = "Jabłka: " + str(GameState.apples) + "    |    Plecak: " + str(GameState.get_inventory_count()) + "/" + str(GameState.get_inventory_capacity()) + "    |    Zadania: " + str(quest_count)
    if is_instance_valid(time_label):
        time_label.text = "Godzina: " + GameState.get_time_text()
    if is_instance_valid(clock_hud_label):
        clock_hud_label.text = GameState.get_time_text()
    if is_instance_valid(fatigue_bar):
        fatigue_bar.value = GameState.get_fatigue()
        fatigue_bar.tooltip_text = "Zmęczenie rośnie podczas aktywności. Sen i odpoczynek je zmniejszają."
    if is_instance_valid(calories_bar):
        calories_bar.value = NeedsManager.get_calories()
        calories_bar.tooltip_text = "Energia: %d kcal. Wartość zmienia się wraz z upływem czasu i jedzeniem." % int(NeedsManager.get_calories())
        satiety_bar.value = NeedsManager.get_satiety()
        satiety_bar.tooltip_text = "Sytość zależy od wielkości i rodzaju posiłku."
        hydration_bar.value = NeedsManager.get_hydration()
        hydration_bar.tooltip_text = "Nawodnienie uzupełnia woda i płyny w jedzeniu."
        boredom_bar.value = NeedsManager.get_boredom()
        boredom_bar.tooltip_text = "Powtarzanie tych samych czynności zwiększa nudę; różnorodność ją zmniejsza."
    if is_instance_valid(inventory_panel) and inventory_panel.visible:
        _refresh_inventory()
    if is_instance_valid(crafting_panel) and crafting_panel.visible:
        _refresh_crafting()
    if is_instance_valid(item_book_panel) and item_book_panel.visible:
        _refresh_item_book()

func _on_rudi_slept(night_time: bool) -> void:
    if not night_time:
        _show_message("Nastał poranek. Rudi obudził się po nocnym odpoczynku.")

func _on_night_event(message: String) -> void:
    _show_message(message)

func _on_bedtime_reminder(level: int) -> void:
    if level == 1:
        _show_message("Robi się późno. Może czas powoli wracać do domu?")
    elif level == 2:
        _show_message("Jest już późno. Rudi, pora pomyśleć o odpoczynku.")

func _show_message(text: String) -> void:
    message_label.text = text

func _on_save_pressed() -> void:
    if GameState.save_game():
        _show_message("Postęp zapisany na tym urządzeniu.")

func _on_reset_pressed() -> void:
    GameState.reset_demo()
    get_tree().reload_current_scene()


func _unhandled_key_input(event: InputEvent) -> void:
    if not event is InputEventKey:
        return
    var key_event := event as InputEventKey
    if not key_event.pressed or key_event.echo or key_event.keycode != KEY_ESCAPE:
        return
    if is_instance_valid(journal_panel) and journal_panel.visible:
        journal_panel.hide()
    elif is_instance_valid(map_panel) and map_panel.visible:
        map_panel.hide()
    elif is_instance_valid(inventory_panel) and inventory_panel.visible:
        inventory_panel.hide()
    elif is_instance_valid(item_book_panel) and item_book_panel.visible:
        item_book_panel.hide()
    elif is_instance_valid(crafting_panel) and crafting_panel.visible:
        crafting_panel.hide()
    else:
        return
    get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_GO_BACK_REQUEST:
        if _pause_menu_open:
            _close_pause_menu()
        else:
            _open_pause_menu()


func _build_pause_menu(layer: CanvasLayer) -> void:
    var menu_button := Button.new()
    menu_button.text = "☰"
    menu_button.tooltip_text = "Otwórz menu"
    menu_button.position = Vector2(0, 12)
    menu_button.anchor_left = 1.0
    menu_button.anchor_right = 1.0
    menu_button.offset_left = -62
    menu_button.offset_right = -12
    menu_button.offset_top = 12
    menu_button.offset_bottom = 58
    menu_button.custom_minimum_size = Vector2(50, 46)
    menu_button.z_index = 20
    menu_button.pressed.connect(_open_pause_menu)
    layer.add_child(menu_button)

    pause_menu_overlay = ColorRect.new()
    pause_menu_overlay.name = "PauseMenuOverlay"
    pause_menu_overlay.color = Color(0.02, 0.035, 0.025, 0.78)
    pause_menu_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    pause_menu_overlay.visible = false
    pause_menu_overlay.z_index = 30
    layer.add_child(pause_menu_overlay)

    pause_menu_panel = PanelContainer.new()
    pause_menu_panel.set_anchors_preset(Control.PRESET_CENTER)
    pause_menu_panel.offset_left = -205
    pause_menu_panel.offset_top = -275
    pause_menu_panel.offset_right = 205
    pause_menu_panel.offset_bottom = 275
    pause_menu_panel.custom_minimum_size = Vector2(410, 550)
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#f4eddd")
    style.border_color = Color("#80613d")
    style.set_border_width_all(3)
    style.set_corner_radius_all(14)
    style.content_margin_left = 18
    style.content_margin_right = 18
    style.content_margin_top = 16
    style.content_margin_bottom = 16
    pause_menu_panel.add_theme_stylebox_override("panel", style)
    pause_menu_overlay.add_child(pause_menu_panel)

    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 8)
    pause_menu_panel.add_child(column)

    var heading := Label.new()
    heading.text = "MENU GRY"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 25)
    heading.add_theme_color_override("font_color", Color("#68472d"))
    column.add_child(heading)

    _add_menu_entry(column, "Dziennik zadań", _open_journal_from_menu)
    _add_menu_entry(column, "Księga przedmiotów", _open_item_book_from_menu)
    _add_menu_entry(column, "Plecak", _open_inventory_from_menu)
    _add_menu_entry(column, "Mapa świata", _open_map_from_menu)
    _add_menu_entry(column, "Karta Rudiego", _open_character_card_from_menu)
    _add_menu_entry(column, "Statystyki", _open_statistics_from_menu)

    var save_button := Button.new()
    save_button.text = "Zapisz grę"
    save_button.custom_minimum_size.y = 40
    save_button.pressed.connect(_save_from_pause_menu)
    column.add_child(save_button)

    var resume_button := Button.new()
    resume_button.text = "Wróć do gry"
    resume_button.custom_minimum_size.y = 40
    resume_button.pressed.connect(_close_pause_menu)
    column.add_child(resume_button)

    var exit_button := Button.new()
    exit_button.text = "Zapisz i wyjdź z gry"
    exit_button.custom_minimum_size.y = 42
    exit_button.pressed.connect(_save_and_exit)
    column.add_child(exit_button)

    pause_menu_message = Label.new()
    pause_menu_message.text = "Postęp zapisuje się na tym urządzeniu."
    pause_menu_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    pause_menu_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    pause_menu_message.add_theme_font_size_override("font_size", 12)
    pause_menu_message.add_theme_color_override("font_color", Color("#6f6658"))
    column.add_child(pause_menu_message)


func _add_menu_entry(parent: VBoxContainer, caption: String, callback: Callable) -> void:
    var entry := Button.new()
    entry.text = caption
    entry.custom_minimum_size.y = 40
    entry.pressed.connect(callback)
    parent.add_child(entry)


func _open_journal_from_menu() -> void:
    _close_pause_menu()
    _toggle_journal()


func _open_item_book_from_menu() -> void:
    _close_pause_menu()
    _toggle_item_book()


func _open_inventory_from_menu() -> void:
    _close_pause_menu()
    _toggle_inventory()


func _open_map_from_menu() -> void:
    _close_pause_menu()
    _toggle_map()

func _open_statistics_from_menu() -> void:
    _close_pause_menu()
    _open_statistics()

func _open_statistics() -> void:
    if is_instance_valid(statistics_overlay):
        statistics_overlay.queue_free()
    statistics_overlay = ColorRect.new()
    statistics_overlay.name = "StatisticsOverlay"
    statistics_overlay.color = Color(0.02, 0.035, 0.025, 0.82)
    statistics_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    statistics_overlay.z_index = 50
    interface_layer.add_child(statistics_overlay)
    statistics_panel = PanelContainer.new()
    statistics_panel.set_anchors_preset(Control.PRESET_CENTER)
    statistics_panel.offset_left = -360
    statistics_panel.offset_top = -245
    statistics_panel.offset_right = 360
    statistics_panel.offset_bottom = 245
    statistics_panel.custom_minimum_size = Vector2(720, 490)
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#f4eddd")
    style.border_color = Color("#80613d")
    style.set_border_width_all(3)
    style.set_corner_radius_all(14)
    statistics_panel.add_theme_stylebox_override("panel", style)
    statistics_overlay.add_child(statistics_panel)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 8)
    statistics_panel.add_child(column)
    var header := HBoxContainer.new()
    column.add_child(header)
    var title := Label.new()
    title.text = "KRONIKA RUDIEGO — STATYSTYKI OD POCZĄTKU GRY"
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.add_theme_font_size_override("font_size", 18)
    title.add_theme_color_override("font_color", Color("#68472d"))
    header.add_child(title)
    var close := Button.new()
    close.text = "Zamknij"
    close.pressed.connect(_close_statistics)
    header.add_child(close)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    column.add_child(scroll)
    var stats_column := VBoxContainer.new()
    stats_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    stats_column.add_theme_constant_override("separation", 10)
    scroll.add_child(stats_column)
    var sections: Dictionary = StatsManager.get_sections()
    for category in sections:
        var category_label := Label.new()
        category_label.text = str(category).to_upper()
        category_label.add_theme_font_size_override("font_size", 16)
        category_label.add_theme_color_override("font_color", Color("#805b35"))
        stats_column.add_child(category_label)
        var grid := GridContainer.new()
        grid.columns = 2
        grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        stats_column.add_child(grid)
        for entry in sections[category]:
            var stat_label := Label.new()
            stat_label.text = str(entry.get("label", ""))
            stat_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            stat_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            grid.add_child(stat_label)
            var value_label := Label.new()
            value_label.text = str(entry.get("value", 0))
            value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
            value_label.custom_minimum_size.x = 90
            value_label.add_theme_color_override("font_color", Color("#426b43"))
            grid.add_child(value_label)
    var achievements_heading := Label.new()
    achievements_heading.text = "OSIĄGNIĘCIA I ODZNAKI"
    achievements_heading.add_theme_font_size_override("font_size", 16)
    achievements_heading.add_theme_color_override("font_color", Color("#805b35"))
    stats_column.add_child(achievements_heading)
    for achievement in StatsManager.get_achievements():
        var achievement_label := Label.new()
        var achievement_state := "✓ " if bool(achievement.get("unlocked", false)) else "○ "
        achievement_label.text = achievement_state + str(achievement.get("title", "")) + " — " + str(achievement.get("description", "")) + " (" + str(achievement.get("progress", 0)) + "/" + str(achievement.get("target", 0)) + ")"
        achievement_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        if bool(achievement.get("unlocked", false)):
            achievement_label.add_theme_color_override("font_color", Color("#426b43"))
        stats_column.add_child(achievement_label)
    var recent_heading := Label.new()
    recent_heading.text = "OSTATNIE AKTYWNOŚCI"
    recent_heading.add_theme_font_size_override("font_size", 16)
    recent_heading.add_theme_color_override("font_color", Color("#805b35"))
    stats_column.add_child(recent_heading)
    if StatsManager.recent_events.is_empty():
        var empty_label := Label.new()
        empty_label.text = "Kronika dopiero zaczyna zapisywać przygody Rudiego."
        stats_column.add_child(empty_label)
    else:
        for event in StatsManager.recent_events.slice(0, 10):
            var event_label := Label.new()
            event_label.text = str(event.get("label", "Aktywność")) + "  +" + str(event.get("amount", 1))
            stats_column.add_child(event_label)

func _close_statistics() -> void:
    if is_instance_valid(statistics_overlay):
        statistics_overlay.queue_free()
    statistics_overlay = null
    statistics_panel = null

func _open_character_card_from_menu() -> void:
    _close_pause_menu()
    var character_card := get_node_or_null("CharacterCard")
    if character_card != null and character_card.has_method("open_card"):
        character_card.call("open_card")


func _open_pause_menu() -> void:
    if _pause_menu_open or not is_instance_valid(pause_menu_overlay):
        return
    _pause_menu_open = true
    pause_menu_overlay.visible = true
    get_tree().paused = true
    pause_menu_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
    pause_menu_panel.process_mode = Node.PROCESS_MODE_ALWAYS
    pause_menu_message.text = "Postęp zapisuje się na tym urządzeniu."


func _close_pause_menu() -> void:
    if not _pause_menu_open:
        return
    _pause_menu_open = false
    pause_menu_overlay.visible = false
    get_tree().paused = false


func _save_from_pause_menu() -> void:
    var saved := GameState.save_game()
    NeedsManager.call("_save_needs")
    if saved:
        pause_menu_message.text = "Gra została zapisana."
    else:
        pause_menu_message.text = "Nie udało się zapisać gry. Spróbuj ponownie."


func _save_and_exit() -> void:
    var saved := GameState.save_game()
    NeedsManager.call("_save_needs")
    if not saved:
        pause_menu_message.text = "Nie udało się zapisać gry. Pozostajesz w grze."
        return
    if OS.has_feature("web"):
        pause_menu_message.text = "Postęp zapisany. Możesz teraz bezpiecznie zamknąć kartę przeglądarki."
    else:
        get_tree().paused = false
        get_tree().quit()