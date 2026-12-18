extends RefCounted
## Resolver ilustracji Atlasu. Lokalne pliki PNG i SVG działają offline.
## Brak pliku nie blokuje otwarcia hasła – wyświetlany jest placeholder.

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

static func has_illustration(entry: Dictionary) -> bool:
    return get_texture(entry) != null

static func get_texture_path(entry: Dictionary) -> String:
    # Katalog może wskazać niestandardową ścieżkę, ale tylko wewnątrz
    # katalogu atlasu i wyłącznie do pliku PNG lub SVG.
    var custom_path := str(entry.get("illustration_path", "")).strip_edges()
    if not custom_path.is_empty():
        if custom_path.begins_with(ROOT) and (custom_path.to_lower().ends_with(".png") or custom_path.to_lower().ends_with(".svg")) and not custom_path.contains(".."):
            return custom_path
        push_warning("Nieprawidłowa ścieżka ilustracji Atlasu: " + custom_path)
        return ""

    var category := str(entry.get("category", ""))
    var entry_id := str(entry.get("id", ""))
    var file_name := entry_id
    if entry_id.contains(":"):
        file_name = entry_id.split(":", false, 1)[1]
    file_name = file_name.to_lower().replace(" ", "_").replace("-", "_")
    if file_name.is_empty():
        return ""
    var folder := _folder_for_entry(category, file_name)
    var base_path := ROOT + folder + "/" + file_name
    # Preferujemy PNG, ale SVG jest równie dobrze obsługiwane przez Godot 4.8.
    for extension in [".png", ".svg"]:
        var candidate := base_path + extension
        if ResourceLoader.exists(candidate):
            return candidate
    # Ilustracje ogólne dla haseł, dla których nie ma jeszcze osobnego gatunku.
    var fallback_name := _fallback_file(category, file_name)
    if not fallback_name.is_empty():
        for extension in [".png", ".svg"]:
            var fallback_path := ROOT + _folder_for_entry(category, fallback_name) + "/" + fallback_name + extension
            if ResourceLoader.exists(fallback_path):
                return fallback_path
    return ""

static func _fallback_file(category: String, file_name: String) -> String:
    match category:
        "tree":
            return "forest_tree"
        "plant":
            if file_name.contains("mushroom") or file_name.contains("grzyb"):
                return "mushroom"
            if file_name.contains("flower") or file_name.contains("kwiat"):
                return "flower"
            return "berries"
        "fungus":
            return "mushroom"
        "resident":
            if file_name.contains("sowa") or file_name.contains("owl"):
                return "sowa"
            if file_name.contains("bobr") or file_name.contains("beaver"):
                return "bobr"
            return "lisek"
    return ""

static func get_category_label(category: String) -> String:
    match category:
        "tree":
            return "DRZEWO"
        "plant":
            return "ROŚLINA"
        "fungus":
            return "GRZYB"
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
            return "mushrooms" if file_name == "mushroom" else "plants"
        "fungus":
            return "mushrooms"
        "resident":
            if file_name == "sowa":
                return "birds"
            if file_name in ["pszczola", "motyl", "biedronka"]:
                return "insects"
            return "mammals"
        "item":
            return "items"
        "place":
            return "places"
    return "misc"
