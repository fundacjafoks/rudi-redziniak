extends Sprite2D
## Tymczasowa animacja wizualna dla pojedynczej grafiki bazowej.
## Nie tworzy nowych klatek sprite'a; zachowuje oryginalny wygląd PNG.

@export var idle_bob_height: float = 2.0
@export var idle_speed: float = 2.4
@export var walk_bob_height: float = 3.5
@export var walk_speed: float = 12.0
@export var walk_tilt: float = 0.035

var _time := 0.0
var _base_position := Vector2.ZERO
var _base_scale := Vector2.ONE

func _ready() -> void:
    _base_position = position
    _base_scale = scale

func _process(delta: float) -> void:
    _time += delta
    var moving := false
    var parent_body := get_parent() as CharacterBody2D
    if parent_body != null:
        moving = parent_body.velocity.length() > 5.0

    if moving:
        var phase := _time * walk_speed
        position = _base_position + Vector2(0.0, -absf(sin(phase)) * walk_bob_height)
        rotation = sin(phase) * walk_tilt
        scale = _base_scale * Vector2(1.0 + absf(sin(phase)) * 0.018, 1.0 - absf(sin(phase)) * 0.018)
    else:
        position = _base_position + Vector2(0.0, sin(_time * idle_speed) * idle_bob_height)
        rotation = sin(_time * idle_speed * 0.5) * 0.012
        scale = _base_scale
