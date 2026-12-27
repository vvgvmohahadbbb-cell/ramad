extends Node3D

## Data-driven hitscan weapon. Phase 2 ships the pistol; Phase 4 adds the rest
## by dropping more JSON files into data/weapons/.

signal fired(hit: bool)
signal ammo_changed(in_mag: int, mag_size: int)
signal reload_started(duration: float)

var data: Dictionary = {}
var in_mag := 0
var _cooldown := 0.0
var _reloading := 0.0
var _reload_total := 0.0
var owner_player: Node3D = null


func load_weapon(id: String) -> void:
	var path := "res://data/weapons/%s.json" % id
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("weapon data missing: " + path)
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("weapon data invalid: " + path)
		return
	data = parsed
	in_mag = int(data.get("mag_size", 12))
	ammo_changed.emit(in_mag, int(data.get("mag_size", 12)))


func can_fire() -> bool:
	return _cooldown <= 0.0 and _reloading <= 0.0 and in_mag > 0 and not data.is_empty()


func fire() -> bool:
	if not can_fire():
		if in_mag <= 0 and _reloading <= 0.0:
			start_reload()
		return false
	in_mag -= 1
	_cooldown = float(data.get("fire_rate", 0.3))
	var hit := _do_hitscan()
	ammo_changed.emit(in_mag, int(data.get("mag_size", 12)))
	fired.emit(hit)
	return true


func start_reload() -> void:
	if _reloading > 0.0 or data.is_empty():
		return
	_reload_total = float(data.get("reload_time", 1.2))
	_reloading = _reload_total
	reload_started.emit(_reload_total)


func reload_progress() -> float:
	if _reload_total <= 0.0:
		return 0.0
	return 1.0 - (_reloading / _reload_total)


func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown -= delta
	if _reloading > 0.0:
		_reloading -= delta
		if _reloading <= 0.0:
			_reloading = 0.0
			in_mag = int(data.get("mag_size", 12))
			ammo_changed.emit(in_mag, int(data.get("mag_size", 12)))


func _do_hitscan() -> bool:
	if owner_player == null:
		return false
	var cam: Camera3D = owner_player.get_node_or_null("Camera3D")
	if cam == null:
		return false
	var space := get_world_3d().direct_space_state
	var from := cam.global_position
	var dir := -cam.global_transform.basis.z
	var spread := deg_to_rad(float(data.get("spread_deg", 1.0)))
	dir = dir.rotated(cam.global_transform.basis.y, randf_range(-spread, spread))
	dir = dir.rotated(cam.global_transform.basis.x, randf_range(-spread, spread))
	var to := from + dir * float(data.get("range", 80.0))
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = false
	query.exclude = [owner_player.get_rid()]
	var result := space.intersect_ray(query)
	Game.shots_fired += 1
	if result.is_empty():
		return false
	var collider = result.get("collider")
	if collider != null and collider.has_method("take_damage"):
		collider.take_damage(float(data.get("damage", 30.0)), String(data.get("damage_type", "physical")), result.get("position"))
		Game.shots_hit += 1
		return true
	return false
