extends Node2D

const NAMES := [
	"bobr",
	"borsuk",
	"rys",
	"szop",
	"wydra",
	"zajac",
	"chomik",
	"mysz",
	"pig_cetkowany",
	"pig_sweter",
	"sarna",
	"sowa",
	"wilk",
	"dzik",
	"kret",
	"niedzwiedz",
	"pig_kardigan",
	"pig_ogrodniczki",
	"wiewiorka",
	"zyrafa",
	"lisek"
]

var _idx := 0
var _player: Node
var _button: Button


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_button = Button.new()
	_button.focus_mode = Control.FOCUS_NONE
	_button.position = Vector2(20, 20)
	_button.custom_minimum_size = Vector2(360, 90)
	_button.pressed.connect(_next)
	layer.add_child(_button)
	_spawn()


func _next() -> void:
	_idx = (_idx + 1) % NAMES.size()
	_spawn()


func _spawn() -> void:
	if _player:
		_player.queue_free()
	var n: String = NAMES[_idx]
	var scene := load("res://assets/characters/%s/%s_player.tscn" % [n, n]) as PackedScene
	_player = scene.instantiate()
	_player.position = Vector2(576, 580)
	add_child(_player)
	_button.text = "%s (%d/%d) - dotknij: nastepna" % [n, _idx + 1, NAMES.size()]
