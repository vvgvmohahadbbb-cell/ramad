extends Node3D

## Phase 2 test map: a walled yard with cover blocks. Built in code so the map
## has no external assets yet; Phase 5 replaces it with the three real maps.

const YARD_SIZE := 44.0

var spawn_points: Array[Vector3] = []


func _ready() -> void:
	_build_floor()
	_build_walls()
	_build_cover()
	_collect_spawn_points()


func _build_floor() -> void:
	var body := StaticBody3D.new()
	body.name = "Floor"
	add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(YARD_SIZE, 1.0, YARD_SIZE)
	shape.shape = box
	shape.position = Vector3(0, -0.5, 0)
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(YARD_SIZE, YARD_SIZE)
	mesh.mesh = plane
	mesh.material_override = _material(Color(0.30, 0.31, 0.29))
	body.add_child(mesh)


func _build_walls() -> void:
	var half := YARD_SIZE * 0.5
	_add_block(Vector3(0, 1.6, -half), Vector3(YARD_SIZE, 3.2, 0.6), Color(0.38, 0.38, 0.41))
	_add_block(Vector3(0, 1.6, half), Vector3(YARD_SIZE, 3.2, 0.6), Color(0.38, 0.38, 0.41))
	_add_block(Vector3(-half, 1.6, 0), Vector3(0.6, 3.2, YARD_SIZE), Color(0.38, 0.38, 0.41))
	_add_block(Vector3(half, 1.6, 0), Vector3(0.6, 3.2, YARD_SIZE), Color(0.38, 0.38, 0.41))


func _build_cover() -> void:
	var blocks := [
		Vector3(-8, 0.9, -6), Vector3(7, 0.9, -9), Vector3(0, 0.9, 4),
		Vector3(-13, 0.9, 9), Vector3(12, 0.9, 8), Vector3(3, 1.6, -14),
		Vector3(-4, 0.6, 14), Vector3(16, 0.9, -3), Vector3(-16, 0.9, -12),
	]
	for i in blocks.size():
		var pos: Vector3 = blocks[i]
		var size := Vector3(3.0, pos.y * 2.0, 3.0)
		_add_block(Vector3(pos.x, size.y * 0.5, pos.z), size, Color(0.42, 0.40, 0.35))


func _add_block(pos: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var mesh_box := BoxMesh.new()
	mesh_box.size = size
	mesh.mesh = mesh_box
	mesh.material_override = _material(color)
	body.add_child(mesh)


func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	return mat


func _collect_spawn_points() -> void:
	spawn_points.clear()
	var half := YARD_SIZE * 0.5 - 4.0
	for i in 8:
		var angle := TAU * float(i) / 8.0
		spawn_points.append(Vector3(cos(angle) * half * 0.85, 0.1, sin(angle) * half * 0.85))
