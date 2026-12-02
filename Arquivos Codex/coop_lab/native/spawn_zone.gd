extends Node3D













@export_file("*.json") var encounter_table: = "res://data/encounters/route_1.json"


@export var size: = Vector2.ZERO
@export var radius: = 8.0
@export var max_alive: = 3
@export var respawn_min: = 8.0
@export var respawn_max: = 12.0
@export var min_player_dist: = 14.0


@export var roam_radius: = 0.0


@export var mode: = "visible"


@export var arena_size: = Vector2.ZERO
@export var arena_center: = Vector3.INF


const WATER_LAYER: = 8

const ENC: = preload("res://scripts/encounters.gd")

const HerdScript: = preload("res://scripts/world/herd.gd")

const FlyerScript: = preload("res://scripts/world/flyer.gd")


@export var pois: Array = []




const AMPHIBIOUS: = ["Poliwag", "Poliwhirl", "Psyduck", "Golduck", "Slowpoke", "Slowbro"]
const VISIT_MIN: = 20.0
const VISIT_MAX: = 30.0
const VISIT_DIST_MIN: = 4.0
const VISIT_DIST_MAX: = 8.0
const VISIT_ARRIVE_MIN: = 5.0
const BOUNDARIES: = [360.0, 1050.0]
const HALF_WINDOW: = 30.0
const DAY_MINUTES: = 1440.0
const NEAR_RANGE: = 30.0


const ShinyPity: = preload("res://scripts/shiny_pity.gd")

var _alive: Array = []
var _pending: Array = []
var _herds: Array = []


var _max_herds: = -1
var _herd_timer: = -1.0
var _obstacles: Dictionary = {}
var _wild_pois: Array = []
var _wild_pois_loaded: = false
var _pois_loaded: = false
var _sprites_ready: = false
var _filled: = false
static var _fill_frame: = -1
var _win: = -1.0
var _events: Array = []

func _ready() -> void :
	add_to_group("spawn_zone")

	if mode != "swim" and float(get_parent().get_meta("sun_scale", -1.0)) == 0.0:
		add_to_group("cave_zone")
	await Encounters.prepare_table(encounter_table)
	_sprites_ready = true


func _physics_process(delta: float) -> void :
	if not _sprites_ready:
		return
	if Debug.no_encounters:
		return


	var zone: = get_parent().get_parent()
	if zone and zone.get("is_built") == false:
		return
	if zone and zone.get("is_decorated") == false:
		return
	_alive = _alive.filter( func(c): return is_instance_valid(c))
	_herds = _herds.filter( func(h): return is_instance_valid(h) and _herd_alive(h))

	while _live() + _pending.size() < max_alive:
		_pending.append(randf_range(respawn_min, respawn_max))
	if not _filled:




		var w: Node = zone.get_node_or_null("World") if zone else null
		if _fill_frame == Engine.get_physics_frames() and not (w != null and w.get("boosted") == true):
			return
		_fill_frame = Engine.get_physics_frames()
		_filled = true
		_pending.clear()
		var guard: = 0
		while _live() < max_alive and guard < max_alive + 2:
			guard += 1
			if _spawn(false) <= 0:
				break
		for i in max_herds():
			_spawn_herd(false)
		return

	if (Engine.get_physics_frames() + get_instance_id()) % 8 == 0:
		_transition_tick()
	if Battle.in_battle:
		return
	for i in range(_pending.size() - 1, -1, -1):
		_pending[i] -= delta
		if _pending[i] > 0.0:
			continue
		if _live() >= max_alive:
			continue
		var n: = _spawn(true)
		if n > 0:
			_pending.remove_at(i)

			for k in n - 1:
				if not _pending.is_empty():
					_pending.remove_at(_pending.size() - 1)
		else:
			_pending[i] = 5.0
	_visit_tick(delta)
	_herd_tick(delta)



func _near_player(pos: Vector3) -> bool:
	var p: = Game.get_player()
	return p != null and pos.distance_to(p.global_position) <= NEAR_RANGE




func _spawn(hidden_from_player: bool) -> int:
	var e: = Encounters.roll(encounter_table, mode, Encounters.ctx_at(global_position))
	return _spawn_group(e, 1, hidden_from_player)



func _spawn_herd(hidden_from_player: bool) -> int:
	var e: Dictionary = {}
	for k in 10:
		var r: = Encounters.roll(encounter_table, mode, Encounters.ctx_at(global_position))
		if r.has("herd"):
			e = r
			break
	if e.is_empty():
		return 0
	var n: = HerdScript.roll_size(e, HerdScript.MAX_BODIES, 0, randf())
	return _spawn_group(e, n, hidden_from_player) if n >= 2 else 0


func _spawn_group(e: Dictionary, n: int, hidden_from_player: bool) -> int:
	if e.is_empty():
		return 0


	var arrival: = hidden_from_player
	var pos: = _free_point(hidden_from_player and not arrival)
	if pos != Vector3.INF and arrival:
		pos = _arrival_point(pos)
	if pos == Vector3.INF:
		return 0
	var _p1: = Time.get_ticks_usec()
	var bodies: Array = [_spawn_entry(e, pos, _roll_shiny(_near_player(pos)))]
	P1Prof.span("spawn body %s" % String(e.get("species", "?")), Time.get_ticks_usec() - _p1)
	if n > 1 and size.x > 0.0 and size.y > 0.0:
		var area: = Rect2(Vector2(global_position.x, global_position.z) - size * 0.5, size)
		var obst: = _zone_obstacles()
		for i in range(1, n):
			var p: = _member_point(pos, i, n, area, obst)
			if p == Vector3.INF:
				break
			bodies.append(_spawn_entry(e, p))
	var h: Node = null
	if bodies.size() > 1:
		h = HerdScript.new()
		get_parent().add_child(h)
		h.setup(bodies, global_position, size, radius, _pois(), _zone_wild_pois())
		for b in bodies:
			b.herd = h
			b.set_meta("herd", h)
		_herds.append(h)

	if bodies[0].combat != null and bodies[0].combat.can_fly():
		var fl: Node = FlyerScript.new()
		get_parent().add_child(fl)
		var ground: Array = []
		for b in bodies:
			ground.append(b.global_position.y)
			b.flyer = fl
		fl.setup(bodies, _zone_rect(), global_position, ground)
		if h != null:
			h.flyer = fl
		if hidden_from_player or randf() < 0.5:
			fl.fly_in()
	_visit_assign(bodies, h, hidden_from_player)
	P1Prof.span("spawn group of %d %s" % [bodies.size(), String(e.get("species", "?"))], Time.get_ticks_usec() - _p1)
	return bodies.size()









func _roll_shiny(near: bool, rng: RandomNumberGenerator = null) -> bool:
	return near and ShinyPity.roll(Time.get_ticks_msec() / 1000.0, rng)


func _visit_assign(bodies: Array, herd: Node, respawn: bool) -> void :
	var left: = randf_range(VISIT_MIN, VISIT_MAX) if respawn else randf_range(10.0, VISIT_MAX)
	if bodies[0].mon != null and bodies[0].mon.shiny:
		left *= 2.0
	if herd != null:
		herd.visit_left = left
		herd.start_now()
	else:
		bodies[0].visit_left = left
		bodies[0].visit_cb = _visit_begin
	var p: = Game.get_player()
	if respawn and bodies[0].flyer == null and p != null\
	and bodies[0].global_position.distance_to(p.global_position) <= NEAR_RANGE:
		for b in bodies:
			b.emerge()
	if bodies[0].mon != null and bodies[0].mon.shiny:
		Vfx.shiny_sparkle(bodies[0])




func _arrival_point(pos: Vector3) -> Vector3:
	var p: = Game.get_player()
	if p == null:
		return pos
	if mode != "swim" and pos.distance_to(p.global_position) <= NEAR_RANGE:
		var g: = _nearest_grass(pos)
		if g.is_finite():
			pos = g
	return pos if pos.distance_to(p.global_position) >= VISIT_ARRIVE_MIN else Vector3.INF



func _visit_begin(c: Node) -> void :
	if mode == "swim":

		if _can_climb_out(c) and c.visit_poi():
			return
		c.visit_to = _water_point(c.global_position)
		return
	if c.visit_poi():
		return
	c.visit_to = _visit_point(c.global_position)


func _can_climb_out(c: Node) -> bool:
	return AMPHIBIOUS.has(String(c.species)) and bool(Encounters.ctx_at(c.global_position).get("wet", false))



func _water_point(from: Vector3) -> Vector3:
	var rects: = _water_rects()
	for i in 12:
		var q: = Vector2(from.x, from.z) + Vector2.from_angle(randf() * TAU) * randf_range(VISIT_DIST_MIN, VISIT_DIST_MAX)
		if _water_clear(rects, q, 0.8):
			return Vector3(q.x, from.y, q.y)
	return Vector3.INF




func _water_clear(rects: Array, q: Vector2, margin: float) -> bool:
	for d in [Vector2.ZERO, Vector2(margin, 0), Vector2( - margin, 0), Vector2(0, margin), Vector2(0, - margin)]:
		var hit: = false
		for r: Rect2 in rects:
			if r.has_point(q + d):
				hit = true
				break
		if not hit:
			return false
	return true




func _visit_point(from: Vector3) -> Vector3:
	var area: = _zone_rect()
	var obst: = _zone_obstacles()
	var a2: = Vector2(from.x, from.z)
	for i in 12:
		var q: = a2 + Vector2.from_angle(randf() * TAU) * randf_range(VISIT_DIST_MIN, VISIT_DIST_MAX)
		if area.has_point(q) and HerdScript.point_clear(q, obst, 0.6)\
		and HerdScript.segment_clear(a2, q, obst.circles, obst.rects):
			return Vector3(q.x, Game.ground_y(Vector3(q.x, from.y, q.y), from.y), q.y)
	return Vector3.INF




func _visit_tick(delta: float) -> void :
	for c in _alive:
		if not is_instance_valid(c) or c.leaving or c.has_meta("herd") or c.visit_left < 0.0 or c.visit_paused():
			continue
		c.visit_left -= delta
		if c.visit_left <= 0.0 and _visit_leave([c]):
			c.visit_left = -1.0
	for h in _herds:
		if not is_instance_valid(h) or h.visit_left < 0.0 or h.visit_paused():
			continue
		h.visit_left -= delta
		if h.visit_left <= 0.0 and _visit_leave(h.members):
			h.visit_left = -1.0




func _visit_leave(bodies: Array) -> bool:
	var fl = bodies[0].flyer
	if fl != null and is_instance_valid(fl) and fl.is_busy():
		if fl.state != "away":
			return false
		for b in bodies:
			if is_instance_valid(b):
				b.queue_free()
		return true
	for b in bodies:
		if is_instance_valid(b) and not b.leaving:
			b.visit_end()
			_depart(b)
	return true



func _zone_rect() -> Rect2:
	if size.x > 0.0 and size.y > 0.0:
		return Rect2(Vector2(global_position.x, global_position.z) - size * 0.5, size)
	var s: = Vector2(radius, radius) * 2.0
	return Rect2(Vector2(global_position.x, global_position.z) - s * 0.5, s)



func _herd_mates(c: Node) -> Array:
	if c.has_meta("herd"):
		var h = c.get_meta("herd")
		if is_instance_valid(h):
			return h.members
	return [c]




func _member_point(base: Vector3, index: int, count: int, area: Rect2, obst: Dictionary) -> Vector3:
	var flat: = Vector2(base.x, base.z)
	for attempt in 12:
		var heading: = Vector2(0.0, 1.0).rotated(attempt * TAU / 12.0)
		var slot: = flat + HerdScript.formation_offset(index, count, heading)
		if area.has_point(slot) and HerdScript.point_clear(slot, obst, 0.4):
			return Vector3(slot.x, base.y, slot.y)
	return Vector3.INF




func _pois() -> Array:
	if _pois_loaded:
		return pois
	var w: = _world()
	if w == null or not w.data:
		return pois
	_pois_loaded = true
	for z in w.data.get("spawn_zones", []):
		if String(z.get("name", "")) == name:
			if pois.is_empty():
				pois = z.get("pois", [])
			break
	return pois


func _world() -> Node:
	var zone: = get_parent().get_parent() if get_parent() else null
	return zone.get_node_or_null("World") if is_instance_valid(zone) else null



func _zone_wild_pois() -> Array:
	if _wild_pois_loaded:
		return _wild_pois
	var w: = _world()
	if w != null and w.data:
		_wild_pois = w.data.get("wild_pois", [])
		_wild_pois_loaded = true
		return _wild_pois

	var n: = get_parent()
	while n != null:
		if n.has_meta("wild_pois"):
			_wild_pois = n.get_meta("wild_pois")
			_wild_pois_loaded = true
			break
		n = n.get_parent()
	return _wild_pois



func _zone_obstacles() -> Dictionary:
	if not _obstacles.is_empty():
		return _obstacles
	var w: = _world()
	_obstacles = HerdScript.zone_obstacles(w.data) if w != null and w.data else {"circles": [], "rects": []}
	return _obstacles



func _live() -> int:
	var n: = 0
	for c in _alive:
		if not c.leaving and not c.has_meta("herd"):
			n += 1
	return n



func max_herds() -> int:
	if _max_herds < 0:
		_max_herds = 0
		var w: = _world()
		if w != null and w.data:
			for z in w.data.get("spawn_zones", []):
				if String(z.get("name", "")) == name:
					_max_herds = int(z.get("max_herds", 0))
	return _max_herds


func _herd_alive(h: Node) -> bool:
	for m in h.members:
		if is_instance_valid(m) and not m.leaving:
			return true
	return false



func _herd_tick(delta: float) -> void :
	if _herds.size() >= max_herds():
		_herd_timer = -1.0
		return
	if _herd_timer < 0.0:
		_herd_timer = randf_range(respawn_min, respawn_max)
	_herd_timer -= delta
	if _herd_timer <= 0.0:
		if _spawn_herd(true) > 0:
			_herd_timer = -1.0
		else:
			_herd_timer = 5.0



func _spawn_entry(e: Dictionary, pos: Vector3, shiny: = false) -> Node:
	SpikeLog.mark("spawn:%s" % String(e.get("species", "?")))
	var c: = Encounters.spawn_creature(e, get_parent(), pos, true, shiny)
	if arena_size.x > 0.0 and arena_center.is_finite():
		var host: = get_parent()
		c.static_arena_size = arena_size
		c.static_arena_center = host.to_global(arena_center)
	if roam_radius > 0.0:
		c.wander_radius = roam_radius
	c.set_meta("enc", e)
	_alive.append(c)
	return c






static func window_boundary(minutes: float) -> float:
	var mod: = fposmod(minutes, DAY_MINUTES)
	for b in BOUNDARIES:
		if absf(mod - b) <= HALF_WINDOW:
			return minutes - mod + b
	return -1.0



static func swap_moment(now: float, boundary: float) -> float:
	return randf_range(maxf(now, boundary - HALF_WINDOW), boundary + HALF_WINDOW)




static func time_ctx(period: String) -> Dictionary:
	return {"period": period, "wet": true}



static func must_leave(entry: Dictionary, new_period: String) -> bool:
	return not ENC.eligible(entry, time_ctx(new_period))




static func newly_passing(entries: Array, mode: String, old_period: String, new_period: String, wet: bool) -> Array:
	var out: Array = []
	for e in entries:
		var m: String = e.get("mode", "both")
		if (m == mode or m == "both") and ENC.eligible(e, {"period": new_period, "wet": wet})\
		and not ENC.eligible(e, {"period": old_period, "wet": wet}):
			out.append(e)
	return out







func _transition_tick() -> void :
	var now: = Clock.minutes
	var b: = window_boundary(now)
	if b < 0.0:
		_win = -1.0
		_events.clear()
		_sweep(Clock.period())
		return
	if b != _win:
		_win = b
		_events = _plan(b)
	var new_period: = Clock.period_at(b)
	for c in _alive:
		if is_instance_valid(c) and not c.leaving and not _scheduled(c) and must_leave(c.get_meta("enc"), new_period):
			_events.append({"at": swap_moment(now, b), "creature": c})
	for i in range(_events.size() - 1, -1, -1):
		var ev: Dictionary = _events[i]
		if now < ev.at:
			continue
		if ev.has("entry"):

			if not Battle.in_battle and _live() < max_alive and _arrive(ev.entry):
				_events.remove_at(i)
			continue
		var c = ev.creature
		if not is_instance_valid(c) or c.leaving:
			_events.remove_at(i)
		elif Battle.in_battle:
			if not _fighting(c):
				c.queue_free()
				_events.remove_at(i)
		else:

			for m in _herd_mates(c):
				if is_instance_valid(m) and not m.leaving:
					_depart(m)
			_events.remove_at(i)


func _plan(b: float) -> Array:
	var out: Array = []
	var entries: Array = Encounters.load_table(encounter_table)
	var wet: bool = Game._rain_at(global_position)
	for e in newly_passing(entries, mode, Clock.period_at(b - 1.0), Clock.period_at(b), wet):
		out.append({"at": swap_moment(Clock.minutes, b), "entry": e})
	return out


func _scheduled(c: Node) -> bool:
	for ev in _events:
		if ev.get("creature") == c:
			return true
	return false


func _fighting(c: Node) -> bool:
	return Battle.in_battle and ((is_instance_valid(Battle.wild) and Battle.wild == c) or Battle.allies.has(c))


func _sweep(period: String) -> void :
	for c in _alive:
		if is_instance_valid(c) and not c.leaving and not _fighting(c) and must_leave(c.get_meta("enc"), period):
			for m in _herd_mates(c):
				if is_instance_valid(m) and not m.leaving and not _fighting(m):
					m.queue_free()




func _depart(c: Node) -> void :

	if c.flyer != null and is_instance_valid(c.flyer):
		c.leaving = true
		c.flyer.take_off(false)
		return
	var p: = Game.get_player()
	if p == null or c.global_position.distance_to(p.global_position) > NEAR_RANGE:
		c.queue_free()
		return
	var swim: bool = c.combat != null and c.combat.swimmer
	if swim and AMPHIBIOUS.has(String(c.species)):
		c.leave_pool(c.combat.clamp_to_water(c.global_position))
		return
	c.leave_pool(Vector3.INF if swim else _nearest_grass(c.global_position))




func _arrive(e: Dictionary) -> bool:
	var pos: = _free_point(false)
	if pos == Vector3.INF:
		return false
	var p: = Game.get_player()
	var near: = p != null and pos.distance_to(p.global_position) <= NEAR_RANGE
	if near and mode != "swim":
		var g: = _nearest_grass(pos)
		if g.is_finite():
			pos = g
	var c: = _spawn_entry(e, pos)
	if near:
		c.emerge()
	return true




func _nearest_grass(at: Vector3) -> Vector3:
	var best: = Vector3.INF
	for g in get_tree().get_nodes_in_group("tall_grass"):
		var half: Vector2 = g.size / 2.0
		var p: = Vector3(clampf(at.x, g.global_position.x - half.x, g.global_position.x + half.x), at.y, 
			clampf(at.z, g.global_position.z - half.y, g.global_position.z + half.y))
		if not best.is_finite() or p.distance_to(at) < best.distance_to(at):
			best = p
	return best



func _water_rects() -> Array:
	var zone: = get_parent().get_parent() if get_parent() else null
	var w: Node = zone.get_node_or_null("World") if is_instance_valid(zone) else null
	var out: Array = []
	if w == null or not w.data:

		var mine: = Rect2(global_position.x - size.x * 0.5, global_position.z - size.y * 0.5, size.x, size.y)
		for r: Rect2 in Transitions.water_rects():
			if r.intersects(mine):
				out.append(r)
		return out
	for wt in w.data.get("water", []):
		var r: Array = wt.rect
		out.append(Rect2(r[0], r[1], r[2], r[3]))
	return out




static func sample_point(size: Vector2, radius: float, origin: Vector3) -> Vector3:
	if size.x > 0.0 and size.y > 0.0:
		return origin + Vector3(randf_range( - size.x / 2.0, size.x / 2.0), 0.0, 
			randf_range( - size.y / 2.0, size.y / 2.0))
	var a: = randf() * TAU
	var rad: = sqrt(randf()) * radius
	return origin + Vector3(cos(a) * rad, 0.0, sin(a) * rad)




func _free_point(hidden_from_player: = false) -> Vector3:
	var space: = get_world_3d().direct_space_state
	var shape: = SphereShape3D.new()
	shape.radius = 0.6
	var q: = PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collide_with_areas = false
	if mode == "swim":
		q.collision_mask = ~ WATER_LAYER
	var player: = Game.get_player()
	var water: Array = _water_rects() if mode == "swim" else []
	for attempt in 24:
		var p: Vector3
		if mode == "swim":
			if water.is_empty():
				return Vector3.INF
			var r: Rect2 = water[randi() % water.size()]
			p = Vector3(randf_range(r.position.x, r.end.x), 0.0, randf_range(r.position.y, r.end.y))
		else:
			p = sample_point(size, radius, global_position)
		p.y = Game.ground_y(p, global_position.y)
		if absf(p.y - global_position.y) > 0.6:
			continue
		if hidden_from_player and player and p.distance_to(player.global_position) < min_player_dist:
			continue
		q.transform = Transform3D(Basis(), p + Vector3(0, 0.8, 0))
		if space.intersect_shape(q, 1).is_empty():
			return p
	return Vector3.INF
