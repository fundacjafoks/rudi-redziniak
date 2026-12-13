extends SceneTree

const FOX_SCENE := "res://assets/characters/lisek/lisek_player.tscn"
const FOX_CONTROLLER := "res://scripts/lisek_rig_controller.gd"
const EXPECTED_ANIMATIONS := ["idle", "walk", "run", "jump", "land"]

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var packed := load(FOX_SCENE) as PackedScene
	if packed == null:
		push_error("Nie można wczytać sceny Liska: " + FOX_SCENE)
		quit(1)
		return

	var player := packed.instantiate() as CharacterBody2D
	if player == null:
		push_error("Scena Liska nie tworzy CharacterBody2D.")
		quit(1)
		return

	root.add_child(player)
	await process_frame

	var rig := player.get_node_or_null("Visual") as Node2D
	if rig == null:
		push_error("Brak węzła Visual z nowym rigem Liska.")
		quit(1)
		return

	rig.set_script(load(FOX_CONTROLLER))
	await process_frame

	var animation_player := rig.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if animation_player == null:
		push_error("Nowy rig nie zawiera AnimationPlayer.")
		quit(1)
		return

	for animation_name in EXPECTED_ANIMATIONS:
		if not animation_player.has_animation(animation_name):
			push_error("Brak animacji Liska: " + animation_name)
			quit(1)
			return
		animation_player.play(animation_name)
		await create_timer(0.08).timeout

	print("LISEK_RIG_SMOKE_TEST_OK: idle, walk, run, jump, land")
	quit(0)
