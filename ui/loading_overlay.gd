class_name LoadingOverlay
extends Control
## Professional splash & loading screen with progress bar and gameplay tips.

signal loading_finished

const TIPS: PackedStringArray = [
	"Meo: Ky binh co toc do cao nhat tren Dong bang, nhung giam manh trong Rung va Doi nui.",
	"Meo: Chiem giu 6 Doanh trai ban dau cua dich hoac ha guc Vua de gianh chien thang.",
	"Meo: Quan Tiep te (Supply) khong the chiem doanh trai va khong tham gia chien dau.",
	"Meo: Dung chuot phai (hoac nut Tan cong tren Mobile) de ra lenh truy kich muc tieu.",
	"Meo: Tuong binh co sinh luc va sat thuong cao, thich hop dot pha doi hinh dich.",
]

var _progress_bar: ProgressBar
var _percent_label: Label
var _tip_label: Label
var _elapsed: float = 0.0
var _duration: float = 0.9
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

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(560.0, 0.0)
	vbox.add_theme_constant_override("separation", 18)
	center.add_child(vbox)

	var title: Label = Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color(0.95, 0.82, 0.35, 1.0))
	title.text = "DAI VIET CHIEN KY"
	vbox.add_child(title)

	var subtitle: Label = Label.new()
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", Color(0.72, 0.80, 0.78, 1.0))
	subtitle.text = "CHIEN THUAT THOI GIAN THUC"
	vbox.add_child(subtitle)

	_progress_bar = ProgressBar.new()
	_progress_bar.custom_minimum_size = Vector2(560.0, 24.0)
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	_progress_bar.show_percentage = false
	vbox.add_child(_progress_bar)

	_percent_label = Label.new()
	_percent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_percent_label.add_theme_font_size_override("font_size", 15)
	_percent_label.text = "Dang tai chien truong... 0%"
	vbox.add_child(_percent_label)

	_tip_label = Label.new()
	_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_label.add_theme_font_size_override("font_size", 15)
	_tip_label.add_theme_color_override("font_color", Color(0.62, 0.72, 0.68, 1.0))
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
		_percent_label.text = "Dang tai chien truong... %d%%" % int(ratio * 100.0)
	if ratio >= 1.0:
		_done = true
		visible = false
		loading_finished.emit()
