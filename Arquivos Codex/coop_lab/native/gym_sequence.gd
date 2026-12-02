extends Node3D






const CATWALK_LIFT: = 1.0
const CATWALK_RISE_SECS: = 1.4
const CATWALK_LOWER_SECS: = 1.2
const RING_ON: = 4.0
const WIRE_HEIGHT: = 0.5
const BORDER_WIDTH: = 0.6
const CAMERA_OUT_SECS: = 1.0
const FRAME_BOX: = Vector2(26.0, 14.0)
const DORMANT: = Color(0.227, 0.204, 0.063)
const YELLOW: = Color(1.0, 0.831, 0.0)
const CORE: = Color(1.0, 0.965, 0.659)
const LIGHT_PAIRS: = [[0, 1], [2, 3], [4, 5]]
const END_LIGHT_PAIRS: = [2, 1, 0]


const CUES: = [
	{"t": 0.0, "id": "step", "text": "Surge steps to his mark"}, 
	{"t": 1.6, "id": "line", "text": "Surge's line (2.0 s text box)"}, 
	{"t": 2.4, "id": "walk", "text": "Challenger west / Surge east (already on their decks), input locked"}, 
	{"t": 3.6, "id": "lights", "pair": 0, "text": "Lights 1+2 out — thunk"}, 
	{"t": 4.2, "id": "lights", "pair": 1, "text": "Lights 3+4 out — thunk"}, 
	{"t": 4.8, "id": "lights", "pair": 2, "text": "Lights 5+6 out — thunk/dark"}, 
	{"t": 5.4, "id": "arcs", "text": "Six wall arcs to the ring"}, 
	{"t": 5.7, "id": "rise", "text": "Catwalks rise 1.0 m in 1.4 s (servo)"}, 
	{"t": 6.1, "id": "ignite", "text": "Ring ignites, charge races both ways, border active"}, 
	{"t": 7.1, "id": "lock", "text": "Catwalks locked, ring hum, pylons bright"}, 
	{"t": 7.6, "id": "handover", "text": "Fight begins"}, 
]


const END_CUES: = [
	{"t": 0.0, "id": "discharge", "text": "Ring discharges 0.8 s, border off, pylons dim"}, 
	{"t": 0.4, "id": "lower", "text": "Catwalks lower 1.2 s (servo)"}, 
	{"t": 1.6, "id": "walk_home", "text": "Fighters step down and walk back"}, 
	{"t": 2.6, "id": "light_on", "pair": 2, "text": "South pair back — thunk"}, 
	{"t": 3.1, "id": "light_on", "pair": 1, "text": "Middle pair back — thunk"}, 
	{"t": 3.6, "id": "light_on", "pair": 0, "text": "North pair back — room normal"}, 
]

var running: = false
var border_active: = false
var arcs_active: = false
var wire_active: = false
var phase: = ""

var _player: Node3D
var _surge: Node3D
var _home_player: = Vector3.ZERO
var _surge_spot: = Vector3.ZERO
var _center: = Vector3.ZERO
var _arena: = Vector2(15.0, 10.0)

var _lights: Array = []
var _lamps: Array = []
var _orbs: Array = []
var _cores: Array = []
var _strips: Array = []
var _catwalks: Array = []
var _hum: AudioStreamPlayer
var _wire: Control
var _light_pool: Node3D
var _line_token: = 0
var _heads: Array = []


func _ready() -> void :
	add_to_group("gym_sequence")
	_bind()
	_make_wire()
	_make_lights()
	_reset_room()





func battle_opts(opts: Dictionary) -> Dictionary:
	opts = opts.duplicate()
	opts["keep_spots"] = true
	if not border_active:
		opts["thunder_border"] = 0.0
	return opts



func pre_battle(trainer: Node3D, def: Dictionary) -> void :
	if running:
		return
	running = true
	phase = "pre"
	var t0: = Time.get_ticks_msec()
	_bind()
	_reset_room()
	if _light_pool != null:
		_light_pool.call("ensure")
	_surge = trainer
	_player = _find_player()
	_home_player = _player.global_position if _player != null else Vector3.ZERO
	_surge_spot = _marker_pos("SurgeSpot", _surge.global_position)
	var line: = String(def.get("sequence_intro", "Prepare to be fried... in MY ring!"))
	var hud: = Dialogue.hud()

	_frame_room()
	await get_tree().create_timer(CAMERA_OUT_SECS).timeout
	if not is_inside_tree():
		return
	_teleport_fighters()
	for cue in CUES:
		await _wait_to(t0, float(cue["t"]))
		if not is_inside_tree():
			return
		await _do_cue(cue, line, hud)

	if is_instance_valid(_player):
		_player.hopping = false
	if is_instance_valid(_surge):
		_surge.set_physics_process(true)
	phase = "handover"
	running = false



func post_battle(_result: String) -> void :
	if not is_inside_tree():
		return
	running = true
	phase = "post"
	if _player == null:
		_player = _find_player()
	var t0: = Time.get_ticks_msec()
	for cue in END_CUES:
		await _wait_to(t0, float(cue["t"]))
		if not is_inside_tree():
			return
		await _do_end_cue(cue)
	if _light_pool != null:
		_light_pool.call("stop")
	phase = "done"
	running = false




func _do_cue(cue: Dictionary, line: String, hud) -> void :
	match String(cue["id"]):
		"step":
			if is_instance_valid(_surge) and is_instance_valid(_player):
				_surge.face(_player.global_position - _surge.global_position)
			Audio.play("sfx/gym/thunk", -8.0)
		"line":
			_show_line(hud, line)
		"walk":
			pass
		"lights":
			_set_light_pair(int(cue.get("pair", 0)), false)
			Audio.play("sfx/gym/thunk")
		"arcs":
			_arcs()
		"rise":
			_rise_catwalks()
		"ignite":
			_ignite()
		"lock":
			_drop_charge_heads()
			_set_strip_energy(RING_ON, Color(1.0, 0.94, 0.6))
			_start_hum()
			Audio.play("sfx/gym/thunk", -4.0)
		"handover":
			pass


func _do_end_cue(cue: Dictionary) -> void :
	match String(cue["id"]):
		"discharge":
			border_active = false
			Audio.play("sfx/gym/discharge")
			_fade_ring(0.8)
			_set_orbs(0.15, DORMANT)
			_stop_hum()
		"lower":
			await _lower_catwalks()
		"walk_home":
			await _walk_home()
		"light_on":
			_set_light_pair(int(cue.get("pair", 0)), true)
			Audio.play("sfx/gym/thunk")
			Audio.play("sfx/gym/light_on", -6.0)


func _wait_to(t0: int, t: float) -> void :
	var remain: = int(t * 1000.0) - (Time.get_ticks_msec() - t0)
	if remain > 0:
		await get_tree().create_timer(remain / 1000.0).timeout





func _frame_room() -> void :
	var cam: = Dialogue.camera_rig()
	if cam != null:
		cam.focus_fixed(_center, Battle._fit_cam_dist(FRAME_BOX))



func _teleport_fighters() -> void :
	if not is_instance_valid(_player) or not is_instance_valid(_surge):
		return
	var p_spot: = _marker_pos("PlayerCatwalkSpot", Vector3(-10.5, 0.02, -1.0))
	var s_spot: = _marker_pos("SurgeCatwalkSpot", Vector3(10.5, 0.02, -1.0))
	_player.global_position = p_spot
	Transitions.reset_interp(_player)
	_surge.global_position = s_spot
	Transitions.reset_interp(_surge)
	_player.face_toward(s_spot)
	_surge.face(p_spot - s_spot)

	_player.hopping = true
	_surge.set_physics_process(false)


func _rise_catwalks() -> void :
	if _catwalks.is_empty():
		return
	if is_instance_valid(_player):
		_player.hopping = true
	if is_instance_valid(_surge):
		_surge.set_physics_process(false)
	Audio.play("sfx/gym/servo")
	var tw: = create_tween().set_parallel(true)
	for c in _catwalks:
		tw.tween_property(c, "position:y", CATWALK_LIFT, CATWALK_RISE_SECS)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var carry: = create_tween()
	carry.tween_method( func(_v: float): _carry_fighters(), 0.0, 1.0, CATWALK_RISE_SECS)
	carry.finished.connect( func(): if is_inside_tree(): _carry_fighters())


func _lower_catwalks() -> void :
	if _catwalks.is_empty():
		return
	var on_deck: = _on_a_catwalk(_player)
	var surge_on_deck: = _on_a_catwalk(_surge)
	if on_deck and is_instance_valid(_player):
		_player.hopping = true
	if surge_on_deck and is_instance_valid(_surge):
		_surge.set_physics_process(false)
	Audio.play("sfx/gym/servo", -2.0)
	var tw: = create_tween().set_parallel(true)
	for c in _catwalks:
		tw.tween_property(c, "position:y", 0.0, CATWALK_LOWER_SECS)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var t: = 0.0
	while t < CATWALK_LOWER_SECS and is_inside_tree():
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if on_deck or surge_on_deck:
			_carry_fighters(0.02)
	if on_deck and is_instance_valid(_player):
		_player.global_position.y = 0.02
		_player.hopping = false
	if surge_on_deck and is_instance_valid(_surge):
		_surge.global_position.y = 0.02
		_surge.set_physics_process(true)


func _carry_fighters(base: = 0.02) -> void :
	if _catwalks.is_empty():
		return
	var deck: float = (_catwalks[0] as Node3D).position.y + base
	if is_instance_valid(_player):
		var p: = _player.global_position
		p.y = deck
		_player.global_position = p
	if is_instance_valid(_surge):
		var s: = _surge.global_position
		s.y = deck
		_surge.global_position = s


func _on_a_catwalk(n: Node3D) -> bool:
	if n == null or _catwalks.is_empty():
		return false
	for c in _catwalks:
		var cp: Vector3 = (c as Node3D).global_position
		if Vector2(n.global_position.x - cp.x, n.global_position.z - cp.z).length() < 5.0:
			return true
	return false


func _walk_home() -> void :
	if is_instance_valid(_player):
		_player.hopping = false
		var d: = Vector2(_home_player.x - _player.global_position.x, 
			_home_player.z - _player.global_position.z).length()
		if d > 0.3:
			await _player.walk_to(_home_player, 3.0, maxf(2.4, d))
	if is_instance_valid(_surge):
		_surge.set_physics_process(true)
		var d: = Vector2(_surge_spot.x - _surge.global_position.x, 
			_surge_spot.z - _surge.global_position.z).length()
		_surge.script_speed = maxf(2.4, d)
		if d > 0.3:
			await _surge.walk_to(_surge_spot, 3.0)




func _set_light_pair(pair: int, on: bool) -> void :
	if pair < 0 or pair >= LIGHT_PAIRS.size():
		return
	for idx in LIGHT_PAIRS[pair]:
		var light: OmniLight3D = null
		if idx < _lights.size() and _lights[idx] is OmniLight3D:
			light = _lights[idx]
		if is_instance_valid(light):
			light.visible = on
			light.light_energy = 2.2 if on else 0.0
		if idx < _lamps.size():
			for m in _lamps[idx]:
				(m as StandardMaterial3D).emission_energy_multiplier = 8.0 if on else 0.0
				(m as StandardMaterial3D).albedo_color = Color.WHITE if on else DORMANT


func _set_strip_energy(e: float, albedo: Color = DORMANT) -> void :
	for m in _strips:
		(m as StandardMaterial3D).emission_energy_multiplier = e
		(m as StandardMaterial3D).albedo_color = albedo


func _set_orbs(e: float, albedo: Color) -> void :
	for m in _orbs:
		(m as StandardMaterial3D).emission_energy_multiplier = e
		(m as StandardMaterial3D).albedo_color = albedo


func _set_cores(e: float, albedo: Color) -> void :
	for m in _cores:
		(m as StandardMaterial3D).emission_energy_multiplier = e
		(m as StandardMaterial3D).albedo_color = albedo


func _ignite() -> void :
	border_active = true
	wire_active = true
	if _wire != null:
		(_wire as Control).call("ignite", 1.0)
	if _light_pool != null:
		_light_pool.call("ignite", 1.0)
		_light_pool.call("pylon_flare")
	_set_strip_energy(2.0, Color(1.0, 0.96, 0.7))
	Audio.play("sfx/gym/ignite")
	_heads = _make_charge_heads()
	var tw: = create_tween()
	tw.tween_method( func(u: float): _place_charge_heads(_heads, u), 0.0, 1.0, 1.0)
	tw.finished.connect( func():
		_drop_charge_heads()
		_set_strip_energy(RING_ON, Color(1.0, 0.94, 0.6))
		_set_orbs(6.5, Color.WHITE)
		_flash())

	_set_orbs(3.0, Color(1.0, 0.98, 0.8))


func _fade_ring(secs: float) -> void :
	wire_active = false
	if _wire != null:
		(_wire as Control).call("extinguish", secs)
	if _light_pool != null:
		_light_pool.call("extinguish", secs)
	var tw: = create_tween().set_parallel(true)
	for m in _strips:
		tw.tween_property(m, "emission_energy_multiplier", 0.0, secs)
		tw.tween_property(m, "albedo_color", DORMANT, secs)
	for m in _orbs:
		tw.tween_property(m, "emission_energy_multiplier", 0.15, secs)
		tw.tween_property(m, "albedo_color", DORMANT, secs)


func _make_charge_heads() -> Array:
	var heads: = []
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 1.0, 0.9)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.95, 0.6)
	mat.emission_energy_multiplier = 9.0
	for i in 2:
		var mi: = MeshInstance3D.new()
		mi.name = "ChargeHead%d" % (i + 1)
		var sm: = SphereMesh.new()
		sm.radius = 0.18
		sm.height = 0.36
		mi.mesh = sm
		mi.material_override = mat
		var l: = OmniLight3D.new()
		l.light_color = Color(1.0, 0.95, 0.65)
		l.light_energy = 3.0
		l.omni_range = 3.0
		mi.add_child(l)
		add_child(mi)
		heads.append(mi)
	return heads


func _drop_charge_heads() -> void :
	for h in _heads:
		if is_instance_valid(h):
			(h as Node3D).queue_free()
	_heads.clear()


func _place_charge_heads(heads: Array, u: float) -> void :
	var per: = 2.0 * (_arena.x + _arena.y)
	for i in heads.size():
		var sign: = 1.0 if i == 0 else -1.0
		var uu: = _arena.x * 0.5 + sign * u * per * 0.5
		var p: = _perimeter_point(uu)
		(heads[i] as Node3D).global_position = p + Vector3(0.0, 0.45, 0.0)


func _arcs() -> void :
	arcs_active = true
	_set_cores(8.0, Color.WHITE)
	Audio.play("sfx/gym/arc")
	get_tree().create_timer(0.4).timeout.connect( func():
		if is_inside_tree():
			_set_cores(0.0, DORMANT))
	var from: = []
	var to: = []
	for i in 6:
		var m: = _room_node("WallArc%d" % (i + 1)) as Node3D
		if m == null:
			continue
		from.append(m.global_position)
		to.append(_nearest_ring_point(m.global_position))
	if _wire != null:
		(_wire as Control).call("show_arcs", from, to, 0.5)
	if _light_pool != null:
		_light_pool.call("show_arcs", from, to, 0.5)
	get_tree().create_timer(0.5).timeout.connect( func(): arcs_active = false)


func _flash() -> void :
	var l: = OmniLight3D.new()
	l.light_color = Color(1.0, 0.97, 0.8)
	l.light_energy = 9.0
	l.omni_range = 18.0
	l.global_position = _center + Vector3(0.0, 2.5, 0.0)
	add_child(l)
	var tw: = create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.35)
	tw.finished.connect( func(): if is_instance_valid(l): l.queue_free())




func _show_line(hud, line: String) -> void :
	_line_token += 1
	var token: = _line_token
	if hud == null:
		return
	hud.open_dialog("Lt. Surge", PackedStringArray([line]))
	get_tree().create_timer(2.0).timeout.connect( func():
		if token == _line_token and is_instance_valid(hud) and hud.get("_dlg") != null:
			hud._dlg.close())


func _start_hum() -> void :
	if _hum == null:
		_hum = AudioStreamPlayer.new()
		_hum.name = "RingHum"
		_hum.bus = "SFX"
		add_child(_hum)
	if _hum.playing:
		return
	_hum.stream = Audio.stream("sfx/gym/hum")
	_hum.volume_db = -16.0
	_hum.play()


func _stop_hum() -> void :
	if _hum != null and _hum.playing:
		_hum.stop()



func wire_touch(at: Vector3) -> void :
	if wire_active and _wire != null:
		(_wire as Control).call("touch", at)
	if wire_active and _light_pool != null:
		_light_pool.call("touch", at)



func debug_lights(on: bool) -> void :
	if _light_pool != null:
		_light_pool.call("set_enabled", on)


func _make_lights() -> void :
	_light_pool = load("res://scripts/interiors/gym_light_pool.gd").new()
	_light_pool.name = "GymLightPool"
	add_child(_light_pool)
	var ps: = []
	for i in 4:
		var p: = _room_node("Props/Pylon%d" % (i + 1)) as Node3D
		if p != null:
			ps.append(p.global_position + Vector3(0.0, 2.4, 0.0))
	_light_pool.call("setup", _center, _arena, ps)


func _make_wire() -> void :
	var layer: = CanvasLayer.new()
	layer.name = "RingWireLayer"
	layer.layer = 0
	add_child(layer)
	_wire = load("res://scripts/interiors/gym_live_wire.gd").new()
	_wire.name = "RingWire"
	layer.add_child(_wire)
	(_wire as Control).call("setup", _center, _arena)


func _find_player() -> Node3D:
	return get_tree().get_first_node_in_group("player") as Node3D


func _room_node(n: String) -> Node:
	return get_parent().get_node_or_null(n) if get_parent() != null else null


func _marker_pos(name: String, fallback: Vector3) -> Vector3:
	var m: = _room_node(name) as Node3D
	return m.global_position if m != null else fallback



func _nearest_ring_point(from: Vector3) -> Vector3:
	var rel: = from - _center
	var hx: = _arena.x * 0.5
	var hz: = _arena.y * 0.5
	var side: Vector3
	if absf(rel.x) > hx:
		side = Vector3(signf(rel.x) * hx, 0.0, clampf(rel.z, - hz, hz))
	elif absf(rel.z) > hz:
		side = Vector3(clampf(rel.x, - hx, hx), 0.0, signf(rel.z) * hz)
	else:

		if hx - absf(rel.x) < hz - absf(rel.z):
			side = Vector3(signf(rel.x) * hx, 0.0, clampf(rel.z, - hz, hz))
		else:
			side = Vector3(clampf(rel.x, - hx, hx), 0.0, signf(rel.z) * hz)
	return _center + side + Vector3.UP * WIRE_HEIGHT


func _perimeter_point(u: float) -> Vector3:
	var hx: = _arena.x * 0.5
	var hz: = _arena.y * 0.5
	var pts: = [Vector3( - hx, 0.0, - hz), Vector3(hx, 0.0, - hz), 
		Vector3(hx, 0.0, hz), Vector3( - hx, 0.0, hz)]
	var per: = 2.0 * (_arena.x + _arena.y)
	u = fposmod(u, per)
	var walked: = 0.0
	for i in 4:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % 4]
		var leg: = (b - a).length()
		if u <= walked + leg:
			return _center + a.lerp(b, (u - walked) / leg)
		walked += leg
	return _center + (pts[0] as Vector3)


func _reset_room() -> void :
	for pair in 3:
		_set_light_pair(pair, true)
	for c in _catwalks:
		(c as Node3D).position.y = 0.0
	_set_strip_energy(0.0, DORMANT)
	_set_cores(0.0, DORMANT)
	_set_orbs(0.15, DORMANT)
	border_active = false
	arcs_active = false
	wire_active = false
	if _wire != null:
		(_wire as Control).call("reset")
	if _light_pool != null:
		_light_pool.call("clear")
	_drop_charge_heads()
	_stop_hum()
	if is_instance_valid(_player):
		_player.hopping = false


func _bind() -> void :
	_lights.clear()
	_lamps.clear()
	_orbs.clear()
	_cores.clear()
	_strips.clear()
	_catwalks.clear()
	_lights.resize(6)
	_lamps.resize(6)
	for i in 6:
		var f: = _room_node("GymLight%d" % (i + 1))
		_lights[i] = f.get_node_or_null("Light") if f != null else null
		_lamps[i] = _mats_in(f, "Lamp")
		_cores.append_array(_mats_in(_room_node("WallPanel%d" % (i + 1)), "Core"))
		var p: = _room_node("Props/Pylon%d" % (i + 1))
		_orbs.append_array(_mats_in(p, "Orb"))
	var ring: = _room_node("RingConduit")
	if ring != null:
		for mi in ring.find_children("Strip", "MeshInstance3D", true, false):
			_strips.append_array(_mats_of(mi))
	var cw: = _room_node("CatwalkW") as Node3D
	var ce: = _room_node("CatwalkE") as Node3D
	if cw != null:
		_catwalks.append(cw)
	if ce != null:
		_catwalks.append(ce)
	var c: = _room_node("GymArenaCenter") as Node3D
	_center = c.global_position if c != null else Vector3.ZERO
	var r: = _room_node("RingConduit")
	if r != null:
		var a = r.get("arena_size")
		if a is Vector2:
			_arena = a


func _mats_in(root: Node, part: String) -> Array:
	var out: = []
	if root == null:
		return out
	for mi in root.find_children(part, "MeshInstance3D", true, false):
		out.append_array(_mats_of(mi))
	return out


func _mats_of(mi: MeshInstance3D) -> Array:
	var out: = []
	if mi == null or mi.mesh == null:
		return out
	for i in mi.mesh.get_surface_count():
		var m: = mi.get_active_material(i)
		if m is StandardMaterial3D:
			var d: = m.duplicate() as StandardMaterial3D
			mi.set_surface_override_material(i, d)
			out.append(d)
	return out
