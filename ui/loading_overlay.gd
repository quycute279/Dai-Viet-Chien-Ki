class_name LoadingOverlay
extends Control
## Widescreen Splash & Loading screen featuring 16:9 Splash Art, DAN9 Studio Logo, "Prototype by DAN9", and tips.

signal loading_finished

const TIPS: PackedStringArray = [
	"Meo: Ky binh co toc do cao nhat tren Dong bang, nhung giam manh trong Rung va Doi nui.",
	"Meo: Chiem giu 6 Doanh trai ban dau cua dich hoac ha guc Vua de gianh chien thang.",
	"Meo: Quan Tiep te (Supply) khong the chiem doanh trai va khong tham gia chien dau.",
	"Meo: Dung chuot phai (hoac cham thang tren Mobile) de ra lenh di chuyen / tan cong.",
	"Meo: Tuong binh co sinh luc va sat thuong cao, thich hop dot pha doi hinh dich.",
]

var _progress_bar: ProgressBar
var _percent_label: Label
var _tip_label: Label
var _elapsed: float = 0.0
var _duration: float = 1.8
var _done: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.08, 0.09, 1.0)
	add_child(bg)

	# Fullscreen 16:9 Splash Art
	var splash_tex: Texture2D = load("res://assets/branding/splash_art.jpg") as Texture2D
	if splash_tex != null:
		var art_bg: TextureRect = TextureRect.new()
		art_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art_bg.texture = splash_tex
		art_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		add_child(art_bg)

	# Bottom dark overlay bar so DAN9 logo, progress bar & tip remain crisp
	var bottom_box: PanelContainer = PanelContainer.new()
	bottom_box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_box.offset_left = 120.0
	bottom_box.offset_top = -170.0
	bottom_box.offset_right = -120.0
	bottom_box.offset_bottom = -24.0
	bottom_box.self_modulate = Color(0.05, 0.08, 0.10, 0.85)
	add_child(bottom_box)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 14)
	bottom_box.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	# DAN9 Studio badge row
	var studio_row: HBoxContainer = HBoxContainer.new()
	studio_row.alignment = BoxContainer.ALIGNMENT_CENTER
	studio_row.add_theme_constant_override("separation", 12)
	vbox.add_child(studio_row)

	var logo_tex: Texture2D = load("res://assets/branding/dan9_logo.png") as Texture2D
	if logo_tex != null:
		var logo_rect: TextureRect = TextureRect.new()
		logo_rect.custom_minimum_size = Vector2(44.0, 44.0)
		logo_rect.texture = logo_tex
		logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		studio_row.add_child(logo_rect)

	var studio_lbl: Label = Label.new()
	studio_lbl.add_theme_font_size_override("font_size", 20)
	studio_lbl.add_theme_color_override("font_color", Color(0.96, 0.82, 0.35, 1.0))
	studio_lbl.text = "Prototype by DAN9"
	studio_row.add_child(studio_lbl)

	_percent_label = Label.new()
	_percent_label.add_theme_font_size_override("font_size", 15)
	_percent_label.text = "  |  Dang tai... 0%"
	studio_row.add_child(_percent_label)

	_progress_bar = ProgressBar.new()
	_progress_bar.custom_minimum_size = Vector2(0.0, 18.0)
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	_progress_bar.show_percentage = false
	vbox.add_child(_progress_bar)

	_tip_label = Label.new()
	_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_label.add_theme_font_size_override("font_size", 14)
	_tip_label.add_theme_color_override("font_color", Color(0.84, 0.88, 0.86, 1.0))
	_tip_label.text = TIPS[randi() % TIPS.size()]
	vbox.add_child(_tip_label)


func _process(delta: float) -> void:
	if _done:
		return
	_elapsed += delta
	var ratio: float = clampf(_elapsed / _duration, 0.0, 1.0)
	if _progress_bar != null:
		_progress_bar.value = ratio * 100.0
	if _percent_label != null:
		_percent_label.text = "  |  Dang tai... %d%%" % int(ratio * 100.0)
	if ratio >= 1.0:
		_done = true
		visible = false
		loading_finished.emit()
