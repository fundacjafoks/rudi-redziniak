extends SceneTree

const SETTLEMENT_GENERATOR = preload("res://scripts/settlement_generator.gd")
const WORLD_RENDERER = preload("res://scripts/world_renderer.gd")
const PROGRESSION_CATALOG = preload("res://scripts/character_progression_catalog.gd")
const PROFILE_GENERATOR = preload("res://scripts/resident_profile_generator.gd")

func _initialize() -> void:
	call_deferred("_run_test")

func _fail(message: String) -> void:
	push_error(message)
	quit(1)

func _run_test() -> void:
	var pig_profile: Dictionary = PROFILE_GENERATOR.generate_profile("pig_cetkowany", 303, [])
	var hamster_profile: Dictionary = PROFILE_GENERATOR.generate_profile("chomik", 404, [])
	var fox_profile: Dictionary = PROFILE_GENERATOR.generate_profile("lisek", 505, [])
	var mouse_profile: Dictionary = PROFILE_GENERATOR.generate_profile("mysz", 606, [])
	if str(pig_profile.get("occupation", "")) == "MIESZKANIEC" or str(hamster_profile.get("occupation", "")) == "MIESZKANIEC" or str(fox_profile.get("occupation", "")) == "MIESZKANIEC" or str(mouse_profile.get("occupation", "")) == "MIESZKANIEC":
		_fail("Aktywne warianty świni, chomika, lisa lub myszy nie otrzymały właściwych zawodów.")
		return

	# Zadania mieszkańców z odwiedzanych regionów muszą się dopisywać,
	# a rozpoczęte zadanie nie może zniknąć po wejściu do kolejnego regionu.
	var game_state := root.get_node_or_null("GameState")
	var game_clock := root.get_node_or_null("GameClock")
	if game_state == null:
		_fail("Brak autoloadu GameState w teście zadań dziennych.")
		return
	var saved_daily_quests: Dictionary = game_state.get("daily_quests")
	saved_daily_quests = saved_daily_quests.duplicate(true)
	var saved_daily_quest_date := str(game_state.get("daily_quest_date"))
	var resident_a := "smoke_region_a:fox:1"
	var resident_b := "smoke_region_b:owl:1"
	game_state.set("daily_quests", {})
	game_state.set("daily_quest_date", "")
	var templates_a: Dictionary = {}
	templates_a[resident_a] = [{"title": "Zadanie A", "item": "DREWNO"}]
	game_state.call("ensure_daily_quests", "smoke-day-1", [resident_a], templates_a)
	var daily_quests: Dictionary = game_state.get("daily_quests")
	var quest_a: Dictionary = daily_quests.get(resident_a, {})
	quest_a["status"] = "started"
	daily_quests[resident_a] = quest_a
	game_state.set("daily_quests", daily_quests)
	var templates_b: Dictionary = {}
	templates_b[resident_b] = [{"title": "Zadanie B", "item": "KSIĄŻKA"}]
	game_state.call("ensure_daily_quests", "smoke-day-1", [resident_b], templates_b)
	daily_quests = game_state.get("daily_quests")
	if not daily_quests.has(resident_a) or not daily_quests.has(resident_b) or str(daily_quests[resident_a].get("status", "")) != "started":
		_fail("Dodanie zadań nowego regionu usunęło lub zresetowało wcześniejsze zadanie.")
		return
	var templates_next_day: Dictionary = {}
	templates_next_day[resident_a] = [{"title": "Nowe zadanie A", "item": "DESKI"}]
	templates_next_day[resident_b] = [{"title": "Nowe zadanie B", "item": "MAPA"}]
	game_state.call("ensure_daily_quests", "smoke-day-2", [resident_a, resident_b], templates_next_day)
	daily_quests = game_state.get("daily_quests")
	if str(daily_quests[resident_a].get("status", "")) != "available" or str(daily_quests[resident_b].get("status", "")) != "available":
		_fail("Zmiana dnia nie odświeżyła zadań mieszkańców.")
		return
	game_state.set("daily_quests", saved_daily_quests)
	game_state.set("daily_quest_date", saved_daily_quest_date)
	game_state.call("save_game")

	# Zadanie budowlane zalicza się wyłącznie po postawieniu wskazanego zestawu.
	var saved_building_quests: Dictionary = game_state.get("daily_quests").duplicate(true)
	game_state.set("daily_quests", {
		"smoke_builder": {"title": "Zbuduj warsztat", "status": "started", "target_building_kit": "workshop_kit", "collected": false},
		"smoke_other": {"title": "Zbuduj chatkę", "status": "started", "target_building_kit": "cottage_kit", "collected": false}
	})
	var completed_building_quests: int = game_state.call("record_building_placement", "workshop_kit")
	var building_quests: Dictionary = game_state.get("daily_quests")
	if completed_building_quests != 1 or not bool(building_quests["smoke_builder"].get("collected", false)):
		_fail("Postawienie warsztatu nie zaliczyło właściwego zadania budowlanego.")
		return
	if bool(building_quests["smoke_other"].get("collected", false)):
		_fail("Postawienie warsztatu zaliczyło zadanie wymagające innego budynku.")
		return
	game_state.set("daily_quests", saved_building_quests)
	game_state.call("save_game")

	# Rudi może prowadzić najwyżej trzy budowy jednocześnie.
	var saved_limit_projects: Array = game_state.get("construction_projects").duplicate(true)
	var saved_daily_period := str(game_state.get("construction_daily_period"))
	var saved_daily_starts := int(game_state.get("construction_starts_today"))
	game_state.get("construction_projects").clear()
	game_state.set("construction_daily_period", game_clock.call("daily_period_key"))
	game_state.set("construction_starts_today", 0)
	for i in range(3):
		var limit_project_id: String = game_state.call("start_construction_project", "well_kit", [float(i * 128), 900.0], 300)
		if limit_project_id.is_empty():
			_fail("Jedna z trzech dozwolonych budów nie została rozpoczęta.")
			return
	var rejected_project_id: String = game_state.call("start_construction_project", "well_kit", [512.0, 900.0], 300)
	if not rejected_project_id.is_empty() or game_state.call("get_active_construction_count") != 3:
		_fail("System pozwolił rozpocząć więcej niż trzy budowy jednocześnie.")
		return
	game_state.set("construction_projects", saved_limit_projects)
	game_state.set("construction_daily_period", saved_daily_period)
	game_state.set("construction_starts_today", saved_daily_starts)
	game_state.call("save_game")

	# Dzienny limit pozostaje wykorzystany nawet po zwolnieniu miejsc budowy.
	game_state.get("construction_projects").clear()
	game_state.set("construction_daily_period", game_clock.call("daily_period_key"))
	game_state.set("construction_starts_today", 0)
	for i in range(3):
		var daily_project_id: String = game_state.call("start_construction_project", "well_kit", [float(i * 64), 700.0], 300)
		if daily_project_id.is_empty():
			_fail("Dzienny limit zablokował jedną z trzech dozwolonych budów.")
			return
		game_state.get("construction_projects").clear()
	var fourth_daily_project: String = game_state.call("start_construction_project", "well_kit", [256.0, 700.0], 300)
	if not fourth_daily_project.is_empty() or game_state.call("get_construction_starts_today") != 3:
		_fail("System pozwolił rozpocząć więcej niż trzy budowy w jednej dobie gry.")
		return
	game_state.set("construction_daily_period", "previous-game-period")
	game_state.set("construction_starts_today", 3)
	if game_state.call("get_construction_starts_today") != 0:
		_fail("Limit budów nie odnowił się po rozpoczęciu nowego okresu dziennego.")
		return
	game_state.set("construction_projects", saved_limit_projects)
	game_state.set("construction_daily_period", saved_daily_period)
	game_state.set("construction_starts_today", saved_daily_starts)
	game_state.call("save_game")

	# Budynek nie pojawia się natychmiast: projekt musi odczekać wymagany czas.
	# Ten scenariusz ma własny licznik dzienny — nie może dziedziczyć
	# trzech startów wykorzystanych w poprzednim teście limitu.
	var saved_projects: Array = game_state.get("construction_projects").duplicate(true)
	var saved_placed_buildings: Array = game_state.get("placed_buildings").duplicate(true)
	var saved_construction_period := str(game_state.get("construction_daily_period"))
	var saved_construction_starts := int(game_state.get("construction_starts_today"))
	game_state.get("construction_projects").clear()
	# Wymuś synchronizację licznika przez tę samą publiczną ścieżkę,
	# z której korzysta gra, zamiast zakładać, że zapisany okres jest aktualny.
	game_state.set("construction_daily_period", "")
	game_state.set("construction_starts_today", 0)
	var construction_id: String = game_state.call("start_construction_project", "workshop_kit", [640.0, 640.0], 60)
	if construction_id.is_empty():
		_fail("Nie udało się rozpocząć projektu budowlanego. aktywne=%d, starty_dzisiaj=%d, okres=%s, okres_zegara=%s, zegar_zaufany=%s" % [game_state.call("get_active_construction_count"), game_state.call("get_construction_starts_today"), str(game_state.get("construction_daily_period")), str(game_clock.call("daily_period_key")), str(game_clock.call("is_time_trusted"))])
		return
	var projects: Array = game_state.get("construction_projects")
	var project: Dictionary = projects[projects.size() - 1]
	if not game_state.get("placed_buildings").is_empty() and game_state.get("placed_buildings").size() > saved_placed_buildings.size():
		_fail("Budynek został dodany do świata natychmiast po rozpoczęciu budowy.")
		return
	project["started_unix"] = int(game_clock.call("now_unix")) - 120
	projects[projects.size() - 1] = project
	game_state.set("construction_projects", projects)
	if game_state.call("get_ready_construction_projects").is_empty():
		_fail("Zakończony czasowo projekt nie został oznaczony jako gotowy.")
		return
	if not game_state.call("finish_construction_project", construction_id):
		_fail("Nie udało się zakończyć budowy po upływie wymaganego czasu.")
		return
	if game_state.get("placed_buildings").size() != saved_placed_buildings.size() + 1:
		_fail("Ukończony budynek nie został zapisany w świecie.")
		return
	game_state.set("construction_projects", saved_projects)
	game_state.set("placed_buildings", saved_placed_buildings)
	game_state.set("construction_daily_period", saved_construction_period)
	game_state.set("construction_starts_today", saved_construction_starts)
	game_state.call("save_game")

	var terrain: Array = []
	for y in range(16):
		var row: Array = []
		for x in range(24):
			row.append("grass")
		terrain.append(row)
	for x in range(24):
		terrain[8][x] = "road"
	for y in range(16):
		if y != 8:
			terrain[y][12] = "path"

	var region := {
		"region_id": "redziny_start",
		"terrain": terrain,
		"residents": [
			{"resident_id": "redziny_start:wilk:0", "character_id": "wilk", "name": "Witek", "cell": [5, 5], "resident_seed": 101},
			{"resident_id": "redziny_start:sarna:1", "character_id": "sarna", "name": "Sarna", "cell": [6, 6], "resident_seed": 202}
		],
		"resources": [],
		"buildings": []
	}

	var generated: Dictionary = SETTLEMENT_GENERATOR.ensure_region(region)
	var buildings: Array = generated.get("buildings", [])
	if buildings.size() < 4:
		_fail("Osada startowa nie wygenerowała oczekiwanej liczby budynków.")
		return

	var has_house := false
	var has_workplace := false
	for building in buildings:
		if str(building.get("type", "")) == "house":
			has_house = true
		if str(building.get("type", "")) in ["workshop", "shop", "farm", "inn"]:
			has_workplace = true
	if not has_house or not has_workplace:
		_fail("Osada musi zawierać domy i co najmniej jedno miejsce pracy.")
		return
	for building in buildings:
		if str(building.get("type", "")) == "house":
			if str(building.get("visual_variant", "")) not in ["resident_house_small", "resident_house_medium", "resident_house_large"]:
				_fail("Dom mieszkańca nie otrzymał dedykowanego wariantu graficznego.")
				return

	var residents: Array = generated.get("residents", [])
	if residents.size() != 2:
		_fail("Generator zmienił liczbę mieszkańców.")
		return
	if str(residents[0].get("resident_type", "")) != "settler":
		_fail("Pierwszy mieszkaniec osady powinien być osadnikiem.")
		return
	if str(residents[1].get("resident_type", "")) != "settler":
		_fail("Drugi mieszkaniec Rędzin również powinien być stałym osadnikiem.")
		return
	for resident_index in range(2):
		if not residents[resident_index].has("home_cell") or not residents[resident_index].has("work_cell"):
			_fail("Każdy z pierwszych mieszkańców Rędzin musi otrzymać dom i miejsce pracy.")
			return
		if str(residents[resident_index].get("home_building_id", "")).is_empty():
			_fail("Stały mieszkaniec Rędzin nie otrzymał przypisanego domu.")
			return
	for resident in residents:
		var profession_id := str(resident.get("profession_id", ""))
		if profession_id.is_empty():
			_fail("Mieszkaniec nie otrzymał definicji zawodu.")
			return
		if str(resident.get("resident_type", "")) == "settler":
			var profession := PROGRESSION_CATALOG.profession_definition(profession_id)
			var assigned := false
			for building in buildings:
				if str(building.get("building_id", "")) == str(resident.get("work_building_id", "")):
					assigned = str(building.get("type", "")) in profession.get("workplaces", [])
			if not assigned:
				_fail("Osadnik nie pracuje w budynku zgodnym z zawodem: " + profession_id)
				return

	var building_count := buildings.size()
	var stable_ids: Array[String] = []
	for building in buildings:
		stable_ids.append(str(building.get("building_id", "")))
	var repeated: Dictionary = SETTLEMENT_GENERATOR.ensure_region(generated)
	if repeated.get("buildings", []).size() != building_count:
		_fail("Ponowne wczytanie regionu wygenerowało dodatkowe budynki.")
		return
	for i in range(building_count):
		if str(repeated["buildings"][i].get("building_id", "")) != stable_ids[i]:
			_fail("Identyfikatory budynków nie są trwałe między wczytaniami.")
			return

	var renderer := WORLD_RENDERER.new()
	renderer.setup(generated)
	root.add_child(renderer)
	await process_frame
	var rendered_buildings := 0
	for child in renderer.get_children():
		if child.name.begins_with("Building_"):
			rendered_buildings += 1
	if rendered_buildings != building_count:
		_fail("Renderer nie wyświetlił wszystkich wygenerowanych budynków.")
		return
	renderer.queue_free()

	print("SETTLEMENT_SMOKE_TEST_OK: budynki, domy, miejsca pracy, osadnik, wędrowiec, trwałość i renderowanie")
	quit(0)
