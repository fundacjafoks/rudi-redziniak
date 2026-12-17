extends RefCounted
## Wspólny katalog grafik postaci używany przez grę i narzędzia.
## Wyszukuje rekurencyjnie pliki *_baza.png w assets/characters.

const ROOT := "res://assets/characters"

static func list_characters() -> Array[Dictionary]:
    var found: Array[Dictionary] = []
    _scan_directory(ROOT, found)
    found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        return str(a.get("id", "")) < str(b.get("id", ""))
    )
    return found

static func find_texture(character_id: String) -> Texture2D:
    var wanted := character_id.to_lower().replace(" ", "_")
    for character in list_characters():
        if str(character.get("id", "")) == wanted:
            return load(str(character.get("path", ""))) as Texture2D
    return null

static func _scan_directory(directory_path: String, found: Array[Dictionary]) -> void:
    var directory := DirAccess.open(directory_path)
    if directory == null:
        return
    directory.list_dir_begin()
    var entry := directory.get_next()
    while not entry.is_empty():
        if entry.begins_with("."):
            entry = directory.get_next()
            continue
        var full_path := directory_path.path_join(entry)
        if directory.current_is_dir():
            _scan_directory(full_path, found)
        elif entry.to_lower().ends_with("_baza.png"):
            var id := entry.get_basename().trim_suffix("_baza").to_lower()
            found.append({
                "id": id,
                "name": id.replace("_", " ").capitalize(),
                "path": full_path
            })
        entry = directory.get_next()
    directory.list_dir_end()
