extends Node2D
## Wspólny kontroler ruchu, animacji i rytmu dnia wszystkich mieszkańców.

@export var patrol_radius_cells: float = 2.0
@export var move_speed: float = 24.0
@export var pause_min: float = 1.2
@export var pause_max: float = 3.0

const BLOCKED_TERRAIN := ["forest", "mountain", "rock", "river", "water", "building"]

var _animation_player: AnimationPlayer
var _active_motion := ""
var _npc_root: Node2D
var _terrain: Array = []
var _tile_size := 64.0
var _home_cell := Vector2i.ZERO
var _home_position := Vector2.ZERO
var _work_position := Vector2.ZERO
var _path: Array[Vector2] = []
var _wait_remaining := 0.0
var _grid: AStarGrid2D
var _routine_key := ""
var _routine_refresh := 0.0
var _rng := RandomNumberGenerator.new()
var _resident_id := ""
var _workplace := "warsztat"
var _is_traveler := false

func configure_patrol(terrain: Array, tile_size: float, spawn_position: Vector2) -> void:
    _terrain = terrain
    _tile_size = maxf(tile_size, 1.0)
    _home_position = spawn_position
    _home_cell = Vector2i(floori(spawn_position.x / _tile_size), floori(spawn_position.y / _tile_size))
    _build_navigation_grid()

func configure_daily_routine(workplace: String, resident_id: String, seed_value: int, work_position: Vector2, resident_type: String = "settler") -> void:
    _workplace = workplace
    _is_traveler = resident_type == "traveler"
    _resident_id = resident_id
    _work_position = work_position
    _rng.seed = absi(seed_value)

func _ready() -> void:
    _animation_player = get_node_or_null("AnimationPlayer") as AnimationPlayer
    _npc_root = get_parent() as Node2D
    play_motion("idle")
    _update_daily_routine(true)

func _process(delta: float) -> void:
    if _npc_root == null or not is_instance_valid(_npc_root):
        return

    _routine_refresh += delta
    if _routine_refresh >= 10.0:
        _routine_refresh = 0.0
        _update_daily_routine(false)

    if _wait_remaining > 0.0:
        _wait_remaining = maxf(0.0, _wait_remaining - delta)
        play_motion("idle")
        if _wait_remaining <= 0.0 and _path.is_empty():
            _continue_routine()
        return

    if _path.is_empty():
        play_motion("idle")
        _wait_remaining = randf_range(pause_min, pause_max)
        return

    var target: Vector2 = _path[0]
    var offset: Vector2 = target - _npc_root.position
    if offset.length() <= 3.0:
        _npc_root.position = target
        _path.pop_front()
        if _path.is_empty():
            play_motion("idle")
            _wait_remaining = _routine_pause()
        return

    var direction: Vector2 = offset.normalized()
    _npc_root.position += direction * minf(move_speed * delta, offset.length())
    set_facing(direction.x)
    play_motion("walk")

func _update_daily_routine(force: bool) -> void:
    var minute_of_day := int(GameState.game_minute) % 1440
    var next_routine := "rest"
    if minute_of_day >= 6 * 60 and minute_of_day < 8 * 60:
        next_routine = "morning"
    elif minute_of_day >= 8 * 60 and minute_of_day < 12 * 60:
        next_routine = "work"
    elif minute_of_day >= 12 * 60 and minute_of_day < 14 * 60:
        next_routine = "break"
    elif minute_of_day >= 14 * 60 and minute_of_day < 17 * 60:
        next_routine = "work"
    elif minute_of_day >= 17 * 60 and minute_of_day < 21 * 60:
        next_routine = "social"

    if not force and next_routine == _routine_key:
        return
    _routine_key = next_routine
    if _npc_root != null and is_instance_valid(_npc_root):
        _npc_root.set_meta("daily_activity", _routine_key)
    _path.clear()
    _wait_remaining = 0.0
    _continue_routine()

func _continue_routine() -> void:
    if _npc_root == null or not is_instance_valid(_npc_root):
        return
    if _is_traveler:
        # Wędrowcy nie wracają do przypisanego domu ani na stały etat.
        # W dzień przemierzają większy obszar, a wieczorem szukają kolejnego miejsca postoju.
        if _routine_key == "social":
            _try_socialize()
        else:
            _choose_next_target()
        return
    match _routine_key:
        "work":
            _set_path_to_world_position(_work_position)
        "rest":
            _set_path_to_world_position(_home_position)
        "social":
            _try_socialize()
        "break", "morning":
            _choose_next_target()
        _:
            _choose_next_target()

func _routine_pause() -> float:
    match _routine_key:
        "work":
            return randf_range(8.0, 18.0)
        "rest":
            return randf_range(18.0, 35.0)
        "break":
            return randf_range(5.0, 12.0)
        "social":
            return randf_range(5.0, 10.0)
        _:
            return randf_range(pause_min, pause_max)

func _try_socialize() -> void:
    if _npc_root == null:
        return
    var nearest: Node2D = null
    var nearest_distance := 140.0
    for candidate in get_tree().get_nodes_in_group("animal_npcs"):
        if candidate == _npc_root or not candidate is Node2D:
            continue
        if candidate.get_parent() != _npc_root.get_parent():
            continue
        var distance := _npc_root.global_position.distance_to(candidate.global_position)
        if distance < nearest_distance:
            nearest_distance = distance
            nearest = candidate as Node2D
    if nearest != null:
        var direction := nearest.global_position.x - _npc_root.global_position.x
        set_facing(direction)
        _path.clear()
        var first_id := str(_npc_root.get_meta("resident_id", ""))
        var second_id := str(nearest.get_meta("resident_id", ""))
        _npc_root.set_meta("social_partner_id", second_id)
        nearest.set_meta("social_partner_id", first_id)
        _npc_root.set_meta("social_activity", "rozmowa")
        nearest.set_meta("social_activity", "rozmowa")
        var exchange: Dictionary = ResidentSocial.get_npc_exchange(
            str(_npc_root.get_meta("resident_name", "Mieszkaniec")),
            str(nearest.get_meta("resident_name", "Mieszkaniec")),
            str(_npc_root.get_meta("personality", "spokojny")),
            str(nearest.get_meta("personality", "spokojny"))
        )
        _npc_root.set_meta("social_dialogue", exchange.get("first", "Witaj!"))
        nearest.set_meta("social_dialogue", exchange.get("second", "Dzień dobry!"))
        ResidentSocial.record_npc_conversation(first_id, second_id)
        _wait_remaining = randf_range(7.0, 13.0)
        play_motion("idle")
    else:
        _choose_next_target()

func _set_path_to_world_position(world_position: Vector2) -> void:
    _path.clear()
    if _npc_root == null:
        return
    var current_cell := Vector2i(
        floori(_npc_root.position.x / _tile_size),
        floori(_npc_root.position.y / _tile_size)
    )
    var target_cell := Vector2i(
        floori(world_position.x / _tile_size),
        floori(world_position.y / _tile_size)
    )
    if _grid == null:
        if current_cell != target_cell:
            _path.append(world_position)
        else:
            _wait_remaining = _routine_pause()
        return
    if not _grid.region.has_point(current_cell) or not _grid.region.has_point(target_cell):
        _choose_next_target()
        return
    if current_cell == target_cell:
        _wait_remaining = _routine_pause()
        play_motion("idle")
        return
    _grid.set_point_solid(current_cell, false)
    _grid.set_point_solid(target_cell, false)
    var ids := _grid.get_id_path(current_cell, target_cell)
    if ids.size() < 2:
        _choose_next_target()
        return
    for i in range(1, ids.size()):
        var id: Vector2i = ids[i]
        _path.append(Vector2(
            (float(id.x) + 0.5) * _tile_size,
            (float(id.y) + 0.5) * _tile_size
        ))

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
    if _npc_root == null:
        return

    var current_cell := Vector2i(
        floori(_npc_root.position.x / _tile_size),
        floori(_npc_root.position.y / _tile_size)
    )
    if _grid == null:
        for attempt in range(12):
            var angle := _rng.randf_range(0.0, TAU)
            var distance := _rng.randf_range(1.0, maxf(1.0, patrol_radius_cells)) * _tile_size
            var target := _home_position + Vector2(cos(angle), sin(angle)) * distance
            if target.distance_to(_npc_root.position) >= 24.0:
                _path.append(target)
                return
        _wait_remaining = _routine_pause()
        return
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
    # Wszystkie zwierzęta korzystają z tego samego zestawu stanów animacji.
    # "fly" pozostaje opcjonalne dla gatunków z przygotowanymi skrzydłami.
    if motion not in ["idle", "walk", "run", "jump", "land", "fly"]:
        return
    if _animation_player == null:
        _animation_player = get_node_or_null("AnimationPlayer") as AnimationPlayer
    if _animation_player == null:
        push_warning("Brak AnimationPlayer w riga NPC: " + name)
        return
    if _active_motion == motion and _animation_player.current_animation == motion and _animation_player.is_playing():
        return
    if not _animation_player.has_animation(motion):
        # Nie zatrzymuj mieszkańca, jeśli dana odmiana nie ma animacji opcjonalnej.
        var fallback := "walk" if motion in ["run", "fly"] else "idle"
        if not _animation_player.has_animation(fallback):
            push_warning("Brak animacji '%s' i zapasowej '%s' w riga NPC: %s" % [motion, fallback, name])
            return
        motion = fallback
    _active_motion = motion
    _animation_player.play(motion)

func set_facing(direction: float) -> void:
    if absf(direction) < 0.01:
        return
    var facing := -1.0 if direction < 0.0 else 1.0
    scale.x = absf(scale.x) * facing
