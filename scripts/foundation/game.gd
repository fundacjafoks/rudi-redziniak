extends Node2D

const SAVE_PATH := "user://rudi_foundation_save.json"
@onready var player: CharacterBody2D = $Player
@onready var pause_panel: PanelContainer = $HUD/PausePanel

func _ready() -> void:
    _load_player_position()
    _build_touch_controls()
    pause_panel.visible = false

func _unhandled_key_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        _toggle_pause()
        get_viewport().set_input_as_handled()

func _toggle_pause() -> void:
    pause_panel.visible = not pause_panel.visible
    get_tree().paused = pause_panel.visible

func _build_touch_controls() -> void:
    var controls := $HUD/TouchControls
    var pad := GridContainer.new()
    pad.columns = 3
    pad.position = Vector2(22, -178)
    pad.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    pad.add_theme_constant_override("h_separation", 5)
    pad.add_theme_constant_override("v_separation", 5)
    controls.add_child(pad)
    _add_pad_button(pad, "", "")
    _add_pad_button(pad, "▲", "move_up")
    _add_pad_button(pad, "", "")
    _add_pad_button(pad, "◀", "move_left")
    _add_pad_button(pad, "▼", "move_down")
    _add_pad_button(pad, "▶", "move_right")

    var pause_button := Button.new()
    pause_button.text = "PAUZA"
    pause_button.custom_minimum_size = Vector2(100, 48)
    pause_button.anchor_left = 1.0
    pause_button.anchor_right = 1.0
    pause_button.position = Vector2(-118, 18)
    pause_button.pressed.connect(_toggle_pause)
    controls.add_child(pause_button)

func _add_pad_button(parent: GridContainer, caption: String, action_name: String) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(54, 54)
    button.focus_mode = Control.FOCUS_NONE
    button.disabled = action_name.is_empty()
    if not action_name.is_empty():
        button.button_down.connect(func() -> void: Input.action_press(action_name))
        button.button_up.connect(func() -> void: Input.action_release(action_name))
        button.mouse_exited.connect(func() -> void: Input.action_release(action_name))
    parent.add_child(button)

func _on_resume_pressed() -> void:
    _toggle_pause()

func _on_save_pressed() -> void:
    var payload := {"player_position": [player.global_position.x, player.global_position.y], "version": 1}
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file:
        file.store_string(JSON.stringify(payload))
    _toggle_pause()

func _on_menu_pressed() -> void:
    get_tree().paused = false
    get_tree().change_scene_to_file("res://scenes/foundation/main_menu.tscn")

func _load_player_position() -> void:
    if not FileAccess.file_exists(SAVE_PATH):
        return
    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file == null:
        return
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    if parsed is Dictionary and parsed.has("player_position"):
        var coords: Array = parsed["player_position"]
        if coords.size() == 2:
            player.global_position = Vector2(float(coords[0]), float(coords[1]))
