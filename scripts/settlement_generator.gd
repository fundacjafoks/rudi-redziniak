extends RefCounted
## Deterministyczne rozmieszczanie zabudowy i przypisywanie mieszkańców.
## Dane są częścią regionu, więc nie znikają podczas streamingu.

const TILE_SIZE := 64.0
const PROFILE_GENERATOR = preload("res://scripts/resident_profile_generator.gd")
const PROGRESSION_CATALOG = preload("res://scripts/character_progression_catalog.gd")

static func ensure_region(region: Dictionary) -> Dictionary:
	if region.is_empty() or not region.has("terrain"):
		return region

	var changed := false
	var region_id := str(region.get("region_id", ""))
	var buildings: Array = region.get("buildings", []).duplicate(true)
	var terrain: Array = region.get("terrain", []).duplicate(true)

	# Starsze zapisy mogły oznaczyć osadę jako wygenerowaną, mimo że
	# lista budynków była pusta. Odtwarzamy wtedy zabudowę regionu startowego.
	if not bool(region.get("settlement_generated", false)) or (region_id == "redziny_start" and buildings.is_empty()):
		buildings = _generate_buildings(region_id, terrain, region.get("residents", []))
		region["buildings"] = buildings
		region["settlement_generated"] = true
		changed = true

		# Zajęte pola są blokowane także dla nawigacji NPC i kolizji gracza.
		for building in buildings:
			var cell: Array = building.get("cell", [])
			var size: Array = building.get("size", [2, 2])
			if cell.size() < 2 or size.size() < 2:
				continue
			for y in range(int(size[1])):
				for x in range(int(size[0])):
					var tx := int(cell[0]) + x
					var ty := int(cell[1]) + y
					if ty >= 0 and ty < terrain.size() and tx >= 0 and tx < terrain[ty].size():
						terrain[ty][tx] = "building"
		region["terrain"] = terrain
		var remaining_resources: Array = []
		for resource in region.get("resources", []):
			var resource_cell: Array = resource.get("cell", [])
			if resource_cell.size() < 2:
				continue
			var ry := int(resource_cell[1])
			var rx := int(resource_cell[0])
			if ry >= 0 and ry < terrain.size() and rx >= 0 and rx < terrain[ry].size() and str(terrain[ry][rx]) == "building":
				continue
			remaining_resources.append(resource)
		region["resources"] = remaining_resources

	var residents: Array = region.get("residents", []).duplicate(true)
	var homes: Array = []
	var workplaces: Array = []
	for building in buildings:
		if str(building.get("type", "")) == "house":
			if not building.has("visual_variant"):
				var styles := ["resident_house_small", "resident_house_medium", "resident_house_large"]
				var style_index := posmod(int(hash(str(building.get("building_id", "")))), styles.size())
				building["visual_variant"] = styles[style_index]
				building["household_capacity"] = int(building.get("household_capacity", 4))
				changed = true
		elif str(building.get("type", "")) in ["workshop", "shop", "farm", "inn"]:
			workplaces.append(building)
		if str(building.get("type", "")) == "house":
			homes.append(building)
	var family_home_ids: Dictionary = {}
	var next_home_index := 0
	for resident_data in residents:
		if str(resident_data.get("resident_type", "settler")) != "settler":
			continue
		var existing_home_id := str(resident_data.get("home_building_id", ""))
		if existing_home_id.is_empty():
			continue
		var existing_family_id := str(resident_data.get("family_id", resident_data.get("resident_id", "")))
		for existing_home in homes:
			if str(existing_home.get("building_id", "")) == existing_home_id:
				family_home_ids[existing_family_id] = existing_home
				break
	next_home_index = family_home_ids.size()
	for index in range(residents.size()):
		var resident: Dictionary = residents[index].duplicate(true)
		if not resident.has("occupation") or str(resident.get("occupation", "")).is_empty():
			var profile_seed := int(resident.get("resident_seed", hash(str(resident.get("resident_id", index)))))
			var generated_profile := PROFILE_GENERATOR.generate_profile(str(resident.get("character_id", "")), profile_seed, [])
			resident["occupation"] = str(generated_profile.get("occupation", "MIESZKANIEC"))
		var profession_id := str(resident.get("profession_id", PROGRESSION_CATALOG.profession_id_for_occupation(str(resident.get("occupation", "")))))
		resident["profession_id"] = profession_id
		# Pierwsza czwórka mieszkańców Rędzin jest stałą obsadą osady,
		# a nie wędrowcami. Limit aktywnych wędrowców nie może ukrywać NPC startowych.
		if region_id == "redziny_start" and index < 4:
			if str(resident.get("resident_type", "")) != "settler":
				resident["resident_type"] = "settler"
				changed = true
		elif not resident.has("resident_type"):
			var is_traveler := false
			var roll := posmod(int(hash(region_id + ":traveler:" + str(resident.get("resident_id", index)))), 100)
			is_traveler = homes.is_empty() or roll < 24
			resident["resident_type"] = "traveler" if is_traveler else "settler"
			changed = true

		if str(resident.get("resident_type", "settler")) == "traveler":
			resident["home_building_id"] = ""
			resident["work_building_id"] = ""
			resident["workplace"] = "wędrowiec"
			resident["travel_radius"] = 5
			resident["travel_mode"] = "roam_region"
		else:
			if not resident.has("home_building_id") or str(resident.get("home_building_id", "")).is_empty():
				var family_id := str(resident.get("family_id", resident.get("resident_id", index)))
				if family_home_ids.has(family_id):
					var family_home: Dictionary = family_home_ids[family_id]
					resident["home_building_id"] = str(family_home.get("building_id", ""))
					resident["home_cell"] = _get_access_cell(family_home, terrain)
					resident.erase("position")
				elif next_home_index < homes.size():
					var assigned_home: Dictionary = homes[next_home_index]
					next_home_index += 1
					family_home_ids[family_id] = assigned_home
					resident["home_building_id"] = str(assigned_home.get("building_id", ""))
					resident["home_cell"] = _get_access_cell(assigned_home, terrain)
					resident.erase("position")
				else:
					# Bez wolnego domu postać staje się wędrowcem, a nie bezdomnym osadnikiem.
					resident["resident_type"] = "traveler"
					resident["home_building_id"] = ""
					resident["work_building_id"] = ""
					resident["workplace"] = "wędrowiec"
					resident["travel_radius"] = 5
					resident["travel_mode"] = "roam_region"

			if str(resident.get("resident_type", "settler")) == "settler":
				var profession := PROGRESSION_CATALOG.profession_definition(profession_id)
				var compatible: Array = []
				for work in workplaces:
					if str(work.get("type", "")) in profession.get("workplaces", []):
						compatible.append(work)
				var current_work_id := str(resident.get("work_building_id", ""))
				var current_work_is_valid := false
				for work in compatible:
					if str(work.get("building_id", "")) == current_work_id:
						current_work_is_valid = true
						resident["work_cell"] = _get_access_cell(work, terrain)
						resident["workplace"] = str(work.get("type", profession.get("name", "miejsce pracy")))
						break
				if not current_work_is_valid:
					resident["work_building_id"] = ""
					if not compatible.is_empty():
						var work: Dictionary = compatible[index % compatible.size()]
						resident["work_building_id"] = str(work.get("building_id", ""))
						resident["work_cell"] = _get_access_cell(work, terrain)
						resident["workplace"] = str(work.get("type", profession.get("name", "miejsce pracy")))
					else:
						resident["work_cell"] = []
						resident["workplace"] = str(profession.get("name", "miejsce pracy"))
		residents[index] = resident

	if region.get("residents", []) != residents:
		region["residents"] = residents
		changed = true
	if changed:
		region["settlement_version"] = int(region.get("settlement_version", 0)) + 1
	return region

static func _generate_buildings(region_id: String, terrain: Array, residents: Array) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash("rudi-settlement:" + region_id))
	var target_count := 0
	if region_id == "redziny_start":
		target_count = 6
	elif rng.randf() < 0.42:
		target_count = rng.randi_range(2, 3)
	if target_count == 0:
		return []

	var house_styles := ["resident_house_small", "resident_house_medium", "resident_house_large"]
	var definitions := [
		{"type": "house", "visual_variant": house_styles[rng.randi_range(0, 2)], "name": "Dom mieszkańca", "size": [2, 2], "capacity": 4},
		{"type": "workshop", "name": "Warsztat", "size": [3, 2]},
		{"type": "shop", "name": "Sklepik", "size": [2, 2]},
		{"type": "house", "visual_variant": house_styles[rng.randi_range(0, 2)], "name": "Dom mieszkańca", "size": [2, 2], "capacity": 4},
		{"type": "farm", "name": "Gospodarstwo", "size": [3, 2]},
		{"type": "inn", "name": "Karczma", "size": [3, 2]}
	]
	var reserved_cells: Array[Vector2i] = []
	for resident in residents:
		var resident_cell: Array = resident.get("cell", [])
		if resident_cell.size() >= 2:
			reserved_cells.append(Vector2i(int(resident_cell[0]), int(resident_cell[1])))
	var candidates: Array[Vector2i] = []
	for y in range(2, mini(terrain.size() - 2, 14)):
		var row: Array = terrain[y]
		for x in range(2, mini(row.size() - 2, 22)):
			# Zabudowa trzyma się istniejących traktów, ale nie zajmuje drogi.
			if abs(y - 8) > 4 and abs(x - 12) > 4:
				continue
			# Początkowa polana pozostaje wolna dla Rudiego i Myszki Tedi.
			if region_id == "redziny_start" and x <= 8 and y >= 3 and y <= 6:
				continue
			candidates.append(Vector2i(x, y))
	for i in range(candidates.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var temp := candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = temp

	var result: Array = []
	var occupied: Array[Vector2i] = []
	for definition_index in range(mini(target_count, definitions.size())):
		var definition: Dictionary = definitions[definition_index]
		var size: Array = definition["size"]
		var placed := false
		for candidate in candidates:
			var fits := true
			for y in range(int(size[1])):
				for x in range(int(size[0])):
					var tx := candidate.x + x
					var ty := candidate.y + y
					if ty >= terrain.size() or tx >= terrain[ty].size():
						fits = false
						continue
					if str(terrain[ty][tx]) not in ["grass", "flower"]:
						fits = false
					if reserved_cells.has(Vector2i(tx, ty)):
						fits = false
					if occupied.has(Vector2i(tx, ty)):
						fits = false
			if not fits:
				continue
			for y in range(int(size[1])):
				for x in range(int(size[0])):
					occupied.append(Vector2i(candidate.x + x, candidate.y + y))
			var building_data := {
				"building_id": region_id + ":building:" + str(result.size()),
				"type": str(definition["type"]),
				"name": str(definition["name"]),
				"cell": [candidate.x, candidate.y],
				"size": size.duplicate(),
				"level": 1,
				"built": true
			}
			if definition.has("visual_variant"):
				building_data["visual_variant"] = str(definition["visual_variant"])
				building_data["household_capacity"] = int(definition.get("capacity", 4))
			result.append(building_data)
			placed = true
			break
		if not placed:
			continue
	return result

static func _get_access_cell(building: Dictionary, terrain: Array) -> Array:
	var cell: Array = building.get("cell", [1, 1])
	var size: Array = building.get("size", [2, 2])
	if cell.size() < 2 or size.size() < 2:
		return [1, 1]
	var x := int(cell[0])
	var y := int(cell[1])
	var width := int(size[0])
	var height := int(size[1])
	var candidates: Array[Vector2i] = [
		Vector2i(x + int(width / 2), y + height),
		Vector2i(x + width, y + int(height / 2)),
		Vector2i(x - 1, y + int(height / 2)),
		Vector2i(x + int(width / 2), y - 1)
	]
	for candidate in candidates:
		if candidate.y < 0 or candidate.y >= terrain.size():
			continue
		if candidate.x < 0 or candidate.x >= terrain[candidate.y].size():
			continue
		if str(terrain[candidate.y][candidate.x]) not in ["building", "forest", "mountain", "rock", "river", "water"]:
			return [candidate.x, candidate.y]
	return [x, y + height]
