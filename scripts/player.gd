extends CharacterBody2D

@export var movement_speed: float = 190.0

var _touch_actions: Dictionary = {
    "move_left": false,
    "move_right": false,
    "move_up": false,
    "move_down": false
}

func set_touch_action(action: String, pressed: bool) -> void:
    if _touch_actions.has(action):
        _touch_actions[action] = pressed

func _physics_process(_delta: float) -> void:
    var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
    var touch_direction := Vector2(
        float(_touch_actions["move_right"]) - float(_touch_actions["move_left"]),
        float(_touch_actions["move_down"]) - float(_touch_actions["move_up"])
    )
    if touch_direction.length_squared() > 0.0:
        direction = (direction + touch_direction).normalized()
    GameState.set_player_moving(direction.length() > 0.05)
    velocity = direction * movement_speed * GameState.get_movement_multiplier()
    move_and_slide()
