extends Control
## Menu główne gry. Zachowuje dotychczasowe zasady zapisu, resetu i wyjścia.

const GAME_SCENE := "res://scenes/main.tscn"
const CHARACTER_PROGRESS_PATH := "user://rudi_character_progress.json"
const BACKGROUND_PATH := "res://assets/ui/menu/menu_background.svg"
const RUDI_PORTRAIT_PATH := "res://assets/characters/lisek/portraits/rudi_portrait.png"

var status_label: Label
var start_dialog: ConfirmationDialog
var reset_dialog: ConfirmationDialog
var exit_dialog: AcceptDialog

func _ready() -> void:
    _build_menu()

func _build_menu() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    var background := TextureRect.new()
    if ResourceLoader.exists(BACKGROUND_PATH):
        background.texture = load(BACKGROUND_PATH) as Texture2D
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    background.stretch_mode = TextureRect.STRETCH_SCALE
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(background)

    var shade := ColorRect.new()
    shade.color = Color(0.06, 0.12, 0.08, 0.25)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(shade)

    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    margin.add_theme_constant_override("margin_left", 28)
    margin.add_theme_constant_override("margin_right", 28)
    margin.add_theme_constant_override("margin_top", 20)
    margin.add_theme_constant_override("margin_bottom", 20)
    add_child(margin)

    var layout := HBoxContainer.new()
    layout.add_theme_constant_override("separation", 24)
    margin.add_child(layout)

    var hero := VBoxContainer.new()
    hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    hero.size_flags_stretch_ratio = 1.25
    hero.alignment = BoxContainer.ALIGNMENT_CENTER
    hero.add_theme_constant_override("separation", 8)
    layout.add_child(hero)

    var title := Label.new()
    title.text = "Rudi Rędziniak"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 42)
    title.add_theme_color_override("font_color", Color("#fff1b8"))
    title.add_theme_color_override("font_shadow_color", Color("#54351f"))
    title.add_theme_constant_override("shadow_offset_x", 3)
    title.add_theme_constant_override("shadow_offset_y", 4)
    hero.add_child(title)

    var subtitle := Label.new()
    subtitle.text = "i Lisek z Rędzin"
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_font_size_override("font_size", 20)
    subtitle.add_theme_color_override("font_color", Color("#ffffff"))
    hero.add_child(subtitle)

    var portrait := TextureRect.new()
    if ResourceLoader.exists(RUDI_PORTRAIT_PATH):
        portrait.texture = load(RUDI_PORTRAIT_PATH) as Texture2D
    else:
        portrait.texture = load("res://icon.png") as Texture2D
    portrait.custom_minimum_size = Vector2(260, 300)
    portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
    portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hero.add_child(portrait)

    var edition := Label.new()
    edition.text = "EDUKACYJNA PRZYGODA • WERSJA 0.2.0"
    edition.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    edition.add_theme_font_size_override("font_size", 13)
    edition.add_theme_color_override("font_color", Color("#fff7d9"))
    hero.add_child(edition)

    var menu_panel := PanelContainer.new()
    menu_panel.custom_minimum_size = Vector2(350, 0)
    menu_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color(0.20, 0.13, 0.08, 0.88)
    panel_style.border_color = Color("#d9b477")
    panel_style.set_border_width_all(4)
    panel_style.set_corner_radius_all(22)
    panel_style.content_margin_left = 20
    panel_style.content_margin_right = 20
    panel_style.content_margin_top = 24
    panel_style.content_margin_bottom = 24
    menu_panel.add_theme_stylebox_override("panel", panel_style)
    layout.add_child(menu_panel)

    var buttons := VBoxContainer.new()
    buttons.add_theme_constant_override("separation", 16)
    menu_panel.add_child(buttons)

    var start_button := _make_menu_button("▶   START", Color("#3d963e"))
    start_button.pressed.connect(_on_start_pressed)
    buttons.add_child(start_button)

    var reset_button := _make_menu_button("⟳   RESETUJ I ZACZNIJ OD NOWA", Color("#287fbd"))
    reset_button.add_theme_font_size_override("font_size", 16)
    reset_button.pressed.connect(_on_reset_pressed)
    buttons.add_child(reset_button)

    var exit_button := _make_menu_button("⇥   WYJDŹ", Color("#b94332"))
    exit_button.pressed.connect(_on_exit_pressed)
    buttons.add_child(exit_button)

    status_label = Label.new()
    status_label.text = "Postępy zapisują się na tym urządzeniu."
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status_label.add_theme_font_size_override("font_size", 12)
    status_label.add_theme_color_override("font_color", Color("#fff1d2"))
    buttons.add_child(status_label)

    _build_dialogs()

func _make_menu_button(caption: String, button_color: Color) -> Button:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(300, 68)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.add_theme_font_size_override("font_size", 21)
    var normal := StyleBoxFlat.new()
    normal.bg_color = button_color
    normal.border_color = Color("#f1d49a")
    normal.set_border_width_all(3)
    normal.set_corner_radius_all(15)
    normal.shadow_color = Color(0, 0, 0, 0.35)
    normal.shadow_size = 5
    normal.shadow_offset = Vector2(0, 3)
    normal.content_margin_left = 12
    normal.content_margin_right = 12
    normal.content_margin_top = 10
    normal.content_margin_bottom = 10
    button.add_theme_stylebox_override("normal", normal)
    var hover := normal.duplicate()
    hover.bg_color = button_color.lightened(0.16)
    button.add_theme_stylebox_override("hover", hover)
    var pressed := normal.duplicate()
    pressed.bg_color = button_color.darkened(0.18)
    button.add_theme_stylebox_override("pressed", pressed)
    button.add_theme_color_override("font_color", Color.WHITE)
    button.add_theme_color_override("font_hover_color", Color("#fff4c9"))
    button.add_theme_color_override("font_pressed_color", Color.WHITE)
    return button

func _build_dialogs() -> void:
    start_dialog = ConfirmationDialog.new()
    start_dialog.title = "Wczytać zapisane postępy?"
    start_dialog.dialog_text = "Znaleziono zapisane postępy Rudiego.\n\nWybranie START wczyta poprzedni zapis gry z tego urządzenia. Nie usunie Twoich postępów."
    start_dialog.ok_button_text = "Wczytaj postępy"
    start_dialog.cancel_button_text = "Anuluj"
    start_dialog.confirmed.connect(_start_game)
    add_child(start_dialog)

    reset_dialog = ConfirmationDialog.new()
    reset_dialog.title = "Resetowanie gry"
    reset_dialog.dialog_text = "UWAGA! Ta operacja bezpowrotnie skasuje zapisane postępy, ekwipunek, odkrycia, zadania, poziom, doświadczenie i umiejętności Rudiego.\n\nCzy na pewno chcesz zacząć od nowa?"
    reset_dialog.ok_button_text = "Tak, skasuj postępy"
    reset_dialog.cancel_button_text = "Anuluj"
    reset_dialog.confirmed.connect(_reset_and_start)
    add_child(reset_dialog)

    exit_dialog = AcceptDialog.new()
    exit_dialog.title = "Wyjście z gry"
    exit_dialog.dialog_text = "Możesz bezpiecznie zamknąć okno lub kartę gry."
    add_child(exit_dialog)

func _on_start_pressed() -> void:
    if FileAccess.file_exists(GameState.SAVE_PATH):
        start_dialog.popup_centered(Vector2i(520, 230))
    else:
        _start_game()

func _start_game() -> void:
    get_tree().change_scene_to_file(GAME_SCENE)

func _on_reset_pressed() -> void:
    reset_dialog.popup_centered(Vector2i(560, 300))

func _reset_and_start() -> void:
    var progress_file := ProjectSettings.globalize_path(CHARACTER_PROGRESS_PATH)
    if FileAccess.file_exists(CHARACTER_PROGRESS_PATH):
        var error := DirAccess.remove_absolute(progress_file)
        if error != OK:
            status_label.text = "Nie udało się skasować postępów postaci. Niczego więcej nie zmieniono."
            return
    GameState.reset_demo()
    NeedsManager.reset_needs()
    _start_game()

func _on_exit_pressed() -> void:
    if OS.has_feature("web"):
        exit_dialog.popup_centered(Vector2i(420, 140))
    else:
        get_tree().quit()
