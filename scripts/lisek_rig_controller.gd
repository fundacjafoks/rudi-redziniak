extends Node2D
## Steruje animacjami Rudiego na jego istniejącym szkielecie.

const RUDI_ANIMATION_LIBRARY = preload("res://scripts/rudi_animation_library.gd")

@export var movement_threshold: float = 5.0
@export var run_threshold: float = 245.0

var _animation_player: AnimationPlayer
var _base_scale := Vector2.ONE
var _active_animation := ""
var _manual_motion := false

func _ready() -> void:
    _base_scale = scale
    _animation_player = get_node_or_null("AnimationPlayer") as AnimationPlayer
    if _animation_player != null:
        RUDI_ANIMATION_LIBRARY.install(_animation_player)
        _animation_player.animation_finished.connect(_on_animation_finished)
    _play_animation("idle")

func _process(_delta: float) -> void:
    var player := get_parent() as CharacterBody2D
    if player == null:
        return

    var movement: Vector2 = player.velocity
    if absf(movement.x) > 1.0:
        scale.x = absf(_base_scale.x) * (-1.0 if movement.x < 0.0 else 1.0)

    if _manual_motion:
        return

    var speed := movement.length()
    var next_animation := "idle"
    if bool(player.get("is_running")) and speed >= movement_threshold:
        next_animation = "run"
    elif speed >= movement_threshold:
        next_animation = "walk"
    _play_animation(next_animation)

func _play_animation(animation_name: String) -> void:
    if _animation_player == null or _active_animation == animation_name:
        return
    if not _animation_player.has_animation(animation_name):
        return
    _active_animation = animation_name
    _animation_player.play(animation_name)

## Uruchamia czynność Rudiego: sit, eat, sleep, jump lub talk.
## Ruch pozostaje zablokowany animacyjnie do clear_motion(); jump kończy się sam.
func play_motion(motion: String) -> bool:
    var allowed := ["idle", "walk", "run", "sit", "eat", "sleep", "jump", "talk"]
    if not allowed.has(motion) or _animation_player == null or not _animation_player.has_animation(motion):
        return false
    _manual_motion = motion not in ["idle", "walk", "run"]
    _play_animation(motion)
    return true

func clear_motion() -> void:
    _manual_motion = false

func get_active_motion() -> String:
    return _active_animation

func _on_animation_finished(animation_name: StringName) -> void:
    if str(animation_name) == "jump" and _manual_motion:
        _manual_motion = false
        var player := get_parent() as CharacterBody2D
        if player != null and player.has_method("finish_jump"):
            player.call("finish_jump")
        _play_animation("idle")
