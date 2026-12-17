extends Node
## Centralny system garderoby. Elementy są nakładkami przypiętymi do kości rigu,
## dzięki czemu dziedziczą animację. Grafiki ubrań muszą mieć przezroczyste tło
## i współrzędne dopasowane do konkretnego rigu/gatunku.

signal wardrobe_changed(character_id: String)

const SAVE_PATH := "user://rudi_wardrobe.json"
const OVERLAY_PREFIX := "WardrobeSlot_"

var item_catalog: Dictionary = {}
var equipped_by_character: Dictionary = {}
var _rigs: Dictionary = {}

func register_item(item_id: String, definition: Dictionary) -> bool:
    if item_id.is_empty():
        return false
    var slot := str(definition.get("slot", ""))
    var texture_path := str(definition.get("texture", ""))
    var bone_path := str(definition.get("bone_path", ""))
    if slot.is_empty() or texture_path.is_empty() or bone_path.is_empty():
        push_warning("Ubranie %s ma niepełną definicję." % item_id)
        return false
    if not ResourceLoader.exists(texture_path):
        push_warning("Brak tekstury ubrania: " + texture_path)
        return false
    item_catalog[item_id] = definition.duplicate(true)
    return true

func register_rig(character_id: String, rig: Node) -> void:
    if character_id.is_empty() or not is_instance_valid(rig):
        return
    _rigs[character_id] = weakref(rig)
    _apply_character(character_id)

func unregister_rig(character_id: String, rig: Node = null) -> void:
    if not _rigs.has(character_id):
        return
    var reference: WeakRef = _rigs[character_id]
    var current: Object = reference.get_ref()
    if rig == null or current == rig:
        _rigs.erase(character_id)

func get_equipped(character_id: String) -> Dictionary:
    return equipped_by_character.get(character_id, {}).duplicate(true)

func equip_item(character_id: String, item_id: String) -> bool:
    if not item_catalog.has(item_id) or not _rigs.has(character_id):
        return false
    var reference: WeakRef = _rigs[character_id]
    var rig: Node = reference.get_ref()
    if not is_instance_valid(rig):
        _rigs.erase(character_id)
        return false
    var definition: Dictionary = item_catalog[item_id]
    if rig.get_node_or_null(str(definition["bone_path"])) == null:
        return false
    var slot := str(definition["slot"])
    var current: Dictionary = equipped_by_character.get(character_id, {})
    current[slot] = item_id
    equipped_by_character[character_id] = current
    _apply_slot(rig, slot, definition)
    save_wardrobe()
    wardrobe_changed.emit(character_id)
    return true

func unequip_slot(character_id: String, slot: String) -> bool:
    if not equipped_by_character.has(character_id):
        return false
    var current: Dictionary = equipped_by_character[character_id]
    if not current.has(slot):
        return false
    var item_id := str(current[slot])
    var definition: Dictionary = item_catalog.get(item_id, {})
    current.erase(slot)
    equipped_by_character[character_id] = current
    if _rigs.has(character_id):
        var rig: Node = (_rigs[character_id] as WeakRef).get_ref()
        if is_instance_valid(rig):
            var bone_path := str(definition.get("bone_path", ""))
            var bone := rig.get_node_or_null(bone_path) if not bone_path.is_empty() else null
            if bone != null:
                var overlay := bone.get_node_or_null(OVERLAY_PREFIX + slot)
                if overlay != null:
                    # Nakładka jest dzieckiem kości, nie głównego rigu.
                    # Odłączamy ją synchronicznie, a następnie zwalniamy.
                    bone.remove_child(overlay)
                    overlay.queue_free()
    save_wardrobe()
    wardrobe_changed.emit(character_id)
    return true

func _apply_character(character_id: String) -> void:
    if not _rigs.has(character_id):
        return
    var rig: Node = (_rigs[character_id] as WeakRef).get_ref()
    if not is_instance_valid(rig):
        _rigs.erase(character_id)
        return
    var slots: Dictionary = equipped_by_character.get(character_id, {})
    for slot in slots:
        var item_id := str(slots[slot])
        if item_catalog.has(item_id):
            _apply_slot(rig, str(slot), item_catalog[item_id])

func _apply_slot(rig: Node, slot: String, definition: Dictionary) -> void:
    var bone := rig.get_node_or_null(str(definition["bone_path"])) as Node2D
    if bone == null:
        return
    var overlay_name := OVERLAY_PREFIX + slot
    var overlay := bone.get_node_or_null(overlay_name) as Sprite2D
    if overlay == null:
        overlay = Sprite2D.new()
        overlay.name = overlay_name
        bone.add_child(overlay)
    overlay.texture = load(str(definition["texture"])) as Texture2D
    overlay.position = definition.get("offset", Vector2.ZERO)
    overlay.scale = definition.get("scale", Vector2.ONE)
    overlay.z_index = int(definition.get("z_index", 20))
    overlay.centered = bool(definition.get("centered", false))
    overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func save_wardrobe() -> bool:
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file == null:
        push_error("Nie można zapisać garderoby: " + error_string(FileAccess.get_open_error()))
        return false
    file.store_string(JSON.stringify({"version": 1, "equipped": equipped_by_character}))
    return true

func load_wardrobe() -> bool:
    if not FileAccess.file_exists(SAVE_PATH):
        return false
    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file == null:
        return false
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    if not parsed is Dictionary:
        return false
    var loaded: Variant = parsed.get("equipped", {})
    if not loaded is Dictionary:
        return false
    equipped_by_character = loaded
    for character_id in _rigs:
        _apply_character(str(character_id))
    return true

func clear_wardrobe() -> void:
    equipped_by_character.clear()
    for character_id in _rigs:
        var rig: Node = (_rigs[character_id] as WeakRef).get_ref()
        if not is_instance_valid(rig):
            continue
        for child in rig.find_children("WardrobeSlot_*", "Sprite2D", true, false):
            var parent := child.get_parent()
            if parent != null:
                parent.remove_child(child)
            child.queue_free()
    save_wardrobe()
