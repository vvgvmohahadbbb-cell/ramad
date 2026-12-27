extends CanvasLayer

## Phase 2 HUD: health with a real fill and colour ramp, ammo and kill readouts
## with captions, crosshair, hit flash, and a centred game-over panel that hides
## the HUD while it is up.

const FONT_PATH := "res://assets/fonts/NotoNaskhArabic.ttf"

var _font: Font
var _hud_root: Control
var _health_bar: ProgressBar
var _health_fill: StyleBoxFlat
var _health_label: Label
var _ammo_label: Label
var _kills_label: Label
var _wave_label: Label
var _crosshair: Control
var _hit_marker: ColorRect
var _game_over: Control
var _game_over_score: Label
var _hit_timer := 0.0


func _ready() -> void:
	layer = 2
	if ResourceLoader.exists(FONT_PATH):
		_font = load(FONT_PATH)
	_build()


func _build() -> void:
	_hud_root = Control.new()
	_hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_root)

	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.55)
	bg.corner_radius_top_left = 8
	bg.corner_radius_top_right = 8
	bg.corner_radius_bottom_left = 8
	bg.corner_radius_bottom_right = 8
	_health_fill = StyleBoxFlat.new()
	_health_fill.bg_color = Color(0.30, 0.72, 0.35)
	_health_fill.corner_radius_top_left = 8
	_health_fill.corner_radius_top_right = 8
	_health_fill.corner_radius_bottom_left = 8
	_health_fill.corner_radius_bottom_right = 8

	_health_bar = ProgressBar.new()
	_health_bar.max_value = 100.0
	_health_bar.value = 100.0
	_health_bar.show_percentage = false
	_health_bar.position = Vector2(28, 30)
	_health_bar.size = Vector2(300, 30)
	_health_bar.add_theme_stylebox_override("background", bg)
	_health_bar.add_theme_stylebox_override("fill", _health_fill)
	_hud_root.add_child(_health_bar)

	_health_label = _make_label("100", 20, Color(0.95, 0.95, 0.92))
	_health_label.position = Vector2(340, 32)
	_hud_root.add_child(_health_label)

	var ammo_caption := _make_label("الذخيرة", 18, Color(0.62, 0.66, 0.70))
	ammo_caption.position = Vector2(28, 70)
	_hud_root.add_child(ammo_caption)

	_ammo_label = _make_label("12 / 12", 34, Color(0.95, 0.93, 0.88))
	_ammo_label.position = Vector2(110, 62)
	_hud_root.add_child(_ammo_label)

	var kills_caption := _make_label("القتلى", 18, Color(0.62, 0.66, 0.70))
	kills_caption.position = Vector2(28, 112)
	_hud_root.add_child(kills_caption)

	_kills_label = _make_label("0", 30, Color(0.85, 0.55, 0.30))
	_kills_label.position = Vector2(110, 104)
	_hud_root.add_child(_kills_label)

	_wave_label = _make_label("الموجة 1", 26, Color(0.92, 0.90, 0.84))
	_wave_label.position = Vector2(560, 34)
	_hud_root.add_child(_wave_label)

	_crosshair = Control.new()
	_crosshair.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.draw.connect(_draw_crosshair)
	_hud_root.add_child(_crosshair)

	_hit_marker = ColorRect.new()
	_hit_marker.color = Color(1.0, 0.35, 0.25, 0.0)
	_hit_marker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hit_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_hit_marker)

	_build_game_over()


func _build_game_over() -> void:
	_game_over = Control.new()
	_game_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_game_over.visible = false
	add_child(_game_over)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.03, 0.86)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_game_over.add_child(dim)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.10, 0.11, 0.13, 0.98)
	panel_style.border_color = Color(0.72, 0.26, 0.16)
	panel_style.set_border_width_all(3)
	panel_style.set_corner_radius_all(18)
	panel_style.set_content_margin_all(38)
	panel.add_theme_stylebox_override("panel", panel_style)
	_game_over.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(box)

	var title := _make_label("انتهت اللعبة", 52, Color(0.95, 0.93, 0.88))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	_game_over_score = _make_label("عدد القتلى: 0", 30, Color(0.85, 0.55, 0.30))
	_game_over_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_game_over_score)

	var button := Button.new()
	button.text = "من جديد"
	button.custom_minimum_size = Vector2(300, 84)
	button.add_theme_font_size_override("font_size", 32)
	if _font != null:
		button.add_theme_font_override("font", _font)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.72, 0.26, 0.16)
	normal.set_corner_radius_all(16)
	button.add_theme_stylebox_override("normal", normal)
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = Color(0.86, 0.35, 0.21)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.pressed.connect(func() -> void:
		get_tree().reload_current_scene()
	)
	box.add_child(button)

	panel.set_anchors_preset(Control.PRESET_CENTER)
	await get_tree().process_frame
	panel.position = (get_viewport().get_visible_rect().size - panel.size) * 0.5


func _make_label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	if _font != null:
		label.add_theme_font_override("font", _font)
	return label


func _draw_crosshair() -> void:
	var center := _crosshair.size * 0.5
	var color := Color(1, 1, 1, 0.8)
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
	_health_label.text = str(int(round(current)))
	var ratio := current / maxf(1.0, maximum)
	if ratio > 0.6:
		_health_fill.bg_color = Color(0.30, 0.72, 0.35)
	elif ratio > 0.3:
		_health_fill.bg_color = Color(0.85, 0.72, 0.25)
	else:
		_health_fill.bg_color = Color(0.82, 0.26, 0.20)


func set_ammo(in_mag: int, mag_size: int) -> void:
	_ammo_label.text = "%d / %d" % [in_mag, mag_size]


func set_wave(index: int) -> void:
	if _wave_label != null:
		_wave_label.text = "الموجة %d" % index


func set_kills(kills: int) -> void:
	_kills_label.text = str(kills)


func flash_hit() -> void:
	_hit_timer = 0.12
	_hit_marker.color.a = 0.35


func show_message(text: String) -> void:
	var label := _make_label(text, 44, Color(0.95, 0.85, 0.55))
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(-200, 120)
	label.custom_minimum_size = Vector2(400, 0)
	add_child(label)
	await get_tree().create_timer(3.0).timeout
	if is_instance_valid(label):
		label.queue_free()


func show_game_over(kills: int) -> void:
	_game_over_score.text = "عدد القتلى: %d" % kills
	_game_over.visible = true
	_hud_root.visible = false
