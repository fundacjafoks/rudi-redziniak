extends CanvasLayer
## Karta postaci Rudiego. Dane rozwoju są zapisywane lokalnie niezależnie od zapisu świata.

const CHARACTER_CATALOG = preload("res://scripts/character_catalog.gd")
var overlay: ColorRect
var card_panel: PanelContainer

func _ready() -> void:
    layer = 10
    _build_overlay()
    # Karta postaci ma być zawsze zamknięta po wejściu do świata.
    overlay.hide()
    if GameState.state_changed.is_connected(_on_game_state_changed) == false:
        GameState.state_changed.connect(_on_game_state_changed)
    if CharacterProgressionManager.progression_changed.is_connected(_on_progression_changed) == false:
        CharacterProgressionManager.progression_changed.connect(_on_progression_changed)
    _sync_quest_rewards()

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

func _on_progression_changed(_character_id: String) -> void:
    if overlay.visible:
        _refresh_card()

func _sync_quest_rewards() -> void:
    var date_key := str(GameState.daily_quest_date)
    for character_id in GameState.daily_quests:
        var quest: Dictionary = GameState.daily_quests[character_id]
        if str(quest.get("status", "")) != "completed":
            continue
        var reward_id := date_key + ":" + str(character_id)
        CharacterProgressionManager.award_experience(25, reward_id)

const FIRST_LEVEL_XP_COST := 100
const LEVEL_XP_MULTIPLIER := 3

func _get_level_progress() -> Dictionary:
    return CharacterProgressionManager.get_level_progress()

func _get_level() -> int:
    return CharacterProgressionManager.get_character_level()

func _get_available_skill_points() -> int:
    return CharacterProgressionManager.get_available_skill_points()

func _save_progress() -> void:
    CharacterProgressionManager.save_progress()

func _load_progress() -> void:
    # Postęp jest wczytywany centralnie przez CharacterProgressionManager.
    pass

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
    _build_residents_tab(tabs)
    _build_appearance_tab(tabs)

    var footer := Label.new()
    footer.text = "Rudi Rędziniak  •  Poziom %d  •  %d PD  •  ESC lub ✕ zamyka kartę" % [_get_level(), CharacterProgressionManager.get_total_experience()]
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
    const PORTRAIT_PATH := "res://assets/characters/lisek/portraits/rudi_portrait.png"
    var texture: Texture2D = null
    if ResourceLoader.exists(PORTRAIT_PATH):
        texture = load(PORTRAIT_PATH) as Texture2D
    if texture == null:
        texture = CHARACTER_CATALOG.find_texture("lisek")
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
    _add_info_row(page, "Doświadczenie", "%d PD" % CharacterProgressionManager.get_total_experience())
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
    page.name = "Drzewko rozwoju"
    page.add_theme_constant_override("separation", 7)
    tabs.add_child(page)
    _add_page_heading(page, "Drzewko rozwoju Rudiego")
    var points := Label.new()
    points.text = "Dostępne punkty: %d  •  1 punkt co 3 poziomy postaci" % _get_available_skill_points()
    points.add_theme_color_override("font_color", Color("#386b45"))
    page.add_child(points)

    var tree_tabs := TabContainer.new()
    tree_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    tree_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
    page.add_child(tree_tabs)
    var class_definitions: Dictionary = CharacterProgressionManager.get_class_definitions()
    for tree_id in ["explorer", "sage", "friend"]:
        var definition: Dictionary = class_definitions.get(tree_id, {})
        var tree_page := VBoxContainer.new()
        tree_page.name = str(definition.get("name", tree_id))
        tree_page.add_theme_constant_override("separation", 6)
        tree_tabs.add_child(tree_page)

        var intro_row := HBoxContainer.new()
        intro_row.add_theme_constant_override("separation", 10)
        tree_page.add_child(intro_row)

        var tree_icon_path := "res://assets/ui/skills/tree_%s.svg" % tree_id
        if ResourceLoader.exists(tree_icon_path):
            var tree_icon_texture := load(tree_icon_path) as Texture2D
            if tree_icon_texture != null:
                var tree_icon := TextureRect.new()
                tree_icon.texture = tree_icon_texture
                tree_icon.custom_minimum_size = Vector2(52, 52)
                tree_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
                tree_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
                tree_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
                intro_row.add_child(tree_icon)

        var intro := Label.new()
        intro.text = "%s  •  Poziom ścieżki: %d\n%s" % [
            str(definition.get("name", tree_id)),
            CharacterProgressionManager.get_tree_level(tree_id),
            str(definition.get("description", ""))
        ]
        intro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        intro.add_theme_font_size_override("font_size", 12)
        intro_row.add_child(intro)

        var scroll := ScrollContainer.new()
        scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
        tree_page.add_child(scroll)
        var nodes_column := VBoxContainer.new()
        nodes_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        nodes_column.add_theme_constant_override("separation", 3)
        scroll.add_child(nodes_column)

        var nodes: Array[Dictionary] = CharacterProgressionManager.get_tree_nodes(tree_id)
        for index in range(nodes.size()):
            var node: Dictionary = nodes[index]
            var unlocked := bool(node.get("unlocked", false))
            var available := bool(node.get("available", false))
            var node_card := PanelContainer.new()
            var node_style := StyleBoxFlat.new()
            node_style.bg_color = Color("#dcebd5") if unlocked else (Color("#fff4d8") if available else Color("#e7e2d7"))
            node_style.border_color = Color("#548052") if unlocked else (Color("#bd8b38") if available else Color("#b5aa98"))
            node_style.set_border_width_all(2)
            node_style.set_corner_radius_all(8)
            node_style.content_margin_left = 9
            node_style.content_margin_right = 9
            node_style.content_margin_top = 6
            node_style.content_margin_bottom = 6
            node_card.add_theme_stylebox_override("panel", node_style)
            nodes_column.add_child(node_card)

            var node_content := VBoxContainer.new()
            node_content.add_theme_constant_override("separation", 3)
            node_card.add_child(node_content)
            var node_header := HBoxContainer.new()
            node_content.add_child(node_header)

            var skill_icon_path := "res://assets/ui/skills/%s.svg" % str(node.get("id", ""))
            if ResourceLoader.exists(skill_icon_path):
                var skill_icon_texture := load(skill_icon_path) as Texture2D
                if skill_icon_texture != null:
                    var skill_icon := TextureRect.new()
                    skill_icon.texture = skill_icon_texture
                    skill_icon.custom_minimum_size = Vector2(42, 42)
                    skill_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
                    skill_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
                    skill_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
                    node_header.add_child(skill_icon)

            var node_title := Label.new()
            node_title.text = "%d. %s" % [index + 1, str(node.get("name", "Zdolność"))]
            node_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            node_title.add_theme_font_size_override("font_size", 14)
            node_title.add_theme_color_override("font_color", Color("#315b39") if unlocked else Color("#68472d"))
            node_header.add_child(node_title)
            var state := Label.new()
            state.text = "✓ ODBLOKOWANA" if unlocked else ("● DO ODBLOKOWANIA" if available else "🔒 ZABLOKOWANA")
            state.add_theme_font_size_override("font_size", 10)
            state.add_theme_color_override("font_color", Color("#386b45") if unlocked else (Color("#94651e") if available else Color("#777064")))
            node_header.add_child(state)

            var description := Label.new()
            description.text = str(node.get("description", ""))
            description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            description.add_theme_font_size_override("font_size", 11)
            node_content.add_child(description)

            var requirement := Label.new()
            requirement.text = "Wymagany poziom Rudiego: %d  •  Koszt: %d pkt" % [
                int(node.get("level", 1)), int(node.get("cost", 1))
            ]
            requirement.add_theme_font_size_override("font_size", 10)
            requirement.add_theme_color_override("font_color", Color("#6f6658"))
            node_content.add_child(requirement)

            if unlocked:
                var unlocked_label := Label.new()
                unlocked_label.text = "Ta umiejętność jest już aktywna."
                unlocked_label.add_theme_font_size_override("font_size", 10)
                unlocked_label.add_theme_color_override("font_color", Color("#386b45"))
                node_content.add_child(unlocked_label)
            elif available:
                var unlock_button := Button.new()
                unlock_button.text = "Odblokuj tę zdolność"
                unlock_button.custom_minimum_size.y = 34
                unlock_button.pressed.connect(_unlock_specific_ability.bind(tree_id, str(node.get("id", ""))))
                node_content.add_child(unlock_button)
            else:
                var locked_hint := Label.new()
                locked_hint.text = "Najpierw spełnij wymagania wcześniejszych etapów i zdobądź odpowiedni poziom oraz punkty."
                locked_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
                locked_hint.add_theme_font_size_override("font_size", 10)
                locked_hint.add_theme_color_override("font_color", Color("#777064"))
                node_content.add_child(locked_hint)

            if index < nodes.size() - 1:
                var connector := Label.new()
                connector.text = "                         ↓"
                connector.add_theme_color_override("font_color", Color("#92734b"))
                nodes_column.add_child(connector)

func _unlock_specific_ability(tree_id: String, ability_id: String) -> void:
    if tree_id not in ["explorer", "sage", "friend"] or ability_id.is_empty():
        return
    if CharacterProgressionManager.unlock_ability(tree_id, ability_id):
        _refresh_card()
func _find_next_unlock(tree_id: String) -> String:
    for node in CharacterProgressionManager.get_tree_nodes(tree_id):
        if bool(node.get("available", false)):
            return str(node.get("id", ""))
    return ""

func _upgrade_skill(tree_id: String) -> void:
    if not ["explorer", "sage", "friend"].has(tree_id):
        return
    var ability_id := _find_next_unlock(tree_id)
    if ability_id.is_empty():
        return
    if CharacterProgressionManager.unlock_ability(tree_id, ability_id):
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
    _add_info_row(page, "Zdobyte doświadczenie", "%d PD" % CharacterProgressionManager.get_total_experience())
    var hint := Label.new()
    hint.text = "Każde ukończone zadanie daje 25 PD. Z czasem ta kronika będzie obejmować także osiągnięcia, znajomości i ważne odkrycia."
    hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hint.add_theme_color_override("font_color", Color("#6f6658"))
    page.add_child(hint)

func _build_residents_tab(tabs: TabContainer) -> void:
    var page := VBoxContainer.new()
    page.name = "Znajomi"
    page.add_theme_constant_override("separation", 6)
    tabs.add_child(page)
    _add_page_heading(page, "Poznani mieszkańcy")
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    page.add_child(scroll)
    var list := VBoxContainer.new()
    list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    list.add_theme_constant_override("separation", 5)
    scroll.add_child(list)
    var resident_ids: Array = GameState.resident_memories.keys()
    resident_ids.sort()
    var found := 0
    for resident_id_value in resident_ids:
        var resident_id := str(resident_id_value)
        var memory: Dictionary = GameState.resident_memories.get(resident_id, {})
        if int(memory.get("meetings", 0)) <= 0:
            continue
        found += 1
        var profile := CharacterProgressionManager.get_character_profile(resident_id)
        var profession: Dictionary = profile.get("profession", {})
        var group := VBoxContainer.new()
        group.add_theme_constant_override("separation", 2)
        list.add_child(group)
        var name_label := Label.new()
        name_label.text = "%s  •  %s" % [str(profile.get("name", "Mieszkaniec")), str(profession.get("name", profile.get("occupation", "Mieszkaniec")))]
        name_label.add_theme_font_size_override("font_size", 15)
        group.add_child(name_label)
        var details := Label.new()
        details.text = "Przyjaźń: %d/100  •  Spotkania: %d  •  Zawód: %s (%s, %d PD)" % [
            int(profile.get("friendship", 0)), int(profile.get("meetings", 0)),
            str(profession.get("rank_name", "Praktykant")), str(profession.get("name", "Mieszkaniec")),
            int(profession.get("experience", 0))
        ]
        details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        details.add_theme_font_size_override("font_size", 11)
        group.add_child(details)
        var skill_summary := Label.new()
        var skills: Dictionary = profile.get("skills", {})
        var skill_summary_text := ""
        for skill_id in skills.keys():
            var skill_def: Dictionary = CharacterProgressionManager.get_skill_definitions().get(str(skill_id), {})
            if not skill_summary_text.is_empty():
                skill_summary_text += ", "
            skill_summary_text += "%s %d" % [str(skill_def.get("name", skill_id)), CharacterProgressionManager.get_skill_level(resident_id, str(skill_id))]
        skill_summary.text = "Umiejętności: " + (skill_summary_text if not skill_summary_text.is_empty() else "jeszcze nie rozwija")
        skill_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        skill_summary.add_theme_font_size_override("font_size", 10)
        group.add_child(skill_summary)
        if CharacterProgressionManager.has_ability("friend", "mentor"):
            var profession_skills: Array = profession.get("skills", [])
            if not profession_skills.is_empty():
                var train := Button.new()
                train.text = "Przeprowadź szkolenie"
                train.pressed.connect(_train_resident.bind(resident_id, str(profession_skills[0])))
                group.add_child(train)
        list.add_child(HSeparator.new())
    if found == 0:
        var empty := Label.new()
        empty.text = "Tutaj pojawią się mieszkańcy, z którymi Rudi nawiąże znajomość."
        empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        list.add_child(empty)

func _train_resident(resident_id: String, skill_id: String) -> void:
    if CharacterProgressionManager.train_resident("rudi", resident_id, skill_id, 20):
        _refresh_card()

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
