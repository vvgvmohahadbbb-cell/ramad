extends Node3D

## Phase 2 sandbox: dark yard, one player, walkers spawning in waves.
## Assembles the world in code so the scene file stays tiny and diffable.

const PLAYER_SCRIPT := "res://src/player/player.gd"
const ZOMBIE_SCRIPT := "res://src/enemies/zombie.gd"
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


func _ready() -> void:
	Game.reset_run()
	_setup_environment()

	map = load(MAP_SCRIPT).new()
	map.name = "Map"
	add_child(map)

	player = load(PLAYER_SCRIPT).new()
	player.name = "Player"
	player.position = Vector3(0, 1.0, 12)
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
	if player == null or player.dead:
		return
	_spawn_timer -= delta
	if _spawn_timer <= 0.0 and _alive.size() < MAX_ALIVE:
		_spawn_timer = SPAWN_INTERVAL
		_spawn_zombie()


func _spawn_zombie() -> void:
	var zombie: CharacterBody3D = load(ZOMBIE_SCRIPT).new()
	zombie.name = "Zombie"
	var points: Array = map.spawn_points
	if points.is_empty():
		return
	zombie.position = points[randi() % points.size()]
	zombie.target = player
	add_child(zombie)
	zombie.died.connect(_on_zombie_died)
	_alive.append(zombie)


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
