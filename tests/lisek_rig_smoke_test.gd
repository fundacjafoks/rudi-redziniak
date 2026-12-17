extends SceneTree

const FOX_SCENE := "res://assets/characters/lisek/lisek_player.tscn"
const MAIN_SCENE := "res://scenes/main.tscn"
const FOX_CONTROLLER := "res://scripts/lisek_rig_controller.gd"
const EXPECTED_ANIMATIONS := ["idle", "walk", "run", "jump", "land"]

func _initialize() -> void:
	call_deferred("_run_test")

func _fail(message: String) -> void:
	push_error(message)
	quit(1)

func _run_test() -> void:
	# Najpierw sprawdź samodzielną scenę postaci i jej animacje.
	var packed := load(FOX_SCENE) as PackedScene
	if packed == null:
		_fail("Nie można wczytać sceny Liska: " + FOX_SCENE)
		return

	var player := packed.instantiate() as CharacterBody2D
	if player == null:
		_fail("Scena Liska nie tworzy CharacterBody2D.")
		return

	var rig := player.get_node_or_null("Visual") as Node2D
	if rig == null:
		_fail("Brak węzła Visual z nowym rigem Liska.")
		return

	rig.set_script(load(FOX_CONTROLLER))
	root.add_child(player)
	await process_frame

	var animation_player := rig.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if animation_player == null:
		_fail("Nowy rig nie zawiera AnimationPlayer.")
		return

	for animation_name in EXPECTED_ANIMATIONS:
		if not animation_player.has_animation(animation_name):
			_fail("Brak animacji Liska: " + animation_name)
			return
		animation_player.play(animation_name)
		await create_timer(0.08).timeout

	player.free()
	await process_frame

	# Przygotuj czysty zapis i sprawdź, że reset obejmuje również
	# osobny postęp RPG, statystyki i potrzeby.
	var game_state := root.get_node_or_null("GameState")
	var progression_manager := root.get_node_or_null("CharacterProgressionManager")
	var needs_manager := root.get_node_or_null("NeedsManager")
	var stats_manager := root.get_node_or_null("StatsManager")
	var quest_manager := root.get_node_or_null("QuestManager")
	if game_state == null or progression_manager == null or needs_manager == null or stats_manager == null or quest_manager == null:
		_fail("Brakuje wymaganych autoloadów do testu resetu nowej gry.")
		return
	quest_manager.set("_recent_by_resident", {"myszka_tedi": "tedi_apple"})
	game_state.call("reset_demo")
	var recent_quest_history: Dictionary = quest_manager.get("_recent_by_resident")
	if not recent_quest_history.is_empty():
		_fail("Reset nowej gry nie wyczyścił historii szablonów zadań.")
		return
	if int(progression_manager.call("get_total_experience")) != 0:
		_fail("Reset nowej gry nie wyczyścił doświadczenia Rudiego.")
		return
	if float(needs_manager.call("get_calories")) != 1800.0 or float(needs_manager.call("get_hydration")) != 90.0:
		_fail("Reset nowej gry nie przywrócił podstawowych potrzeb Rudiego.")
		return

	# Najważniejsze: uruchom rzeczywistą scenę gry i sprawdź,
	# czy główny bohater korzysta z nowego rigu, a nie starego PNG.
	var main_packed := load(MAIN_SCENE) as PackedScene
	if main_packed == null:
		_fail("Nie można wczytać głównej sceny gry: " + MAIN_SCENE)
		return

	var game := main_packed.instantiate() as Node2D
	main_packed = null
	if game == null:
		_fail("Główna scena gry nie tworzy Node2D.")
		return
	root.add_child(game)
	await process_frame
	await process_frame

	if int(stats_manager.call("get_stat", "regions_discovered")) != 1:
		_fail("Start gry zaliczył odkrycie sąsiednich regionów przed wejściem Rudiego.")
		return
	if int(progression_manager.call("get_total_experience")) != 10:
		_fail("Start gry przyznał XP za więcej niż jeden faktycznie odwiedzony region.")
		return

	var main_player := game.get_node_or_null("Rudi") as CharacterBody2D
	if main_player == null:
		_fail("Główna scena nie utworzyła gracza Rudi.")
		return

	var main_rig := main_player.get_node_or_null("RudiRig") as Node2D
	if main_rig == null:
		_fail("Główny Rudi nadal nie używa nowego rigu Liska.")
		return

	if not str(main_rig.scene_file_path).ends_with("lisek_rig.tscn"):
		_fail("Główny Rudi korzysta z niewłaściwej sceny rigu: " + main_rig.scene_file_path)
		return

	if main_rig.get_node_or_null("Skeleton2D") == null:
		_fail("Nowy rig w głównej grze nie zawiera szkieletu 2D.")
		return

	var main_animation_player := main_rig.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if main_animation_player == null:
		_fail("Główny rig nie zawiera AnimationPlayer.")
		return

	for animation_name in EXPECTED_ANIMATIONS:
		if not main_animation_player.has_animation(animation_name):
			_fail("W głównej grze brakuje animacji: " + animation_name)
			return

	if main_player.get_node_or_null("LisekGrafika") != null:
		_fail("W głównej grze uruchomił się stary fallback PNG zamiast rigu.")
		return

	# Budżet wydajności: wędrowcy są aktywni wyłącznie w regionie Rudiego.
	var active_travelers := 0
	for npc in game.get_tree().get_nodes_in_group("animal_npcs"):
		if not bool(npc.get_meta("is_traveler", false)):
			continue
		active_travelers += 1
		if npc.get_parent().name != "Region_0_0":
			_fail("Wędrowiec z odległego regionu został niepotrzebnie aktywowany.")
			return
	if active_travelers > 2:
		_fail("Przekroczono limit dwóch aktywnych wędrowców.")
		return

	# Zwolnij scenę gry przed końcem testu, aby renderer i fonty nie zgłaszały wycieków RID/ObjectDB.
	game.free()
	# Zwolnij również lokalne referencje do scen i obiektów zasobów przed
	# zakończeniem SceneTree. W przeciwnym razie cache PackedScene/tekstur
	# pozostaje osiągalny podczas końcowego raportu RID w trybie --script.
	main_rig = null
	main_player = null
	main_animation_player = null
	game = null
	rig = null
	animation_player = null
	player = null
	packed = null
	await process_frame
	await process_frame

	print("LISEK_RIG_SMOKE_TEST_OK: rig, animacje i limit aktywnych wędrowców")
	quit(0)
