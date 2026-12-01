class_name SettingsStore
extends RefCounted
## Persists player settings (audio, display, camera, mobile controls, match setup) in user://settings.cfg.

const SETTINGS_PATH: String = "user://settings.cfg"

var master_volume: float = 0.85
var bgm_volume: float = 0.70
var sfx_volume: float = 0.90
var fullscreen: bool = false
var camera_speed_mult: float = 1.0
var show_mobile_controls: bool = true
var ai_difficulty: int = 1  # 0: De, 1: Thuong, 2: Kho
var player_team: GameTypes.TeamID = GameTypes.TeamID.TEAM_A


func load_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	master_volume = clampf(float(cfg.get_value("audio", "master", 0.85)), 0.0, 1.0)
	bgm_volume = clampf(float(cfg.get_value("audio", "bgm", 0.70)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx", 0.90)), 0.0, 1.0)
	fullscreen = bool(cfg.get_value("display", "fullscreen", false))
	camera_speed_mult = clampf(float(cfg.get_value("controls", "camera_speed", 1.0)), 0.5, 2.0)
	show_mobile_controls = bool(cfg.get_value("controls", "show_mobile_controls", true))
	ai_difficulty = clampi(int(cfg.get_value("match", "ai_difficulty", 1)), 0, 2)
	var saved_team: int = int(cfg.get_value("match", "player_team", GameTypes.TeamID.TEAM_A))
	player_team = saved_team if GameTypes.is_faction(saved_team) else GameTypes.TeamID.TEAM_A


func save_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "bgm", bgm_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("controls", "camera_speed", camera_speed_mult)
	cfg.set_value("controls", "show_mobile_controls", show_mobile_controls)
	cfg.set_value("match", "ai_difficulty", ai_difficulty)
	cfg.set_value("match", "player_team", player_team)
	cfg.save(SETTINGS_PATH)


func apply_display_settings() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var target_mode: DisplayServer.WindowMode = (
		DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	)
	if DisplayServer.window_get_mode() != target_mode:
		DisplayServer.window_set_mode(target_mode)
