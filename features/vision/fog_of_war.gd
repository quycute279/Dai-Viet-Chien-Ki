class_name FogOfWar
extends Node2D
## 3-state 2D RTS Fog of War (Unexplored, Explored, Visible) with Highlands bonus & Forest stealth.

const CELL_SIZE: float = 32.0
const UPDATE_INTERVAL: float = 0.08
const ALPHA_UNEXPLORED: int = 225
const ALPHA_EXPLORED: int = 115
const ALPHA_VISIBLE: int = 0
const FOG_RGB: Color = Color(0.92, 0.95, 0.97, 1.0)
const FOREST_REVEAL_PIXELS: float = 72.0

@export var enabled: bool = true

var _session: GameSession
var _world_manager: WorldManager
var _army_manager: ArmyManager
var _world_scale: WorldScale
var _player_team: GameTypes.TeamID = GameTypes.TeamID.TEAM_A

var _cols: int = 0
var _rows: int = 0
var _explored: PackedByteArray = PackedByteArray()
var _visible_now: PackedByteArray = PackedByteArray()

var _fog_image: Image
var _fog_texture: ImageTexture
var _fog_sprite: Sprite2D
var _timer: float = 0.0


func setup(
	p_session: GameSession,
	p_world_manager: WorldManager,
	p_army_manager: ArmyManager,
	p_world_scale: WorldScale,
	p_player_team: GameTypes.TeamID = GameTypes.TeamID.TEAM_A
) -> void:
	_session = p_session
	_world_manager = p_world_manager
	_army_manager = p_army_manager
	_world_scale = p_world_scale
	_player_team = p_player_team

	_cols = int(ceilf(TerrainMap.MAP_SIZE.x / CELL_SIZE))
	_rows = int(ceilf(TerrainMap.MAP_SIZE.y / CELL_SIZE))
	var total: int = _cols * _rows
	_explored.resize(total)
	_visible_now.resize(total)
	_explored.fill(0)
	_visible_now.fill(0)

	_fog_image = Image.create(_cols, _rows, false, Image.FORMAT_RGBA8)
	_fog_image.fill(Color(FOG_RGB.r, FOG_RGB.g, FOG_RGB.b, float(ALPHA_UNEXPLORED) / 255.0))
	_fog_texture = ImageTexture.create_from_image(_fog_image)

	_fog_sprite = Sprite2D.new()
	_fog_sprite.centered = false
	_fog_sprite.texture = _fog_texture
	_fog_sprite.scale = Vector2(CELL_SIZE, CELL_SIZE)
	_fog_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_fog_sprite.z_index = 50
	add_child(_fog_sprite)

	if _session != null and not _session.session_reset.is_connected(_on_session_reset):
		_session.session_reset.connect(_on_session_reset)

	refresh_now()


func set_player_team(team: GameTypes.TeamID) -> void:
	if _player_team != team and GameTypes.is_faction(team):
		_player_team = team
		reset_fog()
		refresh_now()


func reset_fog() -> void:
	_explored.fill(0)
	_visible_now.fill(0)
	_timer = 0.0


func is_position_visible(world_pos: Vector2) -> bool:
	if not enabled:
		return true
	var cx: int = clampi(int(world_pos.x / CELL_SIZE), 0, _cols - 1)
	var cy: int = clampi(int(world_pos.y / CELL_SIZE), 0, _rows - 1)
	return _visible_now[cy * _cols + cx] == 1


func is_unit_visible_to_player(unit: UnitEntity) -> bool:
	if unit == null or not unit.alive:
		return false
	if not enabled or unit.team == _player_team:
		return true
	if not is_position_visible(unit.position):
		return false

	# Forest stealth: non-elephant enemies in forest require close friendly detection.
	if _world_manager != null and unit.definition != null and unit.definition.unit_type != GameTypes.UnitType.ELEPHANT:
		var terrain: TerrainDefinition = _world_manager.get_terrain_at(unit.position)
		if terrain != null and terrain.terrain_type == GameTypes.TerrainType.FOREST:
			if _army_manager != null:
				var nearby: PackedInt64Array = _army_manager.query_presence(unit.position, FOREST_REVEAL_PIXELS, _player_team)
				return not nearby.is_empty()
			return false
	return true


func _process(delta: float) -> void:
	if _fog_sprite == null:
		return
	_fog_sprite.visible = enabled
	if not enabled:
		_reveal_all_living_units()
		return
	_timer += delta
	if _timer >= UPDATE_INTERVAL:
		_timer = 0.0
		refresh_now()


func refresh_now() -> void:
	if _world_manager == null or _army_manager == null or _world_scale == null or _fog_image == null:
		return
	_visible_now.fill(0)

	# Reveal around friendly buildings
	for b: BuildingEntity in _world_manager.get_all_buildings():
		if b.owner_team == _player_team:
			var radius_m: float = 18.0 if b.building_type == GameTypes.BuildingType.CAPITAL else 12.0
			_reveal_circle(b.position, _world_scale.meters_to_pixels(radius_m))

	# Reveal around friendly living units (with +25% bonus on Highlands)
	for u: UnitEntity in _army_manager.get_all_living_units():
		if u.team != _player_team or u.definition == null:
			continue
		var vis_px: float = _world_scale.meters_to_pixels(u.definition.vision_meters)
		var terrain: TerrainDefinition = _world_manager.get_terrain_at(u.position)
		if terrain != null and terrain.terrain_type == GameTypes.TerrainType.HIGHLANDS:
			vis_px *= 1.25
		_reveal_circle(u.position, vis_px)

	# Update fog image pixels
	for y: int in _rows:
		var row_off: int = y * _cols
		for x: int in _cols:
			var idx: int = row_off + x
			var alpha: int = ALPHA_UNEXPLORED
			if _visible_now[idx] == 1:
				alpha = ALPHA_VISIBLE
			elif _explored[idx] == 1:
				alpha = ALPHA_EXPLORED
			_fog_image.set_pixel(x, y, Color8(235, 242, 247, alpha))
	_fog_texture.update(_fog_image)

	# Hide/show enemy units according to visibility & forest stealth
	for u: UnitEntity in _army_manager.get_all_living_units():
		u.visible = is_unit_visible_to_player(u)


func _reveal_circle(center_px: Vector2, radius_px: float) -> void:
	var r_cells: int = int(ceilf(radius_px / CELL_SIZE))
	var cx: int = int(center_px.x / CELL_SIZE)
	var cy: int = int(center_px.y / CELL_SIZE)
	var r_sq: float = radius_px * radius_px

	var min_x: int = maxi(0, cx - r_cells)
	var max_x: int = mini(_cols - 1, cx + r_cells)
	var min_y: int = maxi(0, cy - r_cells)
	var max_y: int = mini(_rows - 1, cy + r_cells)

	for y: int in range(min_y, max_y + 1):
		var wy: float = (float(y) + 0.5) * CELL_SIZE
		var dy: float = wy - center_px.y
		var row_off: int = y * _cols
		for x: int in range(min_x, max_x + 1):
			var wx: float = (float(x) + 0.5) * CELL_SIZE
			var dx: float = wx - center_px.x
			if dx * dx + dy * dy <= r_sq:
				var idx: int = row_off + x
				_visible_now[idx] = 1
				_explored[idx] = 1


func _reveal_all_living_units() -> void:
	if _army_manager == null:
		return
	for u: UnitEntity in _army_manager.get_all_living_units():
		u.visible = true


func _on_session_reset() -> void:
	reset_fog()
	call_deferred("refresh_now")
