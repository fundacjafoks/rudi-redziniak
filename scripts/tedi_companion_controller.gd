extends Area2D
## Myszka Tedi podąża za Rudim jako stały towarzysz wyprawy.
## Kontroler udostępnia velocity, z której korzysta character_visual.gd.

@export var follow_speed: float = 235.0
@export var acceleration: float = 900.0
@export var follow_distance: float = 54.0
@export var catch_up_distance: float = 260.0

var velocity: Vector2 = Vector2.ZERO
var follow_target: Node2D
var _last_direction: Vector2 = Vector2.LEFT
var _command_mode: String = "follow"
var _stay_position: Vector2 = Vector2.ZERO

func configure(target: Node2D) -> void:
    follow_target = target
    _command_mode = "follow"


func command_follow() -> void:
    _command_mode = "follow"
    if is_instance_valid(follow_target):
        _last_direction = (global_position - follow_target.global_position).normalized()


func command_stay() -> void:
    _command_mode = "stay"
    _stay_position = global_position
    velocity = Vector2.ZERO


func command_come() -> void:
    # Podejdź do Rudiego, a następnie automatycznie wróć do podążania.
    _command_mode = "come"

func _process(delta: float) -> void:
    if _command_mode == "stay":
        velocity = Vector2.ZERO
        global_position = _stay_position
        return
    if not is_instance_valid(follow_target):
        velocity = Vector2.ZERO
        return

    var target_velocity := Vector2.ZERO
    for property_info in follow_target.get_property_list():
        if str(property_info.get("name", "")) == "velocity":
            var value: Variant = follow_target.get("velocity")
            if value is Vector2:
                target_velocity = value
            break

    if target_velocity.length() > 2.0:
        _last_direction = target_velocity.normalized()

    var destination := follow_target.global_position - _last_direction * follow_distance + Vector2(0.0, 14.0)
    var offset := destination - global_position
    var distance := offset.length()

    # Gdy Rudi oddali się bardzo daleko (np. po zmianie położenia),
    # Tedi wraca w pobliże zamiast próbować przemierzać całą mapę.
    if distance > catch_up_distance:
        global_position = destination
        velocity = Vector2.ZERO
        return

    if distance < 8.0:
        velocity = velocity.move_toward(Vector2.ZERO, acceleration * delta)
        if _command_mode == "come":
            _command_mode = "follow"
    else:
        var desired_speed := minf(follow_speed, distance * 3.5)
        var desired_velocity := offset.normalized() * desired_speed
        velocity = velocity.move_toward(desired_velocity, acceleration * delta)

    global_position += velocity * delta
