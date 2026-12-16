extends Node2D
## Lekka grafika wektorowa i kolizje ścian budynku. Front pozostaje otwarty przy wejściu.

const TILE := 64.0
const BUILDING_TEXTURES := {
	"cottage": preload("res://assets/world/buildings/cottage.svg"),
	"workshop": preload("res://assets/world/buildings/workshop.svg"),
	"barn": preload("res://assets/world/buildings/barn.svg"),
	"shed": preload("res://assets/world/buildings/shed.svg"),
	"coop": preload("res://assets/world/buildings/coop.svg"),
	"well": preload("res://assets/world/buildings/well.svg"),
	"school": preload("res://assets/world/buildings/school.svg"),
	"fire_station": preload("res://assets/world/buildings/fire_station.svg"),
	"shop": preload("res://assets/world/buildings/shop.svg"),
	"clinic": preload("res://assets/world/buildings/clinic.svg"),
	"town_hall": preload("res://assets/world/buildings/town_hall.svg"),
	"windmill": preload("res://assets/world/buildings/windmill.svg"),
	"inn": preload("res://assets/world/buildings/inn.svg")
}
var data: Dictionary = {}

func configure(definition: Dictionary) -> void:
	data = definition.duplicate(true)
	_build_collisions()
	_build_visual()
	queue_redraw()

func _build_collisions() -> void:
	var size: Vector2i = data.get("size",Vector2i.ONE)
	var width := float(size.x)*TILE
	var height := float(size.y)*TILE
	var body := StaticBody2D.new()
	body.name = "BuildingWalls"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	_add_wall(body,Vector2(width*0.5,8),Vector2(width,16))
	_add_wall(body,Vector2(8,height*0.5),Vector2(16,height))
	_add_wall(body,Vector2(width-8,height*0.5),Vector2(16,height))
	var door_width := minf(38.0,width*0.55)
	var side_width := maxf((width-door_width)*0.5,8.0)
	_add_wall(body,Vector2(side_width*0.5,height-8),Vector2(side_width,16))
	_add_wall(body,Vector2(width-side_width*0.5,height-8),Vector2(side_width,16))

func _add_wall(parent: Node, point: Vector2, dimensions: Vector2) -> void:
	var shape := RectangleShape2D.new()
	shape.size = dimensions
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = point
	parent.add_child(collision)

var _has_sprite := false

func _build_visual() -> void:
	var size: Vector2i = data.get("size", Vector2i.ONE)
	var width := maxf(float(size.x) * TILE, TILE)
	var height := maxf(float(size.y) * TILE, TILE)
	var kind := str(data.get("kind", "cottage"))
	var texture: Texture2D = BUILDING_TEXTURES.get(kind, BUILDING_TEXTURES["cottage"])
	if texture == null:
		return
	var fit_scale := minf(width / texture.get_width(), height / texture.get_height())
	var sprite := Sprite2D.new()
	sprite.name = "BuildingSprite"
	sprite.texture = texture
	sprite.centered = true
	sprite.position = Vector2(width * 0.5, height - texture.get_height() * fit_scale * 0.5)
	sprite.scale = Vector2.ONE * fit_scale
	add_child(sprite)
	_has_sprite = true

func _draw() -> void:
	if not _has_sprite:
		_draw_fallback()

func _draw_fallback() -> void:
	var size: Vector2i = data.get("size",Vector2i.ONE)
	var w := float(size.x)*TILE
	var h := float(size.y)*TILE
	var base: Color = data.get("color",Color("#a8794d"))
	var roof: Color = data.get("roof",Color("#75452f"))
	var kind := str(data.get("kind","cottage"))
	if kind == "well":
		draw_circle(Vector2(w*0.5,h*0.57),w*0.36,Color("#6b7778"))
		draw_circle(Vector2(w*0.5,h*0.55),w*0.27,Color("#aeb8b3"))
		draw_circle(Vector2(w*0.5,h*0.55),w*0.19,Color("#3f8294"))
		draw_arc(Vector2(w*0.5,h*0.55),w*0.19,PI,TAU,24,Color("#b7e0df"),2.0)
		draw_line(Vector2(w*0.17,h*0.19),Vector2(w*0.17,h*0.86),Color("#704a30"),5)
		draw_line(Vector2(w*0.83,h*0.19),Vector2(w*0.83,h*0.86),Color("#704a30"),5)
		draw_line(Vector2(w*0.12,h*0.2),Vector2(w*0.88,h*0.2),Color("#704a30"),5)
		draw_line(Vector2(w*0.5,h*0.2),Vector2(w*0.5,h*0.38),Color("#c79a5b"),3)
		return
	# Cień i podstawa.
	draw_colored_polygon(PackedVector2Array([Vector2(7,h-2),Vector2(w+9,h-2),Vector2(w+4,h+8),Vector2(3,h+8)]),Color(0,0,0,0.22))
	draw_rect(Rect2(7, h*0.30, w-14, h*0.66),base)
	draw_rect(Rect2(7, h*0.30, w-14, h*0.66),Color("#493b2c"),false,3)
	# Dach z wyraźnym okapem.
	draw_colored_polygon(PackedVector2Array([Vector2(0,h*0.36),Vector2(w*0.5,0),Vector2(w,h*0.36),Vector2(w-7,h*0.48),Vector2(w*0.5,h*0.14),Vector2(7,h*0.48)]),roof)
	draw_line(Vector2(7,h*0.36),Vector2(w-7,h*0.36),Color("#e4c18b"),3)
	# Okna, drzwi i detale rozróżniające funkcje.
	if kind != "well":
		for x in [w*0.23,w*0.77]:
			draw_rect(Rect2(x-8,h*0.51,16,17),Color("#9ed0d2"))
			draw_rect(Rect2(x-8,h*0.51,16,17),Color("#5b4938"),false,2)
			draw_line(Vector2(x,h*0.51),Vector2(x,h*0.78),Color("#5b4938"),2)
		draw_rect(Rect2(w*0.5-12,h*0.68,24,h*0.28),Color("#65432f"))
		draw_circle(Vector2(w*0.5+7,h*0.83),2,Color("#e8c56d"))
	if kind == "barn":
		draw_line(Vector2(w*0.5,h*0.4),Vector2(w*0.5,h*0.93),Color("#5c342b"),4)
		draw_line(Vector2(w*0.5-18,h*0.43),Vector2(w*0.5+18,h*0.68),Color("#5c342b"),3)
		draw_line(Vector2(w*0.5+18,h*0.43),Vector2(w*0.5-18,h*0.68),Color("#5c342b"),3)
	elif kind == "workshop":
		draw_rect(Rect2(w*0.18,h*0.22,18,12),Color("#d8c28c"))
		draw_line(Vector2(w*0.12,h*0.18),Vector2(w*0.34,h*0.18),Color("#5d4633"),4)
	elif kind == "coop":
		draw_circle(Vector2(w*0.78,h*0.78),8,Color("#f0dfb0"))
		draw_line(Vector2(w*0.65,h*0.9),Vector2(w*0.9,h*0.9),Color("#8c6841"),3)
	elif kind == "shed":
		draw_line(Vector2(w*0.25,h*0.44),Vector2(w*0.75,h*0.44),Color("#e1c18b"),3)
	elif kind == "well":
		draw_circle(Vector2(w*0.5,h*0.63),18,Color("#6f8589"))
		draw_circle(Vector2(w*0.5,h*0.63),12,Color("#3d7182"))
		draw_line(Vector2(w*0.2,h*0.35),Vector2(w*0.8,h*0.35),Color("#65442f"),5)
		draw_line(Vector2(w*0.5,h*0.22),Vector2(w*0.5,h*0.35),Color("#65442f"),4)
