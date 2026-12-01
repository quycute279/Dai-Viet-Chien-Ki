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

	# Standard Menu/Modal Button (152x56, straight border 10px, corner gusset 17px)
	var sec_norm: Texture2D = load("res://assets/runtime/ui/ui_button_secondary_normal_v001.png") as Texture2D
	var sec_hov: Texture2D = load("res://assets/runtime/ui/ui_button_secondary_hover_v001.png") as Texture2D
	var sec_prs: Texture2D = load("res://assets/runtime/ui/ui_button_secondary_pressed_v001.png") as Texture2D
	var sec_dis: Texture2D = load("res://assets/runtime/ui/ui_button_secondary_disabled_v001.png") as Texture2D
	if sec_norm != null:
		t.set_stylebox("normal", "Button", _make_9slice(sec_norm, 18, 17, 18, 17, 22, 11, 22, 11))
		t.set_stylebox("hover", "Button", _make_9slice(sec_hov if sec_hov != null else sec_norm, 18, 17, 18, 17, 22, 11, 22, 11))
		t.set_stylebox("pressed", "Button", _make_9slice(sec_prs if sec_prs != null else sec_norm, 18, 17, 18, 17, 22, 12, 22, 10))
		t.set_stylebox("disabled", "Button", _make_9slice(sec_dis if sec_dis != null else sec_norm, 18, 17, 18, 17, 22, 11, 22, 11))
		t.set_stylebox("focus", "Button", StyleBoxEmpty.new())

	t.set_color("font_color", "Button", IVORY)
	t.set_color("font_hover_color", "Button", Color(1.0, 0.96, 0.85, 1.0))
	t.set_color("font_pressed_color", "Button", OCHRE)
	t.set_color("font_disabled_color", "Button", Color(0.60, 0.60, 0.58, 0.8))
	t.set_color("font_outline_color", "Button", SHADOW)
	t.set_constant("outline_size", "Button", 3)

	# OptionButton: use compact 38px 9-slice with arrow_margin so dropdown arrow sits cleanly inside rim
	_ensure_hud_styles()
	if not _hud_secondary_styles.is_empty():
		var ob_norm: Texture2D = load("res://assets/runtime/ui/ui_button_hud_secondary_normal_v001.png") as Texture2D
		var ob_hov: Texture2D = load("res://assets/runtime/ui/ui_button_hud_secondary_hover_v001.png") as Texture2D
		var ob_prs: Texture2D = load("res://assets/runtime/ui/ui_button_hud_secondary_pressed_v001.png") as Texture2D
		t.set_stylebox("normal", "OptionButton", _make_9slice(ob_norm, 12, 12, 12, 12, 18, 8, 36, 8))
		t.set_stylebox("hover", "OptionButton", _make_9slice(ob_hov if ob_hov != null else ob_norm, 12, 12, 12, 12, 18, 8, 36, 8))
		t.set_stylebox("pressed", "OptionButton", _make_9slice(ob_prs if ob_prs != null else ob_norm, 12, 12, 12, 12, 18, 9, 36, 7))
		t.set_stylebox("focus", "OptionButton", StyleBoxEmpty.new())
		t.set_constant("arrow_margin", "OptionButton", 16)
		t.set_color("font_color", "OptionButton", IVORY)
		t.set_color("font_hover_color", "OptionButton", Color(1.0, 0.96, 0.85, 1.0))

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
		var pri_norm: Texture2D = load("res://assets/runtime/ui/ui_button_primary_normal_v001.png") as Texture2D
		var pri_hov: Texture2D = load("res://assets/runtime/ui/ui_button_primary_hover_v001.png") as Texture2D
		var pri_prs: Texture2D = load("res://assets/runtime/ui/ui_button_primary_pressed_v001.png") as Texture2D
		var pri_dis: Texture2D = load("res://assets/runtime/ui/ui_button_primary_disabled_v001.png") as Texture2D
		if pri_norm != null:
			_primary_styles["normal"] = _make_9slice(pri_norm, 18, 17, 18, 17, 22, 11, 22, 11)
			_primary_styles["hover"] = _make_9slice(pri_hov if pri_hov != null else pri_norm, 18, 17, 18, 17, 22, 11, 22, 11)
			_primary_styles["pressed"] = _make_9slice(pri_prs if pri_prs != null else pri_norm, 18, 17, 18, 17, 22, 12, 22, 10)
			_primary_styles["disabled"] = _make_9slice(pri_dis if pri_dis != null else pri_norm, 18, 17, 18, 17, 22, 11, 22, 11)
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
		var s_norm: Texture2D = load("res://assets/runtime/ui/ui_button_hud_secondary_normal_v001.png") as Texture2D
		var s_hov: Texture2D = load("res://assets/runtime/ui/ui_button_hud_secondary_hover_v001.png") as Texture2D
		var s_prs: Texture2D = load("res://assets/runtime/ui/ui_button_hud_secondary_pressed_v001.png") as Texture2D
		var s_dis: Texture2D = load("res://assets/runtime/ui/ui_button_hud_secondary_disabled_v001.png") as Texture2D
		if s_norm != null:
			_hud_secondary_styles["normal"] = _make_9slice(s_norm, 12, 12, 12, 12, 11, 7, 11, 7)
			_hud_secondary_styles["hover"] = _make_9slice(s_hov if s_hov != null else s_norm, 12, 12, 12, 12, 11, 7, 11, 7)
			_hud_secondary_styles["pressed"] = _make_9slice(s_prs if s_prs != null else s_norm, 12, 12, 12, 12, 11, 8, 11, 6)
			_hud_secondary_styles["disabled"] = _make_9slice(s_dis if s_dis != null else s_norm, 12, 12, 12, 12, 11, 7, 11, 7)
	if _hud_primary_styles.is_empty():
		var p_norm: Texture2D = load("res://assets/runtime/ui/ui_button_hud_primary_normal_v001.png") as Texture2D
		var p_hov: Texture2D = load("res://assets/runtime/ui/ui_button_hud_primary_hover_v001.png") as Texture2D
		var p_prs: Texture2D = load("res://assets/runtime/ui/ui_button_hud_primary_pressed_v001.png") as Texture2D
		var p_dis: Texture2D = load("res://assets/runtime/ui/ui_button_hud_primary_disabled_v001.png") as Texture2D
		if p_norm != null:
			_hud_primary_styles["normal"] = _make_9slice(p_norm, 12, 12, 12, 12, 11, 7, 11, 7)
			_hud_primary_styles["hover"] = _make_9slice(p_hov if p_hov != null else p_norm, 12, 12, 12, 12, 11, 7, 11, 7)
			_hud_primary_styles["pressed"] = _make_9slice(p_prs if p_prs != null else p_norm, 12, 12, 12, 12, 11, 8, 11, 6)
			_hud_primary_styles["disabled"] = _make_9slice(p_dis if p_dis != null else p_norm, 12, 12, 12, 12, 11, 7, 11, 7)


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
