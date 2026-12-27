extends CanvasLayer

## Touch controls: left joystick for movement, right half for looking, and
## buttons under the right thumb. Mouse works too (touch is emulated from the
## mouse in project settings), which is how it is tested on a desktop.

signal fire_requested
signal reload_requested

const JOY_RADIUS := 130.0

var move_input := Vector2.ZERO
var sprinting := false

var _look_delta := Vector2.ZERO
var _jump_queued := false
var _joy_index := -1
var _joy_origin := Vector2.ZERO
var _joy_knob: Control
var _look_index := -1
var _look_last := Vector2.ZERO
var _button_rects: Array[Rect2] = []


func _ready() -> void:
	layer = 3
	_build()


func _build() -> void:
	var base: Control = load("res://src/ui/circle.gd").new()
	base.radius = JOY_RADIUS
	base.color = Color(1, 1, 1, 0.06)
	base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	base.position = Vector2(40, -JOY_RADIUS * 2.0 - 40)
	base.name = "JoystickBase"
	add_child(base)
	_joy_origin = Vector2(40 + JOY_RADIUS, base.position.y + JOY_RADIUS)

	var knob: Control = load("res://src/ui/circle.gd").new()
	knob.radius = 38.0
	knob.color = Color(1, 1, 1, 0.22)
	add_child(knob)
	_joy_knob = knob
	_joy_knob.position = _joy_origin - Vector2(knob.radius, knob.radius)

	var fire := _make_button("إطلاق", Vector2(-230, -200), Vector2(170, 170), Color(0.72, 0.26, 0.16, 0.75))
	fire.pressed.connect(func() -> void: fire_requested.emit())
	var reload := _make_button("تلقيم", Vector2(-250, -390), Vector2(130, 96), Color(0.25, 0.25, 0.30, 0.7))
	reload.pressed.connect(func() -> void: reload_requested.emit())
	var jump := _make_button("قفز", Vector2(-600, -170), Vector2(120, 120), Color(0.22, 0.22, 0.26, 0.7))
	jump.pressed.connect(func() -> void: _jump_queued = true)
	var sprint := _make_button("جري", Vector2(-600, -320), Vector2(120, 96), Color(0.22, 0.22, 0.26, 0.7))
	sprint.button_pressed = false
	sprint.toggle_mode = true
	sprint.toggled.connect(func(on: bool) -> void: sprinting = on)


func _make_button(text: String, offset: Vector2, size: Vector2, color: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	button.position = offset
	button.size = size
	button.custom_minimum_size = size
	var font: Font = null
	if ResourceLoader.exists("res://assets/fonts/NotoNaskhArabic.ttf"):
		font = load("res://assets/fonts/NotoNaskhArabic.ttf")
		button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", 30)
	var normal := StyleBoxFlat.new()
	normal.bg_color = color
	normal.corner_radius_top_left = 18
	normal.corner_radius_top_right = 18
	normal.corner_radius_bottom_left = 18
	normal.corner_radius_bottom_right = 18
	button.add_theme_stylebox_override("normal", normal)
	var pressed_box: StyleBoxFlat = normal.duplicate()
	pressed_box.bg_color = Color(color.r, color.g, color.b, minf(1.0, color.a + 0.2))
	button.add_theme_stylebox_override("pressed", pressed_box)
	add_child(button)
	_button_rects.append(Rect2(offset + Vector2(1920, 1080), size))
	return button


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		var pos := touch_event.position
		if touch_event.pressed:
			if _is_over_button(pos):
				return
			if _joy_index == -1 and pos.x < get_viewport().get_visible_rect().size.x * 0.45:
				_joy_index = touch_event.index
				_joy_origin = pos
			elif _look_index == -1:
				_look_index = touch_event.index
				_look_last = pos
		else:
			if touch_event.index == _joy_index:
				_joy_index = -1
				move_input = Vector2.ZERO
				_joy_knob.position = _joy_origin - Vector2(38, 38)
			elif touch_event.index == _look_index:
				_look_index = -1
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _joy_index:
			var offset := drag.position - _joy_origin
			if offset.length() > JOY_RADIUS:
				offset = offset.normalized() * JOY_RADIUS
			move_input = offset / JOY_RADIUS
			_joy_knob.position = _joy_origin + offset - Vector2(38, 38)
		elif drag.index == _look_index:
			_look_delta += drag.position - _look_last
			_look_last = drag.position


func _is_over_button(pos: Vector2) -> bool:
	var screen := get_viewport().get_visible_rect().size
	for rect in _button_rects:
		var local := Rect2(rect.position - Vector2(screen.x - 1920.0 if screen.x < 1920.0 else 0.0, 0), rect.size)
		if local.has_point(pos):
			return true
	return false


func consume_move() -> Vector2:
	return move_input


func consume_look() -> Vector2:
	var delta := _look_delta
	_look_delta = Vector2.ZERO
	return delta


func consume_jump() -> bool:
	var jump := _jump_queued
	_jump_queued = false
	return jump
