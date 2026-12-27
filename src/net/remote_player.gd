extends Node3D

## A teammate as seen from this device. Deliberately unlike the walker: upright,
## blue, no hunched green head, with a name and health tag that reads from afar.

const BODY_COLOR := Color(0.24, 0.45, 0.85)
const HEAD_COLOR := Color(0.86, 0.78, 0.66)
const DOWNED_COLOR := Color(0.85, 0.35, 0.30)

var peer_id := ""
var display_name := ""
var health := 100.0

var _target_position := Vector3.ZERO
var _has_state := false
var _target_yaw := 0.0
var _label: Label3D
var _body: MeshInstance3D
var _body_material: StandardMaterial3D


func setup(id: String, name_text: String) -> void:
	peer_id = id
	display_name = name_text

	_body_material = StandardMaterial3D.new()
	_body_material.albedo_color = BODY_COLOR

	_body = MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.38
	capsule.height = 1.75
	_body.mesh = capsule
	_body.position = Vector3(0, 0.90, 0)
	_body.material_override = _body_material
	add_child(_body)

	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.20
	sphere.height = 0.40
	head.mesh = sphere
	head.position = Vector3(0, 1.92, 0)
	var head_material := StandardMaterial3D.new()
	head_material.albedo_color = HEAD_COLOR
	head.material_override = head_material
	add_child(head)

	# A bright marker so a teammate is never mistaken for an enemy at distance.
	var marker := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.16
	cone.height = 0.28
	marker.mesh = cone
	marker.position = Vector3(0, 2.55, 0)
	var marker_material := StandardMaterial3D.new()
	marker_material.albedo_color = Color(0.35, 0.85, 1.0)
	marker_material.emission_enabled = true
	marker_material.emission = Color(0.30, 0.75, 1.0)
	marker_material.emission_energy_multiplier = 1.6
	marker.material_override = marker_material
	add_child(marker)

	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.font_size = 96
	_label.pixel_size = 0.0075
	_label.outline_size = 24
	_label.modulate = Color(0.85, 0.95, 1.0)
	_label.position = Vector3(0, 2.95, 0)
	add_child(_label)
	_refresh_label()


func _refresh_label() -> void:
	if _label == null:
		return
	var shown := display_name if display_name != "" else "لاعب"
	_label.text = "%s  %d" % [shown, int(round(health))]


func apply_state(position: Vector3, yaw: float, hp: float) -> void:
	_target_position = position
	_target_yaw = yaw
	_has_state = true
	if not is_equal_approx(hp, health):
		health = hp
		_refresh_label()
	if _body_material != null:
		_body_material.albedo_color = BODY_COLOR if hp > 30.0 else DOWNED_COLOR


func _process(delta: float) -> void:
	if not _has_state:
		return
	global_position = global_position.lerp(_target_position, clampf(delta * 12.0, 0.0, 1.0))
	rotation.y = lerp_angle(rotation.y, _target_yaw, clampf(delta * 10.0, 0.0, 1.0))
