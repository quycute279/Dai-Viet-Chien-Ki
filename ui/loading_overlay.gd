class_name LoadingOverlay
extends Control
## Uncropped panoramic Splash & Loading screen featuring full-res Splash.png + compact DAN9 footer.

signal loading_finished

const TIPS: PackedStringArray = [
	"Mẹo: Kỵ binh cơ động nhanh nhất trên Đồng bằng, nhưng giảm mạnh tốc độ trong Rừng và Đồi núi.",
	"Mẹo: Chiếm giữ cả 6 Doanh trại gốc của đối phương hoặc hạ gục Chủ tướng để giành chiến thắng.",
	"Mẹo: Quân Tiếp tế không tham gia giao chiến và không thể chiếm giữ doanh trại.",
	"Mẹo: Bấm 'Khoanh chọn' để vẽ vòng chọn quân như Paint, chạm đúp 2 lần ra bản đồ để điều quân.",
	"Mẹo: Tượng binh có sinh lực và sức công phá lớn, thích hợp đột phá đội hình địch.",
]

var _progress_bar: ProgressBar
var _percent_label: Label
var _tip_label: Label
var _elapsed: float = 0.0
var _duration: float = 2.2
var _done: bool = false


func _ready() -> void:
	theme = UiThemeBuilder.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.08, 0.09, 0.10, 1.0)
	add_child(bg)

	var splash_tex: Texture2D = load("res://assets/branding/splash_screen.png") as Texture2D
	if splash_tex == null:
		splash_tex = load("res://assets/branding/splash_art.jpg") as Texture2D

	if splash_tex != null:
		# Soft ambient side-fill for ultra-wide 19.5:9 phones (no harsh black bars)
		var ambient_bg: TextureRect = TextureRect.new()
		ambient_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ambient_bg.texture = splash_tex
		ambient_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ambient_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		ambient_bg.modulate = Color(0.26, 0.24, 0.22, 1.0)
		add_child(ambient_bg)

		# Full uncropped panorama (100% of Splash.png visible!)
		var full_art: TextureRect = TextureRect.new()
		full_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		full_art.texture = splash_tex
		full_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		full_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		add_child(full_art)

	# Ultra-slim translucent footer so it never hides the artwork
	var side_pad: float = 96.0 if (OS.get_name() == "iOS" or OS.get_name() == "Android") else 80.0
	var bottom_pad: float = 18.0 if (OS.get_name() == "iOS" or OS.get_name() == "Android") else 14.0
	var bottom_box: PanelContainer = PanelContainer.new()
	bottom_box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_box.offset_left = side_pad
	bottom_box.offset_top = -84.0 - bottom_pad
	bottom_box.offset_right = -side_pad
	bottom_box.offset_bottom = -bottom_pad
	bottom_box.self_modulate = Color(0.04, 0.06, 0.08, 0.72)
	add_child(bottom_box)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 8)
	bottom_box.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	vbox.add_child(top_row)

	var logo_tex: Texture2D = load("res://assets/branding/dan9_logo.png") as Texture2D
	if logo_tex != null:
		var logo_rect: TextureRect = TextureRect.new()
		logo_rect.custom_minimum_size = Vector2(28.0, 28.0)
		logo_rect.texture = logo_tex
		logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		top_row.add_child(logo_rect)

	var studio_lbl: Label = Label.new()
	studio_lbl.add_theme_font_size_override("font_size", 16)
	studio_lbl.add_theme_color_override("font_color", Color(0.96, 0.82, 0.35, 1.0))
	studio_lbl.text = "Prototype by DAN9"
	top_row.add_child(studio_lbl)

	_tip_label = Label.new()
	_tip_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_label.clip_text = true
	_tip_label.add_theme_font_size_override("font_size", 14)
	_tip_label.add_theme_color_override("font_color", Color(0.88, 0.90, 0.88, 1.0))
	_tip_label.text = TIPS[randi() % TIPS.size()]
	top_row.add_child(_tip_label)

	_percent_label = Label.new()
	_percent_label.add_theme_font_size_override("font_size", 14)
	_percent_label.text = "0%"
	top_row.add_child(_percent_label)

	_progress_bar = ProgressBar.new()
	_progress_bar.custom_minimum_size = Vector2(0.0, 10.0)
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	_progress_bar.show_percentage = false
	vbox.add_child(_progress_bar)


func _process(delta: float) -> void:
	if _done:
		return
	_elapsed += delta
	var ratio: float = clampf(_elapsed / _duration, 0.0, 1.0)
	if _progress_bar != null:
		_progress_bar.value = ratio * 100.0
	if _percent_label != null:
		_percent_label.text = "%d%%" % int(ratio * 100.0)
	if ratio >= 1.0:
		_done = true
		visible = false
		loading_finished.emit()
