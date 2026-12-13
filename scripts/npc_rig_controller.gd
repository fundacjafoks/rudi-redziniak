extends Node2D
## Wspólny kontroler animacji szkieletowych NPC.
## Każda postać korzysta z własnej sceny rig, ale wspólnego interfejsu.

var _animation_player: AnimationPlayer
var _active_motion := ""

func _ready() -> void:
    _animation_player = get_node_or_null("AnimationPlayer") as AnimationPlayer
    play_motion("idle")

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
