extends Control
## Uniwersalny edytor. Wykrywa automatycznie wszystkie pliki *_baza.png.

const PROFILE_DIR := "user://character_editor"
const CHARACTER_CATALOG = preload("res://scripts/character_catalog.gd")
const BUILTIN_CHARACTERS := [
    {"id": "rudi", "name": "Rudi", "path": ""},
    {"id": "nowa_postac", "name": "Nowa postać", "path": ""}
]

var character_select: OptionButton
var animation_select: OptionButton
var sheet_path: LineEdit
var frame_count: SpinBox
var fps: SpinBox
var preview: AnimatedSprite2D
var status: Label
var file_dialog: FileDialog
var current_frames: SpriteFrames

func _ready() -> void:
    _build_ui()
    _load_character_profile()

func _build_ui() -> void:
    var background := ColorRect.new()
    background.color = Color("#202a35")
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(background)

    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    margin.add_theme_constant_override("margin_left", 20)
    margin.add_theme_constant_override("margin_right", 20)
    margin.add_theme_constant_override("margin_top", 16)
    margin.add_theme_constant_override("margin_bottom", 16)
    add_child(margin)

    var layout := HBoxContainer.new()
    layout.add_theme_constant_override("separation", 20)
    margin.add_child(layout)

    var settings := VBoxContainer.new()
    settings.custom_minimum_size.x = 330
    settings.add_theme_constant_override("separation", 10)
    layout.add_child(settings)

    var heading := Label.new()
    heading.text = "EDYTOR POSTACI"
    heading.add_theme_font_size_override("font_size", 25)
    settings.add_child(heading)

    _add_label(settings, "Wybierz postać")
    character_select = OptionButton.new()
    _populate_character_select()
    character_select.select(0)
    character_select.item_selected.connect(_load_character_profile)
    settings.add_child(character_select)

    _add_label(settings, "Plik arkusza PNG")
    sheet_path = LineEdit.new()
    sheet_path.placeholder_text = "res://... lub user://..."
    settings.add_child(sheet_path)

    var browse := Button.new()
    browse.text = "Wybierz grafikę PNG"
    browse.pressed.connect(_open_file_dialog)
    settings.add_child(browse)

    _add_label(settings, "Liczba klatek w poziomie")
    frame_count = SpinBox.new()
    frame_count.min_value = 1
    frame_count.max_value = 128
    frame_count.value = 1
    frame_count.value_changed.connect(_refresh_preview)
    settings.add_child(frame_count)

    _add_label(settings, "Klatki na sekundę")
    fps = SpinBox.new()
    fps.min_value = 1
    fps.max_value = 30
    fps.value = 8
    fps.value_changed.connect(_refresh_preview)
    settings.add_child(fps)

    animation_select = OptionButton.new()
    for animation_name in ["idle", "walk", "run", "turn", "jump", "custom"]:
        animation_select.add_item(animation_name)
    animation_select.select(0)
    settings.add_child(animation_select)

    var preview_button := Button.new()
    preview_button.text = "Wczytaj / odśwież podgląd"
    preview_button.pressed.connect(_refresh_preview)
    settings.add_child(preview_button)

    var save_button := Button.new()
    save_button.text = "Zapisz ustawienia postaci"
    save_button.pressed.connect(_save_character_profile)
    settings.add_child(save_button)

    var motion_lab_button := Button.new()
    motion_lab_button.text = "Otwórz laboratorium ruchu wszystkich zwierząt"
    motion_lab_button.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/tools/character_motion_lab.tscn"))
    settings.add_child(motion_lab_button)

    var back_button := Button.new()
    back_button.text = "Wróć do gry"
    back_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main.tscn"))
    settings.add_child(back_button)

    status = Label.new()
    status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status.text = "Wykrywanie postaci z folderu assets/characters..."
    settings.add_child(status)

    var preview_panel := PanelContainer.new()
    preview_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    preview_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    layout.add_child(preview_panel)

    var preview_layout := VBoxContainer.new()
    preview_layout.add_theme_constant_override("separation", 10)
    preview_panel.add_child(preview_layout)

    var board_title := Label.new()
    board_title.text = "PLANSZA POSTACI — WSZYSTKIE BAZOWE ZWIERZĘTA"
    board_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    board_title.add_theme_font_size_override("font_size", 19)
    preview_layout.add_child(board_title)

    var board_scroll := ScrollContainer.new()
    board_scroll.custom_minimum_size.y = 250
    board_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    board_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    preview_layout.add_child(board_scroll)

    var board_grid := GridContainer.new()
    board_grid.columns = 5
    board_grid.add_theme_constant_override("h_separation", 8)
    board_grid.add_theme_constant_override("v_separation", 8)
    board_scroll.add_child(board_grid)
    _populate_character_board(board_grid)

    var preview_title := Label.new()
    preview_title.text = "PODGLĄD WYBRANEJ POSTACI / ANIMACJI"
    preview_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    preview_title.add_theme_font_size_override("font_size", 18)
    preview_layout.add_child(preview_title)

    var viewport := CenterContainer.new()
    viewport.custom_minimum_size.y = 220
    viewport.size_flags_vertical = Control.SIZE_EXPAND_FILL
    preview_layout.add_child(viewport)

    preview = AnimatedSprite2D.new()
    preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    viewport.add_child(preview)

    file_dialog = FileDialog.new()
    file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
    file_dialog.access = FileDialog.ACCESS_FILESYSTEM
    file_dialog.add_filter("*.png", "PNG images")
    file_dialog.file_selected.connect(_on_file_selected)
    add_child(file_dialog)

func _populate_character_select() -> void:
    var characters: Array[Dictionary] = []
    var known_ids: Dictionary = {}
    for item in CHARACTER_CATALOG.list_characters():
        var character_id := str(item.get("id", ""))
        if character_id.is_empty() or known_ids.has(character_id):
            continue
        known_ids[character_id] = true
        characters.append({
            "id": character_id,
            "name": _display_name(character_id),
            "path": str(item.get("path", ""))
        })
    for item in BUILTIN_CHARACTERS:
        if not known_ids.has(str(item.id)):
            characters.append(item)
    characters.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        return str(a.name).naturalnocasecmp_to(str(b.name)) < 0
    )
    for item in characters:
        character_select.add_item(str(item.name))
        character_select.set_item_metadata(character_select.item_count - 1, item)

func _populate_character_board(grid: GridContainer) -> void:
    for index in range(character_select.item_count):
        var metadata = character_select.get_item_metadata(index)
        if typeof(metadata) != TYPE_DICTIONARY:
            continue
        var item: Dictionary = metadata
        var cell := VBoxContainer.new()
        cell.custom_minimum_size = Vector2(112, 128)
        grid.add_child(cell)

        var image_button := TextureButton.new()
        image_button.custom_minimum_size = Vector2(108, 96)
        image_button.ignore_texture_size = true
        image_button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
        var texture_path := str(item.get("path", ""))
        if not texture_path.is_empty():
            image_button.texture_normal = load(texture_path) as Texture2D
        image_button.tooltip_text = str(item.get("name", item.get("id", "")))
        image_button.pressed.connect(_select_character_from_board.bind(index))
        cell.add_child(image_button)

        var name_label := Label.new()
        name_label.text = str(item.get("name", item.get("id", "")))
        name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        name_label.add_theme_font_size_override("font_size", 12)
        cell.add_child(name_label)

func _select_character_from_board(index: int) -> void:
    character_select.select(index)
    _load_character_profile(index)

func _display_name(character_id: String) -> String:
    var names := {
        "lisek": "Lisek",
        "rudi": "Rudi",
        "myszka_tedi": "Myszka Tedi",
        "zajac": "Zając",
        "chomik_europejski": "Chomik europejski",
        "bobr": "Bóbr",
        "krolik": "Królik",
        "sowa": "Sowa"
    }
    if names.has(character_id):
        return str(names[character_id])
    return character_id.replace("_", " ").capitalize()

func _add_label(parent: Node, caption: String) -> void:
    var label := Label.new()
    label.text = caption
    parent.add_child(label)

func _open_file_dialog() -> void:
    file_dialog.popup_centered_ratio(0.8)

func _on_file_selected(path: String) -> void:
    sheet_path.text = path
    _refresh_preview()

func _refresh_preview(_value: float = 0.0) -> void:
    var path := sheet_path.text.strip_edges()
    if path.is_empty():
        status.text = "Wybierz grafikę PNG."
        return
    var texture := load(path) as Texture2D
    if texture == null:
        var image := Image.new()
        var image_error := image.load(path)
        if image_error != OK:
            status.text = "Nie udało się wczytać PNG. Sprawdź ścieżkę pliku."
            return
        texture = ImageTexture.create_from_image(image)

    var count := int(frame_count.value)
    var texture_width := texture.get_width()
    var texture_height := texture.get_height()
    if count < 1 or texture_width % count != 0:
        status.text = "Szerokość arkusza musi dzielić się równo przez liczbę klatek."
        return

    var frames := SpriteFrames.new()
    var animation_name := animation_select.get_item_text(animation_select.selected)
    frames.add_animation(animation_name)
    frames.set_animation_speed(animation_name, fps.value)
    frames.set_animation_loop(animation_name, true)
    var cell_width := texture_width / count
    for index in range(count):
        var atlas := AtlasTexture.new()
        atlas.atlas = texture
        atlas.region = Rect2(index * cell_width, 0, cell_width, texture_height)
        frames.add_frame(animation_name, atlas)
    preview.sprite_frames = frames
    preview.animation = animation_name
    preview.play()
    current_frames = frames
    status.text = "Podgląd: %d klatek, %d FPS. Animacja: %s." % [count, int(fps.value), animation_name]

func _selected_character() -> Dictionary:
    if character_select == null or character_select.item_count == 0:
        return {"id": "nowa_postac", "name": "Nowa postać", "path": ""}
    var metadata = character_select.get_item_metadata(character_select.selected)
    if typeof(metadata) == TYPE_DICTIONARY:
        return metadata
    return {"id": "nowa_postac", "name": character_select.get_item_text(character_select.selected), "path": ""}

func _profile_path() -> String:
    var character := _selected_character()
    return PROFILE_DIR.path_join(str(character.get("id", "nowa_postac")) + ".json")

func _save_character_profile() -> void:
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PROFILE_DIR))
    var character := _selected_character()
    var data := {
        "character": str(character.get("name", "Nowa postać")),
        "sheet_path": sheet_path.text.strip_edges(),
        "frame_count": int(frame_count.value),
        "fps": int(fps.value),
        "animation": animation_select.get_item_text(animation_select.selected)
    }
    var file := FileAccess.open(_profile_path(), FileAccess.WRITE)
    if file == null:
        status.text = "Nie udało się zapisać profilu."
        return
    file.store_string(JSON.stringify(data, "\t"))
    file.close()
    status.text = "Zapisano profil postaci na tym urządzeniu."

func _load_character_profile(_index: int = 0) -> void:
    if character_select == null or sheet_path == null:
        return
    var character := _selected_character()
    sheet_path.text = str(character.get("path", ""))
    frame_count.value = 1
    fps.value = 8
    animation_select.select(0)

    var path := _profile_path()
    if FileAccess.file_exists(path):
        var file := FileAccess.open(path, FileAccess.READ)
        if file != null:
            var parsed = JSON.parse_string(file.get_as_text())
            file.close()
            if typeof(parsed) == TYPE_DICTIONARY:
                sheet_path.text = str(parsed.get("sheet_path", sheet_path.text))
                frame_count.value = int(parsed.get("frame_count", 1))
                fps.value = int(parsed.get("fps", 8))
                var animation_name := str(parsed.get("animation", "idle"))
                for index in range(animation_select.item_count):
                    if animation_select.get_item_text(index) == animation_name:
                        animation_select.select(index)
                        break
    if not str(character.get("path", "")).is_empty():
        _refresh_preview()
    else:
        status.text = "Brak grafiki bazowej. Dodaj plik *_baza.png do folderu postaci."
