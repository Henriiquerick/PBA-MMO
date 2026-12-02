extends RefCounted






const TARGET_SIDE: = 16.0
const K_MIN: = 0.6


const EASE_RATE: = 2.5

const SHRINK_WORLD: = false

const PROP_MARGIN: = 14.0

const NPC_MARGIN: = 4.0




const FIXED_K: = 0.6



static func factor(size: Vector2) -> float:
	if size.x <= 0.0 or size.y <= 0.0:
		return 1.0
	if FIXED_K > 0.0:
		return FIXED_K
	return clampf(sqrt(size.x * size.y) / TARGET_SIDE, K_MIN, 1.0)




static func apply_sprite(node: Node, k: float) -> void :
	var s = node.get("sprite") if is_instance_valid(node) else null
	if not (s is Sprite3D):
		return
	if not s.has_meta("cast0"):
		s.set_meta("cast0", [s.scale, s.position.y])
	var rest: Array = s.get_meta("cast0")
	s.scale = rest[0] * k
	s.position.y = float(rest[1]) * k


static func restore_sprite(node: Node) -> void :
	var s = node.get("sprite") if is_instance_valid(node) else null
	if not (s is Sprite3D) or not s.has_meta("cast0"):
		return
	var rest: Array = s.get_meta("cast0")
	s.scale = rest[0]
	s.position.y = float(rest[1])
	s.remove_meta("cast0")



static func apply_node(n: Node3D, k: float) -> void :
	if not n.has_meta("cast0"):
		n.set_meta("cast0", n.scale)
	n.scale = n.get_meta("cast0") * k


static func restore_node(n: Node3D) -> void :
	if is_instance_valid(n) and n.has_meta("cast0"):
		n.scale = n.get_meta("cast0")
		n.remove_meta("cast0")
