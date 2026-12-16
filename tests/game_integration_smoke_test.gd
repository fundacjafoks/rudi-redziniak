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
	var visible_residents := get_tree().get_nodes_in_group("animal_npcs")
	if visible_residents.size() < 4:
		push_error("W regionie startowym powinno być widocznych co najmniej 4 losowych mieszkańców do rozmowy. Jest: " + str(visible_residents.size()))
		get_tree().quit(1)
		return

	print("GAME_INTEGRATION_SMOKE_TEST_OK: autoloady, główna scena, świat i interfejs")
	get_tree().quit(0)
