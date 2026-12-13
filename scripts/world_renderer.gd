extends Node2D
## Rysuje wygenerowany region i buduje lekkie kolizje terenu.
## Sąsiadujące zablokowane pola w jednym rzędzie są łączone w prostokąty,
## aby ograniczyć liczbę węzłów fizyki na Web i Androidzie.

const TILE_SIZE := 64.0
const BLOCKED_TERRAIN := ["forest", "mountain", "rock", "river", "water", "building"]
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
		var width := float(int(footprint[0])) * TILE_SIZE
		var height := float(int(footprint[1])) * TILE_SIZE
		var building := Node2D.new()
		building.name = "Building_" + str(building_data.get("building_id", "unknown")).replace(":", "_")
		building.position = Vector2(float(cell[0]) * TILE_SIZE, float(cell[1]) * TILE_SIZE)
		building.z_index = 1
		building.set_meta("building_id", str(building_data.get("building_id", "")))
		building.set_meta("building_type", str(building_data.get("type", "")))
		building.set_meta("building_name", str(building_data.get("name", "Budynek")))

		var body := Polygon2D.new()
		body.name = "Walls"
		body.polygon = PackedVector2Array([
			Vector2(5, 23), Vector2(width - 5, 23),
			Vector2(width - 5, height), Vector2(5, height)
		])
		var kind := str(building_data.get("type", "house"))
		match kind:
			"workshop": body.color = Color("#a77a4d")
			"shop": body.color = Color("#d0b16d")
			"farm": body.color = Color("#b58a54")
			"inn": body.color = Color("#b76d4b")
			_: body.color = Color("#c58c5a")
		building.add_child(body)

		var roof := Polygon2D.new()
		roof.name = "Roof"
		roof.polygon = PackedVector2Array([
			Vector2(0, 27), Vector2(width * 0.5, 2),
			Vector2(width, 27), Vector2(width - 4, 39),
			Vector2(4, 39)
		])
		match kind:
			"workshop": roof.color = Color("#536d48")
			"shop": roof.color = Color("#8d543c")
			"farm": roof.color = Color("#8c4739")
			"inn": roof.color = Color("#6d493e")
			_: roof.color = Color("#874b35")
		building.add_child(roof)

		var door := Polygon2D.new()
		door.name = "Door"
		var door_x := width * 0.5 - 8.0
		door.polygon = PackedVector2Array([
			Vector2(door_x, height - 27), Vector2(door_x + 16, height - 27),
			Vector2(door_x + 16, height), Vector2(door_x, height)
		])
		door.color = Color("#593b2b")
		building.add_child(door)

		for window_x in [width * 0.22, width * 0.72]:
			var window := Polygon2D.new()
			window.polygon = PackedVector2Array([
				Vector2(window_x - 7, height - 48), Vector2(window_x + 7, height - 48),
				Vector2(window_x + 7, height - 34), Vector2(window_x - 7, height - 34)
			])
			window.color = Color("#a9d8df")
			building.add_child(window)

		var sign := Label.new()
		sign.text = str(building_data.get("name", "Budynek"))
		sign.position = Vector2(0, -13)
		sign.size = Vector2(width, 18)
		sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sign.add_theme_font_size_override("font_size", 9)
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
		draw_rect(Rect2(Vector2.ZERO, Vector2(1536, 1024)), Color("#75a85c"))
		return
	var terrain: Array = region_data.get("terrain", [])
	for y in range(terrain.size()):
		var row: Array = terrain[y]
		for x in range(row.size()):
			_draw_tile(Vector2(x * TILE_SIZE, y * TILE_SIZE), str(row[x]))

func _draw_tile(origin: Vector2, terrain: String) -> void:
	var rect := Rect2(origin, Vector2(TILE_SIZE, TILE_SIZE))
	draw_rect(rect, Color("#78ad62"))
	match terrain:
		"grass":
			draw_line(origin + Vector2(12, 46), origin + Vector2(17, 40), Color("#659b52"), 2.0)
			draw_line(origin + Vector2(43, 18), origin + Vector2(47, 13), Color("#8bc477"), 2.0)
		"flower":
			for point in [Vector2(18, 20), Vector2(43, 39), Vector2(29, 49)]:
				draw_circle(origin + point, 3.2, Color("#f5e8a5"))
				draw_circle(origin + point + Vector2(0, 5), 1.8, Color("#e6a9c1"))
		"forest":
			draw_rect(Rect2(origin + Vector2(28, 35), Vector2(9, 22)), Color("#795333"))
			draw_circle(origin + Vector2(32, 27), 19, Color("#2f7040"))
			draw_circle(origin + Vector2(20, 34), 12, Color("#3d8248"))
			draw_circle(origin + Vector2(44, 35), 12, Color("#367a43"))
			draw_circle(origin + Vector2(27, 20), 5, Color("#579653"))
		"water", "river":
			draw_rect(rect, Color("#4b9fc5"))
			draw_line(origin + Vector2(5, 19), origin + Vector2(27, 16), Color("#9bd9e8"), 2.0)
			draw_line(origin + Vector2(34, 43), origin + Vector2(58, 40), Color("#9bd9e8"), 2.0)
		"rock":
			draw_colored_polygon(PackedVector2Array([
				origin + Vector2(8, 54), origin + Vector2(15, 23),
				origin + Vector2(34, 10), origin + Vector2(55, 34),
				origin + Vector2(58, 55)
			]), Color("#858b86"))
			draw_line(origin + Vector2(17, 27), origin + Vector2(33, 14), Color("#b9c0b9"), 3.0)
		"mountain":
			draw_colored_polygon(PackedVector2Array([
				origin + Vector2(2, 60), origin + Vector2(31, 5),
				origin + Vector2(62, 60)
			]), Color("#777d82"))
			draw_colored_polygon(PackedVector2Array([
				origin + Vector2(19, 28), origin + Vector2(31, 5),
				origin + Vector2(45, 30), origin + Vector2(35, 25),
				origin + Vector2(30, 32), origin + Vector2(25, 25)
			]), Color("#edf0e9"))
			draw_line(origin + Vector2(8, 55), origin + Vector2(30, 12), Color("#aeb6b7"), 2.0)
		"road", "path":
			draw_rect(rect, Color("#c4a477"))
			draw_line(origin + Vector2(0, 8), origin + Vector2(64, 8), Color("#ddc49b"), 2.0)
			draw_line(origin + Vector2(0, 57), origin + Vector2(64, 57), Color("#a88960"), 2.0)
		"bridge":
			draw_rect(rect, Color("#4b9fc5"))
			draw_rect(Rect2(origin + Vector2(2, 17), Vector2(60, 30)), Color("#76502f"))
			for plank_x in range(8, 64, 12):
				draw_line(origin + Vector2(plank_x, 18), origin + Vector2(plank_x, 46), Color("#c18b51"), 3.0)
			draw_line(origin + Vector2(2, 15), origin + Vector2(62, 15), Color("#e0b778"), 3.0)
			draw_line(origin + Vector2(2, 49), origin + Vector2(62, 49), Color("#e0b778"), 3.0)
		_:
			pass
