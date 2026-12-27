extends CharacterBody3D

## First-person player. Phase 2: movement, look, health, death.
## Touch input comes from the TouchControls layer; nothing here reads the
## keyboard, so the same code path is used on the phone.

signal health_changed(current: float, maximum: float)
signal died

const WALK_SPEED := 5.0
const SPRINT_SPEED := 7.4
const JUMP_VELOCITY := 4.6
const GRAVITY := 18.0
const PITCH_LIMIT := 1.35

var max_health := 100.0
var health := 100.0
var touch: Node = null
var camera: Camera3D
var weapon: Node3D
var dead := false

var _pitch := 0.0
var _muzzle: MeshInstance3D
var _muzzle_timer := 0.0
var _recoil := 0.0
var _view_model: Node3D
var _bob := 0.0


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.7
	shape.shape = capsule
	shape.position = Vector3(0, 0.85, 0)
	add_child(shape)

	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.position = Vector3(0, 1.62, 0)
	camera.fov = 78.0
	camera.current = true
	camera.near = 0.05
	add_child(camera)

	weapon = load("res://src/weapons/weapon.gd").new()
	weapon.name = "Weapon"
	weapon.owner_player = self
	add_child(weapon)
	weapon.load_weapon("pistol")

	# Muzzle flash: a small emissive blob plus a short-lived light, so firing
	# reads on a phone screen without a full particle system.
	_muzzle = MeshInstance3D.new()
	var flash_mesh := SphereMesh.new()
	flash_mesh.radius = 0.06
	flash_mesh.height = 0.12
	_muzzle.mesh = flash_mesh
	var flash_mat := StandardMaterial3D.new()
	flash_mat.albedo_color = Color(1.0, 0.85, 0.55)
	flash_mat.emission_enabled = true
	flash_mat.emission = Color(1.0, 0.75, 0.35)
	flash_mat.emission_energy_multiplier = 4.0
	_muzzle.material_override = flash_mat
	_muzzle.position = Vector3(0.22, -0.18, -0.75)
	_muzzle.visible = false
	camera.add_child(_muzzle)

	_build_view_model()
	weapon.fired.connect(_on_weapon_fired)

	health = max_health
	health_changed.emit(health, max_health)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	if dead:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	var move := Vector2.ZERO
	var sprinting := false
	var wants_jump := false
	if touch != null:
		move = touch.consume_move()
		_apply_look(touch.consume_look())
		sprinting = touch.sprinting
		wants_jump = touch.consume_jump()

	var speed := SPRINT_SPEED if sprinting else WALK_SPEED
	var direction := (global_transform.basis * Vector3(move.x, 0.0, -move.y))
	direction.y = 0.0
	if direction.length() > 1.0:
		direction = direction.normalized()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed

	if wants_jump and is_on_floor():
		velocity.y = JUMP_VELOCITY

	move_and_slide()


func _apply_look(look: Vector2) -> void:
	if look == Vector2.ZERO:
		return
	var sens := float(Game.settings.get("look_sensitivity", 1.0)) * 0.0022
	rotate_y(-look.x * sens)
	_pitch = clampf(_pitch - look.y * sens, -PITCH_LIMIT, PITCH_LIMIT)
	camera.rotation.x = _pitch + _recoil


func _build_view_model() -> void:
	# A cheap block pistol held low-right, so the screen never looks empty.
	_view_model = Node3D.new()
	_view_model.position = Vector3(0.27, -0.29, -0.52)
	_view_model.scale = Vector3(0.60, 0.60, 0.60)
	_view_model.rotation_degrees = Vector3(-4, -16, -6)
	camera.add_child(_view_model)

	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.26, 0.27, 0.30)
	metal.roughness = 0.55
	var grip_mat := StandardMaterial3D.new()
	grip_mat.albedo_color = Color(0.10, 0.09, 0.08)
	grip_mat.roughness = 0.9

	var slide := MeshInstance3D.new()
	var slide_box := BoxMesh.new()
	slide_box.size = Vector3(0.055, 0.055, 0.26)
	slide.mesh = slide_box
	slide.material_override = metal
	slide.position = Vector3(0, 0.02, -0.06)
	_view_model.add_child(slide)

	var barrel := MeshInstance3D.new()
	var barrel_box := BoxMesh.new()
	barrel_box.size = Vector3(0.03, 0.03, 0.06)
	barrel.mesh = barrel_box
	barrel.material_override = metal
	barrel.position = Vector3(0, 0.02, -0.22)
	_view_model.add_child(barrel)

	var grip := MeshInstance3D.new()
	var grip_box := BoxMesh.new()
	grip_box.size = Vector3(0.05, 0.15, 0.07)
	grip.mesh = grip_box
	grip.material_override = grip_mat
	grip.position = Vector3(0, -0.09, 0.03)
	grip.rotation_degrees = Vector3(-12, 0, 0)
	_view_model.add_child(grip)

	var hand := MeshInstance3D.new()
	var hand_box := BoxMesh.new()
	hand_box.size = Vector3(0.075, 0.09, 0.11)
	hand.mesh = hand_box
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.52, 0.40, 0.32)
	hand.material_override = skin
	hand.position = Vector3(0.005, -0.10, 0.06)
	_view_model.add_child(hand)


func _on_weapon_fired(_hit: bool) -> void:
	if _muzzle != null:
		_muzzle.visible = true
		_muzzle_timer = 0.09
	_recoil = 0.012


func take_damage(amount: float, _damage_type := "physical", _hit_position := Vector3.ZERO) -> void:
	if dead:
		return
	health = maxf(0.0, health - amount)
	health_changed.emit(health, max_health)
	if health <= 0.0:
		dead = true
		died.emit()


func _process(delta: float) -> void:
	if _muzzle_timer > 0.0:
		_muzzle_timer -= delta
		if _muzzle_timer <= 0.0 and _muzzle != null:
			_muzzle.visible = false
	if _recoil > 0.0:
		_recoil = maxf(0.0, _recoil - delta * 0.08)
		camera.rotation.x = _pitch + _recoil
	if _view_model != null:
		var speed := Vector2(velocity.x, velocity.z).length()
		_bob += delta * (6.0 + speed)
		var amount := 0.004 + minf(speed, 7.0) * 0.0012
		_view_model.position = Vector3(0.27, -0.29 + sin(_bob * 2.0) * amount, -0.52)
		_view_model.rotation.z = sin(_bob) * amount * 2.0


func heal(amount: float) -> void:
	health = minf(max_health, health + amount)
	health_changed.emit(health, max_health)


func fire() -> bool:
	return weapon.fire() if weapon != null else false


func reload() -> void:
	if weapon != null:
		weapon.start_reload()
