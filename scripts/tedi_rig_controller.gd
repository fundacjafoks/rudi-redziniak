extends Node2D
## Steruje animacją szkieletowej Myszki Tedi na podstawie ruchu jej kontrolera.
## Tedi pozostaje towarzyszem Rudiego; logika podążania jest w tedi_companion_controller.gd.

@export var movement_threshold: float = 8.0
@export var run_threshold: float = 150.0

var _animation_player: AnimationPlayer
var _active_animation := ""
var _base_scale := Vector2.ONE

func _ready() -> void:
    _base_scale = scale
    _animation_player = get_node_or_null("AnimationPlayer") as AnimationPlayer
    _play_animation("idle")

func _process(_delta: float) -> void:
    var companion := get_parent()
    if companion == null:
        return

    var movement := Vector2.ZERO
    for property_info in companion.get_property_list():
        if str(property_info.get("name", "")) == "velocity":
            var value: Variant = companion.get("velocity")
            if value is Vector2:
                movement = value
            break

    if absf(movement.x) > 1.0:
        scale.x = absf(_base_scale.x) * (-1.0 if movement.x < 0.0 else 1.0)

    var next_animation := "idle"
    if movement.length() >= run_threshold:
        next_animation = "run"
    elif movement.length() >= movement_threshold:
        next_animation = "walk"
    _play_animation(next_animation)

func _play_animation(animation_name: String) -> void:
    if _animation_player == null:
        _animation_player = get_node_or_null("AnimationPlayer") as AnimationPlayer
    if _animation_player == null:
        return
    if _active_animation == animation_name and _animation_player.current_animation == animation_name and _animation_player.is_playing():
        return
    if not _animation_player.has_animation(animation_name):
        push_warning("Myszka Tedi: brak animacji " + animation_name)
        return
    _active_animation = animation_name
    _animation_player.play(animation_name)

func play_motion(motion: String) -> void:
    if motion in ["idle", "walk", "run"]:
        _play_animation(motion)
