extends Node2D
## Łączy szkielet Liska z ruchem gracza w głównej scenie.
## Rig ma własne animacje idle/walk; kierunek zmienia się razem z ruchem Rudiego.

@export var movement_threshold: float = 5.0

var _animation_player: AnimationPlayer
var _base_scale := Vector2.ONE
var _active_animation := ""

func _ready() -> void:
    _base_scale = scale
    _animation_player = get_node_or_null("AnimationPlayer") as AnimationPlayer
    _play_animation("idle")

func _process(_delta: float) -> void:
    var player := get_parent() as CharacterBody2D
    if player == null:
        return

    var movement: Vector2 = player.velocity
    if absf(movement.x) > 1.0:
        scale.x = absf(_base_scale.x) * (-1.0 if movement.x < 0.0 else 1.0)

    var next_animation := "walk" if movement.length() >= movement_threshold else "idle"
    _play_animation(next_animation)

func _play_animation(animation_name: String) -> void:
    if _animation_player == null or _active_animation == animation_name:
        return
    if not _animation_player.has_animation(animation_name):
        return
    _active_animation = animation_name
    _animation_player.play(animation_name)

## Interfejs przydatny później w edytorze postaci.
func play_motion(motion: String) -> void:
    if motion in ["idle", "walk"]:
        _play_animation(motion)
