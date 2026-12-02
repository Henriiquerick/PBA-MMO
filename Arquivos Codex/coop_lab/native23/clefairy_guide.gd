extends Node3D










const LEAD: = 2.5

const ARRIVE: = 2.4
const SPEED: = 4.2

var pet: Creature
var room: Node3D
var points: PackedVector2Array = PackedVector2Array()
var _cum: PackedFloat32Array = PackedFloat32Array()
var _total: = 0.0

var _s: = 0.0
var _player: Node3D
var _done: = false




func setup(p_pet: Creature, p_points: Array, p_room: Node3D) -> void :
	pet = p_pet
	room = p_room
	points = PackedVector2Array(p_points)
	_cum.resize(points.size())
	var acc: = 0.0
	for i in points.size():
		_cum[i] = acc
		if i > 0:
			acc += points[i - 1].distance_to(points[i])
	_total = acc
	_s = project(local(pet.global_position))
	_player = get_tree().get_first_node_in_group("player")


func _physics_process(delta: float) -> void :
	if _done:
		return
	if pet == null or not is_instance_valid(pet) or room == null or not is_instance_valid(room):
		_abort()
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return

	var story: = get_node_or_null("/root/Story")
	if story != null and bool(story.get("running")):
		return
	var ps: = project(local(_player.global_position))
	if _s - ps <= LEAD and _s < _total:
		_s = minf(_total, _s + SPEED * delta)
	var at: = position_at(_s)
	pet.global_position = Vector3(room.global_position.x + at.x, pet.global_position.y, 
		room.global_position.z + at.y)
	var moving: = _s < _total and _s - ps <= LEAD
	if moving:
		pet.facing = heading(_s)
	pet._animate(delta, moving)
	var door: = points[points.size() - 1] if not points.is_empty() else Vector2.ZERO
	if local(_player.global_position).distance_to(door) <= ARRIVE and _s >= _total - 0.4:
		_finish()



func _finish() -> void :
	if _done:
		return
	_done = true
	Game.flags["mm06_guide_done"] = true
	if is_instance_valid(pet):
		pet.queue_free()
	queue_free()



func _abort() -> void :
	_done = true
	queue_free()


func local(world: Vector3) -> Vector2:
	return Vector2(world.x - room.global_position.x, world.z - room.global_position.z)



func project(p: Vector2) -> float:
	if points.size() < 2:
		return 0.0
	var best: = INF
	var s: = 0.0
	for i in points.size() - 1:
		var a: = points[i]
		var seg: = points[i + 1] - a
		var l2: = seg.length_squared()
		var t: = 0.0 if l2 <= 0.0 else clampf((p - a).dot(seg) / l2, 0.0, 1.0)
		var d: = (a + seg * t).distance_to(p)
		if d < best:
			best = d
			s = _cum[i] + seg.length() * t
	return s


func position_at(s: float) -> Vector2:
	if points.is_empty():
		return Vector2.ZERO
	for i in points.size() - 1:
		if s <= _cum[i + 1] or i == points.size() - 2:
			var seg: = points[i + 1] - points[i]
			var l: = seg.length()
			var t: = 0.0 if l <= 0.0 else clampf((s - _cum[i]) / l, 0.0, 1.0)
			return points[i] + seg * t
	return points[points.size() - 1]


func heading(s: float) -> Vector3:
	var d: = position_at(minf(_total, s + 0.2)) - position_at(maxf(0.0, s - 0.2))
	return Vector3(d.x, 0.0, d.y).normalized() if d.length() > 0.01 else Vector3(0, 0, 1)
