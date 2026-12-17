extends Sprite2D
## Uniwersalny, proceduralny kontroler ruchu dla postaci i zwierząt.
## Działa z pojedynczym PNG *_baza.png — bez osobnych klatek animacji.
## Można go przypisać do Sprite2D dowolnej postaci.
## CharacterBody2D z velocity: idle/walk/run/jump/turn.
## Area2D lub zwykły Node2D: idle/turn; po dodaniu velocity również walk/run.

@export_group("Idle")
@export var idle_height: float = 1.2
@export var idle_rate: float = 1.8
@export var idle_breathing: float = 0.012

@export_group("Ruch")
@export var walk_height: float = 2.2
@export var walk_rate: float = 9.0
@export var run_threshold: float = 1.15
@export var reference_speed: float = 190.0
@export var run_bounce_multiplier: float = 1.35

@export_group("Obrót i płynność")
@export var turn_tilt: float = 0.025
@export var smoothness: float = 11.0
@export var face_horizontal_direction: bool = true

@export_group("Skok")
@export var jump_duration: float = 0.38
@export var jump_height: float = 13.0
@export var jump_tilt: float = 0.035

var _clock := 0.0
var _step_phase := 0.0
var _base_position := Vector2.ZERO
var _base_rotation := 0.0
var _base_scale := Vector2.ONE
var _motion_source: Node
var _jump_time := 0.0
var _last_facing := 1.0
var current_motion := "idle"

func _ready() -> void:
    _base_position = position
    _base_rotation = rotation
    _base_scale = scale
    _motion_source = get_parent()
    centered = true
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

## Wywołaj z logiki skoku: $Sprite2D.play_jump()
func play_jump() -> void:
    _jump_time = maxf(jump_duration, 0.05)

## Pozwala ręcznie wymusić animację, np. dla zwierzęcia niezależnego od gracza.
func play_motion(motion: String) -> void:
    if motion in ["idle", "walk", "run", "jump"]:
        current_motion = motion
        if motion == "jump":
            play_jump()

func _read_velocity() -> Vector2:
    if not is_instance_valid(_motion_source):
        return Vector2.ZERO
    for property_info in _motion_source.get_property_list():
        if str(property_info.get("name", "")) == "velocity":
            var value: Variant = _motion_source.get("velocity")
            if value is Vector2:
                return value
            break
    return Vector2.ZERO

func _process(delta: float) -> void:
    _clock += delta
    var movement := _read_velocity()
    var speed_ratio := clampf(movement.length() / maxf(reference_speed, 1.0), 0.0, 1.5)
    var moving := speed_ratio > 0.035
    var running := speed_ratio >= run_threshold

    if face_horizontal_direction and absf(movement.x) > 2.0:
        var new_facing := -1.0 if movement.x < 0.0 else 1.0
        if new_facing != _last_facing:
            _last_facing = new_facing
            rotation = _base_rotation + turn_tilt * new_facing
        flip_h = movement.x < 0.0

    if _jump_time > 0.0:
        _jump_time = maxf(0.0, _jump_time - delta)
        current_motion = "jump"
    elif running:
        current_motion = "run"
    elif moving:
        current_motion = "walk"
    elif current_motion != "idle":
        current_motion = "idle"

    var target_offset := 0.0
    var target_rotation := _base_rotation
    var target_scale := _base_scale

    match current_motion:
        "jump":
            var progress := 1.0 - (_jump_time / maxf(jump_duration, 0.05))
            target_offset = -sin(progress * PI) * jump_height
            target_rotation += sin(progress * PI) * jump_tilt
        "run", "walk":
            var rate := walk_rate * (run_bounce_multiplier if running else 1.0)
            _step_phase += delta * rate * clampf(speed_ratio, 0.65, 1.5)
            target_offset = -absf(sin(_step_phase)) * walk_height * minf(speed_ratio, 1.0)
            target_rotation += sin(_step_phase * 0.5) * 0.008
            target_scale.y = _base_scale.y * (1.0 + absf(sin(_step_phase)) * 0.012)
        _:
            target_offset = sin(_clock * idle_rate) * idle_height
            var breath := sin(_clock * idle_rate * 0.7)
            target_scale = Vector2(_base_scale.x * (1.0 + breath * idle_breathing), _base_scale.y * (1.0 - breath * idle_breathing))
            target_rotation += sin(_clock * idle_rate * 0.55) * 0.006

    var blend := 1.0 - exp(-smoothness * delta)
    position = position.lerp(_base_position + Vector2(0.0, target_offset), blend)
    rotation = lerp_angle(rotation, target_rotation, blend)
    scale = scale.lerp(target_scale, blend)
