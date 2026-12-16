extends SceneTree

const WORLD_GENERATOR = preload("res://scripts/world_generator.gd")
const WORLD_RENDERER = preload("res://scripts/world_renderer.gd")

func _initialize() -> void:
	call_deferred("_run_test")

func _fail(message: String) -> void:
	push_error(message)
	quit(1)

func _run_test() -> void:
	var terrain: Array = []
	for y in range(16):
		var row: Array = []
		for x in range(24):
			var kind := "grass"
			if x < 8:
				kind = "forest"
			elif x < 12:
				kind = "flower"
			elif x < 16:
				kind = "rock"
			row.append(kind)
		terrain.append(row)

	var generator = WORLD_GENERATOR.new()
	var resources_a: Array = generator.call("_generate_resources", "collectibles_smoke", terrain)
	var resources_b: Array = generator.call("_generate_resources", "collectibles_smoke", terrain)
	if resources_a != resources_b:
		_fail("Rozmieszczenie znajdziek nie jest deterministyczne.")
		return

	var required_types := ["branch", "loose_stone", "herb", "berries", "tree", "rock_vein", "fallen_apples", "forest_mushrooms", "fallen_nuts", "wild_carrots"]
	var found_types: Array[String] = []
	var used_cells: Dictionary = {}
	for resource in resources_a:
		var kind := str(resource.get("type", ""))
		if kind not in found_types:
			found_types.append(kind)
		var cell: Array = resource.get("cell", [])
		if cell.size() != 2:
			_fail("Znajdźka nie ma poprawnej pozycji na mapie.")
			return
		var cell_key := str(cell[0]) + ":" + str(cell[1])
		if used_cells.has(cell_key):
			_fail("Dwie znajdźki zajmują to samo pole.")
			return
		used_cells[cell_key] = true
		if str(resource.get("item_id", "")).is_empty():
			_fail("Znajdźka nie ma przypisanego przedmiotu.")
			return
	for kind in required_types:
		if kind not in found_types:
			_fail("Brakuje rodzaju znajdźki: " + kind)
			return

	var render_data := {
		"region_id": "collectibles_smoke",
		"terrain": terrain,
		"resources": resources_a
	}
	var renderer := WORLD_RENDERER.new()
	renderer.setup(render_data)
	root.add_child(renderer)
	await process_frame
	var visible_icons := 0
	for resource_node in renderer.get_children():
		for child in resource_node.get_children():
			if child.name == "WorldItemSprite" and child is Sprite2D and child.texture != null:
				visible_icons += 1
	if visible_icons < 10:
		_fail("Renderer nie wyświetlił ikon przedmiotów znajdowanych w świecie.")
		return
	renderer.queue_free()
	print("WORLD_COLLECTIBLES_SMOKE_TEST_OK: owoce, grzyby, orzechy, warzywa, surowce, deterministyczność i grafiki")
	quit(0)
