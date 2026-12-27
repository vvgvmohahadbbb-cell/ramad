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


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.7
	shape.shape = capsule
	shape.position = Vector3(0, 0.85, 0)
	add_child(shape)

	camera = Camera3D.new()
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
	camera.rotation.x = _pitch


func take_damage(amount: float, _damage_type := "physical", _hit_position := Vector3.ZERO) -> void:
	if dead:
		return
	health = maxf(0.0, health - amount)
	health_changed.emit(health, max_health)
	if health <= 0.0:
		dead = true
		died.emit()


func heal(amount: float) -> void:
	health = minf(max_health, health + amount)
	health_changed.emit(health, max_health)


func fire() -> bool:
	return weapon.fire() if weapon != null else false


func reload() -> void:
	if weapon != null:
		weapon.start_reload()
