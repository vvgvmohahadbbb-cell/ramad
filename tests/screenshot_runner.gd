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
