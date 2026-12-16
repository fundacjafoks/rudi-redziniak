extends SceneTree

const NameGenerator = preload("res://scripts/name_generator.gd")

func _initialize() -> void:
    var surname_a := NameGenerator.generate_surname("npc-001", 12345)
    var surname_b := NameGenerator.generate_surname("npc-001", 12345)
    if surname_a.is_empty() or surname_a != surname_b:
        push_error("Nazwisko musi być niepuste i deterministyczne.")
        quit(1)
        return

    var family_a := NameGenerator.generate_surname("npc-001", 12345, "rodzina-1")
    var family_b := NameGenerator.generate_surname("npc-002", 98765, "rodzina-1")
    if family_a != family_b:
        push_error("Członkowie jednej rodziny muszą otrzymać wspólne nazwisko.")
        quit(1)
        return

    var family_c := NameGenerator.generate_surname("npc-003", 98765, "rodzina-2")
    if family_a == family_c:
        push_error("Test seedów rodzinnych oczekiwał odrębnych nazwisk dla przykładowych rodzin.")
        quit(1)
        return

    if NameGenerator.SURNAMES.size() < 80:
        push_error("Słownik nazwisk powinien zawierać co najmniej 80 pozycji.")
        quit(1)
        return

    print("RESIDENT_SURNAME_SMOKE_TEST_OK")
    quit(0)
