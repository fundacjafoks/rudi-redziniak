extends SceneTree

const STATS_SCRIPT = preload("res://scripts/stats_manager.gd")

func _initialize() -> void:
    var manager = STATS_SCRIPT.new()
    manager.statistics_path = "user://stats_manager_smoke_test.json"
    manager.record_stat("water_drinks", 1, "water-test-1")
    manager.record_stat("water_drinks", 1, "water-test-1")
    manager.record_stat("trees_felled", 3)
    manager.record_mission_completed("daily-test-1", "daily")
    manager.record_mission_completed("daily-test-1", "daily")
    if manager.get_stat("water_drinks") != 1:
        push_error("Statystyki naliczają to samo zdarzenie więcej niż raz.")
        manager.free()
        quit(1)
        return
    if manager.get_stat("trees_felled") != 3:
        push_error("Statystyki nie sumują poprawnie zdarzeń.")
        manager.free()
        quit(1)
        return
    manager.record_stat("residents_met", 10)
    if "friend_10" not in manager.unlocked_achievements:
        push_error("Odznaka za poznanie 10 mieszkańców nie została przyznana.")
        manager.free()
        quit(1)
        return
    if manager.get_stat("missions_completed") != 1 or manager.get_stat("daily_missions_completed") != 1:
        push_error("Licznik wykonanych misji jest niepoprawny lub nie jest odporny na duplikaty.")
        manager.free()
        quit(1)
        return
    manager.reset_statistics()
    manager.free()
    print("STATS_MANAGER_SMOKE_TEST_OK")
    quit(0)
