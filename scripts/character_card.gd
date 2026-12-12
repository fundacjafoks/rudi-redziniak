extends CanvasLayer
## Karta postaci Rudiego. Dane rozwoju są zapisywane lokalnie niezależnie od zapisu świata.

const CHARACTER_CATALOG = preload("res://scripts/character_catalog.gd")
const PROGRESS_PATH := "user://rudi_character_progress.json"
const SKILL_NAMES := ["Odkrywca", "Mędrzec", "Przyjaciel"]
const SKILL_DESCRIPTIONS := [
    "Odkrywanie regionów, znajdowanie przedmiotów i poznawanie świata.",
    "Wiedza o przyrodzie, historii, rzemiośle i otaczającym świecie.",
    "Rozmowy, pomaganie mieszkańcom i budowanie przyjaźni."
]

var total_experience := 0
var claimed_rewards: Array[String] = []
var skill_levels := {"Odkrywca": 0, "Mędrzec": 0, "Przyjaciel": 0}
var overlay: ColorRect
var card_panel: PanelContainer

func _ready() -> void:
    layer = 10
    _load_progress()
    _build_overlay()
    # Karta postaci ma być zawsze zamknięta po wejściu do świata.
    overlay.hide()
    if GameState.state_changed.is_connected(_on_game_state_changed) == false:
        GameState.state_changed.connect(_on_game_state_changed)
    _sync_quest_rewards()
    _save_progress()

func _build_overlay() -> void:
    overlay = ColorRect.new()
    overlay.name = "CharacterCardOverlay"
    overlay.color = Color(0.035, 0.055, 0.045, 0.82)
    overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay.visible = false
    add_child(overlay)

    card_panel = PanelContainer.new()
    card_panel.name = "CharacterCard"
    card_panel.set_anchors_preset(Control.PRESET_CENTER)
    card_panel.offset_left = -425
    card_panel.offset_top = -225
    card_panel.offset_right = 425
    card_panel.offset_bottom = 225
    card_panel.custom_minimum_size = Vector2(850, 450)
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color("#f4eddd")
    panel_style.border_color = Color("#80613d")
    panel_style.set_border_width_all(3)
    panel_style.set_corner_radius_all(14)
    panel_style.content_margin_left = 14
    panel_style.content_margin_right = 14
    panel_style.content_margin_top = 12
    panel_style.content_margin_bottom = 12
    card_panel.add_theme_stylebox_override("panel", panel_style)
    overlay.add_child(card_panel)

func _unhandled_key_input(event: InputEvent) -> void:
    if not event is InputEventKey:
        return
    var key_event := event as InputEventKey
    if key_event.pressed and not key_event.echo and key_event.keycode == KEY_ESCAPE and overlay.visible:
        _close_card()
        get_viewport().set_input_as_handled()


func open_card() -> void:
    overlay.visible = true
    _refresh_card()

func _close_card() -> void:
    overlay.visible = false

func _on_game_state_changed() -> void:
    _sync_quest_rewards()
    if overlay.visible:
        _refresh_card()

func _sync_quest_rewards() -> void:
    var date_key := str(GameState.daily_quest_date)
    for character_id in GameState.daily_quests:
        var quest: Dictionary = GameState.daily_quests[character_id]
        if str(quest.get("status", "")) != "completed":
            continue
        var reward_id := date_key + ":" + str(character_id)
        if reward_id not in claimed_rewards:
            claimed_rewards.append(reward_id)
            total_experience += 25
    if GameState.jagoda_quest_completed and "legacy:myszka_tedi" not in claimed_rewards:
        claimed_rewards.append("legacy:myszka_tedi")
        total_experience += 25
    _save_progress()

const FIRST_LEVEL_XP_COST := 100
const LEVEL_XP_MULTIPLIER := 3

func _get_level_progress() -> Dictionary:
    var remaining_xp := total_experience
    var current_level := 1
    var next_level_cost := FIRST_LEVEL_XP_COST
    while remaining_xp >= next_level_cost:
        remaining_xp -= next_level_cost
        current_level += 1
        next_level_cost *= LEVEL_XP_MULTIPLIER
    return {
        "level": current_level,
        "current_xp": remaining_xp,
        "required_xp": next_level_cost
    }

func _get_level() -> int:
    return int(_get_level_progress()["level"])

func _get_available_skill_points() -> int:
    var earned := int((_get_level() - 1) / 3)
    var spent := 0
    for value in skill_levels.values():
        spent += int(value)
    return maxi(0, earned - spent)

func _save_progress() -> void:
    var file := FileAccess.open(PROGRESS_PATH, FileAccess.WRITE)
    if file == null:
        return
    file.store_string(JSON.stringify({
        "version": 1,
        "total_experience": total_experience,
        "claimed_rewards": claimed_rewards,
        "skill_levels": skill_levels
    }))

func _load_progress() -> void:
    if not FileAccess.file_exists(PROGRESS_PATH):
        return
    var file := FileAccess.open(PROGRESS_PATH, FileAccess.READ)
    if file == null:
        return
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    if typeof(parsed) != TYPE_DICTIONARY:
        return
    total_experience = maxi(0, int(parsed.get("total_experience", 0)))
    claimed_rewards.clear()
    for reward_id in parsed.get("claimed_rewards", []):
        claimed_rewards.append(str(reward_id))
    var loaded_skills: Dictionary = parsed.get("skill_levels", {})
    for skill_name in SKILL_NAMES:
        skill_levels[skill_name] = maxi(0, int(loaded_skills.get(skill_name, 0)))

func _refresh_card() -> void:
    if not is_instance_valid(card_panel):
        return
    for child in card_panel.get_children():
        child.queue_free()
    var root := VBoxContainer.new()
    root.add_theme_constant_override("separation", 8)
    card_panel.add_child(root)

    var header := HBoxContainer.new()
    root.add_child(header)
    var heading := Label.new()
    heading.text = "KARTA POSTACI"
    heading.add_theme_font_size_override("font_size", 24)
    heading.add_theme_color_override("font_color", Color("#68472d"))
    heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(heading)
    var close_button := Button.new()
    close_button.text = "✕"
    close_button.tooltip_text = "Zamknij kartę (Esc)"
    close_button.pressed.connect(_close_card)
    header.add_child(close_button)

    var body := HBoxContainer.new()
    body.size_flags_vertical = Control.SIZE_EXPAND_FILL
    body.add_theme_constant_override("separation", 14)
    root.add_child(body)
    _build_portrait_column(body)
    var tabs := TabContainer.new()
    tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
    body.add_child(tabs)
    _build_profile_tab(tabs)
    _build_stats_tab(tabs)
    _build_skills_tab(tabs)
    _build_achievements_tab(tabs)
    _build_appearance_tab(tabs)

    var footer := Label.new()
    footer.text = "Rudi Rędziniak  •  Poziom %d  •  %d PD  •  ESC lub ✕ zamyka kartę" % [_get_level(), total_experience]
    footer.add_theme_font_size_override("font_size", 12)
    footer.add_theme_color_override("font_color", Color("#6f6658"))
    root.add_child(footer)

func _build_portrait_column(parent: HBoxContainer) -> void:
    var column := VBoxContainer.new()
    column.custom_minimum_size = Vector2(205, 0)
    column.add_theme_constant_override("separation", 8)
    parent.add_child(column)

    var portrait_frame := PanelContainer.new()
    portrait_frame.custom_minimum_size = Vector2(195, 260)
    var frame_style := StyleBoxFlat.new()
    frame_style.bg_color = Color("#d9e3c8")
    frame_style.border_color = Color("#92734b")
    frame_style.set_border_width_all(2)
    frame_style.set_corner_radius_all(10)
    portrait_frame.add_theme_stylebox_override("panel", frame_style)
    column.add_child(portrait_frame)
    var texture := CHARACTER_CATALOG.find_texture("lisek")
    if texture != null:
        var portrait := TextureRect.new()
        portrait.texture = texture
        portrait.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
        portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        portrait.custom_minimum_size = Vector2(185, 250)
        portrait_frame.add_child(portrait)
    else:
        var fallback := Label.new()
        fallback.text = "🦊\nRUDI"
        fallback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        fallback.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        fallback.add_theme_font_size_override("font_size", 34)
        portrait_frame.add_child(fallback)

    var name := Label.new()
    name.text = "Rudi Rędziniak"
    name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    name.add_theme_font_size_override("font_size", 19)
    name.add_theme_color_override("font_color", Color("#68472d"))
    column.add_child(name)
    var subtitle := Label.new()
    subtitle.text = "Lis  •  Bohater przygody"
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_font_size_override("font_size", 12)
    column.add_child(subtitle)
    var level := Label.new()
    level.text = "POZIOM %d" % _get_level()
    level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    level.add_theme_font_size_override("font_size", 17)
    level.add_theme_color_override("font_color", Color("#386b45"))
    column.add_child(level)
    var progress := _get_level_progress()
    var xp_bar := ProgressBar.new()
    xp_bar.min_value = 0
    xp_bar.max_value = int(progress["required_xp"])
    xp_bar.value = int(progress["current_xp"])
    xp_bar.show_percentage = false
    xp_bar.custom_minimum_size = Vector2(185, 16)
    xp_bar.tooltip_text = "Doświadczenie do następnego poziomu"
    column.add_child(xp_bar)
    var xp_text := Label.new()
    xp_text.text = "%s / %s PD do kolejnego poziomu" % [str(progress["current_xp"]), str(progress["required_xp"])]
    xp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    xp_text.add_theme_font_size_override("font_size", 11)
    column.add_child(xp_text)

func _build_profile_tab(tabs: TabContainer) -> void:
    var page := VBoxContainer.new()
    page.name = "Profil"
    page.add_theme_constant_override("separation", 10)
    tabs.add_child(page)
    _add_page_heading(page, "Profil Rudiego")
    _add_info_row(page, "Imię", "Rudi Rędziniak")
    _add_info_row(page, "Gatunek", "Lis")
    _add_info_row(page, "Rola", "Odkrywca i przyjaciel mieszkańców")
    _add_info_row(page, "Poziom", str(_get_level()))
    _add_info_row(page, "Doświadczenie", "%d PD" % total_experience)
    _add_info_row(page, "Punkty umiejętności", str(_get_available_skill_points()))
    _add_info_row(page, "Plecak", "%d / %d miejsc  •  %d przedmiotów" % [GameState.get_inventory_count(), GameState.get_inventory_capacity(), GameState.get_item_total()])
    var note := Label.new()
    note.text = "Doświadczenie zdobywasz za ukończone zadania. Postęp i rozwój umiejętności zapisują się na urządzeniu."
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    note.add_theme_color_override("font_color", Color("#6f6658"))
    page.add_child(note)

func _build_stats_tab(tabs: TabContainer) -> void:
    var page := VBoxContainer.new()
    page.name = "Statystyki"
    page.add_theme_constant_override("separation", 8)
    tabs.add_child(page)
    _add_page_heading(page, "Samopoczucie i kondycja")
    _add_stat_bar(page, "Zmęczenie", GameState.get_fatigue(), 100.0, "Sen i odpoczynek pomagają odzyskać siły.")
    _add_stat_bar(page, "Energia", NeedsManager.get_calories(), 2400.0, "Energia pochodząca z pożywienia.")
    _add_stat_bar(page, "Sytość", NeedsManager.get_satiety(), 100.0, "Zależy od rodzaju i wielkości posiłku.")
    _add_stat_bar(page, "Nawodnienie", NeedsManager.get_hydration(), 100.0, "Wodę uzupełniają napoje i część pożywienia.")
    _add_stat_bar(page, "Nuda", NeedsManager.get_boredom(), 100.0, "Różnorodne zajęcia i odkrywanie świata zmniejszają nudę.")
    var clock := Label.new()
    clock.text = "Czas w świecie: %s" % GameState.get_time_text()
    page.add_child(clock)

func _build_skills_tab(tabs: TabContainer) -> void:
    var page := VBoxContainer.new()
    page.name = "Umiejętności"
    page.add_theme_constant_override("separation", 8)
    tabs.add_child(page)
    _add_page_heading(page, "Trzy drogi rozwoju")
    var points := Label.new()
    points.text = "Dostępne punkty: %d  •  Nowy punkt co 3 poziomy" % _get_available_skill_points()
    page.add_child(points)
    for skill_name in SKILL_NAMES:
        var row := HBoxContainer.new()
        page.add_child(row)
        var description := VBoxContainer.new()
        description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(description)
        var title := Label.new()
        title.text = "%s  •  poziom %d" % [skill_name, int(skill_levels[skill_name])]
        title.add_theme_font_size_override("font_size", 16)
        description.add_child(title)
        var detail := Label.new()
        detail.text = SKILL_DESCRIPTIONS[SKILL_NAMES.find(skill_name)]
        detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        detail.add_theme_font_size_override("font_size", 11)
        detail.add_theme_color_override("font_color", Color("#6f6658"))
        description.add_child(detail)
        var spend := Button.new()
        spend.text = "Rozwiń"
        spend.disabled = _get_available_skill_points() <= 0
        spend.pressed.connect(_upgrade_skill.bind(skill_name))
        row.add_child(spend)
        page.add_child(HSeparator.new())

func _upgrade_skill(skill_name: String) -> void:
    if skill_name not in SKILL_NAMES or _get_available_skill_points() <= 0:
        return
    skill_levels[skill_name] = int(skill_levels[skill_name]) + 1
    _save_progress()
    _refresh_card()

func _build_achievements_tab(tabs: TabContainer) -> void:
    var page := VBoxContainer.new()
    page.name = "Osiągnięcia"
    page.add_theme_constant_override("separation", 10)
    tabs.add_child(page)
    _add_page_heading(page, "Przygody i odkrycia")
    var completed := 0
    for quest in GameState.daily_quests.values():
        if str(quest.get("status", "")) == "completed":
            completed += 1
    _add_info_row(page, "Ukończone zadania dzisiaj", str(completed))
    _add_info_row(page, "Poznane przedmioty", str(GameState.get_discovered_item_ids().size()))
    _add_info_row(page, "Odkryte regiony", str(GameState.world_regions.size()))
    _add_info_row(page, "Zdobyte doświadczenie", "%d PD" % total_experience)
    var hint := Label.new()
    hint.text = "Każde ukończone zadanie daje 25 PD. Z czasem ta kronika będzie obejmować także osiągnięcia, znajomości i ważne odkrycia."
    hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hint.add_theme_color_override("font_color", Color("#6f6658"))
    page.add_child(hint)

func _build_appearance_tab(tabs: TabContainer) -> void:
    var page := VBoxContainer.new()
    page.name = "Wygląd"
    page.add_theme_constant_override("separation", 10)
    tabs.add_child(page)
    _add_page_heading(page, "Wygląd i wyposażenie")
    _add_info_row(page, "Postać", "Lisek – podstawowy wygląd")
    _add_info_row(page, "Strój", "Domyślny")
    _add_info_row(page, "Dodatki", "Brak")
    _add_info_row(page, "Wyposażenie", "Przedmioty przechowywane w plecaku")
    var note := Label.new()
    note.text = "Szafa, stroje, dodatki i widoczne wyposażenie zostaną podłączone do tej zakładki w kolejnych etapach."
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    note.add_theme_color_override("font_color", Color("#6f6658"))
    page.add_child(note)

func _add_page_heading(parent: VBoxContainer, caption: String) -> void:
    var heading := Label.new()
    heading.text = caption
    heading.add_theme_font_size_override("font_size", 20)
    heading.add_theme_color_override("font_color", Color("#68472d"))
    parent.add_child(heading)
    parent.add_child(HSeparator.new())

func _add_info_row(parent: VBoxContainer, caption: String, value: String) -> void:
    var row := HBoxContainer.new()
    parent.add_child(row)
    var left := Label.new()
    left.text = caption
    left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(left)
    var right := Label.new()
    right.text = value
    right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    right.add_theme_color_override("font_color", Color("#386b45"))
    row.add_child(right)

func _add_stat_bar(parent: VBoxContainer, caption: String, value: float, maximum: float, hint: String) -> void:
    var group := VBoxContainer.new()
    group.add_theme_constant_override("separation", 2)
    parent.add_child(group)
    var row := HBoxContainer.new()
    group.add_child(row)
    var name := Label.new()
    name.text = caption
    name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(name)
    var number := Label.new()
    number.text = "%d / %d" % [int(value), int(maximum)]
    row.add_child(number)
    var bar := ProgressBar.new()
    bar.min_value = 0.0
    bar.max_value = maximum
    bar.value = clampf(value, 0.0, maximum)
    bar.show_percentage = false
    bar.custom_minimum_size = Vector2(0, 15)
    group.add_child(bar)
    var help := Label.new()
    help.text = hint
    help.add_theme_font_size_override("font_size", 10)
    help.add_theme_color_override("font_color", Color("#777064"))
    group.add_child(help)
