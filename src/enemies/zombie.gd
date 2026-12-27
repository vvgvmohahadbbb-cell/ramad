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


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.6
	shape.shape = capsule
	shape.position = Vector3(0, 0.8, 0)
	add_child(shape)

	_mesh = MeshInstance3D.new()
	var body := CapsuleMesh.new()
	body.radius = 0.42
	body.height = 1.7
	_mesh.mesh = body
	_mesh.position = Vector3(0, 0.85, 0)
	_mesh.material_override = _make_material(Color(0.32, 0.42, 0.28))
	add_child(_mesh)

	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.44
	head.mesh = sphere
	head.position = Vector3(0, 1.62, -0.06)
	head.material_override = _make_material(Color(0.45, 0.52, 0.38))
	add_child(head)

	health = max_health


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
		move_and_slide()
		return

	var to_target := target.global_position - global_position
	to_target.y = 0.0
	var distance := to_target.length()
	if distance > attack_range:
		var dir := to_target.normalized()
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		if dir.length() > 0.01:
			look_at(global_position + dir, Vector3.UP)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		if _attack_timer <= 0.0:
			_attack_timer = attack_cooldown
			if target.has_method("take_damage"):
				target.take_damage(attack_damage, "physical", global_position)
	move_and_slide()


func take_damage(amount: float, _damage_type := "physical", _hit_position := Vector3.ZERO) -> void:
	health -= amount
	if _mesh != null:
		_mesh.material_override.albedo_color = Color(0.85, 0.25, 0.2)
		_flash_timer = 0.08
	if health <= 0.0:
		died.emit(self)
		queue_free()
