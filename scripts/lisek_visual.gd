extends Sprite2D
## Proceduralny kontroler wizualny pojedynczej grafiki Liska.
## Nie zastępuje animacji klatkowej i nie modyfikuje tekstury źródłowej.

@export var idle_bob_height: float = 1.5
@export var idle_speed: float = 2.2
@export var walk_bob_height: float = 2.5
@export var walk_speed: float = 10.0
@export var horizontal_facing: bool = true

var _time := 0.0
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

    var is_walking := movement.length() > 5.0
    if horizontal_facing and absf(movement.x) > 2.0:
        flip_h = movement.x < 0.0

    if is_walking:
        var phase := _time * walk_speed
        position = _base_position + Vector2(0.0, -absf(sin(phase)) * walk_bob_height)
        rotation = _base_rotation + sin(phase) * 0.018
    else:
        position = _base_position + Vector2(0.0, sin(_time * idle_speed) * idle_bob_height)
        rotation = _base_rotation + sin(_time * idle_speed * 0.5) * 0.008
