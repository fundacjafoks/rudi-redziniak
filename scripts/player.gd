extends CharacterBody2D

@export var movement_speed: float = 190.0
@export_range(1.0, 3.0, 0.05) var run_speed_multiplier: float = 1.65

var is_running: bool = false
var _touch_actions: Dictionary = {
    "move_left": false,
    "move_right": false,
    "move_up": false,
    "move_down": false
}
var _jump_locked := false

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

    is_running = Input.is_action_pressed("run")
    var speed_multiplier := run_speed_multiplier if is_running else 1.0
    GameState.set_player_moving(direction.length() > 0.05)
    velocity = direction * movement_speed * speed_multiplier * GameState.get_movement_multiplier()

    # Skok jest animacją wizualną w rzucie z góry; nie zmienia kolizji ani
    # położenia logicznego gracza, dzięki czemu nie zaburza poruszania po mapie.
    if Input.is_action_just_pressed("jump") and not _jump_locked:
        _start_jump()

    move_and_slide()

func _start_jump() -> void:
    var rig := get_node_or_null("RudiRig")
    if rig != null and rig.has_method("play_motion"):
        if bool(rig.call("play_motion", "jump")):
            _jump_locked = true
            return
    _jump_locked = false

func finish_jump() -> void:
    _jump_locked = false
