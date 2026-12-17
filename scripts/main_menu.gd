extends Control
## Menu główne w stylu zatwierdzonej planszy przygodowej.
## Grafiki postaci i tła są osobnymi zasobami, a przyciski pozostają natywnymi kontrolkami.

const GAME_SCENE := "res://scenes/main.tscn"
const CHARACTER_PROGRESS_PATH := "user://rudi_character_progress.json"
const BACKGROUND_PATH := "res://assets/ui/menu/menu_background.png"
const START_ICON_PATH := "res://assets/ui/menu_buttons/start.png"
const RESET_ICON_PATH := "res://assets/ui/menu_buttons/reset.png"
const EXIT_ICON_PATH := "res://assets/ui/menu_buttons/exit.png"
const RUDI_PORTRAIT_PATH := "res://assets/characters/lisek/portraits/rudi_portrait.png"
const TEDI_PORTRAIT_PATH := "res://assets/characters/BAZOWE_POSTACIE/myszka_tedi_baza.png"

var status_label: Label
var start_dialog: ConfirmationDialog
var reset_dialog: ConfirmationDialog
var exit_dialog: AcceptDialog
var title_label: Label
var subtitle_label: Label
var menu_buttons: Array[Button] = []

func _ready() -> void:
    _build_menu()
    _apply_responsive_layout()

func _notification(what: int) -> void:
    if what == NOTIFICATION_RESIZED and is_inside_tree():
        _apply_responsive_layout()

func _build_menu() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    var background := TextureRect.new()
    if ResourceLoader.exists(BACKGROUND_PATH):
        background.texture = load(BACKGROUND_PATH) as Texture2D
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(background)

    var shade := ColorRect.new()
    shade.color = Color(0.025, 0.075, 0.035, 0.12)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(shade)

    # Górny, drewniany szyld z logo gry.
    var title_panel := PanelContainer.new()
    title_panel.anchor_left = 0.22
    title_panel.anchor_right = 0.78
    title_panel.anchor_top = 0.025
    title_panel.anchor_bottom = 0.245
    title_panel.offset_left = 0
    title_panel.offset_right = 0
    title_panel.offset_top = 0
    title_panel.offset_bottom = 0
    var title_style := StyleBoxFlat.new()
    title_style.bg_color = Color("#70401f")
    title_style.border_color = Color("#d6a65e")
    title_style.set_border_width_all(5)
    title_style.set_corner_radius_all(28)
    title_style.content_margin_left = 16
    title_style.content_margin_right = 16
    title_style.content_margin_top = 4
    title_style.content_margin_bottom = 4
    title_panel.add_theme_stylebox_override("panel", title_style)
    add_child(title_panel)

    title_label = Label.new()
    title_label.text = "Rudi Rędziniak"
    title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    title_label.add_theme_font_size_override("font_size", 48)
    title_label.add_theme_color_override("font_color", Color("#ffbd32"))
    title_label.add_theme_color_override("font_shadow_color", Color("#3d1c0c"))
    title_label.add_theme_constant_override("shadow_offset_x", 3)
    title_label.add_theme_constant_override("shadow_offset_y", 4)
    title_panel.add_child(title_label)

    subtitle_label = Label.new()
    subtitle_label.text = "i Lisek z Rędzin"
    subtitle_label.anchor_left = 0.28
    subtitle_label.anchor_right = 0.72
    subtitle_label.anchor_top = 0.205
    subtitle_label.anchor_bottom = 0.265
    subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    subtitle_label.add_theme_font_size_override("font_size", 18)
    subtitle_label.add_theme_color_override("font_color", Color("#fff8df"))
    subtitle_label.add_theme_color_override("font_shadow_color", Color("#254c2b"))
    subtitle_label.add_theme_constant_override("shadow_offset_y", 2)
    add_child(subtitle_label)

    # Bohaterowie zajmują lewą stronę planszy.
    var rudi := TextureRect.new()
    if ResourceLoader.exists(RUDI_PORTRAIT_PATH):
        rudi.texture = load(RUDI_PORTRAIT_PATH) as Texture2D
    rudi.anchor_left = 0.015
    rudi.anchor_right = 0.48
    rudi.anchor_top = 0.25
    rudi.anchor_bottom = 1.0
    rudi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    rudi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    rudi.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(rudi)

    var tedi := TextureRect.new()
    if ResourceLoader.exists(TEDI_PORTRAIT_PATH):
        tedi.texture = load(TEDI_PORTRAIT_PATH) as Texture2D
    tedi.anchor_left = 0.30
    tedi.anchor_right = 0.54
    tedi.anchor_top = 0.54
    tedi.anchor_bottom = 0.99
    tedi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    tedi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    tedi.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(tedi)

    # Drewniana tablica po prawej. Każdy przycisk jest osobnym,
    # dostępnym dotykowo elementem, a nie częścią grafiki tła.
    var board := PanelContainer.new()
    board.anchor_left = 0.49
    board.anchor_right = 0.985
    board.anchor_top = 0.34
    board.anchor_bottom = 0.985
    var board_style := StyleBoxFlat.new()
    board_style.bg_color = Color("#70401f")
    board_style.border_color = Color("#e0ad65")
    board_style.set_border_width_all(5)
    board_style.set_corner_radius_all(28)
    board_style.content_margin_left = 12
    board_style.content_margin_right = 12
    board_style.content_margin_top = 12
    board_style.content_margin_bottom = 12
    board.add_theme_stylebox_override("panel", board_style)
    add_child(board)

    var buttons := VBoxContainer.new()
    buttons.add_theme_constant_override("separation", 12)
    board.add_child(buttons)

    var start_button := _make_menu_button("START", Color("#258d26"), START_ICON_PATH)
    start_button.pressed.connect(_on_start_pressed)
    buttons.add_child(start_button)
    menu_buttons.append(start_button)

    var reset_button := _make_menu_button("RESETUJ\nI ZACZNIJ OD NOWA", Color("#176db3"), RESET_ICON_PATH)
    reset_button.add_theme_font_size_override("font_size", 19)
    reset_button.pressed.connect(_on_reset_pressed)
    buttons.add_child(reset_button)
    menu_buttons.append(reset_button)

    var exit_button := _make_menu_button("WYJDŹ", Color("#a92d1e"), EXIT_ICON_PATH)
    exit_button.pressed.connect(_on_exit_pressed)
    buttons.add_child(exit_button)
    menu_buttons.append(exit_button)

    status_label = Label.new()
    status_label.text = "Postępy zapisują się na tym urządzeniu."
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status_label.add_theme_font_size_override("font_size", 12)
    status_label.add_theme_color_override("font_color", Color("#fff1d2"))
    buttons.add_child(status_label)

    _build_dialogs()


func _apply_responsive_layout() -> void:
    if title_label == null or subtitle_label == null:
        return

    var viewport_size := get_viewport_rect().size
    if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
        return

    # Skalowanie typografii i minimalnych wymiarów względem bazowego 960x540.
    # Ograniczenia chronią układ przed zbyt małymi lub przesadnie dużymi elementami.
    var scale_factor := clampf(minf(viewport_size.x / 960.0, viewport_size.y / 540.0), 0.72, 1.35)
    title_label.add_theme_font_size_override("font_size", roundi(48.0 * scale_factor))
    subtitle_label.add_theme_font_size_override("font_size", roundi(18.0 * scale_factor))

    for button in menu_buttons:
        button.custom_minimum_size = Vector2(300.0 * scale_factor, 82.0 * scale_factor)
        button.icon_max_width = roundi(56.0 * scale_factor)
        button.add_theme_font_size_override("font_size", roundi((19.0 if button.text.begins_with("RESETUJ") else 28.0) * scale_factor))

    if status_label != null:
        status_label.add_theme_font_size_override("font_size", maxi(10, roundi(12.0 * scale_factor)))

func _make_menu_button(caption: String, button_color: Color, icon_path: String) -> Button:
    var button := Button.new()
    button.text = caption
    if ResourceLoader.exists(icon_path):
        button.icon = load(icon_path) as Texture2D
        button.expand_icon = true
        button.icon_max_width = 56
        button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
    button.custom_minimum_size = Vector2(300, 82)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.size_flags_vertical = Control.SIZE_EXPAND_FILL
    button.add_theme_font_size_override("font_size", 28)
    var normal := StyleBoxFlat.new()
    normal.bg_color = button_color
    normal.border_color = Color("#f6d69a")
    normal.set_border_width_all(4)
    normal.set_corner_radius_all(22)
    normal.shadow_color = Color(0, 0, 0, 0.38)
    normal.shadow_size = 6
    normal.shadow_offset = Vector2(0, 4)
    normal.content_margin_left = 12
    normal.content_margin_right = 12
    normal.content_margin_top = 8
    normal.content_margin_bottom = 8
    button.add_theme_stylebox_override("normal", normal)
    var hover := normal.duplicate()
    hover.bg_color = button_color.lightened(0.16)
    button.add_theme_stylebox_override("hover", hover)
    var pressed := normal.duplicate()
    pressed.bg_color = button_color.darkened(0.18)
    button.add_theme_stylebox_override("pressed", pressed)
    button.add_theme_color_override("font_color", Color("#fff8e5"))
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
