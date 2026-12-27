extends CharacterBody3D

## Walker: the only enemy type in Phase 2. Phase 4 adds the other seven types
## and elite traits; the damage interface (take_damage) stays the same.

signal died(zombie: Node3D)

const GRAVITY := 18.0

var target: Node3D = null
var speed := 2.3
var max_health := 60.0
var health := 60.0
var attack_damage := 12.0
var attack_range := 1.9
var attack_cooldown := 1.3

var _attack_timer := 0.0
var _flash_timer := 0.0
var _mesh: MeshInstance3D
var _body: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _head: Node3D
var _walk_phase := 0.0
var _skin_mat: StandardMaterial3D


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.45
	capsule.height = 1.85
	shape.shape = capsule
	shape.position = Vector3(0, 0.92, 0)
	add_child(shape)

	_build_body()
	health = max_health


func _build_body() -> void:
	# A primitive humanoid so the silhouette reads "zombie" at a distance:
	# hunched torso, head pushed forward, arms reaching out, uneven legs.
	_skin_mat = _make_material(Color(0.40, 0.50, 0.34))
	var cloth := _make_material(Color(0.30, 0.30, 0.34))
	var dark := _make_material(Color(0.20, 0.19, 0.18))

	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)

	_mesh = _add_box(_body, Vector3(0.46, 0.62, 0.26), Vector3(0, 1.10, 0), cloth)
	_add_box(_body, Vector3(0.40, 0.18, 0.24), Vector3(0, 0.76, 0), dark)

	_head = Node3D.new()
	_head.position = Vector3(0, 1.50, -0.04)
	_head.rotation_degrees = Vector3(-18, 0, 0)
	_body.add_child(_head)
	_add_box(_head, Vector3(0.22, 0.24, 0.24), Vector3(0, 0.02, 0), _skin_mat)
	_add_box(_head, Vector3(0.16, 0.07, 0.10), Vector3(0, -0.10, -0.09), dark)

	_arm_l = Node3D.new()
	_arm_l.position = Vector3(-0.30, 1.34, 0)
	_arm_l.rotation_degrees = Vector3(-72, 0, -12)
	_body.add_child(_arm_l)
	_add_box(_arm_l, Vector3(0.13, 0.52, 0.13), Vector3(0, -0.26, 0), _skin_mat)
	_add_box(_arm_l, Vector3(0.15, 0.13, 0.16), Vector3(0, -0.56, 0), dark)

	_arm_r = Node3D.new()
	_arm_r.position = Vector3(0.30, 1.34, 0)
	_arm_r.rotation_degrees = Vector3(-80, 0, 10)
	_body.add_child(_arm_r)
	_add_box(_arm_r, Vector3(0.13, 0.52, 0.13), Vector3(0, -0.26, 0), _skin_mat)
	_add_box(_arm_r, Vector3(0.15, 0.13, 0.16), Vector3(0, -0.56, 0), dark)

	_leg_l = Node3D.new()
	_leg_l.position = Vector3(-0.14, 0.72, 0)
	_body.add_child(_leg_l)
	_add_box(_leg_l, Vector3(0.16, 0.70, 0.18), Vector3(0, -0.35, 0), dark)
	_add_box(_leg_l, Vector3(0.17, 0.10, 0.26), Vector3(0, -0.72, -0.04), dark)

	_leg_r = Node3D.new()
	_leg_r.position = Vector3(0.14, 0.72, 0)
	_body.add_child(_leg_r)
	_add_box(_leg_r, Vector3(0.16, 0.70, 0.18), Vector3(0, -0.35, 0), dark)
	_add_box(_leg_r, Vector3(0.17, 0.10, 0.26), Vector3(0, -0.72, -0.04), dark)


func _add_box(parent: Node3D, size: Vector3, position: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	node.mesh = box
	node.position = position
	node.material_override = material
	parent.add_child(node)
	return node


func _animate_walk(delta: float, moving: bool) -> void:
	var speed_factor := 1.0 if moving else 0.25
	_walk_phase += delta * 5.0 * speed_factor
	var swing: float = sin(_walk_phase) * 26.0 * speed_factor
	if _leg_l != null:
		_leg_l.rotation_degrees.x = swing
		_leg_r.rotation_degrees.x = -swing
	if _arm_l != null:
		_arm_l.rotation_degrees.x = -72.0 - swing * 0.25
		_arm_r.rotation_degrees.x = -80.0 + swing * 0.25
	if _body != null:
		_body.rotation_degrees.z = sin(_walk_phase * 0.5) * 4.0 * speed_factor
		_body.position.y = absf(sin(_walk_phase)) * 0.03 * speed_factor
	if _head != null:
		_head.rotation_degrees.y = sin(_walk_phase * 0.35) * 8.0


func _make_material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	return mat


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	if _attack_timer > 0.0:
		_attack_timer -= delta
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0 and _mesh != null:
			_mesh.material_override.albedo_color = Color(0.32, 0.42, 0.28)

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


func take_damage(amount: float, _damage_type := "physical", _hit_position := Vector3.ZERO) -> void:
	health -= amount
	if _skin_mat != null:
		_skin_mat.albedo_color = Color(0.85, 0.25, 0.2)
		_flash_timer = 0.08
	if health <= 0.0:
		died.emit(self)
		queue_free()
