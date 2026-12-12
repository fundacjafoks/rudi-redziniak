extends Node
## Deterministyczny generator obszarów. Ten sam region_id daje ten sam układ,
## a wygenerowany wynik jest zapisywany w GameState, aby zachować zmiany gracza.

const REGION_WIDTH := 24
const REGION_HEIGHT := 16
const MAX_RESIDENTS_PER_REGION := 2

var available_resident_ids: Array[String] = []

func generate_region(region_id: String, resident_pool: Array = []) -> Dictionary:
	if region_id.is_empty():
		return {}
	if GameState.has_region(region_id):
		return GameState.get_region(region_id)
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash("rudi-world:" + region_id))
	var cells: Array = []
	for y in range(REGION_HEIGHT):
		var row: Array = []
		for x in range(REGION_WIDTH):
			var roll := rng.randf()
			var terrain := "grass"
			if roll < 0.10:
				terrain = "forest"
			elif roll < 0.15:
				terrain = "water"
			elif roll < 0.21:
				terrain = "rock"
			elif roll < 0.25:
				terrain = "flower"
			row.append(terrain)
		cells.append(row)
	# Prosta ścieżka łączy przeciwległe krawędzie; nie losujemy jej pod wodą.
	var path_y := rng.randi_range(5, 10)
	for x in range(REGION_WIDTH):
		cells[path_y][x] = "path"
	var residents: Array[Dictionary] = []
	var pool: Array = resident_pool.duplicate()
	pool.shuffle()
	var resident_count := rng.randi_range(0, MAX_RESIDENTS_PER_REGION)
	resident_count = mini(resident_count, pool.size())
	var occupied: Array[Vector2i] = []
	for i in range(resident_count):
		var pos := Vector2i(rng.randi_range(1, REGION_WIDTH - 2), rng.randi_range(1, REGION_HEIGHT - 2))
		var attempts := 0
		while (pos.y == path_y or occupied.has(pos)) and attempts < 30:
			pos = Vector2i(rng.randi_range(1, REGION_WIDTH - 2), rng.randi_range(1, REGION_HEIGHT - 2))
			attempts += 1
		occupied.append(pos)
		residents.append({
			"character_id": str(pool[i]),
			"cell": [pos.x, pos.y],
			"workplace": _pick_workplace(rng),
			"resident_seed": rng.randi()
		})
	var region := {
		"region_id": region_id, "seed": rng.seed,
		"width": REGION_WIDTH, "height": REGION_HEIGHT,
		"terrain": cells, "residents": residents,
		"items": [], "buildings": [], "visited": true,
		"generated_at": Time.get_datetime_string_from_system()
	}
	GameState.save_region(region_id, region)
	return region

func _pick_workplace(rng: RandomNumberGenerator) -> String:
	var workplaces := ["warsztat", "ogród", "stragan", "biblioteka", "gospodarstwo", "punkt_obserwacyjny"]
	return workplaces[rng.randi_range(0, workplaces.size() - 1)]

func clear_runtime_cache() -> void:
	# Zapisane obszary pozostają w GameState; ta metoda czyści tylko dane tymczasowe.
	pass
