extends Node
## Deterministyczny generator regionów. Ten sam region_id daje ten sam układ.
## Regiony są zapisywane w GameState, aby zachować zmiany gracza.

const REGION_WIDTH := 24
const REGION_HEIGHT := 16
const MAX_RESIDENTS_PER_REGION := 5
const NAME_GENERATOR = preload("res://scripts/name_generator.gd")
const REGION_VERSION := 7

## Numer katalogowy jest wyliczany wyłącznie ze stałego ID regionu.
## Nie zależy od kolejności odkrywania i nie wymaga globalnego licznika.
static func get_region_catalog_number(region_id: String) -> String:
    if region_id == "redziny_start":
        return "R-000001"
    var parts := region_id.split("_")
    if parts.size() == 3 and parts[0] == "region":
        return "R-X%s-Y%s" % [_format_region_coordinate(int(parts[1])), _format_region_coordinate(int(parts[2]))]
    return "R-ID-%08d" % absi(hash(region_id))

static func _format_region_coordinate(value: int) -> String:
    var sign := "+" if value >= 0 else "-"
    return sign + str(absi(value)).pad_zeros(6)

## Nazwa jest losowana deterministycznie: ten sam region i teren zawsze
## dają tę samą nazwę, niezależnie od kolejności eksploracji.
static func get_region_display_name(region_id: String, terrain: Array) -> String:
    if region_id == "redziny_start":
        return "Rędziny"
    var forest_count := 0
    var mountain_count := 0
    var river_count := 0
    var flower_count := 0
    for row_value in terrain:
        if not row_value is Array:
            continue
        for tile_value in row_value:
            var tile := str(tile_value)
            if tile == "forest":
                forest_count += 1
            elif tile in ["mountain", "rock"]:
                mountain_count += 1
            elif tile in ["river", "water"]:
                river_count += 1
            elif tile == "flower":
                flower_count += 1

    var options: Array = []
    if mountain_count >= forest_count and mountain_count >= river_count:
        options = ["Kamienne Wzgórza", "Skalne Grzbiety", "Mgliste Szczyty", "Ciche Podgórze", "Granatowe Turnie"]
    elif forest_count >= river_count:
        options = ["Szumiące Bory", "Dębowe Knieje", "Sosnowe Ostępy", "Zielone Gęstwiny", "Borowe Zakątki"]
    elif river_count > 0:
        options = ["Srebrne Zakola", "Kręte Rozlewiska", "Nadrzeczne Łąki", "Dolina Bystrego Potoku", "Wodne Łęgi"]
    elif flower_count > 18:
        options = ["Kwieciste Polany", "Kolorowe Łąki", "Pachnące Ogrody", "Słoneczne Wrzosowiska"]
    else:
        options = ["Zielone Łąki", "Słoneczne Polany", "Wietrzne Równiny", "Ciche Dolinki", "Złote Łany"]

    var rng := RandomNumberGenerator.new()
    rng.seed = absi(hash("rudi-region-name:" + region_id))
    return str(options[rng.randi_range(0, options.size() - 1)])

static func _apply_region_identity(region: Dictionary, region_id: String) -> void:
    region["region_id"] = region_id
    region["catalog_number"] = get_region_catalog_number(region_id)
    if str(region.get("display_name", "")).is_empty():
        region["display_name"] = get_region_display_name(region_id, region.get("terrain", []))
    if not region.has("name_seed"):
        region["name_seed"] = absi(hash("rudi-region-name:" + region_id))
    var parts := region_id.split("_")
    if region_id == "redziny_start":
        region["region_coordinates"] = [0, 0]
    elif parts.size() == 3 and parts[0] == "region":
        region["region_coordinates"] = [int(parts[1]), int(parts[2])]


func generate_region(region_id: String, resident_pool: Array = []) -> Dictionary:
    if region_id.is_empty():
        return {}
    if GameState.has_region(region_id):
        var saved_region: Dictionary = GameState.get_region(region_id)
        var saved_version := int(saved_region.get("region_version", 0))
        if saved_version >= REGION_VERSION:
            return saved_region
        # Migracja istniejącego regionu bez ponownego generowania terenu,
        # mieszkańców, budynków ani postępów gracza.
        if saved_region.has("terrain") and saved_region.get("terrain") is Array:
            if not saved_region.has("resources"):
                saved_region["resources"] = _generate_resources(region_id, saved_region.get("terrain", []))
            saved_region["residents"] = _ensure_resident_surnames(saved_region.get("residents", []), region_id)
            _apply_region_identity(saved_region, region_id)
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
    var desired_count := rng.randi_range(3, MAX_RESIDENTS_PER_REGION)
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
        var resident_seed := rng.randi()
        var resident_id := region_id + ":" + str(pool[i]) + ":" + str(i)
        var first_name := NAME_GENERATOR.generate_name(str(pool[i]), resident_seed, used_names)
        var family_id := region_id + ":family:" + str(int(i / 2))
        var surname := NAME_GENERATOR.generate_surname(resident_id, resident_seed, family_id)
        used_names.append(first_name)
        residents.append({
            "character_id": str(pool[i]),
            "resident_id": resident_id,
            "first_name": first_name,
            "surname": surname,
            "family_id": family_id,
            "name": first_name + " " + surname,
            "cell": [pos.x, pos.y],
            "workplace": _pick_workplace(rng),
            "resident_seed": resident_seed
        })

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
        "resources": _generate_resources(region_id, cells),
        "buildings": [],
        "visited": true,
        "generated_at": Time.get_datetime_string_from_system()
    }
    _apply_region_identity(region, region_id)
    GameState.save_region(region_id, region)
    return region

func _generate_resources(region_id: String, terrain: Array) -> Array:
    var rng := RandomNumberGenerator.new()
    rng.seed = absi(hash("rudi-resources:" + region_id))
    var result: Array = []
    var candidates := {"grass": [], "flower": [], "forest": [], "rock": []}
    for y in range(terrain.size()):
        var row: Array = terrain[y]
        for x in range(row.size()):
            var kind := str(row[x])
            if candidates.has(kind):
                candidates[kind].append(Vector2i(x, y))

    var used: Array[Vector2i] = []
    var definitions := [
        {"type": "branch", "item_id": "wood", "amount": 2, "count": 3, "terrain": "grass", "tool": "", "prompt": "Podnieś gałęzie"},
        {"type": "loose_stone", "item_id": "stone", "amount": 1, "count": 3, "terrain": "grass", "tool": "", "prompt": "Zbierz kamień"},
        {"type": "herb", "item_id": "herb", "amount": 1, "count": 3, "terrain": "flower", "tool": "", "prompt": "Zbierz zioła"},
        {"type": "berries", "item_id": "berries", "amount": 2, "count": 2, "terrain": "grass", "tool": "", "prompt": "Zbierz jagody"},
        {"type": "tree", "item_id": "wood", "amount": 4, "count": 2, "terrain": "forest", "tool": "axe", "prompt": " zetnij drzewo siekierą"},
        {"type": "rock_vein", "item_id": "stone", "amount": 3, "count": 2, "terrain": "rock", "tool": "pickaxe", "prompt": "Rozbij skałę kilofem"}
    ]
    for definition in definitions:
        var pool: Array = candidates.get(str(definition["terrain"]), []).duplicate()
        # Własne tasowanie używa lokalnego seeda regionu, więc zasoby
        # odtwarzają się identycznie na każdym urządzeniu.
        for shuffle_index in range(pool.size() - 1, 0, -1):
            var swap_index := rng.randi_range(0, shuffle_index)
            var swap_value: Variant = pool[shuffle_index]
            pool[shuffle_index] = pool[swap_index]
            pool[swap_index] = swap_value
        var placed := 0
        for cell in pool:
            if placed >= int(definition["count"]):
                break
            if used.has(cell):
                continue
            if cell.x >= 2 and cell.x <= 7 and cell.y >= 3 and cell.y <= 6:
                continue
            if str(definition["terrain"]) in ["grass", "flower"] and (cell.y == 8 or cell.x == 12):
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

func ensure_region_residents(region: Dictionary, resident_pool: Array) -> Dictionary:
    if region.is_empty() or not region.has("terrain"):
        return region
    if resident_pool.is_empty():
        return region

    var residents: Array = region.get("residents", []).duplicate(true)
    var region_id := str(region.get("region_id", ""))
    var original_residents: Array = residents.duplicate(true)
    residents = _ensure_resident_surnames(residents, region_id)
    region["residents"] = residents

    # W regionie startowym mieszkańcy muszą być widoczni od razu po rozpoczęciu gry.
    # Zachowujemy istniejące profile i identyfikatory, korygując wyłącznie ich
    # pozycje startowe. Dzięki temu stare zapisy nie wymagają resetowania.
    if region_id == "redziny_start":
        var starter_cells: Array[Vector2i] = [Vector2i(6, 4), Vector2i(5, 6), Vector2i(9, 4), Vector2i(10, 6)]
        var pool: Array = resident_pool.duplicate()
        pool.sort()

        # Starsze zapisy mogą zawierać puste lub nieobsługiwane identyfikatory
        # mieszkańców. Zachowujemy je, ale najpierw układamy prawidłowych NPC
        # z dostępnymi rigami, aby nie blokowali uzupełnienia startowej osady.
        var supported_residents: Array = []
        var legacy_residents: Array = []
        var used_resident_ids: Array[String] = []
        var used_character_ids: Array[String] = []
        var used_names: Array[String] = []
        for resident_data in residents:
            if not resident_data is Dictionary:
                continue
            var resident_id := str(resident_data.get("resident_id", ""))
            var character_id := str(resident_data.get("character_id", ""))
            if resident_id.is_empty() or character_id.is_empty() or resident_id in used_resident_ids:
                continue
            used_resident_ids.append(resident_id)
            used_names.append(str(resident_data.get("name", "")))
            if character_id in pool:
                supported_residents.append(resident_data)
                used_character_ids.append(character_id)
            else:
                legacy_residents.append(resident_data)

        residents = supported_residents + legacy_residents
        var changed := residents != original_residents
        var starter_count := mini(4, pool.size())
        for index in range(starter_count):
            var cell: Vector2i = starter_cells[index]
            if index < supported_residents.size():
                var existing: Dictionary = supported_residents[index].duplicate(true)
                var expected_cell: Array = [cell.x, cell.y]
                if existing.get("cell", []) != expected_cell:
                    existing["cell"] = expected_cell
                    changed = true
                if existing.has("position"):
                    existing.erase("position")
                    changed = true
                supported_residents[index] = existing
                continue

            var selected_id := ""
            for candidate_id in pool:
                if str(candidate_id) not in used_character_ids:
                    selected_id = str(candidate_id)
                    break
            if selected_id.is_empty():
                break

            var seed_value := absi(hash("rudi-starter:" + region_id + ":" + selected_id))
            var resident_id := region_id + ":" + selected_id + ":starter:" + str(index)
            var first_name := NAME_GENERATOR.generate_name(selected_id, seed_value, used_names)
            var family_id := region_id + ":starter_family:" + str(int(index / 2))
            var surname := NAME_GENERATOR.generate_surname(resident_id, seed_value, family_id)
            var name := first_name + " " + surname
            supported_residents.append({
                "character_id": selected_id,
                "resident_id": resident_id,
                "first_name": first_name,
                "surname": surname,
                "family_id": family_id,
                "name": name,
                "cell": [cell.x, cell.y],
                "workplace": "stragan" if index == 0 else "warsztat",
                "resident_seed": seed_value
            })
            used_character_ids.append(selected_id)
            used_names.append(name)
            used_resident_ids.append(resident_id)
            changed = true

        residents = supported_residents + legacy_residents
        if changed:
            region["residents"] = residents
            GameState.save_region(region_id, region)
        return region

    if not residents.is_empty():
        region["residents"] = residents
        GameState.save_region(region_id, region)
        return region

    var rng := RandomNumberGenerator.new()
    rng.seed = absi(hash("rudi-residents:" + region_id))
    var pool: Array = resident_pool.duplicate()
    pool.shuffle()
    var terrain: Array = region.get("terrain", [])
    var generated_names: Array[String] = []
    var desired_count := mini(rng.randi_range(1, MAX_RESIDENTS_PER_REGION), pool.size())

    for index in range(desired_count):
        var position := Vector2i.ZERO
        var found_position := false
        for attempt in range(100):
            var y := rng.randi_range(0, terrain.size() - 1)
            var row: Array = terrain[y]
            var x := rng.randi_range(0, row.size() - 1)
            var candidate_terrain := str(row[x])
            if candidate_terrain in ["water", "river", "rock", "mountain", "forest"]:
                continue
            position = Vector2i(x, y)
            found_position = true
            break
        if not found_position:
            continue

        var character_id := str(pool[index])
        var resident_seed := rng.randi()
        var resident_id := region_id + ":" + character_id + ":wild:" + str(index)
        var first_name := NAME_GENERATOR.generate_name(character_id, resident_seed, generated_names)
        var family_id := region_id + ":wild_family:" + str(int(index / 2))
        var surname := NAME_GENERATOR.generate_surname(resident_id, resident_seed, family_id)
        generated_names.append(first_name)
        residents.append({
            "character_id": character_id,
            "resident_id": resident_id,
            "first_name": first_name,
            "surname": surname,
            "family_id": family_id,
            "name": first_name + " " + surname,
            "cell": [position.x, position.y],
            "workplace": _pick_workplace(rng),
            "resident_seed": resident_seed
        })

    if not residents.is_empty():
        region["residents"] = residents
        GameState.save_region(region_id, region)
    return region

func _pick_workplace(rng: RandomNumberGenerator) -> String:
    var workplaces := ["warsztat", "ogród", "stragan", "biblioteka", "gospodarstwo", "punkt_obserwacyjny"]
    return workplaces[rng.randi_range(0, workplaces.size() - 1)]


func _ensure_resident_surnames(source: Array, region_id: String) -> Array:
    var residents: Array = source.duplicate(true)
    for index in range(residents.size()):
        if not residents[index] is Dictionary:
            continue
        var resident: Dictionary = residents[index]
        var resident_id := str(resident.get("resident_id", region_id + ":resident:" + str(index)))
        var first_name := str(resident.get("first_name", resident.get("name", "Mieszkaniec")))
        if resident.has("surname") and not str(resident.get("surname", "")).is_empty():
            continue
        if first_name.contains(" "):
            var name_parts := first_name.split(" ", false, 1)
            if name_parts.size() == 2:
                resident["first_name"] = name_parts[0]
                resident["surname"] = name_parts[1]
                resident["name"] = first_name
                residents[index] = resident
                continue
        var resident_seed := int(resident.get("resident_seed", absi(hash(resident_id))))
        var family_id := str(resident.get("family_id", ""))
        var surname := NAME_GENERATOR.generate_surname(resident_id, resident_seed, family_id)
        resident["first_name"] = first_name
        resident["surname"] = surname
        resident["name"] = first_name + " " + surname
        residents[index] = resident
    return residents
