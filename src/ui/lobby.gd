extends Control

## Main menu and online lobby. Phase 3: play solo, host a room, or join one by
## code. One palette for the whole screen: dark slate buttons, a single rust
## accent for the wordmark and the room code. Every control is thumb-sized.

const FONT_PATH := "res://assets/fonts/NotoNaskhArabic.ttf"
const MAIN_SCENE := "res://src/main.tscn"

# One palette, used everywhere on this screen.
const BG_TOP := Color(0.155, 0.165, 0.175)
const BG_BOTTOM := Color(0.031, 0.035, 0.043)
const BTN_BG := Color(0.17, 0.20, 0.19)
const BTN_BG_HOVER := Color(0.23, 0.27, 0.26)
const BTN_BG_PRESSED := Color(0.12, 0.14, 0.14)
const BTN_BORDER := Color(0.30, 0.35, 0.33)
const TEXT := Color(0.93, 0.93, 0.90)
const TEXT_DIM := Color(0.58, 0.61, 0.60)
const ACCENT := Color(0.80, 0.45, 0.22)
const FIELD_BG := Color(0.045, 0.055, 0.06)
const FIELD_BORDER := Color(0.36, 0.42, 0.40)
const FIELD_FOCUS := Color(0.55, 0.72, 0.55)

# A dropped client keeps retrying its room for this long before giving up.
const RECONNECT_WINDOW_MS := 30000
const RECONNECT_DELAY_S := 4.0

var _font: Font
var _status: Label
var _hint: Label
var _code_input: LineEdit
var _code_label: Label
var _host_button: Button
var _join_button: Button
var _solo_button: Button
var _busy := false
var _reconnect_code := ""
var _reconnect_name := ""
var _reconnect_until := 0
var _reconnect_attempts := 0
var _reconnecting := false


func _ready() -> void:
	if ResourceLoader.exists(FONT_PATH):
		_font = load(FONT_PATH)
	_build()
	Net.welcomed.connect(_on_welcomed)
	Net.net_error.connect(_on_net_error)
	Net.disconnected.connect(_on_disconnected)


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = BG_BOTTOM
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Grey smoke: dense at the top, fading out by mid-screen.
	var smoke := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(BG_TOP.r, BG_TOP.g, BG_TOP.b, 1.0))
	grad.set_color(1, Color(BG_TOP.r, BG_TOP.g, BG_TOP.b, 0.0))
	var smoke_tex := GradientTexture2D.new()
	smoke_tex.gradient = grad
	smoke_tex.fill_from = Vector2(0.5, 0.0)
	smoke_tex.fill_to = Vector2(0.5, 0.62)
	smoke_tex.width = 8
	smoke_tex.height = 256
	smoke.texture = smoke_tex
	smoke.stretch_mode = TextureRect.STRETCH_SCALE
	smoke.mouse_filter = Control.MOUSE_FILTER_IGNORE
	smoke.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(smoke)

	# A faint warm glow behind the wordmark so the title is not floating on black.
	var glow := TextureRect.new()
	var glow_grad := Gradient.new()
	glow_grad.set_color(0, Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.11))
	glow_grad.set_color(1, Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.0))
	var glow_tex := GradientTexture2D.new()
	glow_tex.gradient = glow_grad
	glow_tex.fill = GradientTexture2D.FILL_RADIAL
	glow_tex.fill_from = Vector2(0.5, 0.5)
	glow_tex.fill_to = Vector2(1.0, 0.5)
	glow_tex.width = 256
	glow_tex.height = 256
	glow.texture = glow_tex
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	glow.offset_left = -450.0
	glow.offset_top = -320.0
	glow.offset_right = 450.0
	glow.offset_bottom = 320.0
	add_child(glow)

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	add_child(box)

	var title := _label("رَماد", 88, TEXT)
	box.add_child(title)
	var subtitle := _label("RAMAD", 26, ACCENT)
	box.add_child(subtitle)

	_solo_button = _button("لعب منفرد")
	_solo_button.pressed.connect(_on_solo)
	box.add_child(_solo_button)

	_host_button = _button("استضافة غرفة")
	_host_button.pressed.connect(_on_host)
	box.add_child(_host_button)

	var join_row := HBoxContainer.new()
	join_row.alignment = BoxContainer.ALIGNMENT_CENTER
	join_row.add_theme_constant_override("separation", 12)
	box.add_child(join_row)

	_code_input = LineEdit.new()
	_code_input.placeholder_text = "أدخل الكود"
	_code_input.max_length = 6
	_code_input.custom_minimum_size = Vector2(268, 76)
	_code_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_input.text_direction = Control.TEXT_DIRECTION_LTR
	_code_input.add_theme_font_size_override("font_size", 30)
	if _font != null:
		_code_input.add_theme_font_override("font", _font)
	var field := StyleBoxFlat.new()
	field.bg_color = FIELD_BG
	field.set_corner_radius_all(12)
	field.border_color = FIELD_BORDER
	field.set_border_width_all(2)
	field.content_margin_left = 14
	field.content_margin_right = 14
	field.content_margin_top = 8
	field.content_margin_bottom = 8
	_code_input.add_theme_stylebox_override("normal", field)
	var field_focus: StyleBoxFlat = field.duplicate()
	field_focus.border_color = FIELD_FOCUS
	field_focus.bg_color = Color(0.12, 0.14, 0.13)
	_code_input.add_theme_stylebox_override("focus", field_focus)
	_code_input.add_theme_color_override("font_color", TEXT)
	_code_input.add_theme_color_override("font_placeholder_color", Color(0.56, 0.59, 0.58))
	_code_input.add_theme_color_override("caret_color", ACCENT)
	join_row.add_child(_code_input)

	_join_button = _button("دخول")
	_join_button.custom_minimum_size = Vector2(200, 76)
	_join_button.pressed.connect(_on_join)
	join_row.add_child(_join_button)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 12)
	box.add_child(gap)

	_code_label = _label("", 26, ACCENT)
	box.add_child(_code_label)

	_status = _label("", 24, TEXT_DIM)
	box.add_child(_status)

	_hint = _label("", 19, Color(0.55, 0.62, 0.72))
	box.add_child(_hint)

	# Build version, small, out of the way at the bottom of the screen.
	var version_text := "v%s" % str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
	var version := _label(version_text, 18, Color(0.42, 0.45, 0.44))
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	version.offset_top = -74.0
	version.offset_bottom = -38.0
	add_child(version)


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if _font != null:
		label.add_theme_font_override("font", _font)
	return label


func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(520, 96)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 34)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", TEXT)
	button.add_theme_color_override("font_pressed_color", TEXT)
	button.add_theme_color_override("font_disabled_color", Color(0.55, 0.57, 0.56))
	if _font != null:
		button.add_theme_font_override("font", _font)
	button.add_theme_stylebox_override("normal", _button_style(BTN_BG))
	button.add_theme_stylebox_override("hover", _button_style(BTN_BG_HOVER))
	button.add_theme_stylebox_override("pressed", _button_style(BTN_BG_PRESSED))
	button.add_theme_stylebox_override("disabled", _button_style(Color(0.13, 0.15, 0.15)))
	return button


func _button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(16)
	style.border_color = BTN_BORDER
	style.set_border_width_all(1)
	return style


func _set_busy(on: bool, message := "") -> void:
	_busy = on
	_solo_button.disabled = on
	_host_button.disabled = on
	_join_button.disabled = on
	_status.text = message


func _on_solo() -> void:
	_clear_reconnect()
	Net.close()
	get_tree().change_scene_to_file(MAIN_SCENE)


func _on_host() -> void:
	if _busy:
		return
	_hint.text = ""
	# The host owns the room: a host that drops cannot resume it, so no retry here.
	_clear_reconnect()
	_set_busy(true, "جاري إنشاء الغرفة…")
	Net.create_room("مضيف")


func _on_join() -> void:
	if _busy:
		return
	var code := _code_input.text.strip_edges().to_upper()
	if code.length() != 6:
		_status.text = "الكود ٦ أحرف"
		return
	_hint.text = ""
	_remember(code, "لاعب")
	_set_busy(true, "جاري الاتصال…")
	Net.join_room(code, "لاعب")


func show_room_code(code: String) -> void:
	_code_label.text = "كود الغرفة: %s" % code
	_set_busy(false, "انتظر صاحبك يدخل بنفس الكود")


func _remember(code: String, display_name: String) -> void:
	_reconnect_code = code
	_reconnect_name = display_name
	_reconnect_until = Time.get_ticks_msec() + RECONNECT_WINDOW_MS
	_reconnect_attempts = 0


func _clear_reconnect() -> void:
	_reconnect_code = ""
	_reconnect_attempts = 0
	_reconnect_until = 0


func _on_welcomed(data: Dictionary) -> void:
	if Net.is_host:
		show_room_code(Net.room_code)
		await get_tree().create_timer(1.5).timeout
	_clear_reconnect()
	_enter_game()


func _enter_game() -> void:
	if not is_inside_tree():
		return
	get_tree().change_scene_to_file(MAIN_SCENE)


func _on_net_error(code: String, message: String) -> void:
	if code == "version":
		# The server refused this build's protocol: say so and where to get the new one.
		_clear_reconnect()
		_set_busy(false, "نسختك قديمة — حدّث اللعبة")
		_hint.text = "النسخة الجديدة: github.com/vvgvmohahadbbb-cell/ramad/releases"
		return
	if not _busy:
		return
	_clear_reconnect()
	_set_busy(false, "%s (%s)" % [message if message != "" else "خطأ", code])


func _on_disconnected() -> void:
	if not _busy:
		return
	if _reconnect_code == "" or Time.get_ticks_msec() > _reconnect_until:
		_set_busy(false, "انقطع الاتصال — تحقّق من الإنترنت")
		_clear_reconnect()
		return
	_retry_connect()


## Retry the same room inside the 30 second window. Every attempt is a fresh
## socket to the same room code, so the server treats it as a normal join.
func _retry_connect() -> void:
	if _reconnecting:
		return
	_reconnecting = true
	while is_inside_tree() and _busy and Time.get_ticks_msec() < _reconnect_until:
		await get_tree().create_timer(RECONNECT_DELAY_S).timeout
		if not is_inside_tree() or not _busy:
			break
		if Time.get_ticks_msec() >= _reconnect_until:
			break
		_reconnect_attempts += 1
		_status.text = "انقطع الاتصال — إعادة المحاولة (%d)" % _reconnect_attempts
		Net.join_room(_reconnect_code, _reconnect_name)
		await get_tree().create_timer(RECONNECT_DELAY_S).timeout
		if Net.socket != null:
			break
	_reconnecting = false
	if _busy and Time.get_ticks_msec() >= _reconnect_until:
		_set_busy(false, "تعذّر الاتصال — تحقّق من الإنترنت")
		_clear_reconnect()
