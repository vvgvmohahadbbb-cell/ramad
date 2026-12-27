extends Node3D

## Phase 2 sandbox: dark yard, one player, walkers spawning in waves.
## Assembles the world in code so the scene file stays tiny and diffable.

const PLAYER_SCRIPT := "res://src/player/player.gd"
const ZOMBIE_SCRIPT := "res://src/enemies/zombie.gd"
const ZOMBIE_TYPES := "res://src/enemies/zombie_types.gd"
const MAP_SCRIPT := "res://src/world/test_map.gd"
const HUD_SCRIPT := "res://src/ui/hud.gd"
const TOUCH_SCRIPT := "res://src/ui/touch_controls.gd"

const MAX_ALIVE := 8
const SPAWN_INTERVAL := 2.5

var player: CharacterBody3D
var hud: CanvasLayer
var touch: CanvasLayer
var map: Node3D
var kills := 0
var _spawn_timer := 1.0
var _alive: Array[Node] = []

# Online (Phase 3): remote teammates and host-driven zombies. Empty when offline.
var _remote_players := {}
var _ghost_zombies := {}
var _net_state_timer := 0.0
var _net_snap_timer := 0.0
var netplay := false

# A guest that drops mid-match retries the same room for 30 s before the match
# is restarted as a solo run (Phase 3 polish).
const RECONNECT_WINDOW_MS := 30000
const RECONNECT_DELAY_S := 4.0
var _reconnecting := false
var _reconnect_until := 0
var _reconnect_timer := 0.0


func _ready() -> void:
	Game.reset_run()
	_setup_environment()

	map = load(MAP_SCRIPT).new()
	map.name = "Map"
	add_child(map)

	player = load(PLAYER_SCRIPT).new()
	player.name = "Player"
	# Online players must not spawn on top of each other.
	var spawn_offset := Vector3.ZERO
	if Net.room_code != "" and not Net.is_host:
		spawn_offset = Vector3(3.0, 0.0, 0.0)
	player.position = Vector3(0, 1.0, 12) + spawn_offset
	add_child(player)

	touch = load(TOUCH_SCRIPT).new()
	touch.name = "TouchControls"
	add_child(touch)
	player.touch = touch

	hud = load(HUD_SCRIPT).new()
	hud.name = "HUD"
	add_child(hud)

	touch.fire_requested.connect(_on_fire)
	touch.reload_requested.connect(_on_reload)
	player.health_changed.connect(hud.set_health)
	player.died.connect(_on_player_died)
	player.weapon.ammo_changed.connect(hud.set_ammo)
	player.weapon.fired.connect(_on_weapon_fired)
	hud.set_health(player.health, player.max_health)
	hud.set_kills(0)
	_setup_netplay()


func _setup_netplay() -> void:
	netplay = Net.room_code != ""
	if not netplay:
		return
	Net.peer_message.connect(_on_peer_message)
	Net.peer_joined.connect(_on_peer_joined)
	Net.peer_left.connect(_on_peer_left)
	Net.host_left.connect(_on_host_left)
	Net.disconnected.connect(_on_net_disconnected)
	Net.welcomed.connect(_on_net_welcomed)
	for entry in Net.players:
		var id := String(entry.get("id", ""))
		if id != "" and id != Net.my_id:
			_add_remote_player(id, String(entry.get("n", "")))


func _add_remote_player(id: String, display_name: String) -> void:
	if _remote_players.has(id):
		return
	var avatar: Node3D = load("res://src/net/remote_player.gd").new()
	avatar.setup(id, display_name)
	avatar.position = player.position + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))
	add_child(avatar)
	_remote_players[id] = avatar


func _on_peer_joined(id: String, display_name: String) -> void:
	_add_remote_player(id, display_name)


func _on_peer_left(id: String) -> void:
	if _remote_players.has(id):
		_remote_players[id].queue_free()
		_remote_players.erase(id)


func _on_host_left() -> void:
	netplay = false
	hud.show_message("غادر المضيف")


func _on_peer_message(from_id: String, message: Dictionary) -> void:
	match String(message.get("t", "")):
		"state":
			var p: Array = message.get("p", [])
			if p.size() < 6:
				return
			var avatar: Node3D = _remote_players.get(from_id)
			if avatar == null:
				_add_remote_player(from_id, "")
				avatar = _remote_players.get(from_id)
			if avatar != null:
				avatar.apply_state(Vector3(float(p[0]), float(p[1]), float(p[2])), float(p[3]), float(p[5]))
		"snap":
			if Net.is_host:
				return
			var zombies: Array = message.get("z", [])
			var seen := {}
			for entry in zombies:
				if entry.size() < 6:
					continue
				var id := str(entry[0])
				seen[id] = true
				var ghost: Node3D = _ghost_zombies.get(id)
				if ghost == null:
					ghost = load("res://src/net/ghost_zombie.gd").new()
					add_child(ghost)
					_ghost_zombies[id] = ghost
				ghost.apply_state(Vector3(float(entry[1]), float(entry[2]), float(entry[3])), float(entry[5]))
			for id in _ghost_zombies.keys():
				if not seen.has(id):
					_ghost_zombies[id].queue_free()
					_ghost_zombies.erase(id)


func _send_net_state() -> void:
	var p := player.global_position
	var yaw := player.rotation.y
	Net.send({"t": "state", "p": [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01), snappedf(yaw, 0.01), 0.0, player.health, "pistol", 0]})


func _send_snapshot() -> void:
	var entries: Array = []
	var index := 0
	for zombie in _alive:
		if not is_instance_valid(zombie):
			continue
		var p: Vector3 = zombie.global_position
		entries.append([index, snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01), snappedf(zombie.rotation.y, 0.01), zombie.health, zombie.type_id])
		index += 1
	Net.send({"t": "snap", "z": entries, "k": [kills, 0]})


func _on_net_disconnected() -> void:
	if Net.is_host:
		# The host owns the room: if the relay drops, the match carries on alone.
		netplay = false
		hud.show_message("انقطع الاتصال — صرت تلعب لحالك")
		return
	_reconnecting = true
	_reconnect_until = Time.get_ticks_msec() + RECONNECT_WINDOW_MS
	_reconnect_timer = RECONNECT_DELAY_S
	hud.show_message("انقطع الاتصال — إعادة المحاولة")


func _tick_reconnect(delta: float) -> void:
	if Time.get_ticks_msec() >= _reconnect_until:
		_reconnecting = false
		# Nothing came back inside the window: restart as a clean solo match so the
		# player is never stuck in a world nobody simulates.
		Net.close()
		netplay = false
		hud.show_message("تعذّر الرجوع للغرفة — لعبة منفردة")
		await get_tree().create_timer(1.5).timeout
		if is_inside_tree():
			get_tree().reload_current_scene()
		return
	_reconnect_timer -= delta
	if _reconnect_timer <= 0.0:
		_reconnect_timer = RECONNECT_DELAY_S
		Net.join_room(Net.room_code, "لاعب")


func _on_net_welcomed(_data: Dictionary) -> void:
	if not _reconnecting:
		return
	_reconnecting = false
	netplay = true
	# The rejoin hands us a fresh id and the current player list: rebuild avatars.
	for id in _remote_players.keys():
		if is_instance_valid(_remote_players[id]):
			_remote_players[id].queue_free()
	_remote_players.clear()
	for entry in Net.players:
		var id := String(entry.get("id", ""))
		if id != "" and id != Net.my_id:
			_add_remote_player(id, String(entry.get("n", "")))
	hud.show_message("رجعت للغرفة")


func _setup_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.10, 0.14, 0.22)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.30, 0.36, 0.48)
	env.ambient_light_energy = 1.1
	env.fog_enabled = true
	env.fog_light_color = Color(0.10, 0.11, 0.14)
	env.fog_density = 0.006
	world_env.environment = env
	add_child(world_env)

	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.85, 0.82, 0.70)
	moon.light_energy = 2.4
	moon.rotation_degrees = Vector3(-48, 40, 0)
	moon.shadow_enabled = false
	add_child(moon)


func _process(delta: float) -> void:
	if _reconnecting:
		_tick_reconnect(delta)
	if netplay:
		_net_state_timer += delta
		if _net_state_timer >= 0.125:
			_net_state_timer = 0.0
			_send_net_state()
		if Net.is_host:
			_net_snap_timer += delta
			if _net_snap_timer >= 0.1:
				_net_snap_timer = 0.0
				_send_snapshot()
	if player == null or player.dead:
		return
	# Clients never simulate zombies: the host owns them and sends snapshots (D-19).
	if netplay and not Net.is_host:
		return
	_spawn_timer -= delta
	if _spawn_timer <= 0.0 and _alive.size() < MAX_ALIVE:
		_spawn_timer = SPAWN_INTERVAL
		_spawn_zombie()


func _spawn_zombie() -> void:
	var zombie: CharacterBody3D = load(ZOMBIE_SCRIPT).new()
	zombie.type_id = _pick_type()
	zombie.name = "Zombie"
	var points: Array = map.spawn_points
	if points.is_empty():
		return
	zombie.position = points[randi() % points.size()]
	zombie.target = player
	add_child(zombie)
	zombie.died.connect(_on_zombie_died)
	_alive.append(zombie)


## Weighted pick across the eight archetypes. The heavy ones (brute, bloater,
## soldier) only become common once the run is under way.
func _pick_type() -> String:
	var table: Dictionary = load(ZOMBIE_TYPES).TYPES
	var total := 0.0
	var weights: Array = []
	for id in table.keys():
		var w := float(table[id].get("weight", 10))
		if id in ["brute", "bloater", "soldier"]:
			w *= clampf(float(kills) / 10.0, 0.25, 1.0)
		weights.append([id, w])
		total += w
	if total <= 0.0:
		return "walker"
	var roll := randf() * total
	for entry in weights:
		roll -= float(entry[1])
		if roll <= 0.0:
			return String(entry[0])
	return "walker"


func _on_zombie_died(zombie: Node) -> void:
	_alive.erase(zombie)
	kills += 1
	Game.kills = kills
	hud.set_kills(kills)


func _on_fire() -> void:
	if player != null and not player.dead:
		player.fire()


func _on_reload() -> void:
	if player != null and not player.dead:
		player.reload()


func _on_weapon_fired(hit: bool) -> void:
	if hit:
		hud.flash_hit()


func _on_player_died() -> void:
	hud.show_game_over(kills)
	if touch != null:
		touch.visible = false
