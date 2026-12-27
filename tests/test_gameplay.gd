extends Node

## Automated gameplay round: a walker spawns, chases, dies to pistol fire,
## the pistol reloads, and the player dies at 0 HP and can restart.
## Run: godot --headless --path . res://tests/test_gameplay.tscn
## Exit code 0 = all checks passed.

var checks := 0
var failures := 0
var main: Node = null
var player: Node = null


func _ready() -> void:
	await _run()
	print("")
	if failures == 0:
		print("GAMEPLAY TESTS PASSED (%d checks)" % checks)
		get_tree().quit(0)
	else:
		printerr("GAMEPLAY TESTS FAILED: %d of %d" % [failures, checks])
		get_tree().quit(1)


func _ok(condition: bool, what: String) -> void:
	checks += 1
	if condition:
		print("  ok    ", what)
	else:
		failures += 1
		printerr("  FAIL  ", what)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _zombies() -> Array:
	var found := []
	for child in main.get_children():
		if child.name.begins_with("Zombie") and not child.is_queued_for_deletion():
			found.append(child)
	return found


func _run() -> void:
	print("RAMAD gameplay test")
	var packed := load("res://src/main.tscn") as PackedScene
	_ok(packed != null, "main scene loads")
	if packed == null:
		return
	main = packed.instantiate()
	add_child(main)
	await _frames(5)
	player = main.get("player")
	_ok(player != null, "player exists")
	if player == null:
		return
	_ok(player.health == player.max_health, "player starts at full health")

	main.call("_spawn_zombie")
	await _frames(3)
	var zombies := _zombies()
	_ok(zombies.size() >= 1, "a walker spawned")
	if zombies.is_empty():
		return
	var zombie: Node3D = zombies[0]

	# Chase: put the walker 12 m in front and let it run.
	var forward: Vector3 = -player.global_transform.basis.z
	zombie.global_position = player.global_position + forward * 12.0
	await _frames(3)
	var before: float = zombie.global_position.distance_to(player.global_position)
	await _frames(40)
	var after: float = zombie.global_position.distance_to(player.global_position)
	_ok(after < before - 0.5, "walker closes distance (%.1f m -> %.1f m)" % [before, after])

	# The walker hurts the player when it reaches him.
	zombie.global_position = player.global_position + forward * 1.2
	await _frames(30)
	_ok(player.health < player.max_health, "walker damages the player in melee")

	# Pistol: aim at the walker and fire until it dies.
	var kills_before: int = main.get("kills")
	for shot in 8:
		if not is_instance_valid(zombie):
			break
		zombie.global_position = player.global_position + forward * 5.0
		player.call("fire")
		await _frames(20)
	_ok(not is_instance_valid(zombie), "pistol kills the walker")
	_ok(int(main.get("kills")) > kills_before, "kill counter increased")

	# Reload refills the magazine.
	var weapon: Node = player.get("weapon")
	weapon.set("in_mag", 1)
	player.call("reload")
	await _frames(90)
	_ok(int(weapon.get("in_mag")) == int(weapon.get("data").get("mag_size", 12)), "reload refills the magazine")

	# Death and game over.
	player.call("take_damage", 999.0, "physical", Vector3.ZERO)
	await _frames(3)
	_ok(bool(player.get("dead")), "player dies at 0 HP")
	var hud: Node = main.get("hud")
	_ok(bool(hud.get("_game_over").visible), "game over panel is shown")
	_ok(not bool(hud.get("_hud_root").visible), "HUD is hidden behind the game over panel")

	# Restart: a fresh scene starts healthy.
	var fresh := packed.instantiate()
	add_child(fresh)
	await _frames(3)
	var fresh_player: Node = fresh.get("player")
	_ok(fresh_player != null and float(fresh_player.get("health")) == float(fresh_player.get("max_health")), "restart starts a healthy player")
	_ok(int(fresh.get("kills")) == 0, "restart resets the kill counter")
