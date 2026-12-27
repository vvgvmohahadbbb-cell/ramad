extends Node3D

## A zombie drawn on a client from the host's snapshot. Clients never simulate
## zombies (D-06); they only show what the host says.

var _target := Vector3.ZERO
var _mesh: MeshInstance3D


func _ready() -> void:
	_mesh = MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.42
	capsule.height = 1.7
	_mesh.mesh = capsule
	_mesh.position = Vector3(0, 0.85, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.38, 0.48, 0.32)
	_mesh.material_override = mat
	add_child(_mesh)


func apply_state(position: Vector3, hp: float) -> void:
	_target = position
	if _mesh != null:
		_mesh.material_override.albedo_color = Color(0.38, 0.48, 0.32) if hp > 0.0 else Color(0.2, 0.2, 0.2)


func _process(delta: float) -> void:
	global_position = global_position.lerp(_target, clampf(delta * 10.0, 0.0, 1.0))
