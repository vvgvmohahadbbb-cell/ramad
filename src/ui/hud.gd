extends CanvasLayer

## Phase 2 HUD: health, ammo, kills, crosshair, hit marker, game over panel.
## Arabic labels use the bundled Naskh font.

const FONT_PATH := "res://assets/fonts/NotoNaskhArabic.ttf"

var _font: Font
var _health_bar: ProgressBar
var _ammo_label: Label
var _kills_label: Label
var _crosshair: Control
var _hit_marker: ColorRect
var _game_over: Control
var _game_over_title: Label
var _game_over_button: Button
var _hit_timer := 0.0


func _ready() -> void:
	layer = 2
	if ResourceLoader.exists(FONT_PATH):
		_font = load(FONT_PATH)
	_build()


func _build() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_health_bar = ProgressBar.new()
	_health_bar.max_value = 100.0
	_health_bar.value = 100.0
	_health_bar.show_percentage = false
	_health_bar.position = Vector2(28, 28)
	_health_bar.size = Vector2(280, 26)
	root.add_child(_health_bar)

	_ammo_label = _make_label("12 / 12", 30, Color(0.95, 0.93, 0.88))
	_ammo_label.position = Vector2(28, 62)
	root.add_child(_ammo_label)

	_kills_label = _make_label("0", 26, Color(0.85, 0.55, 0.30))
	_kills_label.position = Vector2(28, 100)
	root.add_child(_kills_label)

	_crosshair = Control.new()
	_crosshair.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.draw.connect(_draw_crosshair)
	root.add_child(_crosshair)

	_hit_marker = ColorRect.new()
	_hit_marker.color = Color(1.0, 0.35, 0.25, 0.0)
	_hit_marker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hit_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_hit_marker)

	_game_over = ColorRect.new()
	_game_over.color = Color(0.03, 0.03, 0.04, 0.82)
	_game_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_game_over.visible = false
	root.add_child(_game_over)

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 22)
	_game_over.add_child(box)

	_game_over_title = _make_label("انتهت اللعبة", 64, Color(0.92, 0.90, 0.86))
	_game_over_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_game_over_title)

	_game_over_button = Button.new()
	_game_over_button.text = "من جديد"
	_game_over_button.custom_minimum_size = Vector2(320, 96)
	_game_over_button.add_theme_font_size_override("font_size", 34)
	if _font != null:
		_game_over_button.add_theme_font_override("font", _font)
	_game_over_button.pressed.connect(func() -> void:
		get_tree().reload_current_scene()
	)
	box.add_child(_game_over_button)


func _make_label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	if _font != null:
		label.add_theme_font_override("font", _font)
	return label


func _draw_crosshair() -> void:
	var center := _crosshair.size * 0.5
	var color := Color(1, 1, 1, 0.75)
	var gap := 9.0
	var length := 12.0
	_crosshair.draw_line(center + Vector2(-gap - length, 0), center + Vector2(-gap, 0), color, 2.0)
	_crosshair.draw_line(center + Vector2(gap, 0), center + Vector2(gap + length, 0), color, 2.0)
	_crosshair.draw_line(center + Vector2(0, -gap - length), center + Vector2(0, -gap), color, 2.0)
	_crosshair.draw_line(center + Vector2(0, gap), center + Vector2(0, gap + length), color, 2.0)


func _process(delta: float) -> void:
	if _hit_timer > 0.0:
		_hit_timer -= delta
		_hit_marker.color.a = maxf(0.0, _hit_timer / 0.12) * 0.35


func set_health(current: float, maximum: float) -> void:
	_health_bar.max_value = maximum
	_health_bar.value = current


func set_ammo(in_mag: int, mag_size: int) -> void:
	_ammo_label.text = "%d / %d" % [in_mag, mag_size]


func set_kills(kills: int) -> void:
	_kills_label.text = str(kills)


func flash_hit() -> void:
	_hit_timer = 0.12
	_hit_marker.color.a = 0.35


func show_game_over(kills: int) -> void:
	_game_over_title.text = "انتهت اللعبة — %d" % kills
	_game_over.visible = true
