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

# Two skin tones and two cloth tones only: the archetypes must be told apart by
# SHAPE at 10 m, not by colour. Anything else reads as a palette swap.
const SKIN_GREEN := Color(0.40, 0.50, 0.34)
const SKIN_PALE := Color(0.46, 0.50, 0.40)
const SKIN_ROT := SKIN_PALE
const SKIN_BLOOD := SKIN_GREEN
const CLOTH_GREY := Color(0.30, 0.30, 0.34)
const CLOTH_OLIVE := Color(0.32, 0.33, 0.28)
const CLOTH_DARK := Color(0.20, 0.19, 0.18)
const ARMOR := Color(0.34, 0.36, 0.38)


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
	# The tallest thin shape on the field, arms trailing behind, head craned forward.
	_box(body, Vector3(0.30, 0.78, 0.20), Vector3(0, 1.30, 0), CLOTH_OLIVE)
	_box(body, Vector3(0.26, 0.12, 0.18), Vector3(0, 0.88, 0), CLOTH_DARK)
	out["head"] = _head(body, Vector3(0, 1.78, -0.06), Vector3(-14, 0, 0), Vector3(0.18, 0.20, 0.20), SKIN_GREEN)
	out["arm_l"] = _limb(body, Vector3(-0.21, 1.56, 0.04), Vector3(46, 0, -6), Vector3(0.09, 0.66, 0.09), SKIN_GREEN, CLOTH_DARK)
	out["arm_r"] = _limb(body, Vector3(0.21, 1.56, 0.04), Vector3(50, 0, 6), Vector3(0.09, 0.66, 0.09), SKIN_GREEN, CLOTH_DARK)
	out["leg_l"] = _limb(body, Vector3(-0.11, 0.92, 0), Vector3.ZERO, Vector3(0.12, 0.90, 0.14), CLOTH_DARK, null)
	out["leg_r"] = _limb(body, Vector3(0.11, 0.92, 0), Vector3.ZERO, Vector3(0.12, 0.90, 0.14), CLOTH_DARK, null)
	out["swing"] = 42.0
	out["bob"] = 0.05
	out["arm_l_x"] = 46.0
	out["arm_r_x"] = 50.0


static func _build_brute(body: Node3D, out: Dictionary) -> void:
	# Nearly twice the width of a walker, head sunk between slab shoulders: the
	# shape is a wall with legs.
	_box(body, Vector3(1.16, 0.80, 0.56), Vector3(0, 1.26, 0), CLOTH_GREY)
	_box(body, Vector3(0.90, 0.22, 0.46), Vector3(0, 0.82, 0), CLOTH_DARK)
	_box(body, Vector3(0.42, 0.30, 0.40), Vector3(-0.60, 1.58, 0), CLOTH_OLIVE)
	_box(body, Vector3(0.42, 0.30, 0.40), Vector3(0.60, 1.58, 0), CLOTH_OLIVE)
	out["head"] = _head(body, Vector3(0, 1.62, -0.14), Vector3(-8, 0, 0), Vector3(0.22, 0.20, 0.20), SKIN_PALE)
	out["arm_l"] = _limb(body, Vector3(-0.70, 1.44, 0), Vector3(-52, 0, -4), Vector3(0.28, 0.72, 0.28), SKIN_PALE, CLOTH_DARK)
	out["arm_r"] = _limb(body, Vector3(0.70, 1.44, 0), Vector3(-56, 0, 4), Vector3(0.28, 0.72, 0.28), SKIN_PALE, CLOTH_DARK)
	out["leg_l"] = _limb(body, Vector3(-0.28, 0.78, 0), Vector3.ZERO, Vector3(0.28, 0.74, 0.28), CLOTH_DARK, null)
	out["leg_r"] = _limb(body, Vector3(0.28, 0.78, 0), Vector3.ZERO, Vector3(0.28, 0.74, 0.28), CLOTH_DARK, null)
	out["swing"] = 14.0
	out["bob"] = 0.02
	out["arm_l_x"] = -52.0
	out["arm_r_x"] = -56.0


static func _build_crawler(body: Node3D, out: Dictionary) -> void:
	# A man on his belly, propped up on both arms: long flat torso along the
	# ground, chest lifted, head up and forward, arms planted ahead, legs dragging.
	_box(body, Vector3(0.46, 0.30, 0.94), Vector3(0, 0.28, 0.16), CLOTH_GREY)       # hips + belly
	var chest := _box(body, Vector3(0.46, 0.42, 0.46), Vector3(0, 0.50, -0.30), CLOTH_OLIVE)
	chest.rotation_degrees = Vector3(-28, 0, 0)
	_box(body, Vector3(0.18, 0.18, 0.26), Vector3(0, 0.72, -0.50), SKIN_PALE)        # neck
	out["head"] = _head(body, Vector3(0, 0.86, -0.60), Vector3(-30, 0, 0), Vector3(0.26, 0.24, 0.26), SKIN_PALE)
	_box(out["head"], Vector3(0.18, 0.07, 0.12), Vector3(0, -0.10, -0.10), CLOTH_DARK)   # open mouth
	# arms planted in front, hands flat on the ground
	out["arm_l"] = _limb(body, Vector3(-0.30, 0.62, -0.34), Vector3(-62, 0, -14), Vector3(0.15, 0.56, 0.15), SKIN_PALE, null)
	_box(out["arm_l"], Vector3(0.17, 0.11, 0.24), Vector3(0, -0.62, -0.02), CLOTH_DARK)
	out["arm_r"] = _limb(body, Vector3(0.30, 0.62, -0.34), Vector3(-68, 0, 14), Vector3(0.15, 0.56, 0.15), SKIN_PALE, null)
	_box(out["arm_r"], Vector3(0.17, 0.11, 0.24), Vector3(0, -0.62, -0.02), CLOTH_DARK)
	# legs dragging behind, knee bent
	out["leg_l"] = _limb(body, Vector3(-0.15, 0.26, 0.58), Vector3(86, 0, -8), Vector3(0.17, 0.54, 0.17), CLOTH_DARK, null)
	_box(out["leg_l"], Vector3(0.16, 0.44, 0.16), Vector3(0, -0.64, 0.12), CLOTH_DARK)
	out["leg_r"] = _limb(body, Vector3(0.15, 0.26, 0.58), Vector3(92, 0, 8), Vector3(0.17, 0.54, 0.17), CLOTH_DARK, null)
	_box(out["leg_r"], Vector3(0.16, 0.44, 0.16), Vector3(0, -0.64, 0.12), CLOTH_DARK)
	out["swing"] = 24.0
	out["bob"] = 0.02
	out["arm_l_x"] = -62.0
	out["arm_r_x"] = -68.0


static func _build_screamer(body: Node3D, out: Dictionary) -> void:
	# The tallest silhouette: a long bare neck holding the head above the crowd,
	# jaw hanging open, both arms straight up.
	_box(body, Vector3(0.34, 0.60, 0.22), Vector3(0, 1.06, 0), CLOTH_OLIVE)
	_box(body, Vector3(0.12, 0.44, 0.12), Vector3(0, 1.58, -0.02), SKIN_PALE)
	out["head"] = _head(body, Vector3(0, 1.90, -0.02), Vector3(-4, 0, 0), Vector3(0.28, 0.22, 0.24), SKIN_PALE)
	var jaw := _box(out["head"], Vector3(0.24, 0.10, 0.20), Vector3(0, -0.15, -0.06), CLOTH_DARK)
	jaw.rotation_degrees = Vector3(32, 0, 0)
	out["arm_l"] = _limb(body, Vector3(-0.22, 1.32, 0), Vector3(-172, 0, -12), Vector3(0.10, 0.60, 0.10), SKIN_PALE, null)
	out["arm_r"] = _limb(body, Vector3(0.22, 1.32, 0), Vector3(-176, 0, 12), Vector3(0.10, 0.60, 0.10), SKIN_PALE, null)
	out["leg_l"] = _limb(body, Vector3(-0.13, 0.76, 0), Vector3.ZERO, Vector3(0.15, 0.76, 0.16), CLOTH_DARK, null)
	out["leg_r"] = _limb(body, Vector3(0.13, 0.76, 0), Vector3.ZERO, Vector3(0.15, 0.76, 0.16), CLOTH_DARK, null)
	out["swing"] = 22.0
	out["arm_l_x"] = -172.0
	out["arm_r_x"] = -176.0


static func _build_bloater(body: Node3D, out: Dictionary) -> void:
	# Wider than tall: a belly as wide as the brute's shoulders on stubby legs.
	_box(body, Vector3(1.10, 0.90, 0.92), Vector3(0, 0.96, 0), CLOTH_OLIVE)
	_box(body, Vector3(0.70, 0.30, 0.60), Vector3(0, 1.46, -0.06), SKIN_PALE)
	out["head"] = _head(body, Vector3(0, 1.62, -0.20), Vector3(-12, 0, 0), Vector3(0.20, 0.20, 0.20), SKIN_PALE)
	out["arm_l"] = _limb(body, Vector3(-0.62, 1.16, 0), Vector3(-34, 0, -34), Vector3(0.18, 0.36, 0.18), SKIN_PALE, null)
	out["arm_r"] = _limb(body, Vector3(0.62, 1.16, 0), Vector3(-34, 0, 34), Vector3(0.18, 0.36, 0.18), SKIN_PALE, null)
	out["leg_l"] = _limb(body, Vector3(-0.28, 0.48, 0), Vector3.ZERO, Vector3(0.24, 0.46, 0.24), CLOTH_DARK, null)
	out["leg_r"] = _limb(body, Vector3(0.28, 0.48, 0), Vector3.ZERO, Vector3(0.24, 0.46, 0.24), CLOTH_DARK, null)
	out["swing"] = 10.0
	out["bob"] = 0.015
	out["arm_l_x"] = -34.0
	out["arm_r_x"] = -34.0


static func _build_spitter(body: Node3D, out: Dictionary) -> void:
	# A pronounced hump above the shoulders and one arm far longer than the other:
	# lopsided on purpose, so it never reads as a plain walker.
	_box(body, Vector3(0.42, 0.56, 0.28), Vector3(0, 1.02, 0), CLOTH_OLIVE)
	_box(body, Vector3(0.52, 0.44, 0.46), Vector3(0, 1.44, 0.16), SKIN_PALE)
	out["head"] = _head(body, Vector3(0, 1.34, -0.34), Vector3(-34, 0, 0), Vector3(0.22, 0.22, 0.24), SKIN_PALE)
	out["arm_l"] = _limb(body, Vector3(-0.34, 1.30, 0), Vector3(-92, 0, -8), Vector3(0.12, 0.92, 0.12), SKIN_PALE, CLOTH_DARK)
	out["arm_r"] = _limb(body, Vector3(0.30, 1.26, 0), Vector3(-46, 0, 6), Vector3(0.12, 0.34, 0.12), SKIN_PALE, null)
	out["leg_l"] = _limb(body, Vector3(-0.18, 0.72, 0), Vector3.ZERO, Vector3(0.16, 0.68, 0.18), CLOTH_DARK, null)
	out["leg_r"] = _limb(body, Vector3(0.18, 0.72, 0), Vector3.ZERO, Vector3(0.16, 0.68, 0.18), CLOTH_DARK, null)
	out["swing"] = 20.0
	out["arm_l_x"] = -92.0
	out["arm_r_x"] = -46.0


static func _build_soldier(body: Node3D, out: Dictionary) -> void:
	# Upright, armoured, square: helmet, wide shoulder pads, straight arms. The
	# only archetype that stands perfectly straight.
	_box(body, Vector3(0.56, 0.72, 0.30), Vector3(0, 1.22, 0), ARMOR)
	_box(body, Vector3(0.46, 0.16, 0.26), Vector3(0, 0.84, 0), CLOTH_DARK)
	_box(body, Vector3(0.34, 0.24, 0.36), Vector3(-0.40, 1.52, 0), ARMOR)
	_box(body, Vector3(0.34, 0.24, 0.36), Vector3(0.40, 1.52, 0), ARMOR)
	out["head"] = _head(body, Vector3(0, 1.72, 0), Vector3(0, 0, 0), Vector3(0.22, 0.24, 0.24), SKIN_PALE)
	_box(out["head"], Vector3(0.30, 0.12, 0.32), Vector3(0, 0.14, 0.01), ARMOR)
	out["arm_l"] = _limb(body, Vector3(-0.38, 1.44, 0), Vector3(-14, 0, -4), Vector3(0.16, 0.60, 0.16), SKIN_PALE, CLOTH_DARK)
	out["arm_r"] = _limb(body, Vector3(0.38, 1.44, 0), Vector3(-18, 0, 4), Vector3(0.16, 0.60, 0.16), SKIN_PALE, CLOTH_DARK)
	out["leg_l"] = _limb(body, Vector3(-0.15, 0.80, 0), Vector3.ZERO, Vector3(0.18, 0.78, 0.19), CLOTH_DARK, null)
	out["leg_r"] = _limb(body, Vector3(0.15, 0.80, 0), Vector3.ZERO, Vector3(0.18, 0.78, 0.19), CLOTH_DARK, null)
	out["swing"] = 22.0
	out["arm_l_x"] = -14.0
	out["arm_r_x"] = -18.0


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
