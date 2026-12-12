extends Sprite2D
## Proceduralny kontroler wizualny pojedynczej grafiki Liska.
## Płynnie przechodzi między bezruchem i ruchem, nie deformuje tekstury.

@export var idle_bob_height: float = 1.2
@export var idle_speed: float = 1.8
@export var walk_bob_height: float = 2.2
@export var walk_speed: float = 9.0
@export var movement_reference_speed: float = 190.0
@export var horizontal_facing: bool = true
@export var transition_speed: float = 11.0

var _time := 0.0
var _walk_phase := 0.0
var _base_position := Vector2.ZERO
var _base_rotation := 0.0
var _body: CharacterBody2D

func _ready() -> void:
    _base_position = position
    _base_rotation = rotation
    _body = get_parent() as CharacterBody2D
    centered = true
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta: float) -> void:
    _time += delta
    var movement := Vector2.ZERO
    if is_instance_valid(_body):
        movement = _body.velocity

    var speed_ratio := clampf(movement.length() / maxf(movement_reference_speed, 1.0), 0.0, 1.35)
    var is_walking := speed_ratio > 0.035

    if horizontal_facing and absf(movement.x) > 2.0:
        flip_h = movement.x < 0.0

    var target_offset := 0.0
    var target_rotation := _base_rotation

    if is_walking:
        _walk_phase += delta * walk_speed * clampf(speed_ratio, 0.65, 1.35)
        # Dwa lekkie impulsy na cykl kroku; bez rozciągania grafiki.
        target_offset = -absf(sin(_walk_phase)) * walk_bob_height * minf(speed_ratio, 1.0)
        target_rotation += clampf(movement.x / maxf(movement_reference_speed, 1.0), -1.0, 1.0) * 0.018
        target_rotation += sin(_walk_phase * 0.5) * 0.006
    else:
        target_offset = sin(_time * idle_speed) * idle_bob_height
        target_rotation += sin(_time * idle_speed * 0.55) * 0.006

    var blend := 1.0 - exp(-transition_speed * delta)
    position = position.lerp(_base_position + Vector2(0.0, target_offset), blend)
    rotation = lerp_angle(rotation, target_rotation, blend)
