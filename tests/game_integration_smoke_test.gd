extends Node

const MAIN_SCENE := preload("res://scenes/main.tscn")

func _ready() -> void:
	var required_autoloads := ["GameClock", "GameState", "StatsManager", "CharacterProgressionManager", "QuestManager", "WorldGenerator", "NeedsManager", "ResidentSocial", "WardrobeManager"]
	for singleton_name in required_autoloads:
		if get_node_or_null("/root/" + singleton_name) == null:
			push_error("Brak autoloadu w pełnym uruchomieniu gry: " + singleton_name)
			get_tree().quit(1)
			return

	var game := MAIN_SCENE.instantiate()
	game.name = "IntegratedMainGame"
	add_child(game)

	# Dajemy głównej scenie kilka klatek na utworzenie świata, gracza i interfejsu.
	for _frame in range(5):
		await get_tree().process_frame

	if not is_instance_valid(game) or game.get_child_count() == 0:
		push_error("Główna scena gry nie uruchomiła swoich systemów.")
		get_tree().quit(1)
		return
	if game.get_node_or_null("CharacterCard") == null:
		push_error("W głównej scenie brakuje karty postaci.")
		get_tree().quit(1)
		return
	var start_region_value: Variant = game.get("current_region")
	if not start_region_value is Dictionary:
		push_error("Brak danych regionu startowego.")
		get_tree().quit(1)
		return
	var start_region: Dictionary = start_region_value
	if str(start_region.get("display_name", "")) != "Rędziny" or str(start_region.get("catalog_number", "")) != "R-000001":
		push_error("Region startowy musi mieć nazwę Rędziny i numer R-000001.")
		get_tree().quit(1)
		return
	var first_region_number := WorldGenerator.get_region_catalog_number("region_2_-3")
	var neighbor_region_number := WorldGenerator.get_region_catalog_number("region_2_-2")
	if first_region_number == neighbor_region_number or first_region_number != "R-X+000002-Y-000003":
		push_error("Numery katalogowe regionów nie są stabilne lub unikalne dla współrzędnych.")
		get_tree().quit(1)
		return
	var generated_name := WorldGenerator.get_region_display_name("region_2_-3", start_region.get("terrain", []))
	if generated_name.is_empty() or generated_name != WorldGenerator.get_region_display_name("region_2_-3", start_region.get("terrain", [])):
		push_error("Nazwa regionu nie jest deterministyczna.")
		get_tree().quit(1)
		return
	var visible_residents := get_tree().get_nodes_in_group("animal_npcs")
	var start_region_residents := 0
	for resident in visible_residents:
		if not is_instance_valid(resident) or resident.is_queued_for_deletion():
			continue
		if str(resident.get_meta("resident_id", "")).begins_with("redziny_start:"):
			start_region_residents += 1
	if start_region_residents < 4:
		push_error("Region redziny_start musi mieć co najmniej 4 widocznych mieszkańców z rigami. Jest: " + str(start_region_residents))
		get_tree().quit(1)
		return

	print("GAME_INTEGRATION_SMOKE_TEST_OK: autoloady, główna scena, świat i interfejs")
	get_tree().quit(0)
