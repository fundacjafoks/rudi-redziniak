extends Node
## Deterministyczny generator regionów. Ten sam region_id daje ten sam układ.
## Regiony są zapisywane w GameState, aby zachować zmiany gracza.

const REGION_WIDTH := 24
const REGION_HEIGHT := 16
const MAX_RESIDENTS_PER_REGION := 2
const NAME_GENERATOR = preload("res://scripts/name_generator.gd")
const REGION_VERSION := 4

func generate_region(region_id: String, resident_pool: Array = []) -> Dictionary:
    if region_id.is_empty():
        return {}
    if GameState.has_region(region_id):
        var saved_region: Dictionary = GameState.get_region(region_id)
        var saved_version := int(saved_region.get("region_version", 0))
        if saved_version >= REGION_VERSION:
            return saved_region
        if saved_version >= 3:
            # Migracja bez regenerowania terenu ani resetowania postępów gracza.
            if not saved_region.has("resources"):
                saved_region["resources"] = _generate_resources(region_id, saved_region.get("terrain", []))
            saved_region["region_version"] = REGION_VERSION
            GameState.save_region(region_id, saved_region)
            return saved_region

    var rng := RandomNumberGenerator.new()
    rng.seed = absi(hash("rudi-world:" + region_id))
    var cells: Array = []
    for y in range(REGION_HEIGHT):
        var row: Array = []
        for x in range(REGION_WIDTH):
            row.append("grass")
        cells.append(row)

    # Łąki i kwiaty.
    for y in range(REGION_HEIGHT):
        for x in range(REGION_WIDTH):
            if rng.randf() < 0.07:
                cells[y][x] = "flower"

    # Lasy powstają w skupiskach, a nie jako pojedyncze, równomierne punkty.
    for cluster in range(9):
        var center := Vector2i(rng.randi_range(1, REGION_WIDTH - 2), rng.randi_range(1, REGION_HEIGHT - 2))
        var radius := rng.randi_range(1, 3)
        for y in range(maxi(0, center.y - radius), mini(REGION_HEIGHT, center.y + radius + 1)):
            for x in range(maxi(0, center.x - radius), mini(REGION_WIDTH, center.x + radius + 1)):
                if Vector2(x, y).distance_to(Vector2(center)) <= float(radius) + 0.35:
                    cells[y][x] = "forest"

    # Pasmo górskie i skaliste podnóża po wschodniej stronie regionu.
    var mountain_start := rng.randi_range(16, 18)
    for y in range(1, 7):
        for x in range(mountain_start, REGION_WIDTH):
            if rng.randf() < 0.62:
                cells[y][x] = "mountain" if rng.randf() < 0.72 else "rock"

    # Rzeka płynie przez region, delikatnie meandrując.
    var river_x := rng.randi_range(9, 13)
    var river_centers: Array[int] = []
    for y in range(REGION_HEIGHT):
        if y > 0 and rng.randf() < 0.55:
            river_x = clampi(river_x + rng.randi_range(-1, 1), 7, 16)
        river_centers.append(river_x)
        for offset in [-1, 0]:
            var water_x := clampi(river_x + offset, 0, REGION_WIDTH - 1)
            cells[y][water_x] = "river"

    # Bezpieczna polana startowa dla Rudiego i Myszki Tedi.
    for y in range(3, 7):
        for x in range(2, 8):
            cells[y][x] = "grass"

    # Główna droga przez region; nad rzeką automatycznie powstaje most.
    # Stałe punkty styku na granicach zapewniają ciągłość dróg między regionami.
    # Poziomy trakt biegnie przez y=8, a pionowy przez x=12.
    var road_y := 8
    for x in range(REGION_WIDTH):
        cells[road_y][x] = "road"
        if abs(x - river_centers[road_y]) <= 1:
            cells[road_y][x] = "bridge"

    for y in range(REGION_HEIGHT):
        if y == road_y:
            continue
        if str(cells[y][12]) in ["river", "water"]:
            cells[y][12] = "bridge"
        else:
            cells[y][12] = "path"

    var residents: Array[Dictionary] = []
    var pool: Array = resident_pool.duplicate()
    pool.shuffle()
    var desired_count := rng.randi_range(0, MAX_RESIDENTS_PER_REGION)
    var occupied: Array[Vector2i] = []
    var used_names: Array[String] = []
    for i in range(mini(desired_count, pool.size())):
        var pos := Vector2i.ZERO
        var found_position := false
        for attempt in range(80):
            var candidate := Vector2i(rng.randi_range(1, REGION_WIDTH - 2), rng.randi_range(1, REGION_HEIGHT - 2))
            var terrain := str(cells[candidate.y][candidate.x])
            if terrain in ["water", "river", "rock", "mountain", "bridge", "road"] or occupied.has(candidate):
                continue
            if candidate.x >= 2 and candidate.x <= 7 and candidate.y >= 3 and candidate.y <= 6:
                continue
            pos = candidate
            found_position = true
            break
        if not found_position:
            continue
        occupied.append(pos)
        var resident_name := NAME_GENERATOR.generate_name(str(pool[i]), rng.randi(), used_names)
        used_names.append(resident_name)
        residents.append({
            "character_id": str(pool[i]),
            "resident_id": region_id + ":" + str(pool[i]) + ":" + str(i),
            "name": resident_name,
            "cell": [pos.x, pos.y],
            "workplace": _pick_workplace(rng),
            "resident_seed": rng.randi()
        })

    var resources := _generate_resources(region_id, cells)
    var region := {
        "region_version": REGION_VERSION,
        "region_id": region_id,
        "seed": rng.seed,
        "width": REGION_WIDTH,
        "height": REGION_HEIGHT,
        "terrain": cells,
        "river_centers": river_centers,
        "road_y": road_y,
        "residents": residents,
        "items": [],
        "resources": resources,
        "buildings": [],
        "visited": true,
        "generated_at": Time.get_datetime_string_from_system()
    }
    GameState.save_region(region_id, region)
    return region

func _generate_resources(region_id: String, terrain: Array) -> Array:
    var rng := RandomNumberGenerator.new()
    rng.seed = absi(hash("rudi-resources:" + region_id))
    var result: Array = []
    var candidates := {"grass": [], "flower": [], "forest": [], "rock": []}
    for y in range(terrain.size()):
        for x in range(terrain[y].size()):
            var kind := str(terrain[y][x])
            if candidates.has(kind):
                candidates[kind].append(Vector2i(x, y))
    var used: Array[Vector2i] = []
    var definitions := [
        {"type":"branch","item_id":"wood","amount":2,"count":3,"terrain":"grass","tool":"","prompt":"Podnieś gałęzie"},
        {"type":"loose_stone","item_id":"stone","amount":1,"count":3,"terrain":"grass","tool":"","prompt":"Zbierz kamień"},
        {"type":"herb","item_id":"herb","amount":1,"count":3,"terrain":"flower","tool":"","prompt":"Zbierz zioła"},
        {"type":"berries","item_id":"berries","amount":2,"count":2,"terrain":"grass","tool":"","prompt":"Zbierz jagody"},
        {"type":"tree","item_id":"wood","amount":4,"count":2,"terrain":"forest","tool":"axe","prompt":" zetnij drzewo siekierą"},
        {"type":"rock_vein","item_id":"stone","amount":3,"count":2,"terrain":"rock","tool":"pickaxe","prompt":"Rozbij skałę kilofem"}
    ]
    for definition in definitions:
        var pool: Array = candidates.get(str(definition["terrain"]), []).duplicate()
        pool.shuffle()
        var placed := 0
        for cell in pool:
            if placed >= int(definition["count"]):
                break
            if used.has(cell):
                continue
            if cell.x >= 2 and cell.x <= 7 and cell.y >= 3 and cell.y <= 6:
                continue
            if str(definition["terrain"]) in ["grass", "flower"]:
                if cell.y == 8 or cell.x == 12:
                    continue
            used.append(cell)
            var index := result.size()
            result.append({
                "id": region_id + ":resource:" + str(index),
                "type": definition["type"],
                "item_id": definition["item_id"],
                "amount": definition["amount"],
                "required_tool": definition["tool"],
                "prompt": str(definition["prompt"]).strip_edges(),
                "cell": [cell.x, cell.y],
                "collected": false
            })
            placed += 1
    return result

func _pick_workplace(rng: RandomNumberGenerator) -> String:
    var workplaces := ["warsztat", "ogród", "stragan", "biblioteka", "gospodarstwo", "punkt_obserwacyjny"]
    return workplaces[rng.randi_range(0, workplaces.size() - 1)]
