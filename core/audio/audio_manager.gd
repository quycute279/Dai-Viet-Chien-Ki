class_name AudioManager
extends Node
## Non-autoload audio manager for BGM and pooled SFX, driven by SettingsStore volumes.

const POOL_SIZE: int = 8

var _bgm_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var _last_played_msec: Dictionary[String, int] = {}

var _bgm_menu: AudioStreamWAV
var _bgm_battle: AudioStreamWAV
var _sfx_streams: Dictionary[String, AudioStream] = {}

var _master_vol: float = 0.85
var _bgm_vol: float = 0.70
var _sfx_vol: float = 0.90
var _current_bgm: String = ""


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_bgm_menu = _load_loop_wav("res://assets/runtime/audio/bgm_menu_peace.wav")
	_bgm_battle = _load_loop_wav("res://assets/runtime/audio/bgm_battle_drums.wav")
	_sfx_streams = {
		"ui_click": load("res://assets/runtime/audio/sfx_ui_click.wav") as AudioStream,
		"order_move": load("res://assets/runtime/audio/sfx_order_move.wav") as AudioStream,
		"order_attack": load("res://assets/runtime/audio/sfx_order_attack.wav") as AudioStream,
		"melee_hit": load("res://assets/runtime/audio/sfx_melee_hit.wav") as AudioStream,
		"bow_shoot": load("res://assets/runtime/audio/sfx_bow_shoot.wav") as AudioStream,
		"unit_death": load("res://assets/runtime/audio/sfx_unit_death.wav") as AudioStream,
		"victory": load("res://assets/runtime/audio/sfx_victory_fanfare.wav") as AudioStream,
	}

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BgmPlayer"
	add_child(_bgm_player)
	_bgm_player.finished.connect(_on_bgm_finished)

	for i: int in POOL_SIZE:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.name = "SfxPlayer_%d" % i
		add_child(p)
		_sfx_pool.append(p)
	_apply_volumes()


func _load_loop_wav(path: String) -> AudioStreamWAV:
	var wav: AudioStreamWAV = load(path) as AudioStreamWAV
	if wav != null:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
	return wav


func apply_settings(settings: SettingsStore) -> void:
	if settings == null:
		return
	_master_vol = settings.master_volume
	_bgm_vol = settings.bgm_volume
	_sfx_vol = settings.sfx_volume
	_apply_volumes()


func _apply_volumes() -> void:
	if _bgm_player != null:
		var bgm_lin: float = clampf(_master_vol * _bgm_vol, 0.0, 1.0)
		_bgm_player.volume_db = -80.0 if bgm_lin <= 0.001 else linear_to_db(bgm_lin * 0.65)
	var sfx_lin: float = clampf(_master_vol * _sfx_vol, 0.0, 1.0)
	var sfx_db: float = -80.0 if sfx_lin <= 0.001 else linear_to_db(sfx_lin)
	for p: AudioStreamPlayer in _sfx_pool:
		p.volume_db = sfx_db


func play_bgm(mode: String) -> void:
	if _bgm_player == null or mode == _current_bgm:
		return
	_current_bgm = mode
	var target: AudioStream = _bgm_menu if mode == "menu" else (_bgm_battle if mode == "battle" else null)
	if target == null:
		_bgm_player.stop()
		return
	_bgm_player.stream = target
	_bgm_player.play()


func _on_bgm_finished() -> void:
	if _bgm_player != null and _bgm_player.stream != null and _current_bgm != "":
		_bgm_player.play()


func play_sfx(key: String, min_interval_sec: float = 0.07) -> void:
	if _sfx_pool.is_empty():
		return
	var stream: AudioStream = _sfx_streams.get(key, null)
	if stream == null:
		return
	var now: int = Time.get_ticks_msec()
	var prev: int = _last_played_msec.get(key, -10000)
	if float(now - prev) * 0.001 < min_interval_sec:
		return
	_last_played_msec[key] = now

	var p: AudioStreamPlayer = _sfx_pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _sfx_pool.size()
	p.stream = stream
	p.pitch_scale = 1.0 if key == "victory" or key == "ui_click" else randf_range(0.94, 1.06)
	p.play()
