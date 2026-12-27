extends Control

## Main menu and online lobby. Phase 3: play solo, host a room, or join one by
## code. Everything is a touch target big enough for a thumb.

const FONT_PATH := "res://assets/fonts/NotoNaskhArabic.ttf"
const MAIN_SCENE := "res://src/main.tscn"

var _font: Font
var _status: Label
var _code_input: LineEdit
var _code_label: Label
var _host_button: Button
var _join_button: Button
var _solo_button: Button
var _busy := false


func _ready() -> void:
	if ResourceLoader.exists(FONT_PATH):
		_font = load(FONT_PATH)
	_build()
	Net.welcomed.connect(_on_welcomed)
	Net.net_error.connect(_on_net_error)
	Net.disconnected.connect(_on_disconnected)


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.043, 0.051, 0.063)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	add_child(box)

	var title := _label("رَماد", 88, Color(0.94, 0.93, 0.90))
	box.add_child(title)
	var subtitle := _label("RAMAD", 26, Color(0.79, 0.42, 0.19))
	box.add_child(subtitle)

	_solo_button = _button("لعب منفرد", Color(0.30, 0.42, 0.34))
	_solo_button.pressed.connect(_on_solo)
	box.add_child(_solo_button)

	_host_button = _button("استضافة غرفة", Color(0.72, 0.26, 0.16))
	_host_button.pressed.connect(_on_host)
	box.add_child(_host_button)

	var join_row := HBoxContainer.new()
	join_row.alignment = BoxContainer.ALIGNMENT_CENTER
	join_row.add_theme_constant_override("separation", 12)
	box.add_child(join_row)

	_code_input = LineEdit.new()
	_code_input.placeholder_text = "كود الغرفة"
	_code_input.max_length = 6
	_code_input.custom_minimum_size = Vector2(260, 76)
	_code_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_input.add_theme_font_size_override("font_size", 30)
	if _font != null:
		_code_input.add_theme_font_override("font", _font)
	join_row.add_child(_code_input)

	_join_button = _button("دخول", Color(0.24, 0.32, 0.46))
	_join_button.custom_minimum_size = Vector2(200, 76)
	_join_button.pressed.connect(_on_join)
	join_row.add_child(_join_button)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 16)
	box.add_child(gap)

	_code_label = _label("", 26, Color(0.85, 0.75, 0.45))
	box.add_child(_code_label)

	_status = _label("", 24, Color(0.65, 0.68, 0.72))
	box.add_child(_status)


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if _font != null:
		label.add_theme_font_override("font", _font)
	return label


func _button(text: String, color: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(520, 96)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 34)
	if _font != null:
		button.add_theme_font_override("font", _font)
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(16)
	button.add_theme_stylebox_override("normal", style)
	var hover: StyleBoxFlat = style.duplicate()
	hover.bg_color = Color(minf(1.0, color.r + 0.12), minf(1.0, color.g + 0.12), minf(1.0, color.b + 0.12))
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	return button


func _set_busy(on: bool, message := "") -> void:
	_busy = on
	_solo_button.disabled = on
	_host_button.disabled = on
	_join_button.disabled = on
	_status.text = message


func _on_solo() -> void:
	Net.close()
	get_tree().change_scene_to_file(MAIN_SCENE)


func _on_host() -> void:
	if _busy:
		return
	_set_busy(true, "جاري إنشاء الغرفة…")
	Net.create_room("مضيف")


func _on_join() -> void:
	if _busy:
		return
	var code := _code_input.text.strip_edges().to_upper()
	if code.length() != 6:
		_status.text = "الكود ٦ أحرف"
		return
	_set_busy(true, "جاري الاتصال…")
	Net.join_room(code, "لاعب")


func show_room_code(code: String) -> void:
	_code_label.text = "كود الغرفة: %s" % code
	_set_busy(false, "انتظر صاحبك يدخل بنفس الكود")


func _on_welcomed(data: Dictionary) -> void:
	if Net.is_host:
		show_room_code(Net.room_code)
		await get_tree().create_timer(1.5).timeout
	_enter_game()


func _enter_game() -> void:
	if not is_inside_tree():
		return
	get_tree().change_scene_to_file(MAIN_SCENE)


func _on_net_error(code: String, message: String) -> void:
	if code == "version":
		# The server refused this build: say so and where the new one is.
		_set_busy(false, "نسختك قديمة — نزّل الجديدة من صفحة التحميل")
		var link := _label("github.com/vvgvmohahadbbb-cell/ramad/releases", 20, Color(0.55, 0.72, 0.95))
		add_child(link)
		link.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		link.position = Vector2(-320, -120)
		link.custom_minimum_size = Vector2(640, 0)
		return
	_set_busy(false, "%s (%s)" % [message if message != "" else "خطأ", code])


func _on_disconnected() -> void:
	if _busy:
		_set_busy(false, "انقطع الاتصال")
