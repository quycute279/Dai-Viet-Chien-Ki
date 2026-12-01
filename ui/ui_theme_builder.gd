class_name UiThemeBuilder
extends RefCounted
## Builds the shared Dai Viet hand-painted 9-slice Theme at exact 1:1 UI screen scales.

const IVORY: Color = Color(0.957, 0.898, 0.765, 1.0)     # #F4E5C3
const OCHRE: Color = Color(0.788, 0.627, 0.314, 1.0)     # #C9A050
const SHADOW: Color = Color(0.05, 0.07, 0.09, 0.90)

static var _cached_theme: Theme
static var _bold_font: Font
static var _primary_styles: Dictionary = {}
static var _hud_primary_styles: Dictionary = {}
static var _hud_secondary_styles: Dictionary = {}
static var _hud_panel_style: StyleBoxTexture


static func get_bold_font() -> Font:
	if _bold_font == null:
		_bold_font = load("res://assets/runtime/fonts/philosopher_bold.ttf") as Font
	return _bold_font


static func get_theme() -> Theme:
	if _cached_theme != null:
		return _cached_theme

	var t: Theme = Theme.new()
	var reg_font: Font = load("res://assets/runtime/fonts/philosopher_regular.ttf") as Font
	if reg_font != null:
		t.default_font = reg_font
		t.default_font_size = 16
	var bold_f: Font = get_bold_font()
	if bold_f != null:
		t.set_font("font", "Button", bold_f)
		t.set_font("font", "OptionButton", bold_f)

	# Modal / Menu PanelContainer 9-slice frame (222x144, straight border 14px, corner gusset 25px)
	var panel_tex: Texture2D = load("res://assets/runtime/ui/ui_panel_frame_normal_v001.png") as Texture2D
	if panel_tex != null:
		var panel_sb: StyleBoxTexture = _make_9slice(panel_tex, 26, 25, 26, 25, 22, 20, 22, 20)
		t.set_stylebox("panel", "PanelContainer", panel_sb)

	# Standard Menu/Modal Button: crisp vector-clean lacquer & antique bronze (no muddy raster scaling)
	var btn_sec: Dictionary = _make_button_states(false, false)
	for state_key: String in btn_sec.keys():
		t.set_stylebox(state_key, "Button", btn_sec[state_key])
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())

	t.set_color("font_color", "Button", IVORY)
	t.set_color("font_hover_color", "Button", Color(1.0, 0.96, 0.85, 1.0))
	t.set_color("font_pressed_color", "Button", OCHRE)
	t.set_color("font_disabled_color", "Button", Color(0.60, 0.60, 0.58, 0.72))
	t.set_color("font_outline_color", "Button", SHADOW)
	t.set_constant("outline_size", "Button", 2)

	# OptionButton: crisp lacquer style with extra right padding for dropdown arrow
	var ob_sec: Dictionary = _make_button_states(false, true, 16, 8, 34, 8)
	for state_key: String in ob_sec.keys():
		t.set_stylebox(state_key, "OptionButton", ob_sec[state_key])
	t.set_stylebox("focus", "OptionButton", StyleBoxEmpty.new())
	t.set_constant("arrow_margin", "OptionButton", 14)
	t.set_color("font_color", "OptionButton", IVORY)
	t.set_color("font_hover_color", "OptionButton", Color(1.0, 0.96, 0.85, 1.0))
	t.set_color("font_outline_color", "OptionButton", SHADOW)
	t.set_constant("outline_size", "OptionButton", 2)

	# PopupMenu (OptionButton dropdown list) matching indigo/ochre palette
	var pm_panel: StyleBoxFlat = StyleBoxFlat.new()
	pm_panel.bg_color = Color(0.08, 0.13, 0.18, 0.97)
	pm_panel.border_color = OCHRE
	pm_panel.set_border_width_all(2)
	pm_panel.set_corner_radius_all(3)
	pm_panel.content_margin_left = 8.0
	pm_panel.content_margin_top = 6.0
	pm_panel.content_margin_right = 8.0
	pm_panel.content_margin_bottom = 6.0
	var pm_hover: StyleBoxFlat = StyleBoxFlat.new()
	pm_hover.bg_color = Color(0.71, 0.17, 0.14, 0.88)
	pm_hover.set_corner_radius_all(2)
	t.set_stylebox("panel", "PopupMenu", pm_panel)
	t.set_stylebox("hover", "PopupMenu", pm_hover)
	t.set_color("font_color", "PopupMenu", IVORY)
	t.set_color("font_hover_color", "PopupMenu", Color(1.0, 0.96, 0.85, 1.0))

	# CheckButton: clean flat indigo-slate row so toggle switch never collides with wooden bevels
	var cb_norm: StyleBoxFlat = StyleBoxFlat.new()
	cb_norm.bg_color = Color(0.08, 0.14, 0.19, 0.85)
	cb_norm.border_color = Color(0.788, 0.627, 0.314, 0.55)
	cb_norm.set_border_width_all(1)
	cb_norm.set_corner_radius_all(4)
	cb_norm.content_margin_left = 14.0
	cb_norm.content_margin_top = 8.0
	cb_norm.content_margin_right = 14.0
	cb_norm.content_margin_bottom = 8.0
	var cb_hov: StyleBoxFlat = cb_norm.duplicate() as StyleBoxFlat
	cb_hov.bg_color = Color(0.11, 0.19, 0.26, 0.92)
	cb_hov.border_color = OCHRE
	for st: String in ["normal", "pressed"]:
		t.set_stylebox(st, "CheckButton", cb_norm)
	for st_h: String in ["hover", "hover_pressed"]:
		t.set_stylebox(st_h, "CheckButton", cb_hov)
	t.set_stylebox("focus", "CheckButton", StyleBoxEmpty.new())
	t.set_color("font_color", "CheckButton", IVORY)
	t.set_color("font_pressed_color", "CheckButton", IVORY)
	t.set_color("font_hover_color", "CheckButton", Color(1.0, 0.96, 0.85, 1.0))
	t.set_color("font_hover_pressed_color", "CheckButton", Color(1.0, 0.96, 0.85, 1.0))

	t.set_color("font_color", "Label", IVORY)
	t.set_color("font_outline_color", "Label", SHADOW)
	t.set_constant("outline_size", "Label", 2)

	# ProgressBar styling matching palette
	var pb_bg: StyleBoxFlat = StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.09, 0.13, 0.16, 0.92)
	pb_bg.border_color = OCHRE
	pb_bg.set_border_width_all(2)
	pb_bg.set_corner_radius_all(3)
	var pb_fg: StyleBoxFlat = StyleBoxFlat.new()
	pb_fg.bg_color = Color(0.71, 0.17, 0.14, 1.0)
	pb_fg.set_corner_radius_all(2)
	t.set_stylebox("background", "ProgressBar", pb_bg)
	t.set_stylebox("fill", "ProgressBar", pb_fg)

	_cached_theme = t
	return _cached_theme


static func apply_primary_button(btn: Button) -> void:
	if _primary_styles.is_empty():
		_primary_styles = _make_button_states(true, false)
	for state_key: String in _primary_styles.keys():
		btn.add_theme_stylebox_override(state_key, _primary_styles[state_key])


static func apply_secondary_button(btn: Button) -> void:
	for state_key: String in ["normal", "hover", "pressed", "disabled"]:
		btn.remove_theme_stylebox_override(state_key)


static func apply_hud_button(btn: Button, is_primary: bool = false) -> void:
	_ensure_hud_styles()
	var styles: Dictionary = _hud_primary_styles if is_primary else _hud_secondary_styles
	for state_key: String in styles.keys():
		btn.add_theme_stylebox_override(state_key, styles[state_key])


static func apply_hud_panel(panel: PanelContainer) -> void:
	if _hud_panel_style == null:
		var tex: Texture2D = load("res://assets/runtime/ui/ui_hud_panel_frame_v001.png") as Texture2D
		if tex != null:
			_hud_panel_style = _make_9slice(tex, 15, 15, 15, 15, 14, 10, 14, 10)
	if _hud_panel_style != null:
		panel.add_theme_stylebox_override("panel", _hud_panel_style)


static func _ensure_hud_styles() -> void:
	if _hud_secondary_styles.is_empty():
		_hud_secondary_styles = _make_button_states(false, true)
	if _hud_primary_styles.is_empty():
		_hud_primary_styles = _make_button_states(true, true)


static func _make_button_states(
	is_primary: bool,
	is_compact: bool,
	cl: int = -1,
	ct: int = -1,
	cr: int = -1,
	cb: int = -1
) -> Dictionary:
	var pad_x: int = 11 if is_compact else 20
	var pad_y: int = 6 if is_compact else 10
	var ml: int = cl if cl >= 0 else pad_x
	var mt: int = ct if ct >= 0 else pad_y
	var mr: int = cr if cr >= 0 else pad_x
	var mb: int = cb if cb >= 0 else pad_y
	var border_w: int = 1 if is_compact else 2
	var radius: int = 3 if is_compact else 4

	var bg_norm: Color = Color(0.45, 0.11, 0.10, 0.96) if is_primary else Color(0.082, 0.122, 0.165, 0.94)
	var bg_hov: Color = Color(0.56, 0.15, 0.13, 0.98) if is_primary else Color(0.130, 0.190, 0.250, 0.98)
	var bg_prs: Color = Color(0.35, 0.08, 0.08, 0.98) if is_primary else Color(0.058, 0.088, 0.120, 0.98)
	var bg_dis: Color = Color(0.22, 0.10, 0.10, 0.65) if is_primary else Color(0.065, 0.085, 0.105, 0.65)

	var bd_norm: Color = Color(0.84, 0.68, 0.35, 0.95) if is_primary else Color(0.68, 0.54, 0.28, 0.85)
	var bd_hov: Color = Color(0.97, 0.84, 0.50, 1.0)
	var bd_prs: Color = Color(0.95, 0.80, 0.44, 1.0)
	var bd_dis: Color = Color(0.42, 0.36, 0.24, 0.45)

	return {
		"normal": _make_flat_button(bg_norm, bd_norm, border_w, radius, ml, mt, mr, mb),
		"hover": _make_flat_button(bg_hov, bd_hov, border_w, radius, ml, mt, mr, mb),
		"pressed": _make_flat_button(bg_prs, bd_prs, border_w, radius, ml, mt + 1, mr, maxi(1, mb - 1)),
		"disabled": _make_flat_button(bg_dis, bd_dis, border_w, radius, ml, mt, mr, mb),
	}


static func _make_flat_button(
	bg: Color,
	border: Color,
	border_w: int,
	radius: int,
	cl: int,
	ct: int,
	cr: int,
	cb: int
) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.02, 0.03, 0.04, 0.55)
	sb.shadow_size = 2
	sb.shadow_offset = Vector2(0.0, 1.0)
	sb.content_margin_left = float(cl)
	sb.content_margin_top = float(ct)
	sb.content_margin_right = float(cr)
	sb.content_margin_bottom = float(cb)
	return sb


static func _make_9slice(
	tex: Texture2D,
	ml: int, mt: int, mr: int, mb: int,
	cl: int, ct: int, cr: int, cb: int
) -> StyleBoxTexture:
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = float(ml)
	sb.texture_margin_top = float(mt)
	sb.texture_margin_right = float(mr)
	sb.texture_margin_bottom = float(mb)
	sb.content_margin_left = float(cl)
	sb.content_margin_top = float(ct)
	sb.content_margin_right = float(cr)
	sb.content_margin_bottom = float(cb)
	return sb
