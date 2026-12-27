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
	_test_zombie_types()
	_test_wave_director()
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


## Phase 4: the eight archetypes must be eight different silhouettes, not one
## body recoloured. Height and width come from the built meshes, so this catches
## a type that quietly reuses another type's body.
func _test_zombie_types() -> void:
	var types = load("res://src/enemies/zombie_types.gd")
	var ids: Array = types.TYPES.keys()
	_ok(ids.size() == 8, "eight zombie archetypes are defined")
	var shapes := {}
	var unique := {}
	for id in ids:
		var host := Node3D.new()
		types.build(host, String(id))
		var box := _bounds(host)
		shapes[String(id)] = box
		host.free()
		# How tall the body stands above the feet, and how wide it is: the two
		# numbers the eye uses at 10 m.
		var key := "%.2f x %.2f" % [box.position.y + box.size.y, box.size.x]
		unique[key] = true
	_ok(unique.size() == ids.size(), "every archetype has a distinct height x width (%d of %d)" % [unique.size(), ids.size()])
	var walker: AABB = shapes["walker"]
	var crawler: AABB = shapes["crawler"]
	var walker_top: float = walker.position.y + walker.size.y
	var crawler_top: float = crawler.position.y + crawler.size.y
	_ok(crawler_top < walker_top * 0.75, "the crawler stands visibly lower than a walker")
	var brute: AABB = shapes["brute"]
	_ok(brute.size.x > walker.size.x * 1.6, "the brute is visibly wider than a walker")
	var screamer: AABB = shapes["screamer"]
	_ok(screamer.position.y + screamer.size.y > walker_top, "the screamer is taller than a walker")
	var bloater: AABB = shapes["bloater"]
	_ok(bloater.size.x > walker.size.x * 1.8, "the bloater is much wider than a walker")


func _bounds(node: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for child in node.get_children():
		if child is MeshInstance3D:
			var box: AABB = child.transform * (child as MeshInstance3D).get_aabb()
			result = box if first else result.merge(box)
			first = false
		var nested := _bounds(child)
		if nested.size != Vector3.ZERO:
			result = nested if first else result.merge(nested)
			first = false
	return result


## Phase 4 wave director: the shape of the difficulty curve, checked without a scene.
func _test_wave_director() -> void:
	var waves = load("res://src/world/wave_director.gd")
	_ok(waves.count_for(1) == 4 and waves.count_for(3) == 8, "wave size grows with the wave number")
	_ok(waves.concurrent_for(1) <= 5, "an early wave never puts the whole wave on screen at once")
	_ok(waves.concurrent_for(20) == 8, "concurrent walkers are capped at 8 (weak-phone target)")
	var first: Dictionary = waves.mix_for(1)
	_ok(not first.has("brute") and not first.has("bloater") and not first.has("crawler"),
		"wave 1 sends only the simple archetypes")
	var late: Dictionary = waves.mix_for(6)
	var all_eight := true
	for id in load("res://src/enemies/zombie_types.gd").TYPES.keys():
		if not late.has(String(id)):
			all_eight = false
	_ok(all_eight, "by wave 6 every archetype is in the mix")
	var d = waves.new()
	d.begin()
	var spawned := 0
	for i in 400:
		if String(d.tick(0.5, spawned)) != "":
			spawned += 1
	_ok(spawned == waves.count_for(1), "the director hands out exactly one wave's worth of walkers")
	d.free()
