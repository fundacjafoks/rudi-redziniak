extends Node2D
## System stawiania sześciu budynków 2D. Siatka świata: 64 px.
## Budynki i ich pozycje są zapisywane w GameState.

const TILE := 64.0
# Czas rzeczywisty; projekty postępują również po zamknięciu gry.
const CONSTRUCTION_MINUTES := {
	"well_kit": 5,
	"coop_kit": 10,
	"shed_kit": 15,
	"cottage_kit": 20,
	"workshop_kit": 30,
	"barn_kit": 40
}
const DEFINITIONS := {
	"cottage_kit": {"name":"Mała chatka","size":Vector2i(3,3),"color":Color("#b87945"),"roof":Color("#87452f"),"kind":"cottage"},
	"shed_kit": {"name":"Szopa","size":Vector2i(2,3),"color":Color("#a9794d"),"roof":Color("#66513b"),"kind":"shed"},
	"workshop_kit": {"name":"Warsztat","size":Vector2i(3,3),"color":Color("#9a704b"),"roof":Color("#526d48"),"kind":"workshop"},
	"barn_kit": {"name":"Stodoła","size":Vector2i(4,3),"color":Color("#b85d45"),"roof":Color("#843e35"),"kind":"barn"},
	"coop_kit": {"name":"Kurnik","size":Vector2i(2,2),"color":Color("#d3b477"),"roof":Color("#a85a43"),"kind":"coop"},
	"well_kit": {"name":"Studnia","size":Vector2i(1,1),"color":Color("#9aa2a0"),"roof":Color("#647b83"),"kind":"well"}
}

var world_manager: Node2D
var player: CharacterBody2D
var menu_layer: CanvasLayer
var selected_kit := ""
var preview_position := Vector2.ZERO
var preview_valid := false
var occupied: Dictionary = {}
var placed_nodes: Array[Node2D] = []

func initialize(manager: Node2D, player_node: CharacterBody2D) -> void:
	world_manager = manager
	player = player_node
	for entry in GameState.placed_buildings:
		var saved_position: Array = entry.get("position",[0.0,0.0])
		if saved_position.size() >= 2:
			_spawn_building(str(entry.get("kit","")), Vector2(float(saved_position[0]),float(saved_position[1])), false)
	for project in GameState.construction_projects:
		var pending_kit := str(project.get("kit", ""))
		var pending_position: Array = project.get("position", [])
		if not DEFINITIONS.has(pending_kit) or pending_position.size() < 2:
			continue
		_reserve_footprint(pending_kit, Vector2(float(pending_position[0]), float(pending_position[1])))

func _process(_delta: float) -> void:
	_process_construction_projects()
	if is_instance_valid(menu_layer) and menu_layer.visible:
		return
	if selected_kit.is_empty():
		return
	preview_position = _snap_position(get_global_mouse_position(), selected_kit)
	preview_valid = _can_place(selected_kit, preview_position)
	queue_redraw()

func _process_construction_projects() -> void:
	for project in GameState.get_ready_construction_projects():
		var project_id := str(project.get("project_id", ""))
		var kit := str(project.get("kit", ""))
		var position_data: Array = project.get("position", [])
		if project_id.is_empty() or not DEFINITIONS.has(kit) or position_data.size() < 2:
			continue
		var top_left := Vector2(float(position_data[0]), float(position_data[1]))
		if GameState.finish_construction_project(project_id):
			_spawn_building(kit, top_left, false)
			_show_hint("Ukończono budowę: " + str(DEFINITIONS[kit].name) + "!")

func _input(event: InputEvent) -> void:
	# Interfejs budowania ma pierwszeństwo przed sterowaniem rozmieszczeniem.
	# Nie przechwytuj dotyku ani kliknięć, gdy okno menu jest otwarte.
	if is_instance_valid(menu_layer) and menu_layer.visible:
		return
	if selected_kit.is_empty():
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		cancel_placement()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_try_place()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			cancel_placement()
	elif event is InputEventScreenTouch and event.pressed:
		preview_position = _snap_position(get_global_transform_with_canvas().affine_inverse() * event.position, selected_kit)
		preview_valid = _can_place(selected_kit, preview_position)
		_try_place()

func open_menu() -> void:
	# Każde otwarcie menu kończy ewentualny stary tryb stawiania.
	selected_kit = ""
	preview_valid = false
	if menu_layer != null and is_instance_valid(menu_layer):
		menu_layer.queue_free()
	var viewport_size := get_viewport().get_visible_rect().size
	var panel_width := minf(420.0, maxf(280.0, viewport_size.x - 32.0))
	var panel_height := minf(390.0, maxf(300.0, viewport_size.y - 32.0))
	menu_layer = CanvasLayer.new()
	add_child(menu_layer)
	var shade := ColorRect.new()
	shade.color = Color(0,0,0,0.42)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_layer.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	menu_layer.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(panel_width, panel_height)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var heading := Label.new()
	heading.text = "BUDOWANIE — WYBIERZ ZESTAW"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size",19)
	column.add_child(heading)
	var hint := Label.new()
	hint.text = "Wybierz gotowy zestaw z plecaka. Potem wskaż wolne miejsce na mapie.\nTrwające budowy: %d/3." % GameState.get_active_construction_count()
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(hint)
	# Lista zestawów przewija się we własnym obszarze, a przycisk
	# ZAMKNIJ pozostaje stale widoczny na dole również na telefonach.
	var kit_scroll := ScrollContainer.new()
	kit_scroll.custom_minimum_size = Vector2(0, minf(210.0, maxf(110.0, panel_height * 0.48)))
	kit_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	kit_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(kit_scroll)
	var kit_list := VBoxContainer.new()
	kit_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kit_scroll.add_child(kit_list)
	for kit in DEFINITIONS:
		var data: Dictionary = DEFINITIONS[kit]
		var count := int(GameState.get_inventory_items().get(kit,0))
		var button := Button.new()
		button.text = "%s  (%d)  •  %d×%d pól" % [data.name,count,data.size.x,data.size.y]
		button.custom_minimum_size.y = 42
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.disabled = count < 1
		button.pressed.connect(_select_kit.bind(kit))
		kit_list.add_child(button)
	var close := Button.new()
	close.text = "ZAMKNIJ — WRÓĆ DO GRY"
	close.custom_minimum_size.y = 54
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close.mouse_filter = Control.MOUSE_FILTER_STOP
	close.focus_mode = Control.FOCUS_ALL
	close.z_index = 2
	close.pressed.connect(_close_menu)
	column.add_child(close)

func _close_menu() -> void:
	# Ukryj okno natychmiast, aby zamknięcie działało również na ekranie dotykowym.
	# Samo zwolnienie węzła pozostawiamy na koniec klatki.
	var layer_to_close := menu_layer
	menu_layer = null
	if is_instance_valid(layer_to_close):
		layer_to_close.hide()
		layer_to_close.queue_free()
	get_viewport().set_input_as_handled()

func _select_kit(kit: String) -> void:
	_close_menu()
	selected_kit = kit
	preview_position = _snap_position(player.global_position + Vector2(96,0), kit)
	preview_valid = _can_place(kit, preview_position)
	get_viewport().set_input_as_handled()

func cancel_placement() -> void:
	selected_kit = ""
	queue_redraw()

func _snap_position(point: Vector2, kit: String) -> Vector2:
	var size: Vector2i = DEFINITIONS[kit].size
	var cell := Vector2i(floori(point.x / TILE), floori(point.y / TILE))
	return Vector2(cell.x * TILE, cell.y * TILE)

func _can_place(kit: String, top_left: Vector2) -> bool:
	if not DEFINITIONS.has(kit):
		return false
	var size: Vector2i = DEFINITIONS[kit].size
	var footprint := Rect2(top_left,Vector2(size.x*TILE,size.y*TILE))
	for actor in get_parent().get_children():
		if actor == self or actor == player:
			if actor == player and footprint.has_point(player.global_position):
				return false
			continue
		if actor is CharacterBody2D or actor is Area2D:
			if footprint.has_point(actor.global_position):
				return false
	var start := Vector2i(floori(top_left.x / TILE), floori(top_left.y / TILE))
	for y in range(size.y):
		for x in range(size.x):
			var key := "%d,%d" % [start.x+x,start.y+y]
			if occupied.has(key) or not _is_buildable_tile(start.x+x,start.y+y):
				return false
	return true

func _is_buildable_tile(tile_x: int, tile_y: int) -> bool:
	var world_point := Vector2(tile_x*TILE+TILE*0.5,tile_y*TILE+TILE*0.5)
	if world_manager == null:
		return false
	for renderer in world_manager.loaded_renderers.values():
		if not is_instance_valid(renderer):
			continue
		var local: Vector2 = world_point - renderer.position
		var region: Dictionary = renderer.region_data
		var terrain: Array = region.get("terrain",[])
		var x := floori(local.x/TILE)
		var y := floori(local.y/TILE)
		if y >= 0 and y < terrain.size() and x >= 0 and x < terrain[y].size():
			return str(terrain[y][x]) in ["grass","flower"]
	return false

func _try_place() -> void:
	if not preview_valid:
		return
	var kit := selected_kit
	if GameState.get_active_construction_count() >= GameState.MAX_CONCURRENT_CONSTRUCTIONS:
		_show_hint("Możesz prowadzić maksymalnie 3 budowy jednocześnie. Poczekaj na ukończenie jednej.")
		cancel_placement()
		return
	if not GameState.has_item(kit,1):
		_show_hint("Brakuje zestawu budowlanego w plecaku.")
		cancel_placement()
		return
	if not GameState.remove_item(kit,1):
		return
	var duration_minutes := int(CONSTRUCTION_MINUTES.get(kit, 20))
	var project_id := GameState.start_construction_project(kit, [preview_position.x, preview_position.y], duration_minutes * 60)
	if project_id.is_empty():
		GameState.add_item(kit, 1)
		_show_hint("Nie udało się rozpocząć budowy. Zestaw zwrócono do plecaka.")
		cancel_placement()
		return
	_reserve_footprint(kit, preview_position)
	_show_hint("Rozpoczęto budowę: " + str(DEFINITIONS[kit].name) + ". Czas: " + str(duration_minutes) + " min.")
	cancel_placement()

func _reserve_footprint(kit: String, top_left: Vector2) -> void:
	if not DEFINITIONS.has(kit):
		return
	var size: Vector2i = DEFINITIONS[kit].size
	var start := Vector2i(floori(top_left.x / TILE), floori(top_left.y / TILE))
	for y in range(size.y):
		for x in range(size.x):
			occupied["%d,%d" % [start.x + x, start.y + y]] = true

func _spawn_building(kit: String, top_left: Vector2, save_it: bool) -> void:
	if not DEFINITIONS.has(kit):
		return
	var data: Dictionary = DEFINITIONS[kit]
	var size: Vector2i = data.size
	var node := Node2D.new()
	node.name = str(data.name).replace(" ","")
	node.position = top_left
	node.set_script(load("res://scripts/placed_building.gd"))
	node.configure(data)
	node.z_index = -1
	add_child(node)
	placed_nodes.append(node)
	var start := Vector2i(floori(top_left.x/TILE),floori(top_left.y/TILE))
	for y in range(size.y):
		for x in range(size.x):
			occupied["%d,%d" % [start.x+x,start.y+y]] = true
	if save_it:
		GameState.placed_buildings.append({"kit":kit,"position":[top_left.x,top_left.y]})
		StatsManager.record_stat("buildings_built", 1)
		GameState.record_building_placement(kit)
		GameState.save_game()

func _show_hint(message: String) -> void:
	var label := Label.new()
	label.text = message
	label.position = Vector2(24,118)
	label.add_theme_font_size_override("font_size",16)
	label.add_theme_color_override("font_color",Color("#fff4d6"))
	label.z_index = 100
	add_child(label)
	var timer := get_tree().create_timer(2.5)
	timer.timeout.connect(label.queue_free)

func _draw() -> void:
	if selected_kit.is_empty():
		return
	var size: Vector2i = DEFINITIONS[selected_kit].size
	var color := Color(0.2,0.9,0.25,0.35) if preview_valid else Color(0.95,0.15,0.12,0.4)
	draw_rect(Rect2(preview_position,Vector2(size.x*TILE,size.y*TILE)),color,true)
	draw_rect(Rect2(preview_position,Vector2(size.x*TILE,size.y*TILE)),Color.WHITE, false, 3.0)
