extends Node2D
## Wspólny kontroler animacji i testowego patrolowania NPC.
## Każda postać korzysta z własnej sceny rig, ale wspólnego interfejsu.

@export var patrol_radius: float = 88.0
@export var move_speed: float = 24.0
@export var pause_min: float = 1.2
@export var pause_max: float = 3.0

var _animation_player: AnimationPlayer
var _active_motion := ""
var _npc_root: Node2D
var _home_position := Vector2.ZERO
var _target_position := Vector2.ZERO
var _wait_remaining := 0.0

func _ready() -> void:
    _animation_player = get_node_or_null("AnimationPlayer") as AnimationPlayer
    _npc_root = get_parent() as Node2D
    if _npc_root != null:
        _home_position = _npc_root.position
        _choose_next_target()
    play_motion("idle")

func _process(delta: float) -> void:
    if _npc_root == null or not is_instance_valid(_npc_root):
        return

    if _wait_remaining > 0.0:
        _wait_remaining = maxf(0.0, _wait_remaining - delta)
        play_motion("idle")
        return

    var offset := _target_position - _npc_root.position
    if offset.length() <= 4.0:
        _npc_root.position = _target_position
        play_motion("idle")
        _wait_remaining = randf_range(pause_min, pause_max)
        _choose_next_target()
        return

    var direction := offset.normalized()
    _npc_root.position += direction * minf(move_speed * delta, offset.length())
    set_facing(direction.x)
    play_motion("walk")

func _choose_next_target() -> void:
    var angle := randf_range(0.0, TAU)
    var distance := sqrt(randf()) * maxf(patrol_radius, 0.0)
    _target_position = _home_position + Vector2(cos(angle), sin(angle)) * distance

func play_motion(motion: String) -> void:
    if motion not in ["idle", "walk"]:
        return
    if _animation_player == null:
        _animation_player = get_node_or_null("AnimationPlayer") as AnimationPlayer
    if _animation_player == null or _active_motion == motion:
        return
    if not _animation_player.has_animation(motion):
        push_warning("Brak animacji '%s' w riga NPC: %s" % [motion, name])
        return
    _active_motion = motion
    _animation_player.play(motion)

func set_facing(direction: float) -> void:
    if absf(direction) < 0.01:
        return
    var facing := -1.0 if direction < 0.0 else 1.0
    scale.x = absf(scale.x) * facing
