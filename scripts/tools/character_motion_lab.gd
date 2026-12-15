extends Control
## Laboratorium ruchu dla wszystkich bazowych postaci.
## Obecne *_baza.png animujemy jako całą sylwetkę; niezależny ruch kończyn
## wymaga osobnych warstw danego zwierzęcia.

const CATALOG = preload("res://scripts/character_catalog.gd")


var character_select: OptionButton
var status_label: Label
var preview_body: CharacterBody2D
var preview_rig: Node2D
var preview_animation: AnimationPlayer
var current_motion := "idle"

func _ready() -> void:
    _build_ui()
    _populate_characters()
    _load_selected_character()

func _build_ui() -> void:
    var root := VBoxContainer.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_theme_constant_override("separation", 12)
    root.offset_left = 18
    root.offset_top = 18
    root.offset_right = -18
    root.offset_bottom = -18
    add_child(root)

    var heading := Label.new()
    heading.text = "LABORATORIUM RUCHU POSTACI"
    heading.add_theme_font_size_override("font_size", 25)
    root.add_child(heading)

    var description := Label.new()
    description.text = "Wybierz zwierzę i sprawdź rzeczywiste animacje szkieletowe: postój, chód, bieg i skok. Podgląd korzysta z tego samego rigu co postacie w grze."
    description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    root.add_child(description)

    var controls := HBoxContainer.new()
    controls.add_theme_constant_override("separation", 8)
    root.add_child(controls)

    character_select = OptionButton.new()
    character_select.custom_minimum_size.x = 220
    character_select.item_selected.connect(_load_selected_character)
    controls.add_child(character_select)

    _add_motion_button(controls, "Postój", "idle")
    _add_motion_button(controls, "Chód", "walk")
    _add_motion_button(controls, "Bieg", "run")
    var jump_button := Button.new()
    jump_button.text = "Skok"
    jump_button.pressed.connect(_play_jump)
    controls.add_child(jump_button)

    var viewport_container := SubViewportContainer.new()
    viewport_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
    viewport_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    viewport_container.stretch = true
    root.add_child(viewport_container)

    var viewport := SubViewport.new()
    viewport.size = Vector2i(900, 520)
    viewport.transparent_bg = false
    viewport_container.add_child(viewport)

    var background := ColorRect.new()
    background.color = Color("#dce8d5")
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    viewport.add_child(background)

    preview_body = CharacterBody2D.new()
    preview_body.position = Vector2(450, 420)
    viewport.add_child(preview_body)

    var ground := ColorRect.new()
    ground.color = Color("#8eaa78")
    ground.position = Vector2(0, 420)
    ground.size = Vector2(900, 100)
    viewport.add_child(ground)

    status_label = Label.new()
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    root.add_child(status_label)

    var back := Button.new()
    back.text = "Wróć do edytora postaci"
    back.pressed.connect(func() -> void:
        get_tree().change_scene_to_file("res://scenes/tools/character_editor.tscn")
    )
    root.add_child(back)

func _add_motion_button(parent: Node, caption: String, motion: String) -> void:
    var button := Button.new()
    button.text = caption
    button.pressed.connect(_set_motion.bind(motion))
    parent.add_child(button)

func _populate_characters() -> void:
    var entries := CATALOG.list_characters()
    for entry in entries:
        var character_id := str(entry.get("id", ""))
        var display := character_id.replace("_", " ").capitalize()
        if character_id == "myszka_tedi":
            display = "Myszka Tedi"
        elif character_id == "chomik_europejski":
            display = "Chomik europejski"
        elif character_id == "zajac":
            display = "Zając"
        character_select.add_item(display)
        character_select.set_item_metadata(character_select.item_count - 1, character_id)

func _load_selected_character(_index: int = 0) -> void:
    if character_select == null or character_select.item_count == 0:
        return
    var character_id := str(character_select.get_item_metadata(character_select.selected))
    var rig_path := "res://assets/characters/%s/animations/rig/%s_rig.tscn" % [character_id, character_id]
    if not ResourceLoader.exists(rig_path):
        status_label.text = "Brak przygotowanego rigu szkieletowego dla: " + character_id
        return
    var packed := load(rig_path) as PackedScene
    if packed == null:
        status_label.text = "Nie można wczytać rigu: " + rig_path
        return
    if is_instance_valid(preview_rig):
        preview_rig.queue_free()
    preview_rig = packed.instantiate() as Node2D
    if preview_rig == null:
        status_label.text = "Nieprawidłowa scena rigu: " + rig_path
        return
    preview_rig.scale = Vector2.ONE * 0.25
    preview_body.add_child(preview_rig)
    preview_animation = preview_rig.get_node_or_null("AnimationPlayer") as AnimationPlayer
    if preview_animation == null:
        status_label.text = "Rig nie zawiera AnimationPlayer: " + character_id
        return
    _set_motion("idle")
    status_label.text = "Wybrano: %s — podgląd pełnego rigu szkieletowego." % character_select.get_item_text(character_select.selected)

func _set_motion(motion: String) -> void:
    current_motion = motion
    if preview_animation != null and preview_animation.has_animation(motion):
        preview_animation.play(motion)
        if status_label != null:
            status_label.text = "Tryb: %s — animacja szkieletowa." % motion
    elif status_label != null:
        status_label.text = "Brak animacji '%s' dla wybranego zwierzęcia." % motion

func _play_jump() -> void:
    _set_motion("jump")
