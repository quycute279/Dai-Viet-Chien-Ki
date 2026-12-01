class_name MinimapWidget
extends Control
## Interactive tactical minimap: renders terrain, buildings, units, camera viewport, and supports click/drag pan.

var _world_manager: WorldManager
var _army_manager: ArmyManager
var _camera: Camera2D
var _camera_controller: CameraController
var _fog_of_war: FogOfWar
var _dragging: bool = false


func setup(
	p_world_manager: WorldManager,
	p_army_manager: ArmyManager,
	p_camera: Camera2D,
	p_camera_controller: CameraController,
	p_fog_of_war: FogOfWar = null
) -> void:
	_world_manager = p_world_manager
	_army_manager = p_army_manager
	_camera = p_camera
	_camera_controller = p_camera_controller
	_fog_of_war = p_fog_of_war
	custom_minimum_size = Vector2(240.0, 135.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_attach_frame()


func _attach_frame() -> void:
	if get_node_or_null("MinimapFrame") != null:
		return
	var frame_tex: Texture2D = load("res://assets/runtime/ui/ui_minimap_frame_v001.png") as Texture2D
	if frame_tex == null:
		return
	var frame: NinePatchRect = NinePatchRect.new()
	frame.name = "MinimapFrame"
	frame.texture = frame_tex
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = -22.0
	frame.offset_top = -20.0
	frame.offset_right = 22.0
	frame.offset_bottom = 20.0
	frame.patch_margin_left = 34
	frame.patch_margin_top = 34
	frame.patch_margin_right = 34
	frame.patch_margin_bottom = 34
	add_child(frame)


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
			if mb.pressed:
				_pan_to_local(mb.position)
			accept_event()
	elif event is InputEventMouseMotion and _dragging:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_pan_to_local(mm.position)
		accept_event()


func _pan_to_local(local_pos: Vector2) -> void:
	if _camera_controller == null or size.x <= 0.0 or size.y <= 0.0:
		return
	var nx: float = clampf(local_pos.x / size.x, 0.0, 1.0)
	var ny: float = clampf(local_pos.y / size.y, 0.0, 1.0)
	_camera_controller.focus_on(Vector2(nx * TerrainMap.MAP_SIZE.x, ny * TerrainMap.MAP_SIZE.y))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.10, 0.16, 0.12, 0.95), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.75, 0.72, 0.45, 0.9), false, 2.0)

	var sx: float = size.x / TerrainMap.MAP_SIZE.x
	var sy: float = size.y / TerrainMap.MAP_SIZE.y

	# Terrain zones
	if _world_manager != null and _world_manager.get_terrain_map() != null:
		var tm: TerrainMap = _world_manager.get_terrain_map()
		for r: Rect2 in tm._forest_zones:
			draw_rect(Rect2(r.position.x * sx, r.position.y * sy, r.size.x * sx, r.size.y * sy), Color(0.08, 0.22, 0.10, 0.9), true)
		for r: Rect2 in tm._highlands_zones:
			draw_rect(Rect2(r.position.x * sx, r.position.y * sy, r.size.x * sx, r.size.y * sy), Color(0.36, 0.31, 0.24, 0.9), true)

	# Buildings
	if _world_manager != null:
		for b: BuildingEntity in _world_manager.get_all_buildings():
			var c: Color = BuildingEntity.TEAM_COLORS.get(b.owner_team, Color.GRAY)
			var p: Vector2 = Vector2(b.position.x * sx, b.position.y * sy)
			var r: float = 5.0 if b.building_type == GameTypes.BuildingType.CAPITAL else 3.2
			draw_rect(Rect2(p - Vector2(r, r), Vector2(r * 2.0, r * 2.0)), c, true)

	# Living units (respect Fog of War)
	if _army_manager != null:
		for u: UnitEntity in _army_manager.get_all_living_units():
			if _fog_of_war != null and not _fog_of_war.is_unit_visible_to_player(u):
				continue
			var c: Color = Color(1.0, 0.85, 0.2) if u.is_king else UnitEntity.TEAM_COLORS.get(u.team, Color.WHITE)
			var p: Vector2 = Vector2(u.position.x * sx, u.position.y * sy)
			draw_circle(p, 2.2 if u.is_king else 1.6, c)

	# Camera viewport box
	if _camera != null:
		var vp_size: Vector2 = get_viewport_rect().size / _camera.zoom
		var top_left: Vector2 = (_camera.position - vp_size * 0.5) * Vector2(sx, sy)
		var box_size: Vector2 = vp_size * Vector2(sx, sy)
		draw_rect(Rect2(top_left, box_size), Color(1.0, 1.0, 1.0, 0.75), false, 1.2)
