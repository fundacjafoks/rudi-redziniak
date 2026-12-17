extends RefCounted
## Centralny resolver ilustracji Atlasu. Grafiki są opcjonalne i ładowane lokalnie,
## dzięki czemu Atlas działa offline także wtedy, gdy część PNG nie została jeszcze dodana.

const ROOT := "res://assets/atlas/"
static var _texture_cache: Dictionary = {}

static func get_texture(entry: Dictionary) -> Texture2D:
    var path := get_texture_path(entry)
    if path.is_empty() or not ResourceLoader.exists(path):
        return null
    if _texture_cache.has(path):
        return _texture_cache[path] as Texture2D
    var texture := load(path) as Texture2D
    if texture != null:
        _texture_cache[path] = texture
    return texture

static func get_texture_path(entry: Dictionary) -> String:
    var category := str(entry.get("category", ""))
    var entry_id := str(entry.get("id", ""))
    var file_name := entry_id
    if entry_id.contains(":"):
        file_name = entry_id.split(":", false, 1)[1]
    file_name = file_name.to_lower().replace(" ", "_").replace("-", "_")
    if file_name.is_empty():
        return ""
    var folder := _folder_for_entry(category, file_name)
    return ROOT + folder + "/" + file_name + ".png"

static func get_category_label(category: String) -> String:
    match category:
        "tree":
            return "DRZEWO"
        "plant":
            return "ROŚLINA"
        "resident":
            return "ZWIERZĘ"
        "item":
            return "PRZEDMIOT"
        "place":
            return "MIEJSCE"
    return "ODKRYCIE"

static func _folder_for_entry(category: String, file_name: String) -> String:
    match category:
        "tree":
            return "trees"
        "plant":
            return "plants"
        "resident":
            if file_name in ["sowa"]:
                return "birds"
            if file_name in ["pszczola", "motyl", "biedronka"]:
                return "insects"
            return "mammals"
        "item":
            return "items"
        "place":
            return "places"
    return "misc"
