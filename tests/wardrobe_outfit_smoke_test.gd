extends SceneTree

const OUTFIT_SCENE := "res://assets/characters/lisek/animations/rig/lisek_rig_lesny_odkrywca.tscn"

func _initialize() -> void:
    call_deferred("_run")

func _fail(message: String) -> void:
    push_error(message)
    quit(1)

func _run() -> void:
    var packed := load(OUTFIT_SCENE) as PackedScene
    if packed == null:
        _fail("Nie można wczytać rigu zestawu Leśny Odkrywca.")
        return
    var character := packed.instantiate() as Node2D
    if character == null:
        _fail("Zestaw Leśny Odkrywca nie tworzy postaci Node2D.")
        return
    root.add_child(character)
    await process_frame
    if character.get_node_or_null("Skeleton2D") == null:
        _fail("Wariant stroju nie zawiera szkieletu.")
        return
    var animation_player := character.get_node_or_null("AnimationPlayer") as AnimationPlayer
    if animation_player == null or not animation_player.has_animation("idle") or not animation_player.has_animation("walk"):
        _fail("Wariant stroju nie ma wymaganych animacji idle/walk.")
        return
    for node_name in ["spr_torso_clothes", "spr_left_upper_arm", "spr_right_upper_arm", "spr_left_upper_leg", "spr_right_upper_leg"]:
        if character.find_child(node_name, true, false) == null:
            _fail("Brak warstwy ubrania w rigu: " + node_name)
            return
    animation_player.play("walk")
    await create_timer(0.1).timeout
    character.free()
    await process_frame
    print("WARDROBE_OUTFIT_SMOKE_TEST_OK")
    quit(0)
