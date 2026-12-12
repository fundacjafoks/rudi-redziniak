extends CharacterBody2D

@export var movement_speed: float = 190.0

func _physics_process(_delta: float) -> void:
    var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
    GameState.set_player_moving(direction.length() > 0.05)
    velocity = direction * movement_speed * GameState.get_movement_multiplier()
    move_and_slide()
