extends Node3D

## A zombie drawn on a client from the host's snapshot. Clients never simulate
## zombies (D-06); they only show what the host says.

var _target := Vector3.ZERO
var _mesh: MeshInstance3D


func _ready() -> void:
	# Same silhouette as the walker on the host, so a client sees the same thing:
	# hunched torso, head pushed forward, arms reaching out, legs.
	_mesh = _add_box(Vector3(0.46, 0.62, 0.26), Vector3(0, 1.10, 0), Color(0.30, 0.30, 0.34))
	_add_box(Vector3(0.40, 0.18, 0.24), Vector3(0, 0.76, 0), Color(0.20, 0.19, 0.18))
	_add_box(Vector3(0.22, 0.24, 0.24), Vector3(0, 1.52, -0.06), Color(0.40, 0.50, 0.34))
	var arm_l := _add_box(Vector3(0.13, 0.52, 0.13), Vector3(-0.28, 1.16, -0.22), Color(0.40, 0.50, 0.34))
	arm_l.rotation_degrees = Vector3(-70, 0, -10)
	var arm_r := _add_box(Vector3(0.13, 0.52, 0.13), Vector3(0.28, 1.16, -0.22), Color(0.40, 0.50, 0.34))
	arm_r.rotation_degrees = Vector3(-70, 0, 10)
	_add_box(Vector3(0.16, 0.70, 0.18), Vector3(-0.14, 0.37, 0), Color(0.20, 0.19, 0.18))
	_add_box(Vector3(0.16, 0.70, 0.18), Vector3(0.14, 0.37, 0), Color(0.20, 0.19, 0.18))


func _add_box(size: Vector3, position: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	node.mesh = box
	node.position = position
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	node.material_override = mat
	add_child(node)
	return node


func apply_state(position: Vector3, hp: float) -> void:
	_target = position
	if _mesh != null and _mesh.material_override != null:
		_mesh.material_override.albedo_color = Color(0.30, 0.30, 0.34) if hp > 0.0 else Color(0.12, 0.12, 0.12)


func _process(delta: float) -> void:
	global_position = global_position.lerp(_target, clampf(delta * 10.0, 0.0, 1.0))
