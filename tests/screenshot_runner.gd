extends Node

## Renders a scene to a PNG with the real autoloads present (a --script
## SceneTree does not create autoloads, so scenes that use Game would fail).
## Usage:
##   xvfb-run -a godot --path . --rendering-driver opengl3 res://tests/screenshot_runner.tscn -- <scene> <out.png> [frames]

var _target: String = "res://src/main.tscn"
var _out: String = "/tmp/shot.png"
var _wait_frames := 30
var _frames := 0
var _scenario := ""
var _applied := false
var _room := ""
var _main: Node = null
var player: Node = null


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_target = args[0]
	if args.size() > 1:
		_out = args[1]
	if args.size() > 2:
		_wait_frames = int(args[2])
	if args.size() > 3:
		_scenario = args[3]
	if args.size() > 4:
		_room = args[4]
	var packed := load(_target) as PackedScene
	if packed == null:
		printerr("cannot load scene: ", _target)
		get_tree().quit(1)
		return
	if _room != "":
		# Join the room first so main's _ready sees Net.room_code and enables netplay.
		Net.welcomed.connect(_on_net_welcomed)
		Net.join_room(_room, "guest")
		return
	_main = packed.instantiate()
	add_child(_main)


func _on_net_welcomed(_data: Dictionary) -> void:
	var packed := load(_target) as PackedScene
	_main = packed.instantiate()
	add_child(_main)


func _process(_delta: float) -> void:
	_frames += 1
	if _scenario != "" and not _applied and _main != null and _frames >= 3:
		_applied = true
		_apply_scenario()
	if _scenario == "shoot" and _frames == _wait_frames - 2 and player != null:
		player.call("fire")
	if _frames < _wait_frames:
		return
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png(_out)
	print("screenshot saved: ", _out, " err=", err, " size=", image.get_size())
	get_tree().quit(0 if err == OK else 1)


func _apply_scenario() -> void:
	if _main == null:
		return
	if _scenario == "lobby_code":
		_main.call("show_room_code", "K7M2QX")
		return
	player = _main.get("player")
	if player == null:
		return
	match _scenario:
		"zombie", "shoot":
			var zombie: Node3D = null
			for child in _main.get_children():
				if child.name.begins_with("Zombie"):
					zombie = child
					break
			if zombie == null:
				_main.call("_spawn_zombie")
				for child in _main.get_children():
					if child.name.begins_with("Zombie"):
						zombie = child
						break
			if zombie != null:
				var forward: Vector3 = -player.global_transform.basis.z
				zombie.global_position = player.global_position + forward * 7.0 + Vector3(0, 0.2, 0)
				zombie.set("target", player)
			if _scenario == "shoot":
				player.call("fire")
				player.call("fire")
		"types":
			# Line up all eight archetypes so their silhouettes can be compared.
			var types_script := load("res://src/enemies/zombie_types.gd")
			var ids: Array = types_script.TYPES.keys()
			var fwd2: Vector3 = -player.global_transform.basis.z
			var rt2: Vector3 = player.global_transform.basis.x
			var hud_node = _main.get("hud")
			if hud_node != null:
				hud_node.visible = false
			var touch_node = _main.get("touch")
			if touch_node != null:
				touch_node.visible = false
			# Staged frame: cover blocks and walls are hidden so nothing occludes
			# the line-up. The ground and the lighting stay as they are in game.
			_main.set("waves", null)   # no stray spawns in a comparison frame
			for c in _main.get_children():
				if String(c.name).begins_with("Zombie"):
					c.queue_free()
			var map_node = _main.get("map")
			if map_node != null:
				for c in map_node.get_children():
					if c is StaticBody3D and c.position.y > 0.0:
						c.visible = false
			var base: Vector3 = Vector3(0.0, 0.05, 3.0)
			for child in player.get_children():
				if child is Camera3D:
					(child as Camera3D).fov = 72.0
			var font: Font = load("res://assets/fonts/NotoNaskhArabic.ttf")
			for i in ids.size():
				var zid := String(ids[i])
				var z: Node3D = load("res://src/enemies/zombie.gd").new()
				z.set("type_id", zid)
				z.name = "Zombie" + zid
				z.position = base + rt2 * (float(i) - 3.5) * 1.62
				z.set("target", null)
				_main.add_child(z)
				var label := Label3D.new()
				label.text = String(types_script.stats(zid).get("name_ar", zid))
				if font != null:
					label.font = font
				label.font_size = 72
				label.pixel_size = 0.006
				label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				label.no_depth_test = true
				label.modulate = Color(1.0, 0.95, 0.85)
				label.outline_size = 12
				label.position = Vector3(0, 2.45 if i % 2 == 0 else 3.05, 0)
				z.add_child(label)
		"wave":
			# A staged wave frame: wave 2 on the HUD, five walkers of mixed types
			# closing in from 12-16 m. Same director numbers, staged positions.
			_main.set("waves", null)
			for c in _main.get_children():
				if String(c.name).begins_with("Zombie"):
					c.queue_free()
			var hudw = _main.get("hud")
			if hudw != null:
				hudw.set_wave(2)
			var ts2 := load("res://src/enemies/zombie_types.gd")
			var fwdw: Vector3 = -player.global_transform.basis.z
			var rtw: Vector3 = player.global_transform.basis.x
			var mix_ids := ["walker", "runner", "crawler", "screamer", "soldier"]
			for i in mix_ids.size():
				var zw: Node3D = load("res://src/enemies/zombie.gd").new()
				zw.set("type_id", String(mix_ids[i]))
				zw.name = "Zombie"
				var spot: Vector3 = player.global_position + fwdw * (14.0 + float(i % 2) * 2.5) + rtw * (float(i) - 2.0) * 2.1
				spot.y = 0.05
				zw.position = spot
				zw.set("target", player)
				_main.add_child(zw)
		"crawler":
			# Close-up: the crawler next to a walker, to check it reads as a man
			# on his belly and not as a box.
			_main.set("waves", null)
			for c in _main.get_children():
				if String(c.name).begins_with("Zombie"):
					c.queue_free()
			var hud_n = _main.get("hud")
			if hud_n != null:
				hud_n.visible = false
			var touch_n = _main.get("touch")
			if touch_n != null:
				touch_n.visible = false
			var fwd4: Vector3 = -player.global_transform.basis.z
			var rt4: Vector3 = player.global_transform.basis.x
			var cbase: Vector3 = player.global_position + fwd4 * 4.2
			cbase.y = 0.05
			var walker: Node3D = load("res://src/enemies/zombie.gd").new()
			walker.set("type_id", "walker")
			walker.name = "Zombie"
			walker.position = cbase + rt4 * -3.0
			walker.set("target", null)
			_main.add_child(walker)
			var crawler: Node3D = load("res://src/enemies/zombie.gd").new()
			crawler.set("type_id", "crawler")
			crawler.name = "Zombie"
			crawler.position = cbase + rt4 * -0.9
			crawler.set("target", null)
			_main.add_child(crawler)
			crawler.rotation_degrees = Vector3(0, 34, 0)
		"crowd":
			# A mixed crowd walking in, to check the eight silhouettes read as
			# different enemies in a real frame (not a line-up).
			var ts := load("res://src/enemies/zombie_types.gd")
			var pool: Array = ts.TYPES.keys()
			var fwd3: Vector3 = -player.global_transform.basis.z
			var rt3: Vector3 = player.global_transform.basis.x
			var centre: Vector3 = player.global_position + fwd3 * 11.0
			centre.y = 0.05
			for i in 6:
				var z2: Node3D = load("res://src/enemies/zombie.gd").new()
				z2.set("type_id", String(pool[(i * 3) % pool.size()]))
				z2.name = "Zombie"
				var side := (float(i) - 2.5) * 2.2
				var depth := float(i % 2) * 3.0
				z2.position = centre + rt3 * side + fwd3 * -depth
				z2.set("target", player)
				_main.add_child(z2)
		"online":
			# Frame a teammate and a host-driven zombie together, from a viewpoint
			# that actually sees both.
			var avatars: Dictionary = _main.get("_remote_players")
			if avatars.size() > 0:
				var a = avatars.values()[0]
				var spot: Vector3 = a.global_position
				player.global_position = spot + Vector3(0.0, 0.0, 7.0)
				player.look_at(Vector3(spot.x, player.global_position.y, spot.z), Vector3.UP)
				var ghost: Node3D = load("res://src/net/ghost_zombie.gd").new()
				_main.add_child(ghost)
				var gspot: Vector3 = spot + Vector3(2.6, 0.0, 0.6)
				ghost.global_position = gspot
				ghost.apply_state(gspot, 60.0)
		"teammate":
			# Staged frame for the model comparison: one teammate and one walker,
			# no network needed. Used to check that the two read differently.
			var fwd: Vector3 = -player.global_transform.basis.z
			var rt: Vector3 = player.global_transform.basis.x
			var mate: Node3D = load("res://src/net/remote_player.gd").new()
			_main.add_child(mate)
			mate.setup("staged", "أحمد")
			var mspot: Vector3 = player.global_position + fwd * 6.0 + rt * 1.8
			mate.apply_state(mspot, PI, 78.0)
			mate.global_position = mspot
			var walker: Node3D = load("res://src/net/ghost_zombie.gd").new()
			_main.add_child(walker)
			var wspot: Vector3 = player.global_position + fwd * 5.0 - rt * 2.0
			walker.global_position = wspot
			walker.apply_state(wspot, 60.0)
		"death":
			player.call("take_damage", 999.0, "physical", Vector3.ZERO)
