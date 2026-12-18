extends SceneTree

const CATALOG := preload("res://scripts/discovery_knowledge_catalog.gd")
const ILLUSTRATIONS := preload("res://scripts/atlas_illustration_manager.gd")

func _initialize() -> void:
    call_deferred("_run")

func _fail(message: String) -> void:
    push_error(message)
    quit(1)

func _run() -> void:
    var entries: Array[Dictionary] = CATALOG.get_entries()
    if entries.size() < 100:
        _fail("Atlas powinien zawierać co najmniej 100 opracowanych haseł. Jest: " + str(entries.size()))
        return

    var known_ids: Dictionary = {}
    var starter_count := 0
    for entry in entries:
        var entry_id := str(entry.get("id", ""))
        if entry_id.is_empty():
            _fail("Atlas zawiera rekord bez identyfikatora: " + str(entry.get("name", "bez nazwy")))
            return
        if known_ids.has(entry_id):
            _fail("Powielony identyfikator hasła Atlasu: " + entry_id)
            return
        known_ids[entry_id] = true
        if bool(entry.get("starter", false)):
            starter_count += 1
        for source_id in entry.get("source_ids", []):
            if not CATALOG.SOURCES.has(str(source_id)):
                _fail("Hasło " + entry_id + " wskazuje nieistniejące źródło: " + str(source_id))
                return

    if starter_count < 10:
        _fail("Atlas powinien udostępniać co najmniej 10 haseł startowych.")
        return

    var illustration_cases := [
        {"id": "tree:forest_tree", "category": "tree", "path": "res://assets/atlas/trees/forest_tree.svg"},
        {"id": "tree:pine", "category": "tree", "path": "res://assets/atlas/trees/pine.svg"},
        {"id": "plant:berries", "category": "plant", "path": "res://assets/atlas/plants/berries.svg"},
        {"id": "plant:flower", "category": "plant", "path": "res://assets/atlas/plants/flower.svg"},
        {"id": "plant:mushroom", "category": "fungus", "path": "res://assets/atlas/mushrooms/mushroom.svg"},
        {"id": "resident:bobr", "category": "resident", "path": "res://assets/atlas/mammals/bobr.svg"},
        {"id": "resident:lisek", "category": "resident", "path": "res://assets/atlas/mammals/lisek.svg"},
        {"id": "resident:sowa", "category": "resident", "path": "res://assets/atlas/birds/sowa.svg"}
    ]
    for illustration_case in illustration_cases:
        var path := ILLUSTRATIONS.get_texture_path(illustration_case)
        if path != str(illustration_case.path):
            _fail("Nieprawidłowa ścieżka ilustracji dla " + str(illustration_case.id) + ": " + path)
            return
        if not ResourceLoader.exists(path):
            _fail("Brakuje pliku ilustracji Atlasu: " + path)
            return

    if ILLUSTRATIONS.get_category_label("fungus") != "GRZYB":
        _fail("Kategoria grzybów nie ma prawidłowej etykiety.")
        return

    print("ATLAS_CATALOG_SMOKE_TEST_OK: %d haseł, %d startowych, %d ilustracji, wszystkie źródła przypisane" % [entries.size(), starter_count, illustration_cases.size()])
    quit(0)
