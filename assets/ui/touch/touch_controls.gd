extends CanvasLayer

const InputSetup = preload("res://assets/characters/input_setup.gd")

@export var always_show := false
@export var margin := 40.0
@export var button_size := 160.0
@export_range(0.1, 1.0) var button_alpha := 0.6


func _ready() -> void:
	InputSetup.ensure()
	visible = always_show or DisplayServer.is_touchscreen_available()
	for b in get_children():
		if b is TouchScreenButton:
			b.modulate.a = button_alpha
	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void:
	var s := get_viewport().get_visible_rect().size
	var d := button_size
	var y := s.y - d - margin
	$Left.position = Vector2(margin, y)
	$Right.position = Vector2(margin + d + 20.0, y)
	$Run.position = Vector2(s.x - 2.0 * d - margin - 20.0, y)
	$Jump.position = Vector2(s.x - d - margin, y)
