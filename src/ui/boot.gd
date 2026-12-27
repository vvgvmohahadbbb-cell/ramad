extends Control

## Phase 1 boot screen.
##
## Its only job is to prove that the project boots on a real Android device,
## that the version string is wired through, and that Arabic text renders with
## the bundled font (the default Godot font has no Arabic glyphs).
## Phase 2 replaces this scene with the main menu.

const GAME_NAME_AR := "رَماد"
const GAME_NAME_EN := "RAMAD"
const FONT_PATH := "res://assets/fonts/NotoNaskhArabic.ttf"

var _fps_label: Label
var _elapsed := 0.0


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.043, 0.051, 0.063)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var font: Font = null
	if ResourceLoader.exists(FONT_PATH):
		font = load(FONT_PATH)

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	add_child(box)

	var title := Label.new()
	title.text = GAME_NAME_AR
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 84)
	title.add_theme_color_override("font_color", Color(0.94, 0.93, 0.90))
	if font != null:
		title.add_theme_font_override("font", font)
	box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = GAME_NAME_EN
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 28)
	subtitle.add_theme_color_override("font_color", Color(0.79, 0.42, 0.19))
	box.add_child(subtitle)

	var version := Label.new()
	version.text = "v%s — build pipeline OK" % str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	version.add_theme_font_size_override("font_size", 18)
	version.add_theme_color_override("font_color", Color(0.55, 0.58, 0.62))
	box.add_child(version)

	_fps_label = Label.new()
	_fps_label.text = "—"
	_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fps_label.add_theme_font_size_override("font_size", 16)
	_fps_label.add_theme_color_override("font_color", Color(0.45, 0.48, 0.52))
	box.add_child(_fps_label)

	print("[boot] RAMAD ", version.text, " — ", OS.get_name(), " ", OS.get_model_name())


func _process(delta: float) -> void:
	_elapsed += delta
	if _fps_label != null and _elapsed >= 0.5:
		_elapsed = 0.0
		_fps_label.text = "%d fps" % Engine.get_frames_per_second()
