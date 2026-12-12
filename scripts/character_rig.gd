extends Node2D
## Uniwersalny rig części ciała dla zwierząt i postaci.
## Dodaj ten skrypt do węzła nadrzędnego postaci. Nazwy części są opcjonalne.
## Ubrania dodawaj jako dzieci odpowiedniej części (np. koszulka do Tułów).

@export_group("Źródło ruchu")
@export var motion_source_path: NodePath = NodePath("..")
@export var reference_speed: float = 190.0
@export var run_threshold: float = 1.15

@export_group("Części ciała — nazwy węzłów")
@export var body_path: NodePath = NodePath("Tułów")
@export var head_path: NodePath = NodePath("Głowa")
@export var front_arm_path: NodePath = NodePath("ŁapaPrzednia")
@export var back_arm_path: NodePath = NodePath("ŁapaTylna")
@export var front_leg_path: NodePath = NodePath("NogaPrzednia")
@export var back_leg_path: NodePath = NodePath("NogaTylna")
@export var tail_path: NodePath = NodePath("Ogon")
@export var ear_path: NodePath = NodePath("Uszy")
@export var wing_left_path: NodePath = NodePath("SkrzydłoLewe")
@export var wing_right_path: NodePath = NodePath("SkrzydłoPrawe")

@export_group("Animacja")
@export var walk_frequency: float = 8.0
@export var run_frequency: float = 12.0
@export var leg_swing: float = 0.48
@export var arm_swing: float = 0.34
@export var tail_sway: float = 0.22
@export var ear_sway: float = 0.07
@export var head_bob: float = 0.035
@export var smoothness: float = 14.0
@export var idle_breathing: float = 0.018
@export var jump_duration: float = 0.42

var _parts: Dictionary = {}
var _base_rotation: Dictionary = {}
var _base_position: Dictionary = {}
var _base_scale: Dictionary = {}
var _clock := 0.0
var _phase := 0.0
var _jump_time := 0.0
var _motion := "idle"
var _source: Node

func _ready() -> void:
    _source = get_node_or_null(motion_source_path)
    _register_part("body", body_path)
    _register_part("head", head_path)
    _register_part("front_arm", front_arm_path)
    _register_part("back_arm", back_arm_path)
    _register_part("front_leg", front_leg_path)
    _register_part("back_leg", back_leg_path)
    _register_part("tail", tail_path)
    _register_part("ears", ear_path)
    _register_part("wing_left", wing_left_path)
    _register_part("wing_right", wing_right_path)

func _register_part(key: String, path: NodePath) -> void:
    var node := get_node_or_null(path) as Node2D
    if node == null:
        return
    _parts[key] = node
    _base_rotation[key] = node.rotation
    _base_position[key] = node.position
    _base_scale[key] = node.scale

## Wywołuj z logiki skoku: $CharacterRig.play_jump()
func play_jump() -> void:
    _jump_time = maxf(jump_duration, 0.05)
    _motion = "jump"

## Ręczne sterowanie, np. play_motion("fly") dla ptaka.
func play_motion(name: String) -> void:
    if name in ["idle", "walk", "run", "jump", "fly"]:
        _motion = name
        if name == "jump":
            play_jump()

func _read_velocity() -> Vector2:
    if not is_instance_valid(_source):
        return Vector2.ZERO
    for property_info in _source.get_property_list():
        if str(property_info.get("name", "")) == "velocity":
            var value: Variant = _source.get("velocity")
            if value is Vector2:
                return value
            break
    return Vector2.ZERO

func _process(delta: float) -> void:
    _clock += delta
    var velocity := _read_velocity()
    var speed_ratio := clampf(velocity.length() / maxf(reference_speed, 1.0), 0.0, 1.6)
    if _jump_time > 0.0:
        _jump_time = maxf(0.0, _jump_time - delta)
        _motion = "jump"
    elif _motion != "fly":
        if speed_ratio >= run_threshold:
            _motion = "run"
        elif speed_ratio > 0.035:
            _motion = "walk"
        else:
            _motion = "idle"

    var moving := _motion in ["walk", "run"]
    var frequency := run_frequency if _motion == "run" else walk_frequency
    if moving:
        _phase += delta * frequency * clampf(speed_ratio, 0.65, 1.5)

    var swing := sin(_phase)
    var blend := 1.0 - exp(-smoothness * delta)
    _set_rotation("front_leg", swing * leg_swing if moving else 0.0, blend)
    _set_rotation("back_leg", -swing * leg_swing if moving else 0.0, blend)
    _set_rotation("front_arm", -swing * arm_swing if moving else 0.0, blend)
    _set_rotation("back_arm", swing * arm_swing if moving else 0.0, blend)

    var jump_factor := 1.0 if _motion == "jump" else 0.0
    _set_rotation("tail", sin(_clock * 2.4) * tail_sway if not moving else sin(_phase * 0.5) * tail_sway, blend)
    _set_rotation("ears", sin(_clock * 3.0) * ear_sway, blend)
    _set_rotation("head", sin(_clock * 2.0) * 0.025 + swing * head_bob if moving else sin(_clock * 1.8) * 0.018, blend)
    _set_rotation("wing_left", sin(_clock * 13.0) * 0.55 if _motion == "fly" else 0.0, blend)
    _set_rotation("wing_right", -sin(_clock * 13.0) * 0.55 if _motion == "fly" else 0.0, blend)

    _set_position_y("body", -sin(_phase) * 2.0 if moving else sin(_clock * 1.8) * 1.0, blend)
    _set_position_y("head", -jump_factor * 2.0, blend)
    _set_position_y("front_leg", jump_factor * 2.0, blend)
    _set_position_y("back_leg", jump_factor * 2.0, blend)
    _set_body_breath(delta, blend)

func _set_rotation(key: String, offset: float, blend: float) -> void:
    if not _parts.has(key):
        return
    var node: Node2D = _parts[key]
    node.rotation = lerp_angle(node.rotation, float(_base_rotation[key]) + offset, blend)

func _set_position_y(key: String, offset: float, blend: float) -> void:
    if not _parts.has(key):
        return
    var node: Node2D = _parts[key]
    var target: Vector2 = _base_position[key]
    target.y += offset
    node.position = node.position.lerp(target, blend)

func _set_body_breath(_delta: float, blend: float) -> void:
    if not _parts.has("body"):
        return
    var node: Node2D = _parts["body"]
    var base: Vector2 = _base_scale["body"]
    var breath := sin(_clock * 1.8) * idle_breathing if _motion == "idle" else 0.0
    node.scale = node.scale.lerp(Vector2(base.x * (1.0 + breath), base.y * (1.0 - breath)), blend)
