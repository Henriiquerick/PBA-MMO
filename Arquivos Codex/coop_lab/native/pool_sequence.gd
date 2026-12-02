extends Node3D












const RISE_SECS: = 0.9
const LOWER_SECS: = 0.8
const DIM_TO: = 0.18
const SPOT_ENERGY: = 7.0
const BEAM_ALPHA: = 0.13

const SPOT_COLORS: = [Color(1.0, 0.93, 0.78), Color(0.2, 0.85, 1.0), Color(1.0, 0.3, 0.85), 
	Color(1.0, 0.85, 0.2), Color(0.45, 1.0, 0.5)]




const CUES: = [
	{"t": 0.0, "id": "step", "text": "Misty faces you; the duel pads sink"}, 
	{"t": 0.2, "id": "line", "text": "Her catch phrase (2.2 s text box)"}, 
	{"t": 1.4, "id": "dim", "text": "Hall lights dim"}, 
	{"t": 2.0, "id": "spot", "pad": 1, "text": "West spot on: cyan"}, 
	{"t": 2.2, "id": "spot", "pad": 2, "text": "East spot on: magenta"}, 
	{"t": 2.4, "id": "spot", "pad": 3, "text": "North spot on: yellow"}, 
	{"t": 2.6, "id": "spot", "pad": 4, "text": "South spot on: green"}, 
	{"t": 3.1, "id": "rise", "pads": [1, 2], "text": "West + east buoys breach"}, 
	{"t": 3.5, "id": "rise", "pads": [3, 4], "text": "North + south buoys breach"}, 
	{"t": 4.0, "id": "spot", "pad": 0, "text": "Centre spot on: warm white"}, 
	{"t": 4.2, "id": "rise", "pads": [0], "text": "The crowned centre buoy breaches"}, 
	{"t": 5.2, "id": "handover", "text": "Fight begins"}, 
]

@export var start_lowered: = true
const MISTY_PADS: = 5

var running: = false
var phase: = ""

var _buoys: Array = []
var _spots: Array = []
var _beams: Array = []
var _plugs: Array = []
var _lit_before: Dictionary = {}
var _line_token: = 0
var _t: = 0.0


func _ready() -> void :
	add_to_group("gym_sequence")
	_bind()
	_make_spots()
	_make_plugs()
	if start_lowered:
		set_pads(false, 0.0)
	else:
		set_pads(true, 0.0)


func _process(delta: float) -> void :
	_t += delta
	for i in _spots.size():
		var s: = _spots[i] as SpotLight3D
		if s != null and s.visible and phase != "pre":
			s.light_energy = SPOT_ENERGY * (0.92 + 0.08 * sin(_t * 1.6 + float(i)))





func set_pads(up: bool, secs: = 0.0) -> void :
	_raise(range(0, mini(MISTY_PADS, _buoys.size())), up, secs)
	_raise(range(MISTY_PADS, _buoys.size()), not up, secs)




func _raise(idx: Array, up: bool, secs: float) -> void :
	for i in idx:
		if i < _buoys.size() and is_instance_valid(_buoys[i]):
			_buoys[i].set_raised(up, secs)
		if i < _plugs.size():
			(_plugs[i] as StaticBody3D).collision_layer = 0 if up else 8




func battle_opts(opts: Dictionary) -> Dictionary:
	opts["pre_fight"] = func(trainer: Node3D) -> void :
		await pre_battle(trainer, trainer.get("_def") if trainer.get("_def") is Dictionary else {})
	return opts



func pre_battle(trainer: Node3D, def: Dictionary) -> void :
	if running:
		return
	running = true
	phase = "pre"
	var t0: = Time.get_ticks_msec()
	_bind()
	var misty: = trainer
	var player: = get_tree().get_first_node_in_group("player") as Node3D
	var line: = String(def.get("sequence_intro", "My policy is an all-out offensive\nwith WATER-type POKéMON!"))
	var hud: = Dialogue.hud()
	for cue in CUES:
		await _wait_to(t0, float(cue["t"]))
		if not is_inside_tree():
			return
		_do_cue(cue, line, hud, misty, player)
	phase = "handover"
	running = false


func post_battle(_result: String) -> void :
	if not is_inside_tree():
		return
	running = true
	phase = "post"
	var tw: = create_tween().set_parallel(true)
	for i in _spots.size():
		var s: = _spots[i] as SpotLight3D
		if s != null and s.visible:
			tw.tween_property(s, "light_energy", 0.0, 0.6)
		var bm: = _beams[i] as MeshInstance3D
		if bm != null and bm.visible:
			tw.tween_property(bm.material_override, "albedo_color:a", 0.0, 0.6)
	await get_tree().create_timer(0.6).timeout
	if not is_inside_tree():
		return
	for s in _spots:
		(s as SpotLight3D).visible = false
	for bm in _beams:
		(bm as MeshInstance3D).visible = false
	_raise(range(0, mini(MISTY_PADS, _buoys.size())), false, LOWER_SECS)
	await get_tree().create_timer(LOWER_SECS).timeout
	if not is_inside_tree():
		return
	_raise(range(MISTY_PADS, _buoys.size()), true, RISE_SECS)
	if not is_inside_tree():
		return
	_restore_lights(0.7)
	phase = "done"
	running = false




func _do_cue(cue: Dictionary, line: String, hud, misty: Node3D, player: Node3D) -> void :
	match String(cue["id"]):
		"step":
			_raise(range(MISTY_PADS, _buoys.size()), false, LOWER_SECS)
			if is_instance_valid(misty) and is_instance_valid(player):
				misty.face(player.global_position - misty.global_position)
			Audio.play("sfx/gym/thunk", -10.0)
		"line":
			_show_line(hud, line)
		"dim":
			_dim_lights(DIM_TO, 0.5)
		"spot":
			_spot_on(int(cue.get("pad", 0)))
		"rise":
			_raise(cue.get("pads", []), true, RISE_SECS)
		"handover":
			pass


func _wait_to(t0: int, t: float) -> void :
	var remain: = int(t * 1000.0) - (Time.get_ticks_msec() - t0)
	if remain > 0:
		await get_tree().create_timer(remain / 1000.0).timeout


func _show_line(hud, line: String) -> void :
	_line_token += 1
	var token: = _line_token
	if hud == null:
		return
	hud.open_dialog("Misty", PackedStringArray([line]))
	get_tree().create_timer(2.2).timeout.connect( func():
		if token == _line_token and is_instance_valid(hud) and hud.get("_dlg") != null:
			hud._dlg.close())




func _spot_on(i: int) -> void :
	if i >= _spots.size():
		return
	var s: = _spots[i] as SpotLight3D
	var bm: = _beams[i] as MeshInstance3D
	s.visible = true
	s.light_energy = 0.0
	bm.visible = true
	(bm.material_override as StandardMaterial3D).albedo_color.a = 0.0
	var tw: = create_tween().set_parallel(true)
	tw.tween_property(s, "light_energy", SPOT_ENERGY, 0.35)
	tw.tween_property(bm.material_override, "albedo_color:a", BEAM_ALPHA, 0.35)
	Audio.play("sfx/gym/thunk", -12.0)


func _dim_lights(to: float, secs: float) -> void :
	_lit_before.clear()
	for l in _room_lights():
		_lit_before[l] = (l as OmniLight3D).light_energy
	var tw: = create_tween().set_parallel(true)
	for l in _lit_before:
		tw.tween_property(l, "light_energy", float(_lit_before[l]) * to, secs)


func _restore_lights(secs: float) -> void :
	var tw: = create_tween().set_parallel(true)
	for l in _lit_before:
		if is_instance_valid(l):
			tw.tween_property(l, "light_energy", float(_lit_before[l]), secs)
	_lit_before.clear()


func _room_lights() -> Array:
	var out: Array = []
	var root: = get_parent()
	if root == null:
		return out
	for l in root.find_children("*", "OmniLight3D", true, false):
		if not str(l.name).begins_with("_pool_"):
			out.append(l)
	return out




func _bind() -> void :
	_buoys.clear()
	var holder: = get_parent().get_node_or_null("Buoys") if get_parent() != null else null
	if holder != null:
		for b in holder.get_children():
			_buoys.append(b)


func _center() -> Vector3:
	var m: = get_parent().get_node_or_null("GymArenaCenter") as Node3D if get_parent() != null else null
	return m.global_position if m != null else global_position



func _make_spots() -> void :
	for i in mini(MISTY_PADS, _buoys.size()):
		var b: = _buoys[i] as Node3D
		var at: = Vector3(b.position.x, 0.0, b.position.z)
		var sp: = SpotLight3D.new()
		sp.name = "_pool_Spot%d" % i
		sp.light_color = SPOT_COLORS[i % SPOT_COLORS.size()]
		sp.light_energy = SPOT_ENERGY
		sp.spot_range = 7.0
		sp.spot_angle = 24.0
		sp.spot_attenuation = 0.7
		sp.shadow_enabled = false
		sp.position = at + Vector3(0.0, 4.7, 0.0)
		sp.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		sp.visible = false
		add_child(sp)
		_spots.append(sp)
		var beam: = MeshInstance3D.new()
		beam.name = "_pool_Beam%d" % i
		var cone: = CylinderMesh.new()
		cone.top_radius = 0.12
		cone.bottom_radius = 2.1
		cone.height = 4.6
		cone.radial_segments = 20
		cone.cap_top = false
		cone.cap_bottom = false
		beam.mesh = cone
		var mat: = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var col: Color = SPOT_COLORS[i % SPOT_COLORS.size()]
		mat.albedo_color = Color(col.r, col.g, col.b, BEAM_ALPHA)
		beam.material_override = mat
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.position = at + Vector3(0.0, 2.4, 0.0)
		beam.visible = false
		add_child(beam)
		_beams.append(beam)




func _make_plugs() -> void :
	var room: = get_parent().get_node_or_null("Room") if get_parent() != null else null
	if room == null:
		return
	for g in room.get("water_gaps"):
		var r: Rect2 = g
		var sb: = StaticBody3D.new()
		sb.name = "_pool_Plug"
		sb.position = Vector3(r.get_center().x, 1.5, r.get_center().y)
		sb.collision_layer = 0
		var cs: = CollisionShape3D.new()
		var sh: = BoxShape3D.new()
		sh.size = Vector3(r.size.x, 3.0, r.size.y)
		cs.shape = sh
		sb.add_child(cs)
		add_child(sb)
		_plugs.append(sb)
