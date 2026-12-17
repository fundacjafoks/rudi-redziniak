extends Control
## Menu główne gry Rudi Rędziniak.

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
var menu_buttons: Array[Button] = []

func _ready() -> void:
    _build_menu()
    _apply_responsive_layout()

func _notification(what: int) -> void:
    if what == NOTIFICATION_RESIZED and is_inside_tree():
        _apply_responsive_layout()

func _build_menu() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    # Jedynym tłem menu jest nowy plik PNG.
    var background := TextureRect.new()
    background.name = "MenuBackground"
    if ResourceLoader.exists(BACKGROUND_PATH):
        background.texture = load(BACKGROUND_PATH) as Texture2D
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    background.clip_contents = true
    background.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(background)

    # Nowe grafiki są całymi przyciskami – bez starych ramek, kolorów i napisów.
    var button_column := VBoxContainer.new()
    button_column.name = "NewMenuButtons"
    button_column.anchor_left = 0.62
    button_column.anchor_right = 0.98
    button_column.anchor_top = 0.29
    button_column.anchor_bottom = 0.94
    button_column.add_theme_constant_override("separation", 12)
    add_child(button_column)

    var start_button := _make_image_button("START", START_ICON_PATH)
    start_button.pressed.connect(_on_start_pressed)
    button_column.add_child(start_button)
    menu_buttons.append(start_button)

    var reset_button := _make_image_button("RESETUJ I ZACZNIJ OD NOWA", RESET_ICON_PATH)
    reset_button.pressed.connect(_on_reset_pressed)
    button_column.add_child(reset_button)
    menu_buttons.append(reset_button)

    var exit_button := _make_image_button("WYJDŹ", EXIT_ICON_PATH)
    exit_button.pressed.connect(_on_exit_pressed)
    button_column.add_child(exit_button)
    menu_buttons.append(exit_button)

    _build_dialogs()
    _apply_responsive_layout()

func _apply_responsive_layout() -> void:
    if menu_buttons.is_empty():
        return
    var viewport_size := get_viewport_rect().size
    if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
        return
    var scale_factor := clampf(minf(viewport_size.x / 960.0, viewport_size.y / 540.0), 0.55, 1.0)
    for button in menu_buttons:
        button.custom_minimum_size = Vector2(300.0 * scale_factor, 88.0 * scale_factor)

func _make_image_button(accessible_name: String, image_path: String) -> TextureButton:
    var button := TextureButton.new()
    button.name = accessible_name.replace(" ", "") + "Button"
    button.tooltip_text = accessible_name
    button.ignore_texture_size = true
    button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.size_flags_vertical = Control.SIZE_EXPAND_FILL
    if ResourceLoader.exists(image_path):
        button.texture_normal = load(image_path) as Texture2D
    else:
        push_warning("Brak grafiki przycisku menu: " + image_path)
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
            push_error("Nie udało się skasować postępów postaci. Niczego więcej nie zmieniono.")
            exit_dialog.dialog_text = "Nie udało się skasować postępów postaci. Niczego więcej nie zmieniono."
            exit_dialog.popup_centered(Vector2i(440, 160))
            return
    GameState.reset_demo()
    NeedsManager.reset_needs()
    _start_game()

func _on_exit_pressed() -> void:
    if OS.has_feature("web"):
        exit_dialog.popup_centered(Vector2i(420, 140))
    else:
        get_tree().quit()
