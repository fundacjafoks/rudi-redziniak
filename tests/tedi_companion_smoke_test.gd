extends SceneTree

const TEDI_CONTROLLER = preload("res://scripts/tedi_companion_controller.gd")

func _initialize() -> void:
    call_deferred("_run_test")

func _fail(message: String) -> void:
    push_error(message)
    quit(1)

func _run_test() -> void:
    var target := Node2D.new()
    target.name = "RudiTest"
    root.add_child(target)

    var tedi := Area2D.new()
    tedi.name = "TediTest"
    tedi.set_script(TEDI_CONTROLLER)
    tedi.position = Vector2(1120.0, 760.0)
    root.add_child(tedi)

    if tedi.get("follow_target") != null:
        _fail("Tedi nie może automatycznie podążać bez wybrania komendy.")
        return

    var initial_position := tedi.global_position
    await process_frame
    await process_frame
    if tedi.global_position.distance_to(initial_position) > 0.1:
        _fail("Tedi poruszyła się przed wydaniem komendy.")
        return

    if float(tedi.get("follow_distance")) < 80.0:
        _fail("Odstęp Tedi od Rudiego jest zbyt mały.")
        return

    tedi.call("configure", target)
    tedi.call("command_follow")
    await process_frame
    await process_frame
    if tedi.global_position.distance_to(target.global_position) < 500.0:
        _fail("Tedi teleportuje się do Rudiego zamiast dojść pieszo.")
        return

    tedi.call("command_stay")
    var stay_position := tedi.global_position
    await process_frame
    await process_frame
    if tedi.global_position.distance_to(stay_position) > 0.1:
        _fail("Komenda „Zostań tutaj” nie zatrzymuje Tedi.")
        return

    tedi.queue_free()
    target.queue_free()
    print("TEDI_COMPANION_SMOKE_TEST_OK: brak automatycznego dołączania, brak teleportacji, odstęp i komendy")
    quit(0)
