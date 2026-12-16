extends Control
## Menu główne gry. START wczytuje zapis, a reset wymaga osobnego potwierdzenia.

const GAME_SCENE := "res://scenes/main.tscn"
const CHARACTER_PROGRESS_PATH := "user://rudi_character_progress.json"
const GAME_LOGO_PATH := "res://icon.png"

var status_label: Label
var start_dialog: ConfirmationDialog
var reset_dialog: ConfirmationDialog
var exit_dialog: AcceptDialog

func _ready() -> void:
    _build_menu()

func _build_menu() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    var background := ColorRect.new()
    background.color = Color("#263f32")
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(background)

    var glow := ColorRect.new()
    glow.color = Color("#3d6046")
    glow.anchor_left = 0.08
    glow.anchor_top = 0.08
    glow.anchor_right = 0.92
    glow.anchor_bottom = 0.92
    background.add_child(glow)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)

    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(430, 0)
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color("#f4eddd")
    panel_style.border_color = Color("#d2b783")
    panel_style.set_border_width_all(3)
    panel_style.set_corner_radius_all(20)
    panel_style.content_margin_left = 30
    panel_style.content_margin_right = 30
    panel_style.content_margin_top = 24
    panel_style.content_margin_bottom = 24
    panel.add_theme_stylebox_override("panel", panel_style)
    center.add_child(panel)

    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 14)
    panel.add_child(column)

    _add_game_logo(column)

    var title := Label.new()
    title.text = "RUDI RĘDZINIAK"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 30)
    title.add_theme_color_override("font_color", Color("#68472d"))
    column.add_child(title)

    var subtitle := Label.new()
    subtitle.text = "i Lisek z Rędzin • Wersja 0.2.0"
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_font_size_override("font_size", 17)
    subtitle.add_theme_color_override("font_color", Color("#65734e"))
    column.add_child(subtitle)

    column.add_child(HSeparator.new())

    var start_button := _make_menu_button("▶  START", Color("#47764a"))
    start_button.pressed.connect(_on_start_pressed)
    column.add_child(start_button)

    var reset_button := _make_menu_button("↻  RESETUJ I ZACZNIJ OD NOWA", Color("#a66b35"))
    reset_button.pressed.connect(_on_reset_pressed)
    column.add_child(reset_button)

    var exit_button := _make_menu_button("EXIT", Color("#80504a"))
    exit_button.pressed.connect(_on_exit_pressed)
    column.add_child(exit_button)

    status_label = Label.new()
    status_label.text = "Postępy zapisują się na tym urządzeniu."
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status_label.add_theme_font_size_override("font_size", 12)
    status_label.add_theme_color_override("font_color", Color("#6f6658"))
    column.add_child(status_label)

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

func _add_game_logo(parent: VBoxContainer) -> void:
    if ResourceLoader.exists(GAME_LOGO_PATH):
        var logo_texture := load(GAME_LOGO_PATH) as Texture2D
        if logo_texture != null:
            var logo := TextureRect.new()
            logo.texture = logo_texture
            logo.custom_minimum_size = Vector2(150, 150)
            logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
            logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
            logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
            logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
            parent.add_child(logo)
            return

    # Awaryjny znak, gdyby zasób logo nie był dostępny w eksporcie.
    var mascot := Label.new()
    mascot.text = "🦊"
    mascot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    mascot.add_theme_font_size_override("font_size", 62)
    parent.add_child(mascot)

func _make_menu_button(caption: String, button_color: Color) -> Button:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(350, 54)
    button.add_theme_font_size_override("font_size", 19)
    var normal := StyleBoxFlat.new()
    normal.bg_color = button_color
    normal.set_corner_radius_all(10)
    normal.content_margin_top = 8
    normal.content_margin_bottom = 8
    button.add_theme_stylebox_override("normal", normal)
    var hover := normal.duplicate()
    hover.bg_color = button_color.lightened(0.13)
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_color_override("font_color", Color.WHITE)
    button.add_theme_color_override("font_hover_color", Color.WHITE)
    return button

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
