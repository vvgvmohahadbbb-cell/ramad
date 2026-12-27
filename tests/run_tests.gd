extends SceneTree

## Headless test runner. Run with:
##   godot --headless --path . --script res://tests/run_tests.gd
## Exit code 0 = all checks passed, 1 = at least one failed.

var _checks := 0
var _failures := 0


func _init() -> void:
	print("RAMAD test run")
	_test_project()
	_test_boot_scene()
	_test_font()
	_test_export_preset()
	_test_text_shaping()
	print("")
	if _failures == 0:
		print("ALL TESTS PASSED (%d checks)" % _checks)
		quit(0)
	else:
		printerr("TESTS FAILED: %d of %d checks" % [_failures, _checks])
		quit(1)


func _ok(condition: bool, what: String) -> void:
	_checks += 1
	if condition:
		print("  ok    ", what)
	else:
		_failures += 1
		printerr("  FAIL  ", what)


func _test_project() -> void:
	_ok(str(ProjectSettings.get_setting("application/config/name", "")) == "RAMAD", "project name is RAMAD")
	var main_scene := str(ProjectSettings.get_setting("application/run/main_scene", ""))
	_ok(main_scene != "" and ResourceLoader.exists(main_scene), "main scene exists (%s)" % main_scene)
	var renderer := str(ProjectSettings.get_setting("rendering/renderer/rendering_method", ""))
	_ok(renderer == "gl_compatibility", "renderer is gl_compatibility (low-end GPU target)")
	var f := FileAccess.open(ProjectSettings.globalize_path("res://VERSION"), FileAccess.READ)
	var file_version := f.get_as_text().strip_edges() if f != null else ""
	if f != null:
		f.close()
	var project_version := str(ProjectSettings.get_setting("application/config/version", ""))
	_ok(file_version != "" and file_version == project_version,
		"on-screen version (%s) matches VERSION file (%s)" % [project_version, file_version])


func _test_boot_scene() -> void:
	var packed := load("res://src/ui/boot.tscn") as PackedScene
	_ok(packed != null, "boot scene loads")
	if packed == null:
		return
	var node := packed.instantiate()
	_ok(node != null, "boot scene instantiates")
	if node != null:
		node.free()


func _test_font() -> void:
	_ok(ResourceLoader.exists("res://assets/fonts/NotoNaskhArabic.ttf"), "Arabic font is present")
	var font := load("res://assets/fonts/NotoNaskhArabic.ttf") as Font
	_ok(font != null, "Arabic font loads")
	if font != null:
		_ok(font.has_char("ر".unicode_at(0)), "font has Arabic glyph ر")
		_ok(font.has_char("د".unicode_at(0)), "font has Arabic glyph د")


func _test_text_shaping() -> void:
	# Arabic needs the Advanced text server (HarfBuzz shaping + bidi). The
	# Fallback server would render the word reversed and disconnected.
	var ts := TextServerManager.get_primary_interface()
	_ok(ts != null, "a text server is active")
	if ts != null:
		_ok(ts.get_name().contains("HarfBuzz") or ts.get_name().contains("ICU"), "primary text server does bidi + shaping (%s)" % ts.get_name())
	var title := "رَماد"
	var expected := [0x631, 0x64e, 0x645, 0x627, 0x62f]
	var ok_codes := true
	for i in expected.size():
		if title.unicode_at(i) != expected[i]:
			ok_codes = false
	_ok(ok_codes, "title string is the expected codepoint sequence (reh, fatha, meem, alef, dal)")


func _test_export_preset() -> void:
	var cfg_path := ProjectSettings.globalize_path("res://export_presets.cfg")
	var f := FileAccess.open(cfg_path, FileAccess.READ)
	_ok(f != null, "export_presets.cfg exists")
	if f == null:
		return
	var text := f.get_as_text()
	f.close()
	_ok(text.contains('platform="Android"'), "Android export preset present")
	_ok(text.contains("com.vvgvmohahadbbb.ramad"), "Android package name set")
	_ok(text.contains("architectures/arm64-v8a=true"), "arm64 architecture enabled")
