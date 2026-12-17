extends SceneTree
## Weryfikuje wszystkie zwierzęce rigi i sceny gracza, a nie tylko Liska.

const ROOT := "res://assets/characters"
const EXPECTED_ANIMATIONS := ["idle", "walk", "run", "jump", "land"]

func _initialize() -> void:
    call_deferred("_run_test")

func _fail(message: String) -> void:
    push_error(message)
    quit(1)

func _run_test() -> void:
    var directories := DirAccess.get_directories_at(ROOT)
    directories.sort()
    var checked := 0

    for character_id in directories:
        if character_id.begins_with(".") or character_id == "BAZOWE_POSTACIE":
            continue

        var rig_path := "%s/%s/animations/rig/%s_rig.tscn" % [ROOT, character_id, character_id]
        if not ResourceLoader.exists(rig_path):
            continue

        var player_path := "%s/%s/%s_player.tscn" % [ROOT, character_id, character_id]
        if not ResourceLoader.exists(player_path):
            _fail("Brak sceny gracza dla zwierzęcia '%s': %s" % [character_id, player_path])
            return

        var packed := load(player_path) as PackedScene
        if packed == null:
            _fail("Nie można wczytać sceny gracza: " + player_path)
            return

        var player := packed.instantiate() as CharacterBody2D
        if player == null:
            _fail("Scena nie tworzy CharacterBody2D: " + player_path)
            return
        root.add_child(player)
        await process_frame

        var rig := player.get_node_or_null("Visual") as Node2D
        if rig == null:
            _fail("Brak węzła Visual dla: " + character_id)
            return
        if rig.get_node_or_null("Skeleton2D") == null:
            _fail("Brak Skeleton2D dla: " + character_id)
            return

        var animation_player := rig.get_node_or_null("AnimationPlayer") as AnimationPlayer
        if animation_player == null:
            _fail("Brak AnimationPlayer dla: " + character_id)
            return

        for animation_name in EXPECTED_ANIMATIONS:
            if not animation_player.has_animation(animation_name):
                _fail("Zwierzę '%s' nie ma animacji '%s'." % [character_id, animation_name])
                return
            var animation := animation_player.get_animation(animation_name)
            if animation == null or animation.get_track_count() == 0:
                _fail("Pusta animacja '%s' dla zwierzęcia '%s'." % [animation_name, character_id])
                return
            animation_player.play(animation_name)
            await create_timer(0.04).timeout

        player.queue_free()
        await process_frame
        checked += 1

    if checked < 21:
        _fail("Sprawdzono tylko %d zwierząt; oczekiwano co najmniej 21." % checked)
        return

    print("ALL_ANIMAL_RIGS_SMOKE_TEST_OK: %d zwierząt, komplet animacji idle/walk/run/jump/land" % checked)
    quit(0)
