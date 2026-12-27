extends CharacterBody3D

## A walker of one of the eight Phase 4 archetypes. The silhouette comes from
## zombie_types.gd, the numbers from its TYPES table; this script owns movement,
## the limp, the attack and the damage flash.

signal died(zombie: Node3D)

const TYPES_SCRIPT := "res://src/enemies/zombie_types.gd"
const GRAVITY := 18.0

var type_id := "walker"
var target: Node3D = null
var speed := 2.3
var max_health := 60.0
var health := 60.0
var attack_damage := 12.0
var attack_range := 1.9
var attack_cooldown := 1.3

var _attack_timer := 0.0
var _flash_timer := 0.0
var _body: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _head: Node3D
var _walk_phase := 0.0
var _swing_deg := 26.0
var _bob := 0.03
var _arm_l_x := -72.0
var _arm_r_x := -80.0
var _meshes: Array[MeshInstance3D] = []
var _base_colors: Array[Color] = []


func _ready() -> void:
	_apply_type(type_id)
	_build_collision()
	_build_body()
	health = max_health


func _apply_type(id: String) -> void:
	var table: Dictionary = load(TYPES_SCRIPT).stats(id)
	type_id = id if load(TYPES_SCRIPT).TYPES.has(id) else "walker"
	speed = float(table.get("speed", 2.3))
	max_health = float(table.get("health", 60.0))
	attack_damage = float(table.get("damage", 12.0))
	attack_range = float(table.get("attack_range", 1.9))
	attack_cooldown = float(table.get("cooldown", 1.3))


func _build_collision() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	if type_id == "brute" or type_id == "bloater":
		capsule.radius = 0.55
		capsule.height = 1.75
	elif type_id == "crawler":
		capsule.radius = 0.42
		capsule.height = 0.95
	else:
		capsule.radius = 0.40
		capsule.height = 1.85
	shape.shape = capsule
	shape.position = Vector3(0, capsule.height * 0.5, 0)
	add_child(shape)


func _build_body() -> void:
	var parts: Dictionary = load(TYPES_SCRIPT).build(self, type_id)
	_body = parts.get("body")
	_head = parts.get("head")
	_arm_l = parts.get("arm_l")
	_arm_r = parts.get("arm_r")
	_leg_l = parts.get("leg_l")
	_leg_r = parts.get("leg_r")
	_swing_deg = float(parts.get("swing", 26.0))
	_bob = float(parts.get("bob", 0.03))
	_arm_l_x = float(parts.get("arm_l_x", -72.0))
	_arm_r_x = float(parts.get("arm_r_x", -80.0))
	_collect_meshes(_body)


func _collect_meshes(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D and child.material_override is StandardMaterial3D:
			_meshes.append(child)
			_base_colors.append((child.material_override as StandardMaterial3D).albedo_color)
		_collect_meshes(child)


func _animate_walk(delta: float, moving: bool) -> void:
	var speed_factor := 1.0 if moving else 0.25
	_walk_phase += delta * 5.0 * speed_factor
	var swing: float = sin(_walk_phase) * _swing_deg * speed_factor
	if _leg_l != null:
		_leg_l.rotation_degrees.x = swing
	if _leg_r != null:
		_leg_r.rotation_degrees.x = -swing
	if _arm_l != null:
		_arm_l.rotation_degrees.x = _arm_l_x - swing * 0.25
	if _arm_r != null:
		_arm_r.rotation_degrees.x = _arm_r_x + swing * 0.25
	if _body != null:
		_body.rotation_degrees.z = sin(_walk_phase * 0.5) * 4.0 * speed_factor
		_body.position.y = absf(sin(_walk_phase)) * _bob * speed_factor
	if _head != null:
		_head.rotation_degrees.y = sin(_walk_phase * 0.35) * 8.0


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	if _attack_timer > 0.0:
		_attack_timer -= delta
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_restore_colors()

	if target == null or not is_instance_valid(target):
		_animate_walk(delta, false)
		move_and_slide()
		return

	var to_target := target.global_position - global_position
	to_target.y = 0.0
	var distance := to_target.length()
	if distance > attack_range:
		var dir := to_target.normalized()
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		_animate_walk(delta, true)
		if dir.length() > 0.01:
			look_at(global_position + dir, Vector3.UP)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		_animate_walk(delta, false)
		if _attack_timer <= 0.0:
			_attack_timer = attack_cooldown
			if target.has_method("take_damage"):
				target.take_damage(attack_damage, "physical", global_position)
	move_and_slide()


func _restore_colors() -> void:
	for i in _meshes.size():
		if is_instance_valid(_meshes[i]) and _meshes[i].material_override is StandardMaterial3D:
			(_meshes[i].material_override as StandardMaterial3D).albedo_color = _base_colors[i]


func take_damage(amount: float, _damage_type := "physical", _hit_position := Vector3.ZERO) -> void:
	health -= amount
	for mesh in _meshes:
		if is_instance_valid(mesh) and mesh.material_override is StandardMaterial3D:
			(mesh.material_override as StandardMaterial3D).albedo_color = Color(0.85, 0.25, 0.2)
	_flash_timer = 0.08
	if health <= 0.0:
		died.emit(self)
		queue_free()
