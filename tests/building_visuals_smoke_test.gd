extends SceneTree

const WORLD_RENDERER = preload("res://scripts/world_renderer.gd")
const PLACED_BUILDING = preload("res://scripts/placed_building.gd")

const TREE_SPRITES := ["oak", "birch", "pine", "apple"]
const SPRITES := [
	"cottage", "workshop", "school", "fire_station", "shop", "barn",
	"clinic", "town_hall", "shed", "coop", "well", "windmill", "inn"
]
const GENERATED_TYPES := [
	"house", "workshop", "shop", "farm", "inn", "school",
	"fire_station", "clinic", "town_hall", "barn", "shed", "coop"
]
const PLAYER_KITS := [
	{"kind": "cottage", "size": Vector2i(3, 3)},
	{"kind": "shed", "size": Vector2i(2, 3)},
	{"kind": "workshop", "size": Vector2i(3, 3)},
	{"kind": "barn", "size": Vector2i(4, 3)},
	{"kind": "coop", "size": Vector2i(2, 2)},
	{"kind": "well", "size": Vector2i(1, 1)}
]

func _initialize() -> void:
	call_deferred("_run_test")

func _fail(message: String) -> void:
	push_error(message)
	quit(1)

func _run_test() -> void:
	for sprite_name in SPRITES:
		var path := "res://assets/world/buildings/" + sprite_name + ".svg"
		if not ResourceLoader.exists(path):
			_fail("Brak sprite'a budynku: " + path)
			return
		var texture := load(path) as Texture2D
		if texture == null or texture.get_width() != 512 or texture.get_height() != 384:
			_fail("Niepoprawny import sprite'a 512x384: " + path)
			return

	for sprite_name in TREE_SPRITES:
		var tree_path := "res://assets/world/trees/" + sprite_name + ".svg"
		if not ResourceLoader.exists(tree_path):
			_fail("Brak sprite'a drzewa: " + tree_path)
			return
		var tree_texture := load(tree_path) as Texture2D
		if tree_texture == null or tree_texture.get_width() != 256 or tree_texture.get_height() != 320:
			_fail("Niepoprawny import sprite'a drzewa: " + tree_path)
			return

	var terrain: Array = []
	for y in range(12):
		var row: Array = []
		for x in range(12):
			row.append("grass")
		terrain.append(row)
	terrain[0][0] = "forest"
	terrain[0][1] = "rock"
	terrain[0][2] = "mountain"
	terrain[0][3] = "water"

	var generated_buildings: Array = []
	for index in range(GENERATED_TYPES.size()):
		generated_buildings.append({
			"building_id": "visual-test:" + str(index),
			"type": GENERATED_TYPES[index],
			"name": "Budynek testowy",
			"cell": [(index % 4) * 3, int(index / 4) * 3],
			"size": [2, 2],
			"built": true
		})
	var renderer := WORLD_RENDERER.new()
	root.add_child(renderer)
	renderer.setup({
		"region_id": "visual_test",
		"terrain": terrain,
		"resources": [],
		"buildings": generated_buildings
	})
	await process_frame

	var rendered_count := 0
	for child in renderer.get_children():
		if not child.name.begins_with("Building_"):
			continue
		rendered_count += 1
		var sprite := child.get_node_or_null("BuildingSprite") as Sprite2D
		var label := child.get_node_or_null("BuildingName") as Label
		if sprite == null or sprite.texture == null or label == null:
			_fail("Wygenerowany budynek nie ma sprite'a lub etykiety: " + child.name)
			return
		if not is_equal_approx(sprite.scale.x, sprite.scale.y):
			_fail("Sprite budynku został rozciągnięty: " + child.name)
			return
	if rendered_count != GENERATED_TYPES.size():
		_fail("Renderer nie wyświetlił wszystkich typów budynków generowanych.")
		return
	renderer.queue_free()

	for kit in PLAYER_KITS:
		var placed := PLACED_BUILDING.new() as Node2D
		placed.configure({"kind": kit.kind, "size": kit.size})
		root.add_child(placed)
		await process_frame
		var sprite := placed.get_node_or_null("BuildingSprite") as Sprite2D
		var body := placed.get_node_or_null("BuildingWalls") as StaticBody2D
		if sprite == null or sprite.texture == null or body == null:
			_fail("Budynek stawiany przez gracza utracił sprite lub kolizję: " + str(kit.kind))
			return
		if not is_equal_approx(sprite.scale.x, sprite.scale.y):
			_fail("Sprite budynku gracza jest rozciągnięty: " + str(kit.kind))
			return
		if body.get_child_count() < 4:
			_fail("Brak kompletu kolizji ścian budynku: " + str(kit.kind))
			return
		placed.queue_free()

	print("BUILDING_VISUALS_SMOKE_TEST_OK: 13 budynków, 4 drzewa, 12 typów osad, 6 zestawów gracza, proporcje i kolizje")
	quit(0)
