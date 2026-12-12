extends Sprite2D
## Uniwersalna animacja proceduralna dla pojedynczego PNG.
## Nie wymaga arkusza klatek ani osobnych animacji dla każdej postaci.
## Ruch wykrywany jest automatycznie na podstawie prędkości rodzica.

@export var idle_height: float = 1.2
@export var idle_rate: float = 1.8
@export var walk_height: float = 2.2
@export var walk_rate: float = 9.0
@export var run_threshold: float = 0.72
@export var reference_speed: float = 190.0
@export var turn_tilt: float = 0.025
@export var smoothness: float = 11.0
@export var face_horizontal_direction: bool = true

var _clock := 0.0
var _step_phase := 0.0
var _base_position := Vector2.ZERO
var _base_rotation := 0.0
var _body: CharacterBody2D
var _jump_time := 0.0
var _last_facing := 1.0
var current_motion := "idle"

func _ready() -> void:
    _base_position = position
    _base_rotation = rotation
    _body = get_parent() as CharacterBody2D
    centered = true
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func play_jump() -> void:
    # Krótki podskok wizualny; można wywołać z mechaniki skoku postaci.
    _jump_time = 0.38

func _process(delta: float) -> void:
    _clock += delta
    var movement := Vector2.ZERO
    if is_instance_valid(_body):
        movement = _body.velocity

    var speed_ratio := clampf(movement.length() / maxf(reference_speed, 1.0), 0.0, 1.5)
    var moving := speed_ratio > 0.035
    var running := speed_ratio >= run_threshold

    if face_horizontal_direction and absf(movement.x) > 2.0:
        var new_facing := -1.0 if movement.x < 0.0 else 1.0
        if new_facing != _last_facing:
            _last_facing = new_facing
            # Delikatny impuls obrotu przy zmianie kierunku.
            rotation = _base_rotation + turn_tilt * new_facing
        flip_h = movement.x < 0.0

    if _jump_time > 0.0:
        _jump_time = maxf(0.0, _jump_time - delta)
        current_motion = "jump"
    elif running:
        current_motion = "run"
    elif moving:
        current_motion = "walk"
    else:
        current_motion = "idle"

    var target_offset := 0.0
    var target_rotation := _base_rotation
    if current_motion == "jump":
        var progress := 1.0 - (_jump_time / 0.38)
        target_offset = -sin(progress * PI) * 13.0
        target_rotation += sin(progress * PI) * 0.035
    elif moving:
        var rate := walk_rate * (1.35 if running else 1.0)
        _step_phase += delta * rate * clampf(speed_ratio, 0.65, 1.5)
        target_offset = -absf(sin(_step_phase)) * walk_height * minf(speed_ratio, 1.0)
        target_rotation += sin(_step_phase * 0.5) * 0.008
    else:
        target_offset = sin(_clock * idle_rate) * idle_height
        target_rotation += sin(_clock * idle_rate * 0.55) * 0.006

    var blend := 1.0 - exp(-smoothness * delta)
    position = position.lerp(_base_position + Vector2(0.0, target_offset), blend)
    rotation = lerp_angle(rotation, target_rotation, blend)
