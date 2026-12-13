extends Node2D
## Wspólny kontroler animacji i patrolowania NPC po przechodnim terenie.

@export var patrol_radius_cells: float = 2.0
@export var move_speed: float = 24.0
@export var pause_min: float = 1.2
@export var pause_max: float = 3.0

const BLOCKED_TERRAIN := ["forest", "mountain", "rock", "river", "water"]

var _animation_player: AnimationPlayer
var _active_motion := ""
var _npc_root: Node2D
var _terrain: Array = []
var _tile_size := 64.0
var _home_cell := Vector2i.ZERO
var _path: Array[Vector2] = []
var _wait_remaining := 0.0
var _grid: AStarGrid2D

func configure_patrol(terrain: Array, tile_size: float, spawn_position: Vector2) -> void:
    _terrain = terrain
    _tile_size = maxf(tile_size, 1.0)
    _home_cell = Vector2i(floori(spawn_position.x / _tile_size), floori(spawn_position.y / _tile_size))
    _build_navigation_grid()

func _ready() -> void:
    _animation_player = get_node_or_null("AnimationPlayer") as AnimationPlayer
    _npc_root = get_parent() as Node2D
    play_motion("idle")
    _choose_next_target()

func _process(delta: float) -> void:
    if _npc_root == null or not is_instance_valid(_npc_root):
        return

    if _wait_remaining > 0.0:
        _wait_remaining = maxf(0.0, _wait_remaining - delta)
        play_motion("idle")
        if _wait_remaining <= 0.0 and _path.is_empty():
            _choose_next_target()
        return

    if _path.is_empty():
        play_motion("idle")
        _wait_remaining = randf_range(pause_min, pause_max)
        return

    var target := _path[0]
    var offset := target - _npc_root.position
    if offset.length() <= 3.0:
        _npc_root.position = target
        _path.pop_front()
        if _path.is_empty():
            play_motion("idle")
            _wait_remaining = randf_range(pause_min, pause_max)
        return

    var direction := offset.normalized()
    _npc_root.position += direction * minf(move_speed * delta, offset.length())
    set_facing(direction.x)
    play_motion("walk")

func _build_navigation_grid() -> void:
    if _terrain.is_empty():
        return
    var height := _terrain.size()
    var first_row: Array = _terrain[0]
    var width := first_row.size()
    if width <= 0 or height <= 0:
        return

    _grid = AStarGrid2D.new()
    _grid.region = Rect2i(0, 0, width, height)
    _grid.cell_size = Vector2(_tile_size, _tile_size)
    _grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
    _grid.update()

    for y in range(height):
        var row: Array = _terrain[y]
        for x in range(width):
            var cell := Vector2i(x, y)
            var outside_patrol := Vector2(cell - _home_cell).length() > patrol_radius_cells
            var blocked := str(row[x]) in BLOCKED_TERRAIN
            _grid.set_point_solid(cell, outside_patrol or blocked)

    if _grid.region.has_point(_home_cell):
        _grid.set_point_solid(_home_cell, false)

func _choose_next_target() -> void:
    _path.clear()
    if _grid == null or _npc_root == null:
        return

    var current_cell := Vector2i(
        floori(_npc_root.position.x / _tile_size),
        floori(_npc_root.position.y / _tile_size)
    )
    if not _grid.region.has_point(current_cell):
        return
    _grid.set_point_solid(current_cell, false)

    var candidates: Array[Vector2i] = []
    var radius := ceili(patrol_radius_cells)
    for y in range(maxi(0, _home_cell.y - radius), mini(_terrain.size(), _home_cell.y + radius + 1)):
        var row: Array = _terrain[y]
        for x in range(maxi(0, _home_cell.x - radius), mini(row.size(), _home_cell.x + radius + 1)):
            var cell := Vector2i(x, y)
            if Vector2(cell - _home_cell).length() > patrol_radius_cells:
                continue
            if str(row[x]) in BLOCKED_TERRAIN or cell == current_cell:
                continue
            candidates.append(cell)

    candidates.shuffle()
    for candidate in candidates:
        var ids := _grid.get_id_path(current_cell, candidate)
        if ids.size() < 2:
            continue
        for i in range(1, ids.size()):
            var id: Vector2i = ids[i]
            _path.append(Vector2(
                (float(id.x) + 0.5) * _tile_size,
                (float(id.y) + 0.5) * _tile_size
            ))
        return

func play_motion(motion: String) -> void:
    if motion not in ["idle", "walk"]:
        return
    if _animation_player == null:
        _animation_player = get_node_or_null("AnimationPlayer") as AnimationPlayer
    if _animation_player == null or _active_motion == motion:
        return
    if not _animation_player.has_animation(motion):
        push_warning("Brak animacji '%s' w riga NPC: %s" % [motion, name])
        return
    _active_motion = motion
    _animation_player.play(motion)

func set_facing(direction: float) -> void:
    if absf(direction) < 0.01:
        return
    var facing := -1.0 if direction < 0.0 else 1.0
    scale.x = absf(scale.x) * facing
