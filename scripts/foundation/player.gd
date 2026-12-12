extends CharacterBody2D

@export var speed: float = 190.0
@onready var rig: Node2D = $LisekRig

func _physics_process(_delta: float) -> void:
    var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
    velocity = direction * speed
    move_and_slide()
    if absf(velocity.x) > 1.0:
        rig.scale.x = absf(rig.scale.x) * (-1.0 if velocity.x < 0.0 else 1.0)
    var animation_player := rig.get_node_or_null("AnimationPlayer") as AnimationPlayer
    if animation_player:
        var target := "walk" if velocity.length() > 5.0 else "idle"
        if animation_player.current_animation != target:
            animation_player.play(target)
