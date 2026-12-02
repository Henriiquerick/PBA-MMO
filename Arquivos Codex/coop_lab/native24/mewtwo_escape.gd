extends CanvasLayer




signal finished

const LegendaryAura: = preload("res://scripts/world/legendary_aura.gd")
const PC: = preload("res://assets/models/gym_kit/pc.glb")
const SERVER: = preload("res://assets/models/gym_kit/server1.glb")
const GIOVANNI_SHEET: = preload("res://assets/sprites/npc_giovanni.png")
const SCIENTIST_SHEET: = preload("res://assets/sprites/npc_scientist.png")
const BODY_FONT: = "res://assets/fonts/ChakraPetch-Medium.ttf"
const HEADER_FONT: = "res://assets/fonts/ChakraPetch-Bold.ttf"


const PMD_DIR: = "res://assets/pokemon/mewtwo/pmd/"
const PMD_PX: = 0.12
const TICK: = 1.0 / 60.0
const FEET_Y: = 2.0
const GLASS_Y: = 3.5
const GLASS_R: = 2.2
const GLASS_H: = 5.2
const GREEN: = Color(0.35, 1.0, 0.75)
const VIOLET: = Color(0.74, 0.4, 1.0)
const CRACKS: = 14
const MUSIC_KEY: = "mewtwo_escape"

var _vp: SubViewport
var _cont: SubViewportContainer
var _cam: Camera3D
var _tank: Node3D
var _mewtwo: Sprite3D
var _light: OmniLight3D
var _glass_cracks: Array[MeshInstance3D] = []
var _station_lights: Array[OmniLight3D] = []
var _scientists: Array[Sprite3D] = []
var _giovanni: Sprite3D
var _bubbles: CPUParticles3D
var _cover: ColorRect
var _flash: ColorRect
var _card: Label
var _box: PanelContainer
var _speaker: Label
var _text: Label
var _t: = 0.0
var _rage: = 0.0
var _shake: = 0.0
var _cam_home: = Vector3(0.0, 3.6, 12.8)
var _mew: = Vector3(0.0, FEET_Y, 0.0)
var _mew_scale: = Vector2.ONE
var _look_y: = GLASS_Y
var _boost: = 1.0
var _anims: = {}
var _anim: = "Idle"
var _anim_t: = 0.0
var _tex: = {}
var _aura_mat: ShaderMaterial
var _rising: = false



var _screen_ok: = false
var _aborted: = false


func _ready() -> void :
	layer = 60
	_load_pmd()
	_build_ui()
	_build_world()
	_screen_ok = _cover != null and _card != null and _box != null and _vp != null and _cam != null
	if not _screen_ok:
		push_error("[cine] mewtwo escape: the scene did not build (cover=%s card=%s box=%s vp=%s cam=%s)" % [
			_cover != null, _card != null, _box != null, _vp != null, _cam != null])



func play() -> void :
	if not _screen_ok or _aborted:


		push_error("[cine] mewtwo escape skipped: no screen")
		finished.emit()
		queue_free()
		return
	var t0: = Time.get_ticks_msec()
	print("[cine] mewtwo escape start")
	await _card_scene()
	Audio.push_music(MUSIC_KEY, "music/lavender_town", 1.5)
	await _fade_cover(0.0, 1.6)
	await _wait(1.6)
	await _say("", "...Who... am I?", VIOLET, 1.7)
	await _wait(0.5)
	await _say("", "...Why was I made?", VIOLET, 2.0)
	_set_rage(0.2, 1.0)
	await _wait(1.0)
	await _say("GIOVANNI", "You are MEWTWO. You exist because I willed it.\nYou will serve me.", Color.WHITE, 3.2)
	_set_rage(0.4, 0.8)
	await _say("", "...Serve.", VIOLET, 1.8)
	_set_rage(0.6, 0.8)
	await _say("GIOVANNI", "Your purpose is to be the strongest.\nFor me.", Color.WHITE, 2.8)
	_set_rage(0.85, 1.2)
	await _say("", "Then the strongest... answers to no one.", VIOLET, 2.4)
	await _break_out()
	await _wait(1.2)
	await _say("GIOVANNI", "...Magnificent.", Color.WHITE, 2.0)
	await _wait(0.6)
	await _fade_cover(1.0, 1.4)
	Audio.pop_music(MUSIC_KEY, 1.5)
	print("[cine] mewtwo escape done in %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	finished.emit()
	queue_free()



func abort() -> void :
	_aborted = true
	finished.emit()
	queue_free()




func _card_scene() -> void :
	_cover.color.a = 1.0
	_card.modulate.a = 0.0
	var tw: = create_tween()
	tw.tween_property(_card, "modulate:a", 1.0, 0.8)
	tw.tween_interval(1.6)
	tw.tween_property(_card, "modulate:a", 0.0, 0.7)
	await tw.finished
	await _wait(0.5)


func _wait(secs: float) -> void :
	await get_tree().create_timer(secs).timeout


func _fade_cover(to: float, secs: float) -> void :
	var tw: = create_tween()
	tw.tween_property(_cover, "color:a", to, secs)
	await tw.finished


func _set_rage(v: float, secs: float) -> void :
	create_tween().tween_property(self, "_rage", v, secs)



func _say(speaker: String, line: String, color: Color, hold: float) -> void :
	_speaker.text = speaker
	_speaker.visible = speaker != ""
	_speaker.add_theme_color_override("font_color", color)
	_text.add_theme_color_override("font_color", color)
	_text.text = line
	_text.visible_characters = 0
	_box.modulate.a = 1.0
	_box.visible = true
	var n: = line.length()
	var tw: = create_tween()
	tw.tween_property(_text, "visible_characters", n, 0.035 * n)
	await tw.finished
	await _wait(hold)
	var out: = create_tween()
	out.tween_property(_box, "modulate:a", 0.0, 0.3)
	await out.finished
	_box.visible = false


func _break_out() -> void :
	_rage = 1.0
	_shake = 0.35
	for s in _scientists:
		var from: = s.position
		var tw: = create_tween().set_parallel(true)
		tw.tween_property(s, "position:x", from.x + signf(from.x) * 0.9, 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "position:y", from.y - 0.25, 0.35)
	for c in _glass_cracks:
		c.visible = true
	_play("Charge")
	await _wait(1.3)

	_flash.color.a = 1.0
	create_tween().tween_property(_flash, "color:a", 0.0, 0.7)
	_swap_tank()
	_burst_shards()
	_shockwave(Vector3(0, GLASS_Y, 0), false, 9.0)
	_bubbles.emitting = false
	_shake = 0.9
	Audio.cry("Mewtwo")
	_rising = true
	create_tween().tween_property(self, "_shake", 0.0, 1.6)

	_play("Hover")
	var out: = create_tween().set_parallel(true)
	out.tween_property(self, "_mew:z", 3.0, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	out.tween_property(self, "_mew:y", 1.9, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await out.finished
	await _wait(0.25)

	_play("Charge")
	var sq: = create_tween().set_parallel(true)
	sq.tween_property(self, "_mew_scale", Vector2(1.4, 0.58), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	sq.tween_property(self, "_boost", 1.7, 0.45)
	await sq.finished
	await _wait(0.15)

	_shockwave(Vector3(0, 0.3, _mew.z), true, 7.0)
	_flash.color.a = 0.55
	create_tween().tween_property(_flash, "color:a", 0.0, 0.3)
	_shake = 0.5
	create_tween().tween_property(self, "_shake", 0.0, 0.8)
	var go: = create_tween().set_parallel(true)
	go.tween_property(self, "_mew_scale", Vector2(0.4, 2.8), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	go.tween_property(self, "_mew:y", 60.0, 0.9).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	go.tween_property(self, "_look_y", 14.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(0.12)
	create_tween().tween_property(_light, "light_energy", 0.0, 1.2).set_delay(0.3)
	await go.finished
	_mewtwo.visible = false
	var calm: = create_tween().set_parallel(true)
	calm.tween_property(self, "_look_y", 1.9, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_light.light_color = Color(0.5, 0.65, 0.7)
	calm.tween_property(_light, "light_energy", 0.6, 1.4)
	await calm.finished


func _swap_tank() -> void :
	var at: = _tank.position
	var par: = _tank.get_parent()
	_tank.queue_free()
	_tank = _make_tank(true)
	_tank.position = at
	par.add_child(_tank)
	for c in _glass_cracks:
		c.queue_free()
	_glass_cracks.clear()


func _burst_shards() -> void :
	var p: = CPUParticles3D.new()
	var m: = BoxMesh.new()
	m.size = Vector3(0.12, 0.2, 0.03)
	m.material = _glow(Color(0.8, 0.95, 1.0, 1.0), 2.0)
	p.mesh = m
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 90
	p.lifetime = 1.8
	p.direction = Vector3(0, 0.4, 1)
	p.spread = 70.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 9.0
	p.gravity = Vector3(0, -9.0, 0)
	p.angular_velocity_min = -540.0
	p.angular_velocity_max = 540.0
	p.position = Vector3(0, GLASS_Y, 1.0)
	_vp.add_child(p)
	p.emitting = true
	get_tree().create_timer(3.0).timeout.connect(p.queue_free)


func _shockwave(at: Vector3, flat: bool, radius: float) -> void :
	var ring: = MeshInstance3D.new()
	var cm: = CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.04
	cm.material = _glow(Color(VIOLET, 0.55), 3.0)
	ring.mesh = cm
	ring.position = at
	ring.rotation.x = 0.0 if flat else deg_to_rad(90.0)
	ring.scale = Vector3(0.4, 1.0, 0.4)
	_vp.add_child(ring)
	var tw: = create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(radius, 1.0, radius), 0.8).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(cm.material, "albedo_color:a", 0.0, 0.8)
	tw.chain().tween_callback(ring.queue_free)




func _process(delta: float) -> void :
	if not _screen_ok or _aborted:
		return




	var want: = get_viewport().get_visible_rect().size
	if want.x >= 8.0 and (_cont.size.x < 8.0 or _cont.size.y < 8.0):
		_cont.position = Vector2.ZERO
		_cont.size = want
		_vp.size = Vector2i(want)
	elif _vp.size.x < 8 and want.x >= 8.0:
		_vp.size = Vector2i(want)
	_t += delta
	_update_mewtwo(delta)
	_update_aura()

	var flick: = 1.0
	if _rage > 0.4:
		flick = 0.75 + 0.25 * sin(_t * 31.0) * sin(_t * 17.0)
	if not _rising or _light.light_energy > 0.0:
		if not _rising:
			_light.light_color = GREEN.lerp(VIOLET, clampf(_rage * 1.25, 0.0, 1.0))
			_light.light_energy = (2.2 + 2.4 * _rage) * flick
	for i in _station_lights.size():
		var l: = _station_lights[i]
		var f: = 1.0
		if _rage > 0.5 and fmod(_t * (5.0 + i * 1.7) + i, 1.0) < 0.35:
			f = 0.1
		l.light_energy = 1.1 * f
		l.light_color = Color(0.4, 0.8, 1.0).lerp(Color(1.0, 0.35, 0.3), clampf(_rage, 0.0, 1.0) * 0.6)
	for k in _glass_cracks.size():
		var c: = _glass_cracks[k]
		c.visible = _rage >= float(k + 1) / float(CRACKS + 1) * 0.95

	var push: = minf(_t / 24.0, 1.0)
	var home: = _cam_home.lerp(Vector3(0.0, 3.4, 9.6), push)
	var jitter: = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * (_shake + _rage * 0.025)
	_cam.position = home + jitter * 0.35
	_cam.look_at(Vector3(0.0, _look_y, 0.0))




func _build_ui() -> void :
	var cont: = SubViewportContainer.new()
	_cont = cont
	cont.stretch = true
	cont.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cont)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.handle_input_locally = false
	_vp.msaa_3d = Viewport.MSAA_4X
	cont.add_child(_vp)
	for top in [true, false]:
		var bar: = ColorRect.new()
		bar.color = Color.BLACK
		bar.anchor_right = 1.0
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if top:
			bar.anchor_bottom = 0.12
		else:
			bar.anchor_top = 0.88
			bar.anchor_bottom = 1.0
		add_child(bar)
	_flash = _full_rect(Color(1, 1, 1, 0))
	_cover = _full_rect(Color(0, 0, 0, 1))

	_box = PanelContainer.new()
	_box.anchor_left = 0.14
	_box.anchor_right = 0.86
	_box.anchor_top = 0.72
	_box.anchor_bottom = 0.85
	_box.visible = false
	var sb: = StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.01, 0.06, 0.78)
	sb.set_border_width_all(2)
	sb.border_color = Color(VIOLET, 0.8)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	_box.add_theme_stylebox_override("panel", sb)
	add_child(_box)
	var col: = VBoxContainer.new()
	_box.add_child(col)
	_speaker = Label.new()
	_speaker.add_theme_font_override("font", load(HEADER_FONT))
	_speaker.add_theme_font_size_override("font_size", 20)
	col.add_child(_speaker)
	_text = Label.new()
	_text.add_theme_font_override("font", load(BODY_FONT))
	_text.add_theme_font_size_override("font_size", 28)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_text)

	_card = Label.new()
	_card.text = "Meanwhile...\nCELADON CITY"
	_card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.add_theme_font_override("font", load(HEADER_FONT))
	_card.add_theme_font_size_override("font_size", 44)
	_card.modulate.a = 0.0
	add_child(_card)


func _full_rect(c: Color) -> ColorRect:
	var r: = ColorRect.new()
	r.color = c
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(r)
	return r


func _build_world() -> void :
	var env: = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.015, 0.025)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.16, 0.2, 0.3)
	env.ambient_light_energy = 0.7
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.15
	var we: = WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	_cam = Camera3D.new()
	_cam.fov = 46.0
	_cam.position = _cam_home
	_vp.add_child(_cam)
	_cam.look_at(Vector3(0.0, GLASS_Y, 0.0))

	_slab(Vector3(40, 0.2, 30), Vector3(0, -0.1, -2), Color(0.07, 0.09, 0.11), 0.55, 0.35)
	_slab(Vector3(40, 12, 0.3), Vector3(0, 6, -4.2), Color(0.09, 0.11, 0.15), 0.2, 0.7)
	for x in [-12.0, -7.5, 7.5, 12.0]:
		_slab(Vector3(0.35, 9, 0.35), Vector3(x, 4.5, -3.95), Color(0.12, 0.14, 0.2), 0.5, 0.5)

	_slab(Vector3(8.0, 0.22, 8.0), Vector3(0, 0.11, 0), Color(0.1, 0.12, 0.15), 0.6, 0.4)
	var rim: = MeshInstance3D.new()
	var tm: = TorusMesh.new()
	tm.inner_radius = 3.9
	tm.outer_radius = 4.05
	tm.material = _glow(GREEN, 1.6)
	rim.mesh = tm
	rim.position.y = 0.24
	_vp.add_child(rim)

	_tank = _make_tank(false)
	_tank.position = Vector3(0, 0.22, 0)
	_vp.add_child(_tank)
	_mewtwo = Sprite3D.new()
	_mewtwo.region_enabled = true
	_mewtwo.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_mewtwo.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_mewtwo.shaded = false
	_vp.add_child(_mewtwo)
	LegendaryAura.setup(_mewtwo, "Mewtwo")
	_aura_mat = _mewtwo.get_node("LegendaryAura").aura_material
	_light = OmniLight3D.new()
	_light.light_color = GREEN
	_light.light_energy = 2.2
	_light.omni_range = 11.0
	_light.position = Vector3(0, GLASS_Y, 0.6)
	_vp.add_child(_light)
	var back_fill: = OmniLight3D.new()
	back_fill.light_color = Color(0.35, 0.5, 0.9)
	back_fill.light_energy = 0.7
	back_fill.omni_range = 14.0
	back_fill.position = Vector3(0, 6, 5)
	_vp.add_child(back_fill)

	_bubbles = CPUParticles3D.new()
	var bm: = SphereMesh.new()
	bm.radius = 0.06
	bm.height = 0.12
	bm.material = _glow(Color(0.7, 1.0, 0.95, 0.7), 1.2)
	_bubbles.mesh = bm
	_bubbles.amount = 40
	_bubbles.lifetime = 3.0
	_bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_bubbles.emission_box_extents = Vector3(1.2, 0.05, 0.9)
	_bubbles.direction = Vector3.UP
	_bubbles.spread = 6.0
	_bubbles.gravity = Vector3.ZERO
	_bubbles.initial_velocity_min = 0.6
	_bubbles.initial_velocity_max = 1.1
	_bubbles.position = Vector3(0, GLASS_Y - 1.4, 0.2)
	_vp.add_child(_bubbles)
	_build_cracks()
	_build_stations()
	_build_giovanni()



func _build_cracks() -> void :
	var rng: = RandomNumberGenerator.new()
	rng.seed = 7
	var hub: = Vector3(0.1, GLASS_Y + 0.5, 0.0)
	for i in CRACKS:
		var a: = TAU * float(i) / float(CRACKS) + rng.randf_range(-0.2, 0.2)
		var len: = rng.randf_range(0.5, 1.1)
		var mid: = hub + Vector3(cos(a), sin(a), 0.0) * (len * 0.5)
		var phi: = asin(clampf(mid.x / GLASS_R, -0.95, 0.95))
		var m: = MeshInstance3D.new()
		var b: = BoxMesh.new()
		b.size = Vector3(len, 0.035, 0.015)
		b.material = _glow(Color(0.92, 1.0, 1.0), 2.4)
		m.mesh = b
		m.position = Vector3(mid.x, mid.y, sqrt(GLASS_R * GLASS_R - mid.x * mid.x) + 0.03)
		m.rotation = Vector3(0.0, phi, a)
		m.visible = false
		_vp.add_child(m)
		_glass_cracks.append(m)


func _build_stations() -> void :
	var spots: = [[-9.0, PC], [-6.2, SERVER], [6.2, SERVER], [9.0, PC]]
	for i in spots.size():
		var x: float = spots[i][0]
		var desk: = _fit(spots[i][1].instantiate(), 2.4)
		desk.position = Vector3(x, 0, -3.0)
		_vp.add_child(desk)
		var l: = OmniLight3D.new()
		l.light_color = Color(0.4, 0.8, 1.0)
		l.light_energy = 1.1
		l.omni_range = 6.0
		l.position = Vector3(x, 2.2, -2.0)
		_vp.add_child(l)
		_station_lights.append(l)
		if i == 0 or i == 3:
			var s: = _sprite(SCIENTIST_SHEET, 0.055, Color(0.06, 0.07, 0.1))
			s.position = Vector3(x + (1.2 if x < 0.0 else -1.2), 0.95, -1.2)
			_vp.add_child(s)
			_scientists.append(s)


func _build_giovanni() -> void :
	_giovanni = _sprite(GIOVANNI_SHEET, 0.065, Color(0.1, 0.1, 0.15), 1)
	_giovanni.position = Vector3(4.2, 1.05, 0.8)
	_vp.add_child(_giovanni)




func _load_pmd() -> void :
	var f: = FileAccess.open(PMD_DIR + "anims.json", FileAccess.READ)
	if f == null:
		push_error("[cine] mewtwo escape: %sanims.json is missing" % PMD_DIR)
		return
	var parsed = JSON.parse_string(f.get_as_text())
	_anims = parsed if parsed is Dictionary else {}
	for a in ["Idle", "Charge", "Hover"]:
		_tex[a] = load(PMD_DIR + "%s-Anim.png" % a)


func _play(a: String) -> void :
	if _anim != a:
		_anim = a
		_anim_t = 0.0


func _update_mewtwo(delta: float) -> void :
	var d = _anims.get(_anim)
	if not (d is Dictionary) or not d.has("durations"):
		return
	var durs: Array = d["durations"]
	var total: = 0.0
	for x in durs:
		total += float(x)
	_anim_t = fmod(_anim_t + delta / TICK, total)
	var acc: = 0.0
	var fi: = 0
	for i in durs.size():
		acc += float(durs[i])
		if _anim_t < acc:
			fi = i
			break
	var w: = int(d["w"])
	var h: = int(d["h"])
	var an: Array = d["anchor"][0][fi]
	var s: = _mewtwo
	s.texture = _tex[_anim]
	s.region_rect = Rect2(fi * w, 0, w, h)
	s.offset = Vector2(w * 0.5 - float(an[0]), float(an[1]) - h * 0.5)
	s.pixel_size = PMD_PX
	s.position = _mew
	s.scale = Vector3(_mew_scale.x, _mew_scale.y, 1.0)
	s.modulate = Color.WHITE.lerp(Color(0.9, 0.7, 1.25), clampf(_rage, 0.0, 1.0))




func _update_aura() -> void :
	var k: = clampf(_rage, 0.0, 1.0)
	_aura_mat.set_shader_parameter("radius_px", clampf((1.5 + 6.0 * k) * _boost, 1.0, 12.0))
	var c: = VIOLET
	c.a = (0.3 + 1.3 * k) * _boost
	_aura_mat.set_shader_parameter("aura_color", c)






func _make_tank(broken: bool) -> Node3D:
	var root: = Node3D.new()
	var metal: = StandardMaterial3D.new()
	metal.albedo_color = Color(0.1, 0.12, 0.16)
	metal.metallic = 0.7
	metal.roughness = 0.4
	var h0: = 0.9
	var top: = h0 + GLASS_H
	_cyl(root, 2.7, h0, Vector3(0, h0 * 0.5, 0), metal)
	_cyl(root, 2.7, 0.9, Vector3(0, top + 0.45, 0), metal)
	for ring_y in [h0, top]:
		var r: = MeshInstance3D.new()
		var tm: = TorusMesh.new()
		tm.inner_radius = 2.28
		tm.outer_radius = 2.4
		tm.material = _glow(GREEN, 1.8)
		r.mesh = tm
		r.position.y = ring_y
		root.add_child(r)
	for k in 4:
		var a: = TAU * float(k) / 4.0 + PI * 0.25
		var post: = MeshInstance3D.new()
		var bm: = BoxMesh.new()
		bm.size = Vector3(0.22, GLASS_H, 0.22)
		bm.material = metal
		post.mesh = bm
		post.position = Vector3(cos(a) * 2.45, h0 + GLASS_H * 0.5, sin(a) * 2.45)
		root.add_child(post)
	var gl: = StandardMaterial3D.new()
	gl.albedo_color = Color(0.55, 1.0, 0.9, 0.16)
	gl.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gl.roughness = 0.05
	gl.cull_mode = BaseMaterial3D.CULL_DISABLED
	gl.emission_enabled = true
	gl.emission = Color(0.2, 0.9, 0.7)
	gl.emission_energy_multiplier = 0.25
	if not broken:
		_cyl(root, GLASS_R, GLASS_H, Vector3(0, h0 + GLASS_H * 0.5, 0), gl)
	else:
		var rng: = RandomNumberGenerator.new()
		rng.seed = 11
		for k in 16:
			var a2: = TAU * float(k) / 16.0
			var sp: = MeshInstance3D.new()
			var sm: = BoxMesh.new()
			var hh: = rng.randf_range(0.3, 1.1) if k % 3 else rng.randf_range(1.6, 2.6)
			sm.size = Vector3(0.28, hh, 0.04)
			sm.material = gl
			sp.mesh = sm
			sp.position = Vector3(cos(a2) * GLASS_R, h0 + hh * 0.5, sin(a2) * GLASS_R)
			sp.rotation = Vector3(0, - a2 + PI * 0.5, rng.randf_range(-0.12, 0.12))
			root.add_child(sp)
		var pool: = MeshInstance3D.new()
		var pm: = CylinderMesh.new()
		pm.top_radius = 3.3
		pm.bottom_radius = 3.3
		pm.height = 0.02
		pm.material = _glow(Color(0.25, 0.8, 0.7, 0.35), 0.5)
		pool.mesh = pm
		pool.position.y = 0.03
		root.add_child(pool)
	return root


func _cyl(parent: Node3D, r: float, h: float, pos: Vector3, mat: Material) -> void :
	var m: = MeshInstance3D.new()
	var c: = CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.material = mat
	m.mesh = c
	m.position = pos
	parent.add_child(m)



func _sprite(sheet: Texture2D, px: float, tint: Color, row: = 0) -> Sprite3D:
	var s: = Sprite3D.new()
	s.texture = sheet
	s.hframes = 3
	s.vframes = 4
	s.frame = row * 3 + 1
	s.pixel_size = px
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = false
	s.modulate = tint
	return s



func _fit(root: Node3D, height: float) -> Node3D:
	var box: = _aabb(root)
	var holder: = Node3D.new()
	holder.add_child(root)
	if box.size.y > 0.001:
		var k: = height / box.size.y
		root.scale = Vector3.ONE * k
		root.position = Vector3( - (box.position.x + box.size.x * 0.5) * k, - box.position.y * k, 
			- (box.position.z + box.size.z * 0.5) * k)
	return holder


func _aabb(n: Node) -> AABB:
	var out: = AABB()
	var first: = true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi: = m as MeshInstance3D
		var local: = mi.mesh.get_aabb()
		var xf: Transform3D = _rel_xform(mi, n)
		var b: = xf * local
		out = b if first else out.merge(b)
		first = false
	return out


func _rel_xform(n: Node3D, root: Node) -> Transform3D:
	var t: = Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != root:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


func _slab(size: Vector3, pos: Vector3, col: Color, metal: float, rough: float) -> void :
	var m: = MeshInstance3D.new()
	var b: = BoxMesh.new()
	b.size = size
	var mat: = StandardMaterial3D.new()
	mat.albedo_color = col
	mat.metallic = metal
	mat.roughness = rough
	b.material = mat
	m.mesh = b
	m.position = pos
	_vp.add_child(m)


func _glow(col: Color, energy: float) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = Color(col.r, col.g, col.b)
	m.emission_energy_multiplier = energy
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if col.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m
