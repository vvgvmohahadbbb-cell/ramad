extends Node3D

## A zombie drawn on a client from the host's snapshot. Clients never simulate
## zombies (D-06); they only show what the host says — including which of the
## eight archetypes it is, so a guest sees the same silhouette as the host.

const TYPES_SCRIPT := "res://src/enemies/zombie_types.gd"

var type_id := ""
var _target := Vector3.ZERO
var _meshes: Array[MeshInstance3D] = []
var _base_colors: Array[Color] = []
var _dead_tint := false


func setup(id: String) -> void:
	if id == type_id and not _meshes.is_empty():
		return
	type_id = id
	for child in get_children():
		child.queue_free()
	_meshes.clear()
	_base_colors.clear()
	load(TYPES_SCRIPT).build(self, type_id)
	_collect(self)


func _collect(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D and child.material_override is StandardMaterial3D:
			_meshes.append(child)
			_base_colors.append((child.material_override as StandardMaterial3D).albedo_color)
		_collect(child)


func apply_state(position: Vector3, hp: float, type_id_now := "walker") -> void:
	setup(type_id_now)
	_target = position
	var dead := hp <= 0.0
	if dead == _dead_tint:
		return
	_dead_tint = dead
	for i in _meshes.size():
		if is_instance_valid(_meshes[i]):
			(_meshes[i].material_override as StandardMaterial3D).albedo_color = \
				Color(0.12, 0.12, 0.12) if dead else _base_colors[i]


func _process(delta: float) -> void:
	global_position = global_position.lerp(_target, clampf(delta * 10.0, 0.0, 1.0))
