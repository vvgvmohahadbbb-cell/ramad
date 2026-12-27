extends RefCounted

## Phase 4: the eight walker archetypes. Each one is built from primitives so its
## SILHOUETTE differs at a glance — height, width, posture and limbs are what the
## player reads from 10 m away, not the colour. Both the simulated zombie and the
## client-side ghost use this builder, so what a guest sees is what the host has.
##
## Everything faces -Z. Origin is at the feet.

const TYPES := {
	"walker": {
		"name_ar": "زاحف",
		"speed": 2.3, "health": 60.0, "damage": 12.0,
		"attack_range": 1.9, "cooldown": 1.3, "weight": 40,
	},
	"runner": {
		"name_ar": "عدّاء",
		"speed": 4.4, "health": 40.0, "damage": 9.0,
		"attack_range": 1.7, "cooldown": 1.0, "weight": 22,
	},
	"brute": {
		"name_ar": "ضخم",
		"speed": 1.6, "health": 220.0, "damage": 26.0,
		"attack_range": 2.2, "cooldown": 1.6, "weight": 10,
	},
	"crawler": {
		"name_ar": "زاحف أرضي",
		"speed": 1.9, "health": 45.0, "damage": 14.0,
		"attack_range": 1.8, "cooldown": 1.1, "weight": 14,
	},
	"screamer": {
		"name_ar": "صارخ",
		"speed": 2.6, "health": 50.0, "damage": 10.0,
		"attack_range": 1.9, "cooldown": 1.2, "weight": 14,
	},
	"bloater": {
		"name_ar": "منتفخ",
		"speed": 1.2, "health": 300.0, "damage": 30.0,
		"attack_range": 2.0, "cooldown": 2.0, "weight": 8,
	},
	"spitter": {
		"name_ar": "باصق",
		"speed": 2.0, "health": 90.0, "damage": 16.0,
		"attack_range": 2.0, "cooldown": 1.4, "weight": 10,
	},
	"soldier": {
		"name_ar": "جندي",
		"speed": 2.8, "health": 140.0, "damage": 18.0,
		"attack_range": 2.0, "cooldown": 1.2, "weight": 8,
	},
}

const SKIN_GREEN := Color(0.40, 0.50, 0.34)
const SKIN_PALE := Color(0.52, 0.54, 0.44)
const SKIN_ROT := Color(0.46, 0.34, 0.30)
const SKIN_BLOOD := Color(0.55, 0.28, 0.26)
const CLOTH_GREY := Color(0.30, 0.30, 0.34)
const CLOTH_OLIVE := Color(0.29, 0.32, 0.26)
const CLOTH_DARK := Color(0.20, 0.19, 0.18)
const ARMOR := Color(0.36, 0.38, 0.40)


static func stats(type_id: String) -> Dictionary:
	return TYPES.get(type_id, TYPES["walker"])


static func type_ids() -> Array:
	return TYPES.keys()


## Builds the body and returns every animated part plus the gait the animator
## needs. Missing parts are simply absent from the dictionary.
static func build(host: Node3D, type_id: String) -> Dictionary:
	var body := Node3D.new()
	body.name = "Body"
	host.add_child(body)
	var out := {"body": body, "swing": 26.0, "bob": 0.03, "arm_l_x": -72.0, "arm_r_x": -80.0}
	match type_id:
		"runner":
			_build_runner(body, out)
		"brute":
			_build_brute(body, out)
		"crawler":
			_build_crawler(body, out)
		"screamer":
			_build_screamer(body, out)
		"bloater":
			_build_bloater(body, out)
		"spitter":
			_build_spitter(body, out)
		"soldier":
			_build_soldier(body, out)
		_:
			_build_walker(body, out)
	return out


static func _build_walker(body: Node3D, out: Dictionary) -> void:
	# Hunched, arms reaching, uneven legs: the baseline silhouette.
	_box(body, Vector3(0.46, 0.62, 0.26), Vector3(0, 1.10, 0), CLOTH_GREY)
	_box(body, Vector3(0.40, 0.18, 0.24), Vector3(0, 0.76, 0), CLOTH_DARK)
	out["head"] = _head(body, Vector3(0, 1.50, -0.04), Vector3(-18, 0, 0), Vector3(0.22, 0.24, 0.24), SKIN_GREEN)
	_box(out["head"], Vector3(0.16, 0.07, 0.10), Vector3(0, -0.10, -0.09), CLOTH_DARK)
	out["arm_l"] = _limb(body, Vector3(-0.30, 1.34, 0), Vector3(-72, 0, -12), Vector3(0.13, 0.52, 0.13), SKIN_GREEN, CLOTH_DARK)
	out["arm_r"] = _limb(body, Vector3(0.30, 1.34, 0), Vector3(-80, 0, 10), Vector3(0.13, 0.52, 0.13), SKIN_GREEN, CLOTH_DARK)
	out["leg_l"] = _limb(body, Vector3(-0.14, 0.72, 0), Vector3.ZERO, Vector3(0.16, 0.70, 0.18), CLOTH_DARK, null)
	out["leg_r"] = _limb(body, Vector3(0.14, 0.72, 0), Vector3.ZERO, Vector3(0.16, 0.70, 0.18), CLOTH_DARK, null)


static func _build_runner(body: Node3D, out: Dictionary) -> void:
	# Tall, thin, upright, arms trailing behind — reads as "it is faster than you".
	_box(body, Vector3(0.34, 0.70, 0.22), Vector3(0, 1.18, 0), CLOTH_OLIVE)
	_box(body, Vector3(0.28, 0.14, 0.20), Vector3(0, 0.82, 0), CLOTH_DARK)
	out["head"] = _head(body, Vector3(0, 1.64, -0.02), Vector3(-8, 0, 0), Vector3(0.19, 0.21, 0.21), SKIN_BLOOD)
	out["arm_l"] = _limb(body, Vector3(-0.23, 1.44, 0.02), Vector3(38, 0, -8), Vector3(0.10, 0.62, 0.10), SKIN_BLOOD, CLOTH_DARK)
	out["arm_r"] = _limb(body, Vector3(0.23, 1.44, 0.02), Vector3(42, 0, 8), Vector3(0.10, 0.62, 0.10), SKIN_BLOOD, CLOTH_DARK)
	out["leg_l"] = _limb(body, Vector3(-0.12, 0.84, 0), Vector3.ZERO, Vector3(0.13, 0.82, 0.15), CLOTH_DARK, null)
	out["leg_r"] = _limb(body, Vector3(0.12, 0.84, 0), Vector3.ZERO, Vector3(0.13, 0.82, 0.15), CLOTH_DARK, null)
	out["swing"] = 40.0
	out["bob"] = 0.05
	out["arm_l_x"] = 38.0
	out["arm_r_x"] = 42.0


static func _build_brute(body: Node3D, out: Dictionary) -> void:
	# Twice as wide as anything else, head sunk between huge shoulders.
	_box(body, Vector3(0.86, 0.72, 0.44), Vector3(0, 1.22, 0), CLOTH_GREY)
	_box(body, Vector3(0.66, 0.20, 0.36), Vector3(0, 0.82, 0), CLOTH_DARK)
	_box(body, Vector3(0.30, 0.22, 0.30), Vector3(-0.44, 1.50, 0), SKIN_PALE)
	_box(body, Vector3(0.30, 0.22, 0.30), Vector3(0.44, 1.50, 0), SKIN_PALE)
	out["head"] = _head(body, Vector3(0, 1.56, -0.10), Vector3(-10, 0, 0), Vector3(0.20, 0.20, 0.20), SKIN_PALE)
	out["arm_l"] = _limb(body, Vector3(-0.52, 1.40, 0), Vector3(-58, 0, -6), Vector3(0.22, 0.62, 0.22), SKIN_PALE, CLOTH_DARK)
	out["arm_r"] = _limb(body, Vector3(0.52, 1.40, 0), Vector3(-62, 0, 6), Vector3(0.22, 0.62, 0.22), SKIN_PALE, CLOTH_DARK)
	out["leg_l"] = _limb(body, Vector3(-0.22, 0.74, 0), Vector3.ZERO, Vector3(0.24, 0.70, 0.24), CLOTH_DARK, null)
	out["leg_r"] = _limb(body, Vector3(0.22, 0.74, 0), Vector3.ZERO, Vector3(0.24, 0.70, 0.24), CLOTH_DARK, null)
	out["swing"] = 16.0
	out["bob"] = 0.02
	out["arm_l_x"] = -58.0
	out["arm_r_x"] = -62.0


static func _build_crawler(body: Node3D, out: Dictionary) -> void:
	# Flat to the ground, torso horizontal, legs dragging behind: half the height
	# of a walker, which is the whole point.
	_box(body, Vector3(0.40, 0.30, 0.66), Vector3(0, 0.42, 0.04), CLOTH_DARK)
	out["head"] = _head(body, Vector3(0, 0.50, -0.42), Vector3(-24, 0, 0), Vector3(0.22, 0.20, 0.22), SKIN_ROT)
	out["arm_l"] = _limb(body, Vector3(-0.22, 0.52, -0.16), Vector3(-102, 0, -8), Vector3(0.12, 0.50, 0.12), SKIN_ROT, null)
	out["arm_r"] = _limb(body, Vector3(0.22, 0.52, -0.16), Vector3(-104, 0, 8), Vector3(0.12, 0.50, 0.12), SKIN_ROT, null)
	out["leg_l"] = _limb(body, Vector3(-0.13, 0.34, 0.34), Vector3(74, 0, 0), Vector3(0.14, 0.50, 0.14), CLOTH_DARK, null)
	out["leg_r"] = _limb(body, Vector3(0.13, 0.34, 0.34), Vector3(78, 0, 0), Vector3(0.14, 0.50, 0.14), CLOTH_DARK, null)
	out["swing"] = 18.0
	out["bob"] = 0.01
	out["arm_l_x"] = -102.0
	out["arm_r_x"] = -104.0


static func _build_screamer(body: Node3D, out: Dictionary) -> void:
	# Long neck and a jaw hanging open, arms up: unmistakable in a crowd.
	_box(body, Vector3(0.36, 0.56, 0.24), Vector3(0, 1.06, 0), CLOTH_OLIVE)
	_box(body, Vector3(0.10, 0.30, 0.10), Vector3(0, 1.44, -0.02), SKIN_PALE)
	out["head"] = _head(body, Vector3(0, 1.66, -0.02), Vector3(-6, 0, 0), Vector3(0.26, 0.20, 0.22), SKIN_PALE)
	var jaw := _box(out["head"], Vector3(0.22, 0.09, 0.18), Vector3(0, -0.14, -0.06), CLOTH_DARK)
	jaw.rotation_degrees = Vector3(28, 0, 0)
	out["arm_l"] = _limb(body, Vector3(-0.24, 1.30, 0), Vector3(-158, 0, -14), Vector3(0.11, 0.54, 0.11), SKIN_PALE, null)
	out["arm_r"] = _limb(body, Vector3(0.24, 1.30, 0), Vector3(-162, 0, 14), Vector3(0.11, 0.54, 0.11), SKIN_PALE, null)
	out["leg_l"] = _limb(body, Vector3(-0.13, 0.78, 0), Vector3.ZERO, Vector3(0.15, 0.76, 0.16), CLOTH_DARK, null)
	out["leg_r"] = _limb(body, Vector3(0.13, 0.78, 0), Vector3.ZERO, Vector3(0.15, 0.76, 0.16), CLOTH_DARK, null)
	out["swing"] = 22.0
	out["arm_l_x"] = -158.0
	out["arm_r_x"] = -162.0


static func _build_bloater(body: Node3D, out: Dictionary) -> void:
	# A belly the size of a barrel on stubby legs; the widest, roundest shape.
	var belly := _box(body, Vector3(0.92, 0.86, 0.78), Vector3(0, 0.98, 0), Color(0.42, 0.38, 0.26))
	belly.rotation_degrees = Vector3(0, 0, 3)
	out["head"] = _head(body, Vector3(0, 1.52, -0.16), Vector3(-14, 0, 0), Vector3(0.18, 0.18, 0.18), Color(0.50, 0.46, 0.34))
	out["arm_l"] = _limb(body, Vector3(-0.52, 1.16, 0), Vector3(-40, 0, -30), Vector3(0.16, 0.34, 0.16), Color(0.50, 0.46, 0.34), null)
	out["arm_r"] = _limb(body, Vector3(0.52, 1.16, 0), Vector3(-40, 0, 30), Vector3(0.16, 0.34, 0.16), Color(0.50, 0.46, 0.34), null)
	out["leg_l"] = _limb(body, Vector3(-0.24, 0.46, 0), Vector3.ZERO, Vector3(0.22, 0.44, 0.22), CLOTH_DARK, null)
	out["leg_r"] = _limb(body, Vector3(0.24, 0.46, 0), Vector3.ZERO, Vector3(0.22, 0.44, 0.22), CLOTH_DARK, null)
	out["swing"] = 12.0
	out["bob"] = 0.015
	out["arm_l_x"] = -40.0
	out["arm_r_x"] = -40.0


static func _build_spitter(body: Node3D, out: Dictionary) -> void:
	# Hunchback with one long arm and one short one: lopsided on purpose.
	_box(body, Vector3(0.44, 0.58, 0.30), Vector3(0, 1.06, 0), CLOTH_OLIVE)
	_box(body, Vector3(0.40, 0.32, 0.36), Vector3(0, 1.38, 0.14), SKIN_ROT)
	out["head"] = _head(body, Vector3(0, 1.36, -0.28), Vector3(-26, 0, 0), Vector3(0.22, 0.22, 0.24), SKIN_ROT)
	out["arm_l"] = _limb(body, Vector3(-0.32, 1.30, 0), Vector3(-88, 0, -10), Vector3(0.12, 0.78, 0.12), SKIN_ROT, null)
	out["arm_r"] = _limb(body, Vector3(0.30, 1.28, 0), Vector3(-52, 0, 8), Vector3(0.12, 0.40, 0.12), SKIN_ROT, null)
	out["leg_l"] = _limb(body, Vector3(-0.17, 0.72, 0), Vector3.ZERO, Vector3(0.16, 0.68, 0.18), CLOTH_DARK, null)
	out["leg_r"] = _limb(body, Vector3(0.17, 0.72, 0), Vector3.ZERO, Vector3(0.16, 0.68, 0.18), CLOTH_DARK, null)
	out["swing"] = 20.0
	out["arm_l_x"] = -88.0
	out["arm_r_x"] = -52.0


static func _build_soldier(body: Node3D, out: Dictionary) -> void:
	# Upright and armoured: helmet, shoulder pads, straight arms, no hunch.
	_box(body, Vector3(0.50, 0.66, 0.28), Vector3(0, 1.16, 0), ARMOR)
	_box(body, Vector3(0.42, 0.16, 0.24), Vector3(0, 0.80, 0), CLOTH_DARK)
	_box(body, Vector3(0.24, 0.20, 0.32), Vector3(-0.34, 1.44, 0), ARMOR)
	_box(body, Vector3(0.24, 0.20, 0.32), Vector3(0.34, 1.44, 0), ARMOR)
	out["head"] = _head(body, Vector3(0, 1.58, 0), Vector3(0, 0, 0), Vector3(0.20, 0.22, 0.22), SKIN_PALE)
	_box(out["head"], Vector3(0.26, 0.10, 0.28), Vector3(0, 0.12, 0.01), ARMOR)
	out["arm_l"] = _limb(body, Vector3(-0.33, 1.38, 0), Vector3(-18, 0, -4), Vector3(0.14, 0.56, 0.14), SKIN_PALE, CLOTH_DARK)
	out["arm_r"] = _limb(body, Vector3(0.33, 1.38, 0), Vector3(-22, 0, 4), Vector3(0.14, 0.56, 0.14), SKIN_PALE, CLOTH_DARK)
	out["leg_l"] = _limb(body, Vector3(-0.14, 0.76, 0), Vector3.ZERO, Vector3(0.17, 0.74, 0.18), CLOTH_DARK, null)
	out["leg_r"] = _limb(body, Vector3(0.14, 0.76, 0), Vector3.ZERO, Vector3(0.17, 0.74, 0.18), CLOTH_DARK, null)
	out["swing"] = 24.0
	out["arm_l_x"] = -18.0
	out["arm_r_x"] = -22.0


static func _head(parent: Node3D, position: Vector3, rotation: Vector3, size: Vector3, color: Color) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = "Head"
	pivot.position = position
	pivot.rotation_degrees = rotation
	parent.add_child(pivot)
	_box(pivot, size, Vector3(0, 0.02, 0), color)
	return pivot


## A limb is a pivot at the joint plus a box hanging below it, so rotating the
## pivot swings the whole limb.
static func _limb(parent: Node3D, position: Vector3, rotation: Vector3, size: Vector3, color: Color, end_color) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = position
	pivot.rotation_degrees = rotation
	parent.add_child(pivot)
	_box(pivot, size, Vector3(0, -size.y * 0.5, 0), color)
	if end_color != null:
		_box(pivot, Vector3(size.x + 0.02, 0.11, size.z + 0.03), Vector3(0, -size.y - 0.04, -0.02), end_color)
	return pivot


static func _box(parent: Node3D, size: Vector3, position: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	node.mesh = box
	node.position = position
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	node.material_override = mat
	parent.add_child(node)
	return node
