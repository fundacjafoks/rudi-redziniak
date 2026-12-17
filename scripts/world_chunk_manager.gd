extends Node2D
## Zarządza kaflami świata ładowanymi wokół Rudiego.

signal region_attached(region_renderer: Node2D, region_data: Dictionary, coordinate: Vector2i)
signal region_detaching(region_renderer: Node2D)
signal player_chunk_changed(coordinate: Vector2i)
## Dane regionów pozostają w GameState; poza aktywnym obszarem usuwane są
## wyłącznie węzły renderujące, nie zapis świata.

const WORLD_RENDERER = preload("res://scripts/world_renderer.gd")
const SETTLEMENT_GENERATOR = preload("res://scripts/settlement_generator.gd")
const TILE_SIZE := 64.0
const REGION_WIDTH := 24
const REGION_HEIGHT := 16
const REGION_PIXEL_SIZE := Vector2(REGION_WIDTH * TILE_SIZE, REGION_HEIGHT * TILE_SIZE)
const LOAD_RADIUS := 1

var resident_pool: Array[String] = []
var loaded_renderers: Dictionary = {}
var current_chunk := Vector2i(999999, 999999)

func initialize(start_region: Dictionary, characters: Array[String]) -> void:
    resident_pool = characters.duplicate()
    if start_region.is_empty():
        push_error("WorldChunkManager: brak regionu startowego.")
        return
    _attach_region(Vector2i.ZERO, start_region)
    ensure_chunks_around(Vector2.ZERO)

func update_player_position(world_position: Vector2) -> void:
    var chunk := _world_to_chunk(world_position)
    if chunk == current_chunk:
        return
    current_chunk = chunk
    player_chunk_changed.emit(chunk)
    ensure_chunks_around(world_position)

func ensure_chunks_around(world_position: Vector2) -> void:
    var center := _world_to_chunk(world_position)
    var wanted: Dictionary = {}
    for y in range(center.y - LOAD_RADIUS, center.y + LOAD_RADIUS + 1):
        for x in range(center.x - LOAD_RADIUS, center.x + LOAD_RADIUS + 1):
            var coordinate := Vector2i(x, y)
            wanted[_chunk_key(coordinate)] = true
            if not loaded_renderers.has(_chunk_key(coordinate)):
                _generate_and_attach(coordinate)

    # Trzymamy renderowane tylko najbliższe 3 × 3 regiony.
    for key in loaded_renderers.keys():
        if not wanted.has(key):
            var renderer: Node = loaded_renderers[key]
            if is_instance_valid(renderer):
                region_detaching.emit(renderer)
                renderer.queue_free()
            loaded_renderers.erase(key)

func _generate_and_attach(coordinate: Vector2i) -> void:
    var region_id := _region_id(coordinate)
    var region: Dictionary = WorldGenerator.generate_region(region_id, resident_pool)
    if region.is_empty() or not region.has("terrain"):
        push_error("Nie udało się wygenerować regionu: " + region_id)
        return
    _attach_region(coordinate, region)

func _attach_region(coordinate: Vector2i, region: Dictionary) -> void:
    region = WorldGenerator.ensure_region_residents(region, resident_pool)
    var previous_settlement_version := int(region.get("settlement_version", 0))
    region = SETTLEMENT_GENERATOR.ensure_region(region)
    if int(region.get("settlement_version", 0)) != previous_settlement_version:
        GameState.save_region(str(region.get("region_id", "")), region)
    var key := _chunk_key(coordinate)
    if loaded_renderers.has(key):
        return
    var renderer := Node2D.new()
    renderer.set_script(WORLD_RENDERER)
    renderer.name = "Region_%d_%d" % [coordinate.x, coordinate.y]
    renderer.position = Vector2(coordinate.x * REGION_PIXEL_SIZE.x, coordinate.y * REGION_PIXEL_SIZE.y)
    renderer.z_index = -100
    renderer.setup(region)
    add_child(renderer)
    loaded_renderers[key] = renderer
    region_attached.emit(renderer, region, coordinate)

func _world_to_chunk(world_position: Vector2) -> Vector2i:
    return Vector2i(
        floori(world_position.x / REGION_PIXEL_SIZE.x),
        floori(world_position.y / REGION_PIXEL_SIZE.y)
    )

func _chunk_key(coordinate: Vector2i) -> String:
    return "%d,%d" % [coordinate.x, coordinate.y]

func _region_id(coordinate: Vector2i) -> String:
    if coordinate == Vector2i.ZERO:
        return "redziny_start"
    return "region_%d_%d" % [coordinate.x, coordinate.y]
