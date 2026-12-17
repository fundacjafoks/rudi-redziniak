extends SceneTree

const MANAGER_SCRIPT := preload("res://scripts/wardrobe_manager.gd")

func _initialize() -> void:
    call_deferred("_run")

func _fail(message: String) -> void:
    push_error(message)
    quit(1)

func _run() -> void:
    var manager := MANAGER_SCRIPT.new()
    root.add_child(manager)
    var rig := Node2D.new()
    var skeleton := Node2D.new()
    skeleton.name = "Skeleton2D"
    rig.add_child(skeleton)
    var torso := Node2D.new()
    torso.name = "torso"
    skeleton.add_child(torso)
    root.add_child(rig)
    var definition := {
        "slot": "torso",
        "texture": "res://icon.png",
        "bone_path": "Skeleton2D/torso",
        "offset": Vector2.ZERO,
        "centered": true
    }
    if not manager.call("register_item", "test_shirt", definition):
        _fail("Nie udało się zarejestrować testowego ubrania.")
        return
    manager.call("register_rig", "rudi", rig)
    if not manager.call("equip_item", "rudi", "test_shirt"):
        _fail("Nie udało się założyć ubrania na rig.")
        return
    if torso.get_node_or_null("WardrobeSlot_torso") == null:
        _fail("Ubranie nie zostało przypięte do kości tułowia.")
        return
    if str(manager.call("get_equipped", "rudi").get("torso", "")) != "test_shirt":
        _fail("Wyposażony element nie został zapisany w stanie garderoby.")
        return
    if not manager.call("unequip_slot", "rudi", "torso"):
        _fail("Nie udało się zdjąć ubrania.")
        return
    if torso.get_node_or_null("WardrobeSlot_torso") != null:
        _fail("Nakładka pozostała po zdjęciu ubrania.")
        return
    rig.free()
    manager.free()
    print("WARDROBE_SMOKE_TEST_OK")
    quit(0)
