extends Node

const Dex: = preload("res://scripts/dex.gd")
const Fields: = preload("res://scripts/fields.gd")
var wet_body: Node3D
var scent: = false
var visual: Control

var mud: = {}

func cast(user: Node3D, id: String) -> void :
	var seconds: = float(Dex.move(id).get("field_seconds", 300.0))
	if id == "rain_dance":
		var weather: = _weather()
		var centre: Vector2 = Battle.arena_rect.get_center()
		weather.start_move_rain(centre, maxf(50.0, Battle.arena_rect.size.length()), seconds)
		return
	if id == "sunny_day":
		Vfx.style_a_sunny(user)

		if Game._in_cave(user) or Game._indoors(user):
			Battle.indoor_sun = true
		else:
			var weather: = _weather()
			var centre: Vector2 = Battle.arena_rect.get_center()
			weather.start_sunny(centre, maxf(50.0, Battle.arena_rect.size.length()), seconds)

		for body in [Battle.partner, Battle.wild]:
			if is_instance_valid(body):
				body.set_meta("wet_until", 0.0)
		return
	if id == "hail":
		_storm(user, Dex.move(id).get("hail", {}), "res://scripts/vfx_hail.gd", ["ice"], "hail", Dex.type_color("ice"))
		return
	if id == "sandstorm":
		_storm(user, Dex.move(id).get("sandstorm", {}), "res://scripts/vfx_sandstorm.gd", ["rock", "ground", "steel"], "sandstorm", Color(0.86, 0.68, 0.4))
		return
	if id == "water_sport":
		if is_instance_valid(wet_body) and wet_body != user:
			Vfx.clear_wet_aura(wet_body)
		wet_body = user
		var weather: = _weather()
		var coat: = float(Dex.move(id).get("coat_seconds", Fields.WET_DRY))
		weather.start_water_sport(Vector2(user.global_position.x, user.global_position.z), float(Dex.move(id).radius), seconds, coat)
		user.set_meta("wet_until", Time.get_unix_time_from_system() + coat)
		Vfx.wet_aura(user, Time.get_unix_time_from_system() + coat)
		Vfx.defense_buff_fx(user, id)
		user.play_status_gesture(id)
	elif id == "mud_sport":
		var now: = Time.get_unix_time_from_system()
		var r: = float(Dex.move(id).radius)
		mud = {"x": user.global_position.x, "z": user.global_position.z, "r": r, "expires": now + seconds, "coat": now + float(Dex.move(id).get("coat_seconds", 10.0))}
		var patch: Node3D = load("res://scripts/vfx_mud_patch.gd").new()
		patch.radius = r
		patch.life = seconds
		get_tree().current_scene.add_child(patch)
		patch.global_position = user.global_position
		Vfx.defense_buff_fx(user, id)
		user.play_status_gesture(id)
	elif id == "sweet_scent":
		scent = true
		for foe in Moves.targets_of(user):
			Moves._change_stage(foe, "eva", -1, id, user)
	if scent and not is_instance_valid(visual):
		visual = load("res://scripts/vfx_battle_field.gd").new()
		visual.field = self
		visual.arena = Battle.arena_rect
		Vfx._ensure_style_a_layer()
		Vfx._sa_root.add_child(visual)

func _process(_delta: float) -> void :
	_mud_step()
	if not scent and is_instance_valid(visual):
		visual.queue_free()

func clear() -> void :
	scent = false
	if is_instance_valid(visual):
		visual.queue_free()

func _weather() -> Node:
	var weather: = get_tree().get_first_node_in_group("weather")
	if weather == null:
		weather = load("res://scripts/world/weather.gd").new()
		weather.spawn_enabled = false
		get_tree().current_scene.add_child(weather)
	return weather





func _storm(user: Node3D, cfg: Dictionary, art: String, immune: Array, kind: String, col: Color) -> void :
	var secs: = float(cfg.get("seconds", 10.0))
	var tick: = float(cfg.get("tick", 2.0))
	var frac: = float(cfg.get("frac", 0.0625))
	var fx: Control = load(art).new()
	fx.arena = Battle.arena_rect
	fx.ground_y = user.global_position.y
	fx.life = secs
	Vfx._ensure_style_a_layer()
	Vfx._sa_root.add_child(fx)
	var n: = int(round(secs / tick))
	for i in n:
		await Battle.fight_wait(tick)
		if not Battle.in_battle:
			return
		for body in get_tree().get_nodes_in_group("combatant"):
			if not is_instance_valid(body) or not body.alive():
				continue
			if (body.types as Array).any( func(t): return t in immune):
				continue
			if body.combat.is_underground():
				continue
			if Battle.online_guest:
				continue
			var dmg: = maxi(1, int(float(body.max_hp) * frac))
			Vfx.popup(body.head_pos(0.6), "-%d" % dmg, col, 1.0, "status")
			body.take_damage(dmg, Vector3.ZERO, 0.0, {"kind": kind})



func _mud_step() -> void :
	if mud.is_empty():
		return
	var now: = Time.get_unix_time_from_system()
	if float(mud.expires) <= now:
		mud = {}
		return
	var centre: = Vector2(mud.x, mud.z)
	for body in get_tree().get_nodes_in_group("combatant"):
		if not is_instance_valid(body) or not body.alive() or body.get("sprite") == null:
			continue
		if Vector2(body.global_position.x, body.global_position.z).distance_to(centre) <= float(mud.r):
			body.set_meta("mud_until", float(mud.coat))
			Vfx.mud_aura(body, float(mud.coat))
