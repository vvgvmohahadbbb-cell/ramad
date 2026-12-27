extends Node3D

## A teammate as seen from this device: a simple body plus a name tag.
## Clients interpolate toward the last state they received (docs/ONLINE.md).

var peer_id := ""
var display_name := ""
var health := 100.0

var _target_position := Vector3.ZERO
var _target_yaw := 0.0
var _label: Label3D


func setup(id: String, name_text: String) -> void:
	peer_id = id
	display_name = name_text
	var shape := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.36
	capsule.height = 1.7
	shape.mesh = capsule
	shape.position = Vector3(0, 0.85, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.35, 0.45, 0.65)
	shape.material_override = mat
	add_child(shape)

	_label = Label3D.new()
	_label.text = display_name if display_name != "" else "لاعب"
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.font_size = 64
	_label.pixel_size = 0.004
	_label.position = Vector3(0, 2.05, 0)
	add_child(_label)


func apply_state(position: Vector3, yaw: float, hp: float) -> void:
	_target_position = position
	_target_yaw = yaw
	health = hp
	if _label != null:
		_label.modulate = Color(1, 1, 1) if hp > 30.0 else Color(1, 0.45, 0.35)


func _process(delta: float) -> void:
	global_position = global_position.lerp(_target_position, clampf(delta * 12.0, 0.0, 1.0))
	rotation.y = lerp_angle(rotation.y, _target_yaw, clampf(delta * 10.0, 0.0, 1.0))
