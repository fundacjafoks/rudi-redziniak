extends CharacterBody2D

const InputSetup = preload("res://assets/characters/input_setup.gd")

@export var walk_speed := 180.0
@export var run_speed := 320.0
@export var accel := 1600.0
@export var jump_velocity := -520.0
@export var gravity := 1400.0

@onready var visual: Node2D = $Visual
@onready var anim: AnimationPlayer = $Visual/AnimationPlayer

var _was_on_floor := true
var _current := ""
var _land_left := 0.0


func _ready() -> void:
	InputSetup.ensure()
	_play("idle")


func _physics_process(delta: float) -> void:
	var dir := Input.get_axis("move_left", "move_right")
	var running := Input.is_action_pressed("run")
	var speed := run_speed if running else walk_speed

	if not is_on_floor():
		velocity.y += gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity

	velocity.x = move_toward(velocity.x, dir * speed, accel * delta)
	move_and_slide()

	if dir != 0.0:
		visual.scale.x = absf(visual.scale.x) * signf(dir)

	_update_animation(dir, running, delta)
	_was_on_floor = is_on_floor()


func _update_animation(dir: float, running: bool, delta: float) -> void:
	if not is_on_floor():
		_land_left = 0.0
		_play("jump")
		return
	if not _was_on_floor:
		_land_left = anim.get_animation("land").length if anim.has_animation("land") else 0.0
		_play("land")
		return
	if _land_left > 0.0:
		_land_left -= delta
		return
	if dir == 0.0:
		_play("idle")
	elif running:
		_play("run")
	else:
		_play("walk")


func _play(anim_name: String) -> void:
	if anim_name == _current:
		return
	if not anim.has_animation(anim_name):
		anim_name = "walk" if anim_name == "run" else "idle"
	_current = anim_name
	anim.play(anim_name)
