extends Node2D
## Uniwersalny rig dla antropomorficznych postaci: dwie ręce i dwie nogi.
## Ubrania dodawaj jako dzieci odpowiedniej części — odziedziczą jej ruch.

@export_group("Źródło ruchu")
@export var motion_source_path: NodePath = NodePath("..")
@export var reference_speed: float = 190.0
@export_range(1.0, 2.0, 0.05) var run_threshold: float = 1.15

@export_group("Części ciała")
@export var body_path: NodePath = NodePath("Tulow")
@export var head_path: NodePath = NodePath("Glowa")
@export var left_arm_path: NodePath = NodePath("RekaLewa")
@export var right_arm_path: NodePath = NodePath("RekaPrawa")
@export var left_leg_path: NodePath = NodePath("NogaLewa")
@export var right_leg_path: NodePath = NodePath("NogaPrawa")
@export var tail_path: NodePath = NodePath("Ogon")
@export var ears_path: NodePath = NodePath("Uszy")
@export var left_wing_path: NodePath = NodePath("SkrzydloLewe")
@export var right_wing_path: NodePath = NodePath("SkrzydloPrawe")

@export_group("Animacja")
@export var walk_frequency: float = 8.0
@export var run_frequency: float = 12.0
@export var leg_swing: float = 0.48
@export var arm_swing: float = 0.34
@export var tail_sway: float = 0.22
@export var ear_sway: float = 0.07
@export var smoothness: float = 14.0
@export var idle_breathing: float = 0.018
@export var jump_duration: float = 0.42
@export var wing_frequency: float = 13.0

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
    _register_part("left_arm", left_arm_path)
    _register_part("right_arm", right_arm_path)
    _register_part("left_leg", left_leg_path)
    _register_part("right_leg", right_leg_path)
    _register_part("tail", tail_path)
    _register_part("ears", ears_path)
    _register_part("left_wing", left_wing_path)
    _register_part("right_wing", right_wing_path)

func _register_part(key: String, path: NodePath) -> void:
    var node := get_node_or_null(path) as Node2D
    if node == null:
        return
    _parts[key] = node
    _base_rotation[key] = node.rotation
    _base_position[key] = node.position
    _base_scale[key] = node.scale

func play_jump() -> void:
    _jump_time = maxf(jump_duration, 0.05)
    _motion = "jump"

## Dostępne stany: idle, walk, run, fly, jump.
func play_motion(name: String) -> void:
    if name in ["idle", "walk", "run", "fly"]:
        _motion = name
        _jump_time = 0.0
    elif name == "jump":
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
    var jump_factor := 1.0 if _motion == "jump" else 0.0

    # Dwie nogi pracują naprzemiennie, a dwie ręce wykonują przeciwny ruch.
    _set_rotation("left_leg", swing * leg_swing if moving else 0.0, blend)
    _set_rotation("right_leg", -swing * leg_swing if moving else 0.0, blend)
    _set_rotation("left_arm", -swing * arm_swing if moving else 0.0, blend)
    _set_rotation("right_arm", swing * arm_swing if moving else 0.0, blend)

    _set_rotation("tail", sin(_clock * 2.4) * tail_sway if not moving else sin(_phase * 0.5) * tail_sway, blend)
    _set_rotation("ears", sin(_clock * 3.0) * ear_sway, blend)
    _set_rotation("head", sin(_clock * 2.0) * 0.025, blend)
    var wing_swing := sin(_clock * wing_frequency) * 0.55 if _motion == "fly" else 0.0
    _set_rotation("left_wing", wing_swing, blend)
    _set_rotation("right_wing", -wing_swing, blend)

    _set_position_y("body", -absf(swing) * 2.0 if moving else sin(_clock * 1.8), blend)
    _set_position_y("head", -jump_factor * 2.0, blend)
    _set_position_y("left_leg", jump_factor * 2.0, blend)
    _set_position_y("right_leg", jump_factor * 2.0, blend)
    _set_body_breath(blend)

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

func _set_body_breath(blend: float) -> void:
    if not _parts.has("body"):
        return
    var node: Node2D = _parts["body"]
    var base: Vector2 = _base_scale["body"]
    var breath := sin(_clock * 1.8) * idle_breathing if _motion == "idle" else 0.0
    node.scale = node.scale.lerp(Vector2(base.x * (1.0 + breath), base.y * (1.0 - breath)), blend)
