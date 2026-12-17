extends Node2D
## Rysuje wygenerowany region i buduje lekkie kolizje terenu.
## Sąsiadujące zablokowane pola w jednym rzędzie są łączone w prostokąty,
## aby ograniczyć liczbę węzłów fizyki na Web i Androidzie.

const TILE_SIZE := 64.0
const ITEM_CATALOG = preload("res://scripts/item_catalog.gd")
const BLOCKED_TERRAIN := ["forest", "mountain", "rock", "river", "water", "building"]
const BUILDING_TEXTURES := {
	"house": preload("res://assets/world/buildings/cotagge.png"),
	"resident_house_small": preload("res://assets/world/buildings/resident_house_small.png"),
	"resident_house_medium": preload("res://assets/world/buildings/resident_house_medium.png"),
	"resident_house_large": preload("res://assets/world/buildings/resident_house_large.png"),
	"cottage": preload("res://assets/world/buildings/cotagge.png"),
	"workshop": preload("res://assets/world/buildings/workshop.png"),
	"shop": preload("res://assets/world/buildings/shop.png"),
	"farm": preload("res://assets/world/buildings/barn.png"),
	"inn": preload("res://assets/world/buildings/inn.png"),
	"school": preload("res://assets/world/buildings/School.png"),
	"fire_station": preload("res://assets/world/buildings/fire_station.png"),
	"clinic": preload("res://assets/world/buildings/clinic.png"),
	"town_hall": preload("res://assets/world/buildings/town_hall.png"),
	"barn": preload("res://assets/world/buildings/barn.png"),
	"shed": preload("res://assets/world/buildings/shed.png"),
	"coop": preload("res://assets/world/buildings/coop.png"),
	"well": preload("res://assets/world/buildings/well.png"),
	"windmill": preload("res://assets/world/buildings/windmill.png")
}
const TREE_TEXTURES := [
	preload("res://assets/world/trees/oak.png"),
	preload("res://assets/world/trees/birch.png"),
	preload("res://assets/world/trees/pine.png"),
	preload("res://assets/world/trees/apple.png")
]
const TERRAIN_TEXTURES := {
	"grass": preload("res://assets/world/Terrain/grass_ground.png"),
	"flower": preload("res://assets/world/Terrain/grass_flowers.png"),
	"forest": preload("res://assets/world/Terrain/forest_ground.png"),
	"water": preload("res://assets/world/Terrain/water_ground.png"),
	"river": preload("res://assets/world/Terrain/water_ground.png"),
	"rock": preload("res://assets/world/Terrain/rock_ground.png"),
	"mountain": preload("res://assets/world/Terrain/rock_ground.png"),
	"road": preload("res://assets/world/Terrain/dirty_ground.png"),
	"path": preload("res://assets/world/Terrain/02_dirty_ground.png"),
	"bridge": preload("res://assets/world/Terrain/cobblestone_ground.png"),
	"sand": preload("res://assets/world/Terrain/sand_ground.png"),
	"sand_variant": preload("res://assets/world/Terrain/02_sand_ground.png"),
	"autumn": preload("res://assets/world/Terrain/grass_autumn.png")
}

var region_data: Dictionary = {}

func setup(data: Dictionary) -> void:
	region_data = data.duplicate(true)
	_build_terrain_collisions()
	_build_resource_nodes()
	_build_generated_buildings()
	queue_redraw()

func _build_resource_nodes() -> void:
	for resource_data in region_data.get("resources", []):
		if bool(resource_data.get("collected", false)):
			continue
		var cell: Array = resource_data.get("cell", [])
		if cell.size() < 2:
			continue
		var node := Area2D.new()
		node.name = "Resource_" + str(resource_data.get("id", "")).replace(":", "_")
		node.add_to_group("world_resources")
		node.position = Vector2((int(cell[0]) + 0.5) * TILE_SIZE, (int(cell[1]) + 0.5) * TILE_SIZE)
		node.set_meta("resource_id", str(resource_data.get("id", "")))
		node.set_meta("region_id", str(region_data.get("region_id", "")))
		node.set_meta("item_id", str(resource_data.get("item_id", "")))
		node.set_meta("amount", int(resource_data.get("amount", 1)))
		node.set_meta("required_tool", str(resource_data.get("required_tool", "")))
		node.set_meta("prompt", str(resource_data.get("prompt", "Zbierz surowiec")))
		var marker := Polygon2D.new()
		marker.polygon = PackedVector2Array([Vector2(0, -12), Vector2(10, -2), Vector2(7, 10), Vector2(-7, 10), Vector2(-10, -2)])
		var resource_type := str(resource_data.get("type", ""))
		match resource_type:
			"branch": marker.color = Color("#8b5a32")
			"loose_stone", "rock_vein": marker.color = Color("#a6aaa8")
			"herb": marker.color = Color("#4b9b52")
			"berries": marker.color = Color("#a73568")
			"tree": marker.color = Color("#397b42")
		var item_id := str(resource_data.get("item_id", ""))
		var item_data: Dictionary = ITEM_CATALOG.get_item(item_id)
		var icon_path := str(item_data.get("icon", ""))
		var icon_texture: Texture2D = null
		if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
			icon_texture = load(icon_path) as Texture2D
		if icon_texture != null:
			marker.visible = false
			var item_sprite := Sprite2D.new()
			item_sprite.name = "WorldItemSprite"
			item_sprite.texture = icon_texture
			item_sprite.scale = Vector2.ONE * (0.20 if item_id == "berries" else 0.34)
			item_sprite.position = Vector2(0, -5)
			item_sprite.z_index = 2
			node.add_child(item_sprite)
		node.add_child(marker)
		var highlight := Polygon2D.new()
		highlight.polygon = PackedVector2Array([Vector2(0, -25), Vector2(3, -20), Vector2(8, -20), Vector2(4, -16), Vector2(5, -11), Vector2(0, -14), Vector2(-5, -11), Vector2(-4, -16), Vector2(-8, -20), Vector2(-3, -20)])
		highlight.color = Color("#fff1a8")
		node.add_child(highlight)
		add_child(node)


func _build_generated_buildings() -> void:
	for building_data in region_data.get("buildings", []):
		if not bool(building_data.get("built", true)):
			continue
		var cell: Array = building_data.get("cell", [])
		var footprint: Array = building_data.get("size", [2, 2])
		if cell.size() < 2 or footprint.size() < 2:
			continue
		var width := maxf(float(int(footprint[0])) * TILE_SIZE, TILE_SIZE)
		var height := maxf(float(int(footprint[1])) * TILE_SIZE, TILE_SIZE)
		var building := Node2D.new()
		building.name = "Building_" + str(building_data.get("building_id", "unknown")).replace(":", "_")
		building.position = Vector2(float(cell[0]) * TILE_SIZE, float(cell[1]) * TILE_SIZE)
		building.z_index = 1
		building.set_meta("building_id", str(building_data.get("building_id", "")))
		building.set_meta("building_type", str(building_data.get("type", "")))
		building.set_meta("building_name", str(building_data.get("name", "Budynek")))

		var kind := str(building_data.get("type", "house"))
		var visual_variant := str(building_data.get("visual_variant", ""))
		var texture_key := visual_variant if not visual_variant.is_empty() else kind
		var texture: Texture2D = BUILDING_TEXTURES.get(texture_key, BUILDING_TEXTURES.get(kind, BUILDING_TEXTURES["cottage"]))
		var fit_scale := minf(width / texture.get_width(), height / texture.get_height()) * 1.25
		var sprite := Sprite2D.new()
		sprite.name = "BuildingSprite"
		sprite.texture = texture
		sprite.centered = true
		sprite.position = Vector2(width * 0.5, height - texture.get_height() * fit_scale * 0.5)
		sprite.scale = Vector2.ONE * fit_scale
		building.add_child(sprite)

		var sign := Label.new()
		sign.name = "BuildingName"
		sign.text = str(building_data.get("name", "Budynek"))
		sign.position = Vector2(-24.0, height - texture.get_height() * fit_scale - 23.0)
		sign.size = Vector2(width + 48.0, 20.0)
		sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sign.add_theme_font_size_override("font_size", 10)
		sign.add_theme_color_override("font_color", Color("#fff4d6"))
		sign.add_theme_color_override("font_outline_color", Color("#3d3026"))
		sign.add_theme_constant_override("outline_size", 3)
		building.add_child(sign)
		add_child(building)

func _build_terrain_collisions() -> void:
	# Łączymy ciągłe przeszkody w każdym rzędzie w jeden CollisionShape2D.
	# "bridge", "road", "path", "grass" i "flower" pozostają przejezdne.
	for body in get_children():
		if body is StaticBody2D and body.name.begins_with("TerrainCollision"):
			body.queue_free()

	var terrain: Array = region_data.get("terrain", [])
	for y in range(terrain.size()):
		var row: Array = terrain[y]
		var x := 0
		while x < row.size():
			if str(row[x]) not in BLOCKED_TERRAIN:
				x += 1
				continue

			var run_start := x
			while x < row.size() and str(row[x]) in BLOCKED_TERRAIN:
				x += 1

			var run_width := float(x - run_start) * TILE_SIZE
			var body := StaticBody2D.new()
			body.name = "TerrainCollision_%d_%d" % [y, run_start]
			body.collision_layer = 1
			body.collision_mask = 0

			var collision := CollisionShape2D.new()
			var shape := RectangleShape2D.new()
			shape.size = Vector2(run_width, TILE_SIZE)
			collision.shape = shape
			collision.position = Vector2(
				(float(run_start) * TILE_SIZE) + run_width / 2.0,
				(float(y) * TILE_SIZE) + TILE_SIZE / 2.0
			)
			body.add_child(collision)
			add_child(body)

func _draw() -> void:
	if region_data.is_empty():
		draw_rect(Rect2(Vector2.ZERO, Vector2(1536, 1024)), Color("#78ad62"))
		return
	var terrain: Array = region_data.get("terrain", [])
	for y in range(terrain.size()):
		var row: Array = terrain[y]
		for x in range(row.size()):
			_draw_tile(Vector2(x * TILE_SIZE, y * TILE_SIZE), str(row[x]))
	if str(region_data.get("region_id", "")) == "redziny_start":
		_draw_starting_grove()

func _draw_starting_grove() -> void:
	# Drzewa dekoracyjne przy polanie startowej są widoczne od pierwszej
	# klatki, nawet jeśli zapis regionu pochodzi ze starszej wersji generatora.
	var placements := [
		Vector2(0.5, 3.2), Vector2(1.4, 6.8),
		Vector2(8.7, 3.0), Vector2(9.8, 6.9),
		Vector2(3.0, 1.2), Vector2(6.7, 1.0)
	]
	for index in range(placements.size()):
		var texture: Texture2D = TREE_TEXTURES[index % TREE_TEXTURES.size()]
		var center: Vector2 = placements[index] * TILE_SIZE
		var size := Vector2(96.0, 118.0)
		draw_texture_rect(texture, Rect2(center - Vector2(size.x * 0.5, size.y * 0.78), size), false)

func _draw_tile(origin: Vector2, terrain: String) -> void:
	var x := int(round(origin.x / TILE_SIZE))
	var y := int(round(origin.y / TILE_SIZE))
	var rng := RandomNumberGenerator.new()
	rng.seed = int((x * 73856093) ^ (y * 19349663))

	# Każdy kafel korzysta z osobnej tekstury PNG. Brzegi rzek otrzymują
	# piasek, a część trawiastych pól ma jesienny wariant podłoża.
	var texture_key := terrain
	if terrain == "grass":
		if _is_near_water(x, y) and rng.randf() < 0.28:
			texture_key = "sand" if rng.randf() < 0.5 else "sand_variant"
		elif rng.randf() < 0.08:
			texture_key = "autumn"
	elif terrain == "sand":
		texture_key = "sand" if rng.randf() < 0.5 else "sand_variant"

	var texture: Texture2D = TERRAIN_TEXTURES.get(texture_key, TERRAIN_TEXTURES["grass"])
	draw_texture_rect(texture, Rect2(origin, Vector2(TILE_SIZE, TILE_SIZE)), false)

	# Tekstura leśnego podłoża pozostaje widoczna pod drzewami.
	if terrain == "forest":
		var tree_scale := rng.randf_range(0.82, 1.12)
		_draw_tree(origin, Vector2(rng.randf_range(25.0, 39.0), rng.randf_range(23.0, 35.0)), tree_scale, rng.randi_range(0, TREE_TEXTURES.size() - 1))

func _is_near_water(x: int, y: int) -> bool:
	var terrain_grid: Array = region_data.get("terrain", [])
	var offsets: Array[Vector2i] = [
		Vector2i(1, 0),
		Vector2i(-1, 0),
		Vector2i(0, 1),
		Vector2i(0, -1)
	]
	for offset: Vector2i in offsets:
		var neighbor_y: int = y + offset.y
		var neighbor_x: int = x + offset.x
		if neighbor_y < 0 or neighbor_y >= terrain_grid.size():
			continue
		var row: Array = terrain_grid[neighbor_y]
		if neighbor_x < 0 or neighbor_x >= row.size():
			continue
		if str(row[neighbor_x]) in ["water", "river"]:
			return true
	return false

func _draw_grass_details(origin: Vector2, rng: RandomNumberGenerator) -> void:
	for i in range(5):
		var p := origin + Vector2(rng.randf_range(5.0, 59.0), rng.randf_range(5.0, 59.0))
		var length := rng.randf_range(3.0, 7.0)
		var green := Color("#60984e") if i % 2 == 0 else Color("#8bc477")
		draw_line(p, p + Vector2(length * 0.55, -length), green, rng.randf_range(1.0, 1.8), true)
	for i in range(2):
		var pebble := origin + Vector2(rng.randf_range(4.0, 60.0), rng.randf_range(4.0, 60.0))
		draw_circle(pebble, rng.randf_range(0.8, 1.5), Color(0.35, 0.48, 0.30, 0.35))

func _draw_flower_patch(origin: Vector2, rng: RandomNumberGenerator) -> void:
	var palette: Array[Color] = [Color("#f5e8a5"), Color("#f0a8c0"), Color("#fff7ed"), Color("#e8a94b")]
	for i in range(4):
		var p := origin + Vector2(rng.randf_range(10.0, 54.0), rng.randf_range(12.0, 54.0))
		var petal_color: Color = palette[rng.randi_range(0, palette.size() - 1)]
		draw_line(p + Vector2(0, 2), p + Vector2(0, 8), Color("#477b43"), 1.5)
		for a in range(5):
			var angle := TAU * float(a) / 5.0
			draw_circle(p + Vector2(cos(angle), sin(angle)) * 3.0, 2.0, petal_color)
		draw_circle(p, 1.6, Color("#e6b94f"))

func _draw_tree(origin: Vector2, center: Vector2, scale: float, variant: int) -> void:
	var c := origin + center
	var texture: Texture2D = TREE_TEXTURES[posmod(variant, TREE_TEXTURES.size())]
	var tree_size := Vector2(68.0, 84.0) * scale
	draw_texture_rect(texture, Rect2(c + Vector2(-tree_size.x * 0.5, -tree_size.y * 0.66), tree_size), false)

func _draw_rock(origin: Vector2, rng: RandomNumberGenerator) -> void:
	var offset := Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-2.0, 3.0))
	var pts := PackedVector2Array([
		origin + Vector2(8, 53) + offset, origin + Vector2(12, 31) + offset,
		origin + Vector2(25, 13) + offset, origin + Vector2(43, 10) + offset,
		origin + Vector2(56, 31) + offset, origin + Vector2(58, 53) + offset
	])
	draw_colored_polygon(pts, Color("#737d7a"))
	draw_colored_polygon(PackedVector2Array([
		origin + Vector2(12, 31) + offset, origin + Vector2(25, 13) + offset,
		origin + Vector2(36, 27) + offset, origin + Vector2(27, 38) + offset
	]), Color("#aeb8ad"))
	draw_colored_polygon(PackedVector2Array([
		origin + Vector2(36, 27) + offset, origin + Vector2(43, 10) + offset,
		origin + Vector2(56, 31) + offset, origin + Vector2(48, 45) + offset
	]), Color("#929e98"))
	draw_line(origin + Vector2(15, 31) + offset, origin + Vector2(26, 15) + offset, Color("#d4d8c9"), 2.5)
	draw_line(origin + Vector2(28, 39) + offset, origin + Vector2(47, 45) + offset, Color("#596965"), 2.0)

func _draw_mountain(origin: Vector2, rng: RandomNumberGenerator) -> void:
	var shift := rng.randf_range(-3.0, 3.0)
	draw_colored_polygon(PackedVector2Array([
		origin + Vector2(1, 61), origin + Vector2(29 + shift, 5),
		origin + Vector2(63, 61)
	]), Color("#737c83"))
	draw_colored_polygon(PackedVector2Array([
		origin + Vector2(17 + shift, 28), origin + Vector2(29 + shift, 5),
		origin + Vector2(43 + shift, 30), origin + Vector2(35 + shift, 25),
		origin + Vector2(30 + shift, 33), origin + Vector2(24 + shift, 25)
	]), Color("#edf0e9"))
	draw_colored_polygon(PackedVector2Array([
		origin + Vector2(4, 57), origin + Vector2(18 + shift, 30),
		origin + Vector2(27 + shift, 42), origin + Vector2(18, 61)
	]), Color("#89949a"))
	draw_line(origin + Vector2(7, 55), origin + Vector2(28 + shift, 12), Color("#b8c2c2"), 2.0)

func _draw_water(origin: Vector2, rng: RandomNumberGenerator) -> void:
	draw_rect(Rect2(origin, Vector2(TILE_SIZE, TILE_SIZE)), Color("#438fb4"))
	draw_rect(Rect2(origin + Vector2(0, 0), Vector2(TILE_SIZE, 8)), Color("#67b2ce", 0.30))
	for i in range(3):
		var y := rng.randf_range(12.0, 56.0)
		var x := rng.randf_range(3.0, 29.0)
		var length := rng.randf_range(12.0, 28.0)
		draw_line(origin + Vector2(x, y), origin + Vector2(x + length, y - 1.5), Color("#a8dce7", 0.72), 2.0, true)
		draw_line(origin + Vector2(x + 4, y + 3), origin + Vector2(x + length * 0.65, y + 2), Color("#2f789f", 0.45), 1.0, true)

func _draw_road(origin: Vector2, rng: RandomNumberGenerator) -> void:
	draw_rect(Rect2(origin, Vector2(TILE_SIZE, TILE_SIZE)), Color("#c2a174"))
	draw_line(origin + Vector2(0, 5), origin + Vector2(64, 5), Color("#dfc59a"), 2.0)
	draw_line(origin + Vector2(0, 59), origin + Vector2(64, 59), Color("#a88960"), 2.0)
	for i in range(4):
		var p := origin + Vector2(rng.randf_range(4.0, 60.0), rng.randf_range(10.0, 54.0))
		draw_circle(p, rng.randf_range(0.8, 1.6), Color("#8f7657", 0.45))

func _draw_bridge(origin: Vector2) -> void:
	draw_rect(Rect2(origin, Vector2(TILE_SIZE, TILE_SIZE)), Color("#438fb4"))
	draw_rect(Rect2(origin + Vector2(2, 15), Vector2(60, 34)), Color("#68472f"))
	draw_rect(Rect2(origin + Vector2(4, 17), Vector2(56, 30)), Color("#a97543"))
	for plank_x in range(8, 64, 12):
		draw_line(origin + Vector2(plank_x, 18), origin + Vector2(plank_x, 46), Color("#d3a36a"), 2.5)
	draw_line(origin + Vector2(2, 14), origin + Vector2(62, 14), Color("#e4c18b"), 3.0)
	draw_line(origin + Vector2(2, 50), origin + Vector2(62, 50), Color("#e4c18b"), 3.0)
