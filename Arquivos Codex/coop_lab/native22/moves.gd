extends Node




















const Dex: = preload("res://scripts/dex.gd")
const VfxBeam: = preload("res://scripts/vfx_beam.gd")
const ProjectileScript: = preload("res://scripts/projectile.gd")
const StatCalc: = preload("res://scripts/stats/stat_calc.gd")
const StatusRoll: = preload("res://scripts/status_roll.gd")

const STREAM_HOLD_PAD: = 0.12
const Fields: = preload("res://scripts/fields.gd")
const SecretPower: = preload("res://scripts/secret_power.gd")
const Flail: = preload("res://scripts/flail.gd")
const ItemsData: = preload("res://scripts/items.gd")
const WhipSweep: = preload("res://scripts/combat/whip_sweep.gd")
const BodySize: = preload("res://scripts/combat/body_size.gd")
const StreamClash: = preload("res://scripts/stream_clash.gd")
const DashClash: = preload("res://scripts/dash_clash.gd")

signal move_used(user, move)


signal move_released(user, move)
signal hit_landed(user, target, info)
signal move_missed(user, target, move)

signal decoy_popped(owner, slot)

signal accuracy_failed(user, target, move)
signal effect_applied(user, target, move_id: String, effect: String, value: int)

var _cast_serial: = 0

signal knocked_out(user, target)



var debug_force_miss: = false

var debug_force_crit: = false

var accuracy_scale: = 1.0


var status_scale: = 1.0


var damage_override = null


var damage_override_target = null


var damage_override_move: = ""


var promo_authored: = false

var dash_clash: Node


func _ready() -> void :
	dash_clash = DashClash.new()
	add_child(dash_clash)



var _cast_gen: = {}
var _anim_played: = {}

static var _data: = {}


static func _json() -> Dictionary:
	if _data.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/move_fx.json"))
		_data = parsed if parsed is Dictionary else {}
	return _data



static func fx_roles(mv: Dictionary) -> Dictionary:
	return _json().get("moves", {}).get(String(mv.get("id", "")), {})




func _legacy_fx(mv: Dictionary) -> bool:
	if mv.has("screen") or bool(mv.get("blink", false)) or String(mv.get("id", "")) in Combatant.OTHER_SELF_BUFFS or String(mv.get("id", "")) in ["stockpile", "swallow", "spit_up", "haze", "snatch", "torment", "flatter", "will_o_wisp", "confuse_ray", "sing", "disable", "mean_look", "air_cutter", "poison_fang", "calm_mind", "encore", "follow_me", "cosmic_power", "moonlight", "synthesis", "soft_boiled", "recover", "refresh", "camouflage", "recycle", "mist", "conversion", "conversion_2", "perish_song", "baton_pass", "endure", "destiny_bond", "metronome", "sleep_talk", "block"]:
		return false
	if not (StyleA.params(mv).get("stream_art", {}) as Dictionary).is_empty():
		return false
	if bool(StyleA.params(mv).get("volley", false)):
		return false
	var roles: = fx_roles(mv)
	return roles.is_empty() or bool(roles.get("legacy", false))



static func status_role(status: String) -> Dictionary:
	return _role(_json().get("status", {}), status)



static func stat_role(stat_k: String, up: bool) -> Dictionary:
	var pair = _json().get("stats", {}).get(stat_k)
	return _role(pair, "up" if up else "down") if pair is Dictionary else {}



static func _role(roles: Dictionary, name: String) -> Dictionary:
	var v = roles.get(name)
	if v is String:
		return {"fx": v}
	return v if v is Dictionary else {}

const MISSABLE: = ["dash", "arc", "multi_arc", "whip", "projectile", "aoe_target", "zone", "orbs"]


const COUNTER_TYPES: = ["normal", "fighting", "flying", "poison", "ground", "rock", "bug", "ghost", "steel"]

const MIRROR_TYPES: = ["fire", "water", "grass", "electric", "ice", "psychic", "dragon", "dark"]
const STATUS_IMMUNE: = {"burn": "fire", "poison": "poison", "paralysis": "electric", "leech": "grass", "freeze": "ice"}
const STAT_NAMES: = {"atk": "Attack", "def": "Defense", "spa": "Sp. Atk", "spd": "Sp. Def", "spe": "Speed", "acc": "Accuracy", "eva": "Evasion"}


func root() -> Node:
	return get_tree().current_scene


func targets_of(user: Node, mv: = {}) -> Array:
	var out: Array = []
	if not is_instance_valid(user):
		return out
	var shakes_ground: = bool(mv.get("hits_underground", false))
	for n in get_tree().get_nodes_in_group("combatant"):
		if n != user and is_instance_valid(n) and n.side != user.side and n.alive():
			if not shakes_ground and n.combat.is_underground():
				continue

			if is_instance_valid(n.combat.substitute) and n.combat.substitute.alive():
				continue
			out.append(n)
	return out






func can_afford(user: Node, id: String, careful: = true) -> bool:
	var mv: = Dex.move(id)
	if mv.is_empty() or user.combat.disabled_move(id) or user.combat.grudge_empty.has(id) or user.combat.imprisoned(id) or user.pp_max < Dex.pp_cost(mv):
		return false
	return not careful or user.stamina >= Dex.fatigue(mv) or randf() < 0.1





func _name_of(user: Node) -> String:
	var m = user.get("mon")
	return m.display_name if m != null else "It"




func _status_say(user: Node, line: String, col: Color, delay: = 0.0) -> void :
	if not is_instance_valid(user):
		return
	if delay <= 0.0:
		Vfx.popup(user.global_position + Vector3(0, 0.8, 0), line, col, 1.0, "status")
		return
	get_tree().create_timer(delay).timeout.connect( func():
		if is_instance_valid(user):
			Vfx.popup(user.global_position + Vector3(0, 0.8, 0), line, col, 1.0, "status"))



const SLEEP_ACT: = 2.5


func use(user: Node, id: String, feedback: = false) -> bool:
	if Battle.online_guest:
		return false
	if Battle.fight_speed() <= 0.0:
		return false
	SpikeLog.mark("move:%s" % id)
	if is_instance_valid(user) and id == "mimic" and user.combat.is_mimic_slot(user.combat.mimic_slot):
		id = user.combat.mimic_move
	var mv: = Dex.move_for(id, user.species) if is_instance_valid(user) else {}
	if mv.is_empty() or not is_instance_valid(user):
		return false
	mv = resolve_dynamic(user, mv)



	if id in (Dex.species(String(user.species)).get("forgets", []) as Array):
		return false
	var held_by_me: = grip_of(user)
	if held_by_me != null:
		if id in ["bind", "wrap", "clamp"]:
			return grip_action(user, held_by_me, feedback)
		if not usable_while_holding(user, mv):
			if feedback:
				Audio.ui("sfx/ui/error")
			return false


	var asleep_only: = bool(mv.get("asleep_only", false))
	if asleep_only and user.status != "sleep":
		_status_say(user, "BUT IT FAILED!", Color("c4d5cc"))
		if feedback:
			Audio.ui("sfx/ui/error")
		return false
	if user.status == "sleep" and not asleep_only:
		_status_say(user, "%s is fast asleep!" % _name_of(user), Dex.type_color("normal"))
		return false
	if asleep_only:
		user.combat.sleep_act_t = SLEEP_ACT
	if user.status == "freeze":
		_status_say(user, "%s is frozen solid!" % _name_of(user), Dex.type_color("ice"))
		return false
	if not user.can_act():
		return false
	if bool(mv.get("ingrain", false)) and user.combat.ingrained:
		user.combat.unroot()
		_status_say(user, "%s pulled up its roots!" % _name_of(user), Dex.type_color("grass"))
		return true
	if user.combat.disabled_move(id):
		_status_say(user, "DISABLED!", Color("ffe2a9"))
		if is_instance_valid(user.combat.disable_fx):
			user.combat.disable_fx.flash()
		return false
	if user.combat.imprisoned(id):
		Vfx.imprison_flash(user)
		_status_say(user, "IMPRISONED!", Color("b68cde"))
		return false
	if user.combat.grudge_empty.has(id):
		_status_say(user, "NO PP!", Color("b68cde"))
		return false
	if user.combat.encored(id):

		_status_say(user, "ENCORE!", Color("9ff0b0"))
		if is_instance_valid(user.combat.encore_fx):
			user.combat.encore_fx.flash()
		if feedback:
			Audio.ui("sfx/ui/error")
		return false
	if user.combat.tormented(id):

		_status_say(user, "TORMENTED!", Color("d58cff"))
		Vfx.torment_flash(user)
		if feedback:
			Audio.ui("sfx/ui/error")
		return false
	if first_turn_over(user, mv):

		if feedback:
			Audio.ui("sfx/ui/error")
			Vfx.popup(user.head_pos(0.15), "But it failed!", Color(0.85, 0.87, 0.95), 1.0, "status")
		return false
	if float(user.move_cd.get(id, 0.0)) > 0.0 or user.gcd_t > 0.0 or user.root_t > 0.0 or user.dash_t > 0.0:
		if feedback:
			Audio.ui("sfx/ui/error")
		return false


	if not user.may_start(mv):
		if feedback:
			Audio.ui("sfx/ui/error")
		return false
	var head: Vector3 = user.global_position + Vector3(0, 0.8, 0)

	if bool(mv.get("no_rain", false)) and Battle.rain_at(user.global_position):
		if feedback:
			Audio.ui("sfx/ui/error")
			Vfx.popup(head, "The rain hides the sun!", Color(0.7, 0.85, 1.0))
		return false


	if user.combat.contact_out_of_reach(mv):
		if feedback:
			Audio.ui("sfx/ui/error")
			Vfx.popup(head, "Out of reach!", Color(0.75, 0.88, 1.0))
		return false


	if not Battle.online_guest:
		if user.status == "paralysis" and StatusRoll.chance(Combatant.PARALYSIS_SKIP):
			_status_say(user, "%s is Paralyzed!" % _name_of(user), Dex.type_color("electric"))
			_status_say(user, "It can't move!", Dex.type_color("electric"), 0.3)
			Vfx.status_action_blocked(user)
			return false
		if user.confusion_t > 0.0 and StatusRoll.chance(Combatant.CONFUSION_SELF):
			_status_say(user, "%s is Confused!" % _name_of(user), Dex.type_color("psychic"))
			user.combat.confuse_self_hit()
			_status_say(user, "It hit itself!", Dex.type_color("psychic"), 0.3)
			return false
	var cost: = Dex.pp_cost(mv)
	var tired: = Dex.fatigue(mv)
	if user.pp_max < cost:
		if feedback:
			Audio.ui("sfx/ui/error")
			Vfx.popup(head, "Not enough PP!", Color(1, 0.6, 0.4))
		return false
	if id == "substitute" and not user.combat.can_substitute():
		_status_say(user, "Substitute failed: need HP, room, and no active decoy!", Color(0.9, 0.8, 0.7))
		return false

	if user.combat.is_infatuated() and StatusRoll.chance(Combatant.INFATUATION_SKIP):
		var blocked_gen: int = user.combat.begin_move_cooldown(id, mv)
		user.combat.finish_move_cooldown(blocked_gen)
		_status_say(user, "Immobilized by love!", Color("f2a9cc"))
		Vfx.pet_hearts(user)
		return false

	user.combat.grudge = false
	user.pp_max -= cost
	user.stamina = minf(user.stamina - tired, user.pp_max)
	var exhausted: bool = user.stamina < 0.0
	if user.mon:
		user.mon.pp = user.pp_max
	user.combat.check_held_berry()

	var cooldown_gen: int = user.combat.begin_move_cooldown(id, mv)

	var _uk: = user.get_instance_id()
	_cast_gen[_uk] = int(_cast_gen.get(_uk, 0)) + 1
	mv = mv.duplicate()
	_cast_serial += 1
	mv["_cast_id"] = _cast_serial
	if _anim_played.size() > 256:
		_anim_played.clear()
	if exhausted:
		_stagger_after(user, mv)


	var prepare: = Dex.prepare_time(mv) / maxf(user.speed_factor(), 0.001)


	_announce_cast(user, mv, head)
	if id == "metronome":
		Vfx.status_move_fx(user, "metronome_finger")
		Vfx.timed_aura(user, "_psychic_light", prepare)

	user.combat.note_rage_move(id)
	move_used.emit(user, mv)
	if prepare <= 0.0:
		_deliver(user, mv, cooldown_gen)
		return true
	var gen: int = user.combat.begin_prepare(id, mv, prepare)
	_release_after(user, mv, gen, cooldown_gen)
	return true





func replay(user: Node, id: String, dir: Vector3) -> void :
	if not is_instance_valid(user) or not user.alive():
		return
	var mv: = Dex.move(id)
	if mv.is_empty():
		return
	user.facing = dir
	if id == "leer":
		Vfx.status_move_fx(user, "leer")
	_announce_cast(user, mv, user.global_position + Vector3(0, 0.8, 0))
	_deliver(user, mv)




func show_cast(user: Node, id: String, at: Vector3) -> void :
	if not is_instance_valid(user) or not user.alive():
		return
	var mv: = Dex.move_for(id, user.species)
	if mv.is_empty():
		return
	mv = mv.duplicate()
	mv["_show"] = true
	_cast_serial += 1
	mv["_cast_id"] = _cast_serial
	var dir: Vector3 = at - user.global_position
	dir.y = 0.0
	if dir.length() > 0.01:
		user.facing = dir.normalized()
	_announce_cast(user, mv, user.global_position + Vector3(0, 0.8, 0))
	await _deliver(user, mv)




func _release_after(user: Node, mv: Dictionary, gen: int, cooldown_gen: int) -> void :
	if not await user.combat.wait_prepare(gen):
		if is_instance_valid(user):
			user.combat.finish_move_cooldown(cooldown_gen)
		return
	if not is_instance_valid(user) or not user.alive():
		return
	if String(mv.get("id", "")) == "revenge":
		mv = mv.duplicate(true)
		mv["_revenge_bonus"] = user.combat.revenge_bonus
	user.combat.end_prepare()
	_deliver(user, mv, cooldown_gen)





func _announce_cast(user: Node, mv: Dictionary, head: Vector3) -> void :
	if user.has_method("hide_label_for"):
		user.hide_label_for(0.66)

	Vfx.popup(head + Vector3(0, 0.9, 0), mv.name, Dex.type_color("normal" if mv.has("dynamic") else String(mv.type)), 1.0, "move", 1, str(user.get_instance_id()))





func _deliver(user: Node, mv: Dictionary, cooldown_gen: = -1) -> void :
	await _execute(user, mv)
	if String(mv.id) == "air_cutter" and is_instance_valid(user):
		Vfx.aura_restore(user)

	while is_instance_valid(user) and user.combat.cooldown_clash:
		await get_tree().physics_frame


	while is_instance_valid(user) and String(mv.id) in ["bind", "wrap", "clamp"]\
	and is_instance_valid(user.combat.binding) and user.combat.binding.user == user:
		await get_tree().physics_frame
	if is_instance_valid(user) and cooldown_gen >= 0:
		user.combat.finish_move_cooldown(cooldown_gen)




static func ohko_accuracy(user: Node, target: Node) -> float:
	if not is_instance_valid(user) or not is_instance_valid(target) or int(target.level) > int(user.level):
		return 0.0
	return clampf(30.0 + float(user.level - target.level), 0.0, 100.0)




const AURA_POWER: = 80


static func power_aura(mv: Dictionary) -> bool:
	return String(mv.get("kind", "")) == "dash" and (float(mv.get("power", 0)) >= AURA_POWER or String(mv.get("id", "")) == "super_fang")



static func metronome_pool() -> Array:
	return Dex.all_moves().filter( func(id): return id not in ["metronome", "mimic", "mirror_move", "sketch", "struggle", "transform", "counter", "mirror_coat", "assist", "sleep_talk", "copycat", "me_first", "chatter", "helping_hand", "follow_me", "protect", "detect", "endure", "snatch", "roar", "whirlwind", "teleport"] and Dex.move(id).get("kind", "") != "")

func moonlight_fraction(at: Vector3) -> float:
	if Battle.sun_active(at):
		return 0.66
	if Battle.rain_at(at):
		return 0.25
	for group in ["hail_fx", "sandstorm_fx"]:
		for storm in get_tree().get_nodes_in_group(group):
			if storm._age < storm.life and not storm.is_queued_for_deletion():
				return 0.25
	var weather: = get_tree().get_first_node_in_group("weather")
	if weather != null and weather.has_method("type_at"):
		for kind in ["hail", "sandstorm"]:
			if weather.type_at(kind, at) > 0.15:
				return 0.25
	return 0.5


func _execute(user: Node, mv: Dictionary) -> void :

	var coiled: = grip_of(user)
	if coiled != null and not coiled.ranged and String(mv.get("kind", "")) in CONTACT_KINDS:
		move_released.emit(user, mv)
		coiled.power_squeeze(mv)
		return
	if String(mv.id) == "secret_power":
		mv = SecretPower.resolve(mv, user)
	if not (mv.get("hit_counts", []) as Array).is_empty():
		mv = mv.duplicate(true)
		mv["hits"] = roll_hit_count(mv, randf())
	var head: Vector3 = user.global_position + Vector3(0, 0.8, 0)
	if bool(mv.get("spit_up", false)) or bool(mv.get("swallow", false)):

		var held: int = user.combat.stockpile
		if held <= 0:
			Vfx.popup(head, "BUT IT FAILED!", Color(0.85, 0.85, 0.9), 1.0, "miss")
			return
		mv = mv.duplicate(true)
		mv["_stock"] = held
		if bool(mv.get("spit_up", false)):
			var sa: Dictionary = mv.get("style_a", {})
			var ball: Dictionary = sa.get("ball", {})
			ball["size"] = float(ball.get("size", 1.0)) * (0.6 + 0.4 * held)
			sa["ball"] = ball
			sa["spark"] = float(sa.get("spark", 1.0)) * (0.7 + 0.3 * held)
			mv["style_a"] = sa
		user.combat.stockpile = 0
		Vfx.stockpile_glow(user)
	move_released.emit(user, mv)
	if String(mv.id) in ["mean_look", "block"]:
		user.combat.cast_move = mv
		_mean_look(user, mv)
		return
	if String(mv.id) == "disable":
		user.combat.cast_move = mv
		user.play_move_anim(mv)
		_disable(user, mv)
		return
	var dir: Vector3 = user.aim_dir()

	var aimed: Node = user.opponent if is_instance_valid(user.opponent) and user.opponent.alive() else null
	var miss: Node = null


	if not Battle.online_guest and not bool(mv.get("_show", false)):
		if bool(mv.get("ohko", false)) and aimed:
			mv = mv.duplicate(true)
			mv["accuracy"] = maxf(ohko_accuracy(user, aimed), 1.0)
			mv["_ohko_fail"] = ohko_accuracy(user, aimed) <= 0.0
		var acc: = float(mv.get("accuracy", 0.0))
		var eff_acc: = acc * accuracy_scale * _acc_mult(acc_stage(user))
		if aimed:
			eff_acc /= _acc_mult(evasion_stage(aimed))


		var decoy = _pick_decoy(aimed, mv)
		if decoy != null:
			miss = aimed
			var to_decoy: Vector3 = decoy.ground_pos() - user.global_position
			to_decoy.y = 0.0
			if to_decoy.length() > 0.05:
				dir = to_decoy.normalized()
			_decoy_hit(user, decoy, mv)
		elif not bool(mv.get("spore_bomb", false)) and aimed and acc > 0.0 and not is_locked(user, aimed) and (String(mv.kind) in MISSABLE or String(mv.id) in ["heat_wave", "dragon_breath", "twister"]) and (debug_force_miss or bool(mv.get("_ohko_fail", false)) or (eff_acc < 100.0 and randf() * 100.0 >= eff_acc)):
			miss = aimed
			if String(mv.kind) != "multi_arc":
				dir = _miss_dir(user, aimed, mv, dir)
			_announce_miss(user, aimed, mv)
	if String(mv.id) == "vital_throw" and aimed != null:

		aimed.combat.root_t = maxf(aimed.combat.root_t, 4.0)
		Vfx.timed_aura(user, "_normal", 3.0)
		Vfx.timed_aura(aimed, "_normal", 3.0)
	user.facing = dir
	if user.has_method("play_move_anim") and not _lunges(mv):
		user.play_move_anim(mv)
	_play_cast_anim(user, mv)


	if mv.has("magnitude"):
		var roll: Array = _roll_magnitude(mv.magnitude)
		mv = mv.duplicate()
		mv.power = int(roll[1])
		mv["mag_level"] = int(roll[0])
		mv["radius"] = magnitude_radius(int(roll[0]))
		if user.has_method("hide_label_for"):
			user.hide_label_for(0.66)
		Vfx.popup(head + Vector3(0, 0.9, 0), "Magnitude %d" % int(roll[0]), Dex.type_color(mv.type), 1.0, "move", 1, str(user.get_instance_id()))

	user.combat.cast_move = mv
	user.combat.cast_n += 1
	match ("counter" if bool(mv.get("counter", false)) and not mv.has("_counter_damage") else String(mv.kind)):
		"counter":
			await _counter_guard(user, mv)
		"transform":
			if user.transform_into(aimed):
				Vfx.popup(head, "Transformed!", Dex.type_color("normal"))
		"dash":

			if user.combat.should_water_leap():

				user.combat.begin_water_dash(mv, dir, miss)
			else:
				user.combat.hop_to_reach(aimed)
				if String(mv.id) == "flame_wheel":
					Vfx.fire_aura(user, 0.9)
				elif String(mv.id) == "endeavor" or power_aura(mv):
					Vfx.endeavor_aura(user, 0.9, String(mv.id) == "endeavor", "gold" if String(mv.id) == "double_edge" else String(mv.type))
				user.start_dash(mv, dir, miss)
			if String(mv.id) == "rage" and is_instance_valid(user.combat.rage_fx):
				user.combat.rage_fx.attack_started()


			while is_instance_valid(user) and user.alive() and ( not user.combat.dash_over()\
			or (user.combat._leaping and not user.combat._leap_hit)\
			or is_instance_valid(user.combat.seismic_throw)):
				await get_tree().physics_frame
		"arc":
			await _arc_cast(user, mv, dir, miss)
		"whip":
			if String(mv.id) in ["bind", "wrap"]:
				await _bind_reach(user, mv, dir, miss)
			else:
				await _whip(user, mv, dir, miss)
		"multi_arc":
			await _multi_arc(user, mv, miss)
		"orbs":
			await _orbs(user, mv, dir, miss)
		"projectile":
			if bool(mv.get("gaze", false)):
				await _glare(user, mv, dir, miss)
			else:
				await _projectiles(user, mv, dir, mv.has("drain"), miss)
		"homing":
			await _projectiles(user, mv, dir, true)
		"stream":
			await _stream(user, mv, dir, miss)
		"aoe_self":
			await _aoe_self(user, mv)
		"aoe_target":
			await _aoe_target(user, mv, dir, miss)
		"zone":
			_zone(user, mv, dir, miss)
		"self_buff":

			var thief: = _snatcher(user, mv)
			if thief != null:
				thief.combat.snatch_t = 0.0
				Vfx.snatch_orb(user, thief, SNATCH_PULL)
				await Battle.fight_timer(SNATCH_PULL).timeout
				if is_instance_valid(thief) and thief.alive():
					_status_say(thief, "SNATCHED!", Color("e0b0ff"))
					effect_applied.emit(thief, user, "snatch", "snatched_" + String(mv.id), 1)
					var smv: Dictionary = mv.duplicate(true)
					smv["_snatched"] = true
					await _execute(thief, smv)
				return
			if String(mv.id) == "mimic":
				if user.combat.copy_mimic(user.opponent):
					var name: = String(Dex.move(user.combat.mimic_move).get("name", user.combat.mimic_move))
					_status_say(user, "Copied %s!" % name, Color("d8b4fe"))
					effect_applied.emit(user, user, "mimic", "copied_" + user.combat.mimic_move, 1)
				else:
					_status_say(user, "Mimic failed: no copyable move from this target!", Color(0.9, 0.8, 0.7))
			elif String(mv.id) == "sleep_talk":
				await _sleep_talk(user)
			elif String(mv.id) == "metronome":
				var pool: = metronome_pool()
				if not pool.is_empty():
					var picked: String = pool.pick_random()
					var chosen: = resolve_dynamic(user, Dex.move_for(picked, String(user.species))).duplicate(true)
					user.combat.move_cd["metronome"] = Dex.cooldown(chosen) / user.combat.recovery_factor()
					_status_say(user, "Metronome: %s!" % String(chosen.name), Color("d8b4fe"))
					effect_applied.emit(user, user, "metronome", "called_" + picked, 1)
					await _execute(user, chosen)
			elif String(mv.id) == "follow_me":
				user.combat.follow_me_t = float(mv.follow_me)
				user.combat.follow_me_stamp = Time.get_ticks_usec()
				Vfx.status_move_fx(user, "follow_me_hand")
				effect_applied.emit(user, user, "follow_me", "redirect", 1)
			elif String(mv.id) == "aromatherapy":
				await _aromatherapy(user, mv)
			elif bool(mv.get("mist", false)):
				_mist(user, mv)
			elif bool(mv.get("conversion", false)):
				_conversion(user, mv)
			elif bool(mv.get("conversion_2", false)):
				_conversion_2(user, mv)
			elif bool(mv.get("perish_song", false)):
				await _perish_song(user, mv)
			elif bool(mv.get("baton_pass", false)):
				await _baton_pass(user, mv)
			elif bool(mv.get("recycle", false)):
				await _recycle(user, mv)
			elif bool(mv.get("refresh", false)):
				await _refresh(user, mv)
			elif bool(mv.get("camouflage", false)):
				_camouflage(user, mv)
			elif String(mv.id) == "moonlight":
				var gained: int = int(round(user.max_hp * moonlight_fraction(user.global_position)))
				user.heal(gained, {"move": "moonlight", "kind": "heal"})
				Vfx.moon_heal(user)
				Vfx.style_a_moonlight(user)
				effect_applied.emit(user, user, "moonlight", "heal", gained)
			elif String(mv.id) == "soft_boiled":
				var eaten: int = int(round(user.max_hp * 0.5))
				user.heal(eaten, {"move": "soft_boiled", "kind": "heal"})
				Vfx.style_a_soft_boiled(user, user.look_height())
				effect_applied.emit(user, user, "soft_boiled", "heal", eaten)
			elif String(mv.id) == "recover":
				var rec: int = int(round(user.max_hp * 0.5))
				user.heal(rec, {"move": "recover", "kind": "heal"})
				Vfx.style_a_recover(user, user.look_height())
				effect_applied.emit(user, user, "recover", "heal", rec)
			elif String(mv.id) == "belly_drum":
				await _belly_drum(user)
			elif String(mv.id) == "endure":
				user.combat.endure_t = float(mv.get("duration", 3.0))
				user.play_status_gesture("reaction")
				Vfx.timed_aura(user, "_gold", user.combat.endure_t)
				_status_say(user, "ENDURE!", Color("ffe890"))
				effect_applied.emit(user, user, "endure", "endure", 1)
			elif String(mv.id) == "destiny_bond":
				_destiny_bond(user)
			elif String(mv.id) in ["amnesia", "dragon_dance"]:
				await _flourish_buff(user, mv)
			elif String(mv.id) == "synthesis":

				var healed: int = int(round(user.max_hp * moonlight_fraction(user.global_position)))
				user.heal(healed, {"move": "synthesis", "kind": "heal"})
				Vfx.style_a_solo_sun(user)
				user.heal_bounce()
				effect_applied.emit(user, user, "synthesis", "heal", healed)
			elif String(mv.id) == "mirror_move":


				var copied: = Combatant.copyable_move(user.opponent, user.side)
				if copied == "":
					_status_say(user, "Mirror Move failed: no move to copy!", Color(0.9, 0.8, 0.7))
				else:
					var cmv: = Dex.move_for(copied, String(user.species)).duplicate(true)
					_status_say(user, "Mirror Move: %s!" % String(cmv.get("name", copied)), Color("d8b4fe"))
					effect_applied.emit(user, user, "mirror_move", "copied_" + copied, 1)
					user.combat.move_cd["mirror_move"] = maxf(float(user.combat.move_cd.get("mirror_move", 0.0)), 
						Dex.cooldown(cmv) / user.combat.recovery_factor())
					await _execute(user, cmv)
			elif String(mv.id) == "substitute":
				if user.combat.can_substitute():
					load("res://scripts/substitute.gd").create(user)
					user.combat.substitute_backstep()
					while is_instance_valid(user) and user.combat.evade_t > 0.0:
						await get_tree().physics_frame
			elif bool(mv.get("blink", false)):

				var step: Vector3 = user.combat.teleport_blink()
				Vfx.style_a_teleport(user, step)
				while is_instance_valid(user) and user.combat.evade_t > 0.0:
					await get_tree().physics_frame
			elif String(mv.id) in ["rain_dance", "water_sport", "mud_sport", "sweet_scent", "sunny_day", "hail", "sandstorm"]:
				Battle.move_fields().cast(user, String(mv.id))
			elif String(mv.id) == "splash":
				user.play_status_gesture("splash")
				Vfx.defense_buff_fx(user, "splash")
			elif bool(mv.get("haze", false)):
				_haze(user)
			elif bool(mv.get("ingrain", false)):
				user.play_status_gesture("stockpile")
				user.combat.start_ingrain()
				_status_say(user, "%s planted its roots!" % _name_of(user), Dex.type_color("grass"))
			elif String(mv.id) in ["imprison", "grudge"]:
				user.play_status_gesture("stockpile")
				if String(mv.id) == "imprison":
					user.combat.imprison_t = 10.0
					Vfx.imprison_seals(user)
				else:
					user.combat.grudge = true
					user.combat.grudge_t = 2.0
					user.combat.grudge_fx = Vfx.grudge_mask(user)
				_status_say(user, "IMPRISON!" if String(mv.id) == "imprison" else "GRUDGE READY!", Color("b68cde"))
			elif mv.has("snatch"):
				user.combat.snatch_t = float(mv.snatch)
				if is_instance_valid(user.combat.snatch_fx):
					user.combat.snatch_fx.queue_free()
				user.combat.snatch_fx = Vfx.snatch_vortex(user)
				user.play_status_gesture("stockpile")
			elif mv.has("stockpile"):
				if user.combat.stockpile >= int(mv.stockpile):
					Vfx.popup(head, "BUT IT FAILED!", Color(0.85, 0.85, 0.9), 1.0, "miss")
				else:
					user.combat.stockpile += 1
					user.play_status_gesture("stockpile")
					Vfx.stockpile_glow(user)
					_status_say(user, "STOCKPILE %d!" % user.combat.stockpile, Color(1.0, 0.9, 0.62))
					effect_applied.emit(user, user, "stockpile", "stockpile", user.combat.stockpile)
			elif bool(mv.get("swallow", false)):

				var share: float = [0.25, 0.5, 1.0][clampi(int(mv._stock), 1, 3) - 1]
				var gained: int = mini(int(ceil(user.max_hp * share)), user.max_hp - user.hp)
				user.play_status_gesture("stockpile")
				user.heal_bounce()
				if gained > 0:
					user.heal(gained, {"move": "swallow", "kind": "heal"})
				effect_applied.emit(user, user, "swallow", "heal", gained)
			elif mv.has("protect"):
				_protect(user, mv)
			elif mv.has("rest"):
				_rest(user, mv)
			elif mv.has("screen"):
				set_screen(user, String(mv.screen))
			elif mv.get("stat", "") == "crit":
				var before: int = user.crit_stage
				user.crit_stage = mini(user.crit_stage + int(mv.stages), 4)
				if user.crit_stage != before:
					effect_applied.emit(user, user, String(mv.id), "stage_crit", user.crit_stage - before)
					Audio.play_at("sfx/battle/stat_up", user.global_position)
					Vfx.stat_up_arrows(user)
					user.play_status_gesture("focus_energy")
					Vfx.defense_buff_fx(user, "focus_energy")
			elif mv.get("stat", "") == "evasion":

				user.evasion_t = float(mv.get("duration", 5.0))
				user.evasion = float(mv.get("evasion", 0.4))
				user.combat.minimized = String(mv.id) == "minimize"
				effect_applied.emit(user, user, String(mv.id), "evasion", 1)
				Vfx.popup(head, "EVA UP!", Color(0.95, 0.6, 0.9), 1.0, "stat_up", 1)
				play_stat_fx(user, "eva", true)
			elif mv.get("stats") is Dictionary:

				var changed: = false
				for k in mv.stats:
					var before: int = user.stages.get(k, 0)
					_change_stage(user, String(k), int(mv.stats[k]), String(mv.id))
					changed = changed or int(user.stages.get(k, 0)) != before
				if String(mv.id) == "cosmic_power" and changed:
					Vfx.cosmic_power(user)
			else:
				_change_stage(user, String(mv.stat), int(mv.stages), String(mv.id))
			if _legacy_fx(mv):
				Vfx.burst(user.global_position + Vector3(0, 0.3, 0), Dex.type_color(mv.type), 24, 0.8, 2.5, 0.12, 15.0, Vector3.UP, Vector3.ZERO, 0.6)
		"debuff_aoe":
			if String(mv.id) in ["foresight", "odor_sleuth"]:
				await _foresight(user, mv)
			elif bool(mv.get("psych_up", false)):
				await _psych_up(user, mv)
			elif bool(mv.get("nightmare", false)):
				await _nightmare(user, mv)
			elif bool(mv.get("role_play", false)):
				await _role_play(user, mv)
			elif String(mv.id) == "kinesis":
				await _kinesis(user, mv)
			elif bool(mv.get("spikes", false)):
				_spikes(user, mv)
			elif bool(mv.get("spite", false)):
				await _spite(user, mv)
			elif bool(mv.get("night_shade", false)):
				await _night_shade(user, mv)
			elif bool(mv.get("fake_tears", false)):
				await _fake_tears(user, mv)
			elif bool(mv.get("memento", false)):
				await _memento(user, mv)
			elif bool(mv.get("lock_on", false)):
				await _mind_reader(user, mv)
			elif bool(mv.get("future_sight", false)):
				await _future_sight(user, mv)
			elif bool(mv.get("trick", false)):
				await _trick(user, mv)
			elif String(mv.id) == "sing":
				await _sing(user, mv)
			else:
				_debuff(user, mv)
		"clones":
			_clones(user, mv)




func _belly_drum(user: Node) -> void :
	var cost: int = int(user.max_hp / 2)
	if user.hp <= cost or int(user.stages.get("atk", 0)) >= 6:
		Vfx.popup(user.head_pos(0.15), "BUT IT FAILED!", Color(0.85, 0.85, 0.9), 1.0, "miss")
		return
	user.play_status_gesture("belly_drum")
	Vfx.style_a_drum(user, user.look_height())
	await get_tree().create_timer(1.45 / maxf(Battle.fight_speed(), 0.1)).timeout
	if not is_instance_valid(user) or not user.alive():
		return
	user.take_damage(cost, Vector3.ZERO, 0.0, {"source": user, "move": "belly_drum", "kind": "recoil"})
	if not user.alive():
		return
	_change_stage(user, "atk", 12, "belly_drum")



func _miss_dir(user: Node, target: Node, mv: Dictionary, dir: Vector3) -> Vector3:
	var to: Vector3 = target.global_position - user.global_position
	to.y = 0.0
	var dist: = maxf(to.length(), 0.5)
	var side: = 1.0 if randf() < 0.5 else -1.0
	var deg: = 0.0
	match String(mv.kind):
		"arc", "multi_arc", "whip", "stream":
			deg = float(mv.get("angle", 90)) / 2.0 + 25.0
		"projectile":
			deg = float(mv.get("spread", 0)) / 2.0 + rad_to_deg(atan2(1.4, dist)) + 6.0
		_:
			deg = rad_to_deg(atan2(1.4, dist)) + 6.0
	return dir.rotated(Vector3.UP, side * deg_to_rad(minf(deg, 80.0)))





func dodge_tell(target: Node, id: = "") -> void :
	Vfx.popup(target.head_pos(0.15), "DODGED!", Color(0.75, 0.9, 1.0), 1.1, "dodge")
	if id != "":
		print("[dodge] %s jumped over %s" % [target.species, id])





func crash_damage(user: Node, target: Node, mv: Dictionary) -> void :
	if not bool(mv.get("crash", false)) or not is_instance_valid(user) or not user.alive() or Battle.online_guest:
		return
	var would: = expected_damage(user, target, mv) / maxf(hit_chance(user, mv), 0.01)
	var dmg: = maxi(1, int(would * 0.5))
	Vfx.popup(user.head_pos(0.2), "CRASHED!", Color("ff9a7a"), 1.0, "status")
	user.take_damage(dmg, Vector3.ZERO, 0.0, {"kind": "crash"})


func _announce_miss(user: Node, target: Node, mv: Dictionary) -> void :
	crash_damage(user, target, mv)
	accuracy_failed.emit(user, target, mv)
	if is_instance_valid(user) and user.get("combat") != null:
		user.combat.fury_n = 0
	var delay: = 0.15
	var dist: float = user.global_position.distance_to(target.global_position)
	match String(mv.kind):
		"projectile":
			delay = dist / (float(mv.get("speed", 12.0)) * Dex.dist_scale)
		"dash":
			delay = minf(dist, float(mv.get("range", 3.0))) / (float(mv.get("speed", 12.0)) * Dex.dist_scale)
		"aoe_target":
			delay = float(mv.get("windup", 0.6)) + 0.1
	await Battle.fight_wait(delay)
	if is_instance_valid(target) and target.alive():
		Vfx.popup(target.head_pos(0.15), "Miss!", Color(0.75, 0.85, 1.0), 1.0, "miss")
		move_missed.emit(user, target, mv)
		print("[acc] %s missed %s" % [mv.id, target.species])



func _stagger_after(user: Node, mv: Dictionary) -> void :
	var prep: = Dex.prepare_time(mv)
	var delay: = prep + float(mv.get("windup", 0.0)) + float(mv.get("duration", 0.0)) + 0.25
	if mv.get("kind", "") == "dash":
		delay = prep + float(mv.get("range", 3.0)) / (float(mv.get("speed", 12.0)) * Dex.dist_scale) + 0.1
	await Battle.fight_wait(delay)
	if is_instance_valid(user) and user.alive():
		user.stagger()







func expected_damage(user: Node, target: Node, mv: Dictionary) -> float:
	if not is_instance_valid(user) or not is_instance_valid(target) or not target.alive():
		return 0.0
	mv = resolve_dynamic(user, mv)
	if bool(mv.get("counter", false)) and not mv.has("_counter_damage"):
		return 0.0
	if first_turn_over(user, mv):
		return 0.0
	if bool(mv.get("no_rain", false)) and Battle.rain_at(user.global_position):
		return 0.0
	if String(mv.get("id", "")) in ["bind", "wrap"] and Dex.too_big_to_coil(user, target):
		return 0.0
	var power: = move_power(user, mv)
	if power <= 0.0:
		return 0.0
	var eff: = type_effectiveness(mv, target)
	if eff <= 0.0:
		return 0.0



	if is_instance_valid(target.combat):
		if String(mv.get("kind", "")) == "dash" and (target.combat.is_airborne() or target.combat.is_underground()):
			if target.combat.is_underground():
				return 0.0


			if not target.combat.is_hovering():


				var lift: float = user.combat.jump_height if user.combat.can_jump() else user.combat.air_h
				if target.combat.air_h - lift >= user.combat.dash_reach() and not bool(mv.get("reach_air", false)):
					return 0.0
		if String(mv.get("kind", "")) == "aoe_self" and String(mv.get("type", "")) == "ground" and target.combat.is_airborne():
			return 0.0
	var physical: bool = mv.get("category", "") == "physical"
	if String(mv.get("id", "")) == "dragon_rage":
		return 40.0 * hit_chance(user, mv)
	if String(mv.get("id", "")) in ["seismic_toss", "night_shade"]:
		return float(user.level) * hit_chance(user, mv)
	if String(mv.get("id", "")) == "endeavor":
		return maxf(0.0, float(target.hp - user.hp)) * hit_chance(user, mv)
	if bool(mv.get("ohko", false)):

		return float(target.hp) * ohko_accuracy(user, target) / 100.0
	if String(mv.get("id", "")) == "super_fang":

		return maxf(1.0, floorf(float(target.hp) / 2.0)) * hit_chance(user, mv)
	var a: float = user.stat("atk" if physical else "spa")
	var d: float = target.stat("def" if physical else "spd")


	var shots: = float(mv.get("count", 1))
	var base: float = ((2.0 * float(user.level) / 5.0 + 2.0) * power * a / maxf(d, 1.0)) / 50.0 + 2.0
	var stab: = 1.5 if mv.get("type") in user.types else 1.0
	var t: = String(mv.get("type", ""))
	var wet: = Fields.wet_mult(Fields.is_wet(user), "out", t) * Fields.wet_in(target, t) * Fields.mud_in(target, t)
	var score: float = base * shots * stab * eff * 0.925 * hit_chance(user, mv) * user.combat.terrain_damage_mult() * field_mult(mv) * sun_mult(user, String(mv.type)) * wet * target.combat.screen_mult(mv) * minimize_mult(mv, target)
	if bool(mv.get("power_per_hit", false)):
		var counts: Array = mv.get("hit_counts", [])
		var expected: = float(mv.get("hits", 1))
		if not counts.is_empty():
			expected = 0.0
			for count in counts:
				expected += float(count) / float(counts.size())
		score *= expected
	if bool(mv.get("self_destruct", false)):


		score *= clampf(1.0 - float(user.hp) / maxf(float(user.max_hp), 1.0), 0.0, 1.0)
	return score




func move_power(user: Node, mv: Dictionary) -> float:
	if String(mv.get("id", "")) in ["flail", "reversal"] and is_instance_valid(user):
		return float(Flail.power(int(user.hp), int(user.max_hp)))
	var power: = float(mv.get("power", 0.0))
	if bool(mv.get("spit_up", false)):

		var held: int = int(mv._stock) if mv.has("_stock") else (int(user.combat.stockpile) if is_instance_valid(user) else 0)
		return power * float(held)
	if String(mv.get("id", "")) == "fury_cutter" and is_instance_valid(user):
		return power * float(1 << fury_step(user))
	if String(mv.get("id", "")) == "revenge":

		var boosted: bool = bool(mv.get("_revenge_bonus", false)) if mv.has("_revenge_bonus") else (is_instance_valid(user) and user.combat.prepare_id == "revenge" and user.combat.revenge_bonus)
		return power * (2.0 if boosted else 1.0)
	return power




const FURY_GAP: = 6.0


func fury_step(user: Node) -> int:
	var c = user.combat
	if Time.get_ticks_msec() / 1000.0 - c.fury_t > FURY_GAP:
		c.fury_n = 0
	return mini(c.fury_n, 4)



func hit_chance(user: Node, mv: Dictionary) -> float:
	var acc: = float(mv.get("accuracy", 0.0))
	if acc <= 0.0 or ( not String(mv.get("kind", "")) in MISSABLE and not bool(mv.get("arena", false)) and String(mv.get("id", "")) not in ["heat_wave", "dragon_breath", "twister"]):
		return 1.0
	var side: = Battle.ally_acc_mult if Battle.in_battle and Battle.allies.has(user) else 1.0
	return clampf(acc * accuracy_scale * side * _acc_mult(acc_stage(user)) / 100.0, 0.0, 1.0)







static func roll_hit_count(mv: Dictionary, roll: float) -> int:
	var counts: Array = mv.get("hit_counts", [])
	if counts.is_empty():
		return int(mv.get("hits", 1))
	return int(counts[clampi(int(roll * counts.size()), 0, counts.size() - 1)])


static func split_total(total: int, weights: Array = [], need: = 1) -> Array:
	var w: Array = []
	for x in weights:
		w.append(maxf(0.0, float(x)))
	var count: int = w.size() if not w.is_empty() else maxi(1, need)
	if w.is_empty():
		for i in count:
			w.append(1.0)
	var sum: = 0.0
	for x in w:
		sum += x
	if sum <= 0.0:
		w.clear()
		for i in count:
			w.append(1.0)
		sum = float(count)
	var exact: Array = []
	var out: Array = []
	var used: = 0
	for i in count:
		var e: = float(total) * float(w[i]) / sum
		exact.append(e)
		var s: = int(floor(e))
		out.append(s)
		used += s
	var left: = total - used
	if left > 0:
		var order: Array = []
		for i in count:
			order.append(i)
		order.sort_custom( func(a, b):
			var fa: float = exact[a] - floor(exact[a])
			var fb: float = exact[b] - floor(exact[b])
			if is_equal_approx(fa, fb):
				return a > b
			return fa > fb)
		for k in left:
			out[int(order[k % order.size()])] += 1
	return out






func hit(user: Node, target: Node, mv: Dictionary, dir: Vector3, power_scale: = 1.0, final: = true, split: = {}) -> bool:
	if Battle.online_guest:
		return false
	if Battle.pause_for_evolution:
		return false
	if bool(mv.get("_show", false)):
		return false
	if not is_instance_valid(target) or not target.alive() or not is_instance_valid(user):
		return false
	if is_instance_valid(target.combat.substitute) and target.combat.substitute.alive():
		target = target.combat.substitute
	if target.combat.is_underground() and not bool(mv.get("hits_underground", false)):
		return false
	if bool(mv.get("ohko", false)) and not target.has_meta("substitute_decoy") and "level" in target and ohko_accuracy(user, target) <= 0.0:

		Vfx.popup(target.head_pos(0.15), "Unaffected", Color(0.8, 0.8, 0.8))
		return false
	if target.has_meta("substitute_decoy") and float(mv.get("power", 0.0)) <= 0.0:
		return true

	var head: Vector3 = target.head_pos(0.15)



	if target.combat.protect_t > 0.0:
		_protect_block(user, target, mv, dir)
		return false
	var bind_tick: = bool(mv.get("_bind_tick", false))


	var grip_hit: bool = is_instance_valid(user) and user.has_method("alive") and user.combat.grip_binder() == target\
	and String(mv.get("kind", "")) in ["dash", "arc", "multi_arc"]

	var tosses: = String(mv.get("id", "")) in ["seismic_toss", "vital_throw"] and not bool(mv.get("_clash_draw", false))
	var seismic_slam: = tosses and bool(mv.get("_seismic_slam", false))
	var locked: = is_locked(user, target) and float(mv.get("power", 0)) > 0.0

	var unevadable: = locked or String(mv.get("id", "")) in ["vital_throw", "future_sight"]\
	or (String(mv.get("id", "")) == "spike_cannon" and int(split.get("idx", 0)) > 0)
	if seismic_slam and String(mv.get("id", "")) == "vital_throw":
		target.combat.root_t = 0.0
	if locked and final:
		user.combat.lock_t = 0.0
		user.combat.lock_target = null
		target.combat.root_t = 0.0
	if not seismic_slam and not unevadable and not bind_tick and float(mv.get("power", 0)) > 0.0 and target.has_method("is_evading") and target.is_evading():


		var away: = Vector3(dir.x, 0.0, dir.z).normalized()
		Vfx.evade_fx("ring", target.global_position + Vector3(0, 0.5 * target.look_height(), 0) - away * 0.25 * target.look_height(), target.look_height())
		dodge_tell(target)
		crash_damage(user, target, mv)
		user.combat.fury_n = 0

		if String(mv.get("kind", "")) in ["dash", "arc", "multi_arc"] and user.has_method("whiff_stumble"):
			user.whiff_stumble(dir)
		return false
	if not seismic_slam and not unevadable and not bind_tick and not identified(target) and target.evasion_t > 0.0 and randf() < target.evasion:
		Vfx.popup(head, "Miss!", Color(0.9, 0.9, 1.0), 1.0, "miss")
		return false


	if bool(mv.get("break_screens", false)):
		target.combat.screens.clear()
	var eff: = float(mv._seismic_eff) if seismic_slam else type_effectiveness(mv, target)


	var scripted: bool = damage_override != null\
	and (damage_override_target == null or damage_override_target == target)\
	and (damage_override_move == "" or damage_override_move == String(mv.get("id", "")))
	if eff == 0.0 and scripted:
		eff = 1.0
	var power: float = move_power(user, mv) * power_scale * Battle.field_power(String(mv.type), user.global_position)



	var sa: Dictionary = StyleA.params(mv, user.species)
	if String(mv.get("id", "")) in ["flail", "reversal"]:


		var fk: float = Flail.visual_k(Flail.power(int(user.hp), int(user.max_hp)))
		sa["spark"] = 0.6 * fk
		sa["shake"] = 0.032 * fk
		sa["knockback"] = 0.189 * fk
		sa["stop"] = 0.05 + 0.03 * fk
		sa["debris"] = 10
	if String(mv.get("id", "")) == "revenge":
		var boosted: bool = power > float(mv.power) * power_scale * Battle.field_power(String(mv.type), user.global_position)
		sa["spark"] = 1.35 if boosted else 0.8
		sa["stop"] = 0.085 if boosted else 0.055
		sa["shake"] = 0.064 if boosted else 0.032
		sa["knockback"] = 0.405 if boosted else 0.216
		sa["spark_col"] = "#ffb0a0" if boosted else "#ffffff"
		sa["ring_col"] = "#ff4a3a" if boosted else "#ffffff"
		sa["grudge_fist"] = boosted
	if String(mv.get("id", "")) == "fury_cutter":

		var fk: = float(fury_step(user))
		sa["spark"] = 0.7 + 0.18 * fk
		var rk: Dictionary = (sa.get("rake", {}) as Dictionary).duplicate()
		rk["size"] = float(rk.get("size", 1.5)) * (1.0 + 0.22 * fk)
		rk["len"] = float(rk.get("len", 1.5)) * (1.0 + 0.22 * fk)
		sa["rake"] = rk
	if String(mv.get("id", "")) == "rage":
		sa["spark"] = 0.8 + 0.05 * user.combat.rage_builds
	if String(mv.get("id", "")) == "electro_ball":


		var ek: float = StyleA.electro_k(user)
		sa["spark"] = 0.9 * ek
		sa["ring_scale"] = ek
		sa["stop"] = (60.0 + 25.0 * ek) / 1000.0
		sa["shake"] = 0.04 * (1.0 + 0.4 * ek)
		sa["knockback"] = 0.27 * (1.0 + 0.5 * ek)
		sa["contact_sheet"] = {"sheet": "discharge_hit", "size": 1.4 + 0.7 * ek}
	var kind: = String(mv.get("kind", ""))
	var style_projectile: = (kind == "projectile" or kind == "homing") and String(sa.get("art", "")) != ""

	var live_wire: = bool(sa.get("live_wire", false)) or bool(sa.get("body_spin", false)) or bool(sa.get("sky_strike", false))
	var chain_bolt: = not (sa.get("chain_bolt", {}) as Dictionary).is_empty()


	var multi: = not split.is_empty()
	var tomb: = bool(sa.get("tomb", false))


	var each: = bool(sa.get("each_hit", false))
	var chip: = (style_projectile or multi) and not final and not bool(mv.get("full_contact", false)) and not each
	var moon_hit: = String(mv.id) in ["absorb", "mega_drain", "giga_drain", "leech_life", "astonish"]


	var combo: = not ((sa.get("shadow_jaws", {})) as Dictionary).is_empty()
	var twister: = bool(sa.twister)
	if twister:
		sa["spark"] = 0.6 * [0.6, 0.5, 0.5, 0.7][clampi(int(split.get("idx", 0)), 0, 3)]
	var breath: = bool(sa.dragon_breath)
	if breath:
		sa["spark"] = 1.1 * [0.8, 0.6, 0.6, 0.6, 1.3][clampi(int(split.get("idx", 0)), 0, 4)]
	var heat: = bool(sa.heat_haze)
	if heat:
		var idx: = clampi(int(split.get("idx", 0)), 0, 3)
		sa["spark"] = 0.7 * [0.7, 0.5, 0.5, 0.6][idx]
		sa["final_spark"] = 1.0
	var barrage: = bool(sa.close_barrage)
	if barrage:
		sa["spark"] = [0.7, 0.9, 1.0][clampi(int(split.get("idx", 0)), 0, 2)]
	var petal: = bool(sa.get("petal_storm", false)) or not (sa.get("stream_art", {}) as Dictionary).is_empty()\
	or bool(sa.get("volley", false)) or String(sa.get("aoe_art", "")) != "" or bool(sa.get("thrash", false)) or bool(sa.get("rampage", false))
	var style_a: = not bind_tick and not grip_hit and (moon_hit or kind == "dash" or style_projectile or String(mv.id) == "gust" or live_wire or tomb\
	or chain_bolt or heat or breath or twister or each or petal or (kind == "multi_arc" and mv.has("style_a")))
	var stop: = float(sa.stop) if style_a else -1.0
	if chip or ((combo or barrage) and not final):
		stop = 0.0
	var info: = {"move": mv.id, "damage": 0, "eff": eff, "cast_id": int(mv.get("_cast_id", 0))}
	if power > 0.0 and eff == 0.0:
		Vfx.popup(head, "No effect...", Color(0.7, 0.7, 0.7))
		hit_landed.emit(user, target, info)
		return true
	if String(mv.id) in ["bind", "wrap", "clamp"] and not bind_tick:
		return _bind_contact(user, target, mv, dir)
	if tosses and not seismic_slam:
		if is_instance_valid(user.combat.seismic_throw) or is_instance_valid(target.combat.seismic_throw):
			return false
		var throw_fx: = preload("res://scripts/seismic_throw.gd").new()
		target.combat.root_t = maxf(target.combat.root_t, 1.5) if String(mv.id) == "vital_throw" else target.combat.root_t
		throw_fx.setup(user, target, mv, dir, eff)
		(get_tree().current_scene if get_tree().current_scene != null else get_tree().root).add_child(throw_fx)
		return true
	if not bind_tick and not grip_hit:
		_play_hit_anim(user, target, mv)
	if String(mv.get("id", "")) == "endeavor" and not scripted and user.hp >= target.hp:

		Vfx.popup(target.head_pos(0.15), "BUT IT FAILED!", Color(0.85, 0.85, 0.9), 1.0, "miss")
		return true
	if power > 0.0:
		var physical: bool = mv.category == "physical"
		var crit_stage: int = int(mv.get("crit", 0)) + int(user.crit_stage)
		var reuse_roll: = (barrage or heat or breath or twister) and multi and split.has("total")
		var crit: bool = false if String(mv.id) == "dragon_rage" else (bool(split.crit) if reuse_roll else (debug_force_crit or randf() < StatCalc.crit_chance(crit_stage)))
		if String(mv.id) in ["super_fang", "seismic_toss", "night_shade", "dragon_rage", "endeavor"] or mv.has("_counter_damage") or bool(mv.get("ohko", false)):
			crit = false
		var ak: = "atk" if physical else "spa"
		var dk: = "def" if physical else "spd"
		var a: float = user.crit_stat(ak, true) if crit else user.stat(ak)
		var d: float = target.crit_stat(dk, false) if crit else target.stat(dk)
		var lv: = float(user.level)
		var base: float = ((2.0 * lv / 5.0 + 2.0) * power * a / maxf(d, 1.0)) / 50.0 + 2.0
		var stab: = 1.5 if mv.type in user.types else 1.0
		var wet_mult: float = Fields.wet_mult(Fields.is_wet(user), "out", String(mv.type))\
		* Fields.wet_in(target, String(mv.type)) * Fields.mud_in(target, String(mv.type))

		var dmg: = int(mv._counter_damage) if mv.has("_counter_damage") else 40 if String(mv.id) == "dragon_rage" else (int(split.total) if reuse_roll else maxi(1, int(base * stab * eff * (StatCalc.CRIT_MULT if crit else 1.0) * randf_range(0.85, 1.0) * user.combat.terrain_damage_mult() * field_mult(mv) * sun_mult(user, String(mv.type)) * wet_mult * target.combat.screen_mult(mv, crit) * minimize_mult(mv, target))))
		if bool(mv.get("ohko", false)):
			dmg = maxi(1, target.hp)
			Vfx.popup(target.head_pos(0.5), "ONE-HIT KO!", Color(1.0, 0.42, 0.42), 1.0, "status")
		if String(mv.id) == "super_fang":


			dmg = maxi(1, target.hp / 2)
		if String(mv.id) in ["seismic_toss", "night_shade"]:

			dmg = maxi(1, int(float(user.level) * (power_scale if bool(mv.get("_clash_draw", false)) else 1.0)))
		if String(mv.id) == "fury_cutter":
			user.combat.fury_n = fury_step(user) + 1
			user.combat.fury_t = Time.get_ticks_msec() / 1000.0
			if user.combat.fury_n > 1:
				Vfx.popup(user.head_pos(0.7), "x%d" % (1 << mini(user.combat.fury_n - 1, 4)), Color("9be07a"), 0.9, "status")
		elif float(mv.get("power", 0)) > 0.0:
			user.combat.fury_n = 0
		if bool(mv.get("leave_one", false)):
			dmg = mini(dmg, maxi(target.hp - 1, 0))
		if String(mv.id) == "endeavor":
			dmg = maxi(1, target.hp - user.hp)
		if multi and bool(mv.get("power_per_hit", false)):


			split["total"] = int(split.get("total", 0)) + dmg
			split["crit"] = crit
		elif multi:


			if not split.has("total"):
				split["total"] = dmg
				split["crit"] = crit
				split["shares"] = split_total(int(split.total), mv.get("split", []), int(mv.get("hits", 1)))
			var shares: Array = split.shares
			var si: = int(split.idx)

			dmg = int(shares[si]) if si >= 0 and si < shares.size() else 0
			crit = bool(split.crit) and final
			if dmg == 0:
				if twister:
					Vfx.twister(user, target, dir, target.global_position, target.look_height(), final, si, true)
				elif breath:
					var zh: float = target.look_height()
					Vfx.dragon_breath(user, target, dir, "contact", target.global_position - dir * zh * 0.1 + Vector3.UP * zh * 0.5, zh, final, si)
				elif style_a:
					var zh: float = target.look_height() if target.has_method("look_height") else 1.0
					Vfx.style_a_impact(target.global_position, zh, dir, float(sa.spark), 0, Color(0, 0, 0, 0), false, Color(0, 0, 0, 0), true, -1.0, 
						BodySize.impact_back(target.combat.body_radius(), zh))
				hit_landed.emit(user, target, info)
				return true
		if scripted:
			dmg = maxi(0, int(damage_override))
			damage_override = null
		elif promo_authored:
			dmg = 0
		if dmg == 0 and promo_authored:


			hit_landed.emit(user, target, info)
			return true
		info.damage = dmg
		info["crit"] = crit
		if dmg > 0 and not user.combat.trap_zone.is_empty():
			_quench(user, mv)


		var imp_mult: = StyleA.impact_mult(crit, eff)
		if stop > 0.0:
			stop *= imp_mult
		sa["shake"] = float(sa.shake) * imp_mult
		var contact_feet: Vector3 = target.global_position
		var hp_before: int = target.hp
		target.last_hit_by = user

		var knock_mult: = Combatant.type_knockback_mult(eff)

		var kb: = float(mv.get("knockback", 4.0)) * knock_mult


		var bp: Dictionary = user.combat.brain.p if user.combat != null and user.combat.brain != null else {}
		if bp.has("knock_mult") and ( not bp.has("knock_moves") or String(mv.id) in bp.knock_moves):
			kb *= float(bp.knock_mult)
		if tomb or Battle.tut_soft_hits:
			kb = 0.0
		elif multi and not final:



			kb = 0.0

		var knock_dir: = Vector3.ZERO if bind_tick or grip_hit else ( - dir if String(mv.id) == "aerial_ace" else dir)
		var launch_up: = bool(mv.get("launch_up", false)) and not bind_tick and kb > 0.0
		if launch_up:
			knock_dir = Vector3.ZERO

		if not bind_tick and dmg > 0 and user != target and not target.evolving and target.combat.prepare_id == "revenge" and target.combat.prepare_t > 0.0:
			if not target.combat.revenge_bonus:
				Vfx.style_a_revenge_tell(target)
			target.combat.revenge_bonus = true
		var imp: float = target.take_damage(dmg, knock_dir, kb, 
			{"source": user, "move": String(mv.id), "kind": "trap" if bind_tick else "move", "crit": crit, "eff": eff, "final": final, "stop": stop, "stop_base": float(sa.stop), "grip": grip_hit})
		if launch_up and dmg > 0 and target.alive():

			target.combat.launch_up(kb * Combatant.KNOCKBACK_SCALE * float(mv.get("launch_mult", 1.0)))
		if dmg > 0 and user != target:
			target.combat.last_hit_type = String(mv.get("type", ""))

		if dmg > 0 and not bind_tick and user != target and target.alive() and not target.combat.counter_state.is_empty()\
		and not bool(target.combat.counter_state.fired)\
		and String(mv.get("type", "")) in (MIRROR_TYPES if String(target.combat.counter_state.get("kind", "physical")) == "special" else COUNTER_TYPES):
			target.combat.counter_state.fired = true
			target.combat.counter_state.dmg = mini(dmg, hp_before)
			target.combat.counter_state.attacker = user

		target.combat.on_damaging_hit(String(mv.type))
		if dmg > 0 and user != target and target.alive() and target.combat.rage_active:
			_change_stage(target, "atk", 1, "rage")
		if style_a and ( not chip or combo or barrage or heat or breath or twister):
			if target.has_method("style_a_hit"):
				var target_sa: = sa.duplicate()

				target_sa["knockback"] = float(sa.knockback) * knock_mult if final else 0.0
				target.style_a_hit(knock_dir, maxf(imp, 0.0), target_sa)
			if String(mv.id) not in ["gust", "astonish", "absorb", "mega_drain", "giga_drain", "leech_life"] and not live_wire and not tomb and not heat and not breath and not twister and not each and not petal and user.has_method("style_a_attack"):
				user.style_a_attack(dir, maxf(imp, 0.0))
		if String(mv.id) == "confusion":
			Vfx.timed_aura(target, "Mewtwo", 0.5)
		if String(mv.id) == "astonish":
			target.moon_squeeze(String(mv.id))
			Vfx.moon_fx(String(mv.id), target.global_position, target.look_height(), target).source = user
		if heat:
			Vfx.heat_wave(user, target, dir, false, true, final)
		info["impact"] = imp
		if dmg >= hp_before:
			knocked_out.emit(user, target)


		if mv.has("drain") and is_instance_valid(user) and user.alive():
			_drain_flow(user, target, maxi(1, int(float(dmg) * float(mv.drain))), String(mv.id))

		if bool(mv.get("steal", false)) and dmg > 0 and is_instance_valid(user) and user.alive() and user.get("mon") != null and target.get("mon") != null\
		and user.mon != null and target.mon != null and String(user.mon.held) == "" and String(target.mon.held) != "":
			var stolen: = String(target.mon.held)
			user.mon.held = stolen
			target.mon.held = ""
			Vfx.popup(user.head_pos(0.6), "Stole %s!" % String(preload("res://scripts/items.gd").item(stolen).get("name", stolen)), Color("ffd870"), 1.0, "status")
			effect_applied.emit(user, target, "covet", "stole_" + stolen, 1)

		if mv.has("recoil") and dmg > 0 and user != target and is_instance_valid(user) and user.alive():
			var back: int = maxi(1, int(round(float(mini(dmg, hp_before)) * float(mv.recoil))))
			Vfx.popup(user.head_pos(0.6), "-%d recoil" % back, Color(1, 0.6, 0.4))
			user.take_damage(back, - dir, float(mv.get("recoil_knock", 5.0)), {"source": user, "move": String(mv.id), "kind": "recoil"})

		var col: = Color(1, 0.75, 0.15) if eff > 1.0 else (Color(0.55, 0.58, 0.66) if eff < 1.0 else Color(0.9, 0.25, 0.22))
		if crit:
			col = Color(1, 0.45, 0.25)
		Vfx.popup(head, str(dmg), col, 1.5 if crit else 1.0, "damage")
		if grip_hit:
			_grip_hit_fx(user, target, mv, dir, crit)
		if crit:
			Vfx.popup(head, "CRITICAL!", Color(1, 0.55, 0.3), 1.0, "crit")



		if style_a:
			var ih: float = target.look_height() if target.has_method("look_height") else 1.0


			var tint: = Dex.type_color(mv.type) if style_projectile else Color(0, 0, 0, 0)
			var light: = Dex.type_light(mv.type) if style_projectile else Color(0, 0, 0, 0)

			if String(sa.get("ring_col", "")) != "":
				tint = Color(String(sa.ring_col))
			if String(sa.get("spark_col", "")) != "":
				light = Color(String(sa.spark_col))
			var ring: = bool(sa.ring) and not chip and (final or not bool(sa.get("ring_final", false)))
			var sq: = int(sa.debris) if ( not chip or combo or barrage or heat or breath or twister) else 0
			var back_c: = Vector3(dir.x, 0.0, dir.z).normalized() * (0.5 * ih) if Vector2(dir.x, dir.z).length_squared() > 0.0001 else Vector3.ZERO
			var ct: Dictionary = sa.get("cut_through", {})
			if not ct.is_empty() and not chip:

				Vfx.style_a_aerial_ace(target.global_position - back_c + Vector3(0, ih * 0.5, 0), 
					ih, dir, ct.get("crescent", {}))
			if not (sa.talon as Dictionary).is_empty() and not chip:


				var tback: = Vector3(dir.x, 0.0, dir.z).normalized() * (0.1 * ih) if Vector2(dir.x, dir.z).length_squared() > 0.0001 else Vector3.ZERO
				Vfx.style_a_dragon_claw(target.global_position - tback + Vector3(0, ih * 0.5, 0), ih, dir, sa.talon, target)
			if String(mv.id) == "meteor_mash":
				var fist: = Vfx.style_a_mega_fist(user.combat, target, dir, {"size": 0.95, "col": "#d7e2ec", "edge": "#657991", "lead_ms": 0})
				if fist != null:
					fist._contact = true
			if bool(sa.get("fist_drop", false)) and not chip:
				Vfx.style_a_fist_drop(target, ih)
			if mv.has("self_drop") and not chip and is_instance_valid(user):

				var drops: Dictionary = mv.self_drop
				var src: = String(mv.id)
				Battle.fight_timer(0.35).timeout.connect( func():
					if is_instance_valid(user) and user.alive():
						for k in drops:
							_change_stage(user, String(k), int(drops[k]), src))
			if bool(sa.get("iron_slam", false)) and not chip:


				Vfx.style_a_seismic_ground(target.global_position, ih)
			if bool(sa.get("aqua_tail", false)) and not chip:


				Vfx.style_a_aqua_splash(target.global_position, ih, dir)
			if String(mv.id) == "fire_blast":
				Vfx.fire_blast(user, "impact", null, target, target.global_position, ih, dir)
			if seismic_slam:
				Vfx.style_a_seismic_ground(mv._seismic_anchor, ih)
			if bool(sa.get("comet", false)) and not chip:
				var comet = user.combat.comet_fx
				if not is_instance_valid(comet):
					comet = Vfx.style_a_comet(user)
				comet.contact(target.global_position, ih, dir)
			if bool(sa.get("sole_print", false)) and not chip:
				Vfx.style_a_sole_print(target.global_position, ih, dir, user.species)
			if bool(sa.get("roundhouse", false)) and not chip:
				Vfx.style_a_roundhouse(target.global_position, ih, dir)
			if bool(sa.get("grudge_fist", false)) and not chip:
				Vfx.style_a_grudge_fist(target.global_position, ih, dir)
			if bool(sa.get("palm_shatter", false)) and not chip:
				Vfx.style_a_palm_shatter(target.global_position, ih, dir)
			if bool(sa.get("x_chop", false)) and not chip:

				Vfx.style_a_cross_chop(target.global_position, ih, dir)
			if bool(sa.get("poison_jab", false)) and not chip:


				Vfx.style_a_poison_jab(target.global_position, ih, dir)
			if bool(sa.get("thrash", false)):
				Vfx.style_a_thrash_event(user, "slash", target, int(split.get("idx", 0)) if multi else 0)
			if not (sa.burst as Dictionary).is_empty() and not chip:

				Vfx.style_a_burst(target.global_position, ih, dir, sa.burst, final)
			if not (sa.pincer as Dictionary).is_empty() and not chip:



				var pc: Dictionary = sa.pincer
				var pback: = Vector3(dir.x, 0.0, dir.z).normalized() * (float(pc.get("back", 0.1)) * ih) if Vector2(dir.x, dir.z).length_squared() > 0.0001 else Vector3.ZERO
				Vfx.style_a_vice_grip(target.global_position - pback + Vector3(0, ih * 0.5, 0), ih, dir, pc)
			if barrage and not split.get("burst_played", false):
				split["burst_played"] = true
				Vfx.style_a_close_barrage(target.global_position - dir * (0.1 * ih) + Vector3.UP * ih * 0.5, ih)
			if twister:
				Vfx.twister(user, target, dir, contact_feet, ih, final, int(split.get("idx", 0)), true)
			if breath:
				Vfx.dragon_breath(user, target, dir, "contact", contact_feet - dir * ih * 0.1 + Vector3.UP * ih * 0.5, ih, final, int(split.get("idx", 0)))
			if String(mv.id) == "dragon_rage":
				Vfx.dragon_rage(user, "impact", null, contact_feet - Vector3(dir.x, 0, dir.z).normalized() * ih * 0.1 + Vector3.UP * ih * 0.5, ih)
			var impact_at: Vector3 = contact_feet if String(mv.id) in ["dragon_rage", "dragon_breath"] else target.global_position
			if barrage:
				impact_at.y -= (int(split.get("idx", 0)) - 1) * ih * 0.2
			if not breath and not twister:


				var back: = BodySize.impact_back(target.combat.body_radius(), ih)
				Vfx.style_a_impact(impact_at, ih, dir, float(sa.spark) * (float(sa.final_spark) if final else 1.0), sq, tint, ring, light, true, float(sa.ring_scale), back)

			if String(sa.get("art", "")) == "water_gun":
				Vfx.style_a_type_burst(target.global_position, ih, dir, "water", 1.0 if not chip else 0.5)
			elif String(sa.get("art", "")) == "ember":
				Vfx.style_a_type_burst(target.global_position, ih, dir, "fire", 1.0 if not chip else 0.5)
			if not (sa.feathers as Dictionary).is_empty():
				Vfx.style_a_feather_burst(user, target.global_position + Vector3(0, ih * 0.5, 0))
			if not (sa.glint as Dictionary).is_empty() and not chip:

				var back: = Vector3(dir.x, 0.0, dir.z).normalized() * (0.5 * ih) if Vector2(dir.x, dir.z).length_squared() > 0.0001 else Vector3.ZERO
				Vfx.style_a_glint(user, target.global_position - back + Vector3(0, ih * 0.5, 0), ih, sa.glint)
				if user.has_method("pop"):
					user.pop(float(sa.glint.pop_ms) / 1000.0, float(sa.glint.pop_dur_ms) / 1000.0, float(sa.glint.pop_h))
			if not (sa.rake as Dictionary).is_empty() and not chip:

				var kback: = Vector3(dir.x, 0.0, dir.z).normalized() * (0.1 * ih) if Vector2(dir.x, dir.z).length_squared() > 0.0001 else Vector3.ZERO
				Vfx.style_a_slash(target.global_position - kback + Vector3(0, ih * 0.5, 0), ih, dir, sa.rake, target)
			if bool(sa.egg_blast) and not chip:
				Vfx.style_a_egg_blast(target, ih)
			if not (sa.hoof as Dictionary).is_empty() and not chip:
				Vfx.style_a_hoof(target, ih, sa.hoof)
			if not (sa.waterfall as Dictionary).is_empty() and not chip:
				Vfx.style_a_waterfall(target, ih)
			if not (sa.guillotine as Dictionary).is_empty() and not chip:
				Vfx.style_a_guillotine(target, ih)
			if not (sa.gouges as Dictionary).is_empty() and not chip:

				var gback: = Vector3(dir.x, 0.0, dir.z).normalized() * (0.05 * ih) if Vector2(dir.x, dir.z).length_squared() > 0.0001 else Vector3.ZERO
				Vfx.style_a_crush_claw(target.global_position - gback + Vector3(0, ih * 0.5, 0), ih, dir, sa.gouges, target)
			if not (sa.crescent as Dictionary).is_empty() and not chip:

				var cback: = Vector3(dir.x, 0.0, dir.z).normalized() * (0.5 * ih) if Vector2(dir.x, dir.z).length_squared() > 0.0001 else Vector3.ZERO
				Vfx.style_a_crescent(target.global_position - cback + Vector3(0, ih * 0.5, 0), ih, dir, sa.crescent)
			if not (sa.shock_ring as Dictionary).is_empty() and not chip:

				var rback: = Vector3(dir.x, 0.0, dir.z).normalized() * (0.5 * ih) if Vector2(dir.x, dir.z).length_squared() > 0.0001 else Vector3.ZERO
				Vfx.style_a_shock_ring(target.global_position - rback + Vector3(0, ih * 0.5, 0), ih, dir, sa.shock_ring)
			if not (sa.pin as Dictionary).is_empty() and not chip:

				var pback: = Vector3(dir.x, 0.0, dir.z).normalized() * (float((sa.pin as Dictionary).get("crack", {}).get("fwd", -0.1)) * ih) if Vector2(dir.x, dir.z).length_squared() > 0.0001 else Vector3.ZERO
				Vfx.style_a_pin(user, target.global_position + pback, ih, dir, sa.pin)
			if not (sa.bolt_trail as Dictionary).is_empty() and not chip:


				var vback: = Vector3(dir.x, 0.0, dir.z).normalized() * (0.5 * ih) if Vector2(dir.x, dir.z).length_squared() > 0.0001 else Vector3.ZERO
				Vfx.style_a_contact_sheet(target.global_position - vback + Vector3(0, ih * 0.5, 0), ih, dir, sa.bolt_trail)
			var wind_hit: Dictionary = sa.get("wind_hit", {})
			if not wind_hit.is_empty() and not chip:

				var wback: = Vector3(dir.x, 0.0, dir.z).normalized() * (0.1 * ih) if Vector2(dir.x, dir.z).length_squared() > 0.0001 else Vector3.ZERO
				Vfx.style_a_wind_hit(target.global_position - wback + Vector3(0, ih * 0.5, 0), ih, wind_hit, 1 if final else 0)
			if not (sa.contact_sheet as Dictionary).is_empty() and not chip:

				var mback: = Vector3(dir.x, 0.0, dir.z).normalized() * (0.5 * ih) if Vector2(dir.x, dir.z).length_squared() > 0.0001 else Vector3.ZERO
				Vfx.style_a_contact_sheet(target.global_position - mback + Vector3(0, ih * 0.5, 0), ih, dir, sa.contact_sheet)
			if not (sa.jaws as Dictionary).is_empty() and not chip:


				var jback: = Vector3(dir.x, 0.0, dir.z).normalized() * (float((sa.jaws as Dictionary).get("back", 0.1)) * ih) if Vector2(dir.x, dir.z).length_squared() > 0.0001 else Vector3.ZERO
				Vfx.style_a_fire_fang(target.global_position - jback + Vector3(0, ih * 0.5, 0), ih, sa.jaws)
			if not (sa.halving_bite as Dictionary).is_empty() and not chip:

				var hb: Dictionary = sa.halving_bite
				var sback: = Vector3(dir.x, 0.0, dir.z).normalized() * (float(hb.get("back", 0.1)) * ih) if Vector2(dir.x, dir.z).length_squared() > 0.0001 else Vector3.ZERO
				Vfx.style_a_super_fang(target.global_position - sback + Vector3(0, ih * 0.5, 0), ih, dir, target, hb)
			if combo:

				var sj: Dictionary = sa.shadow_jaws
				var sback: = Vector3(dir.x, 0.0, dir.z).normalized() * (float(sj.get("back", 0.1)) * ih) if Vector2(dir.x, dir.z).length_squared() > 0.0001 else Vector3.ZERO
				var bi: = int(split.get("idx", 0)) if multi else 0
				Vfx.style_a_crunch(target.global_position - sback + Vector3(0, ih * 0.5, 0), ih, sj, bi, final)
			if not chip:
				Vfx.camera_punch((0.07 * 2.2 if String(mv.id) == "fire_blast" else (0.07 if String(mv.id) in ["dragon_rage", "twister"] else 0.09)) * float(sa.punch))
				Vfx.shake(float(sa.shake) * ih, 0.42 if String(mv.id) in ["fire_blast", "dragon_rage", "twister"] else 0.24)
		elif imp > 0.0:
			var ih2: float = target.look_height() if target.has_method("look_height") else 1.0
			var imul: = 1.6 if dmg >= hp_before else (1.3 if (crit or eff > 1.0) else 1.0)
			Vfx.impact_star(target.global_position + Vector3(0, ih2 * 0.4, 0), Dex.type_color(mv.type), ih2, imul)
			Vfx.shake(float(sa.shake) * ih2, 0.24)
		if multi and not final:
			pass
		elif eff > 1.0:
			Vfx.popup(head, "SUPER EFFECTIVE!", Color(1, 0.8, 0.2), 1.0, "super", 2)
		elif eff < 1.0:
			Vfx.popup(head, "Not very effective", Color(0.7, 0.7, 0.8), 1.0, "weak")
		if _legacy_fx(mv) and not style_a:
			Vfx.burst(target.global_position + Vector3(0, 0.6, 0), Dex.type_color(mv.type), 12, 0.35, 3.5)
	if target.has_meta("substitute_decoy"):
		hit_landed.emit(user, target, info)
		return true
	if bool(mv.get("pay_day", false)) and Battle.in_battle and not Battle.online and Battle.allies.has(user):

		Battle.pay_day_money += 5 * int(user.level)
		Vfx.coin_scatter(target.global_position, target.look_height())
		Vfx.popup(head + Vector3(0, 0.35, 0), "Coins scatter everywhere!", Color("ffd23a"), 1.0, "info")
	var ef = mv.get("effect")


	var effect_due: = not multi or final
	if (breath or twister) and multi:
		effect_due = not bool(split.get("status_rolled", false))
		split["status_rolled"] = true
	if ef is Dictionary and target.alive() and effect_due and (String(mv.id) != "poison_fang" or target.status == "") and randf() < float(ef.get("chance", 0.0)) * status_scale:
		if String(ef.get("stat", "")) == "all":

			var who: Node = user if ef.get("self", false) else target
			for sk in ["atk", "def", "spa", "spd", "spe"]:
				_change_stage(who, sk, int(ef.stages), String(mv.id), user)
			if is_instance_valid(who) and int(ef.stages) > 0:
				Vfx.stat_up_arrows(who)
		elif ef.has("stat"):
			_change_stage(user if ef.get("self", false) else target, String(ef.stat), int(ef.stages), String(mv.id), user)
			if ef.get("self", false) and String(mv.get("fx", "")) == "steel_claw":
				Vfx.steel_flash(user)
		else:
			var st: String = ef.status
			if ef.has("any"):
				st = String((ef.any as Array).pick_random())
			if STATUS_IMMUNE.get(st, "") in target.types:
				Vfx.popup(head, "Immune to %s" % st, Color(0.8, 0.8, 0.8))
			elif (target.combat.make_toxic(user) if ef.get("toxic", false) else target.apply_status(st, user)):
				Vfx.popup(head, "BADLY POISONED!" if ef.get("toxic", false) else STATUS_WORDS.get(st, st.to_upper() + "!"), _status_color(st), 1.0, "status")
				info["status"] = st
				effect_applied.emit(user, target, String(mv.id), "status_" + st, 1)
	hit_landed.emit(user, target, info)
	return true


const STATUS_WORDS: = {"burn": "BURNED!", "poison": "POISONED!", "paralysis": "PARALYZED!", "sleep": "ASLEEP!", 
	"leech": "SEEDED!", "flinch": "FLINCHED!", "confusion": "CONFUSED!", "freeze": "FROZEN!"}


func _status_color(st: String) -> Color:
	return {"burn": Dex.type_color("fire"), "poison": Dex.type_color("poison"), "paralysis": Dex.type_color("electric"), 
		"sleep": Color(0.7, 0.75, 1.0), "leech": Dex.type_color("grass"), "flinch": Color(1, 1, 1), 
		"confusion": Dex.type_color("psychic"), "freeze": Dex.type_color("ice")}.get(st, Color.WHITE)




func sun_mult(user: Node, type: String) -> float:
	if (type != "fire" and type != "water") or not Battle.in_battle or not is_instance_valid(user):
		return 1.0
	if not Battle.sun_active(user.global_position):
		return 1.0
	return 1.5 if type == "fire" else 0.5


func field_mult(mv: Dictionary) -> float:
	if Battle.field_type_mult.is_empty() or not Battle.in_battle:
		return 1.0
	return float(Battle.field_type_mult.get(String(mv.get("type", "")), 1.0))




func acc_stage(user: Node) -> int:
	return clampi(int(user.stages.get("acc", 0)) - Battle.smoke_penalty(user), -6, 6)




func minimize_mult(mv: Dictionary, target: Node) -> float:
	return 2.0 if bool(mv.get("vs_minimize", false)) and is_instance_valid(target) and target.combat.minimized else 1.0



func first_turn_over(user: Node, mv: Dictionary) -> bool:
	var win: = float(mv.get("first_turn", 0.0))
	return win > 0.0 and is_instance_valid(user) and float(user.combat.since_enter) > win


func identified(target: Node) -> bool:
	return is_instance_valid(target) and target.alive() and not target.recalling and target.combat.foresight

func type_effectiveness(mv: Dictionary, target: Node) -> float:
	var type: = String(mv.get("type", ""))
	var types: Array = target.types.duplicate()
	if type in ["normal", "fighting"] and identified(target):
		types.erase("ghost")
	return Dex.effectiveness(type, types)

func evasion_stage(target: Node) -> int:
	return 0 if identified(target) else int(target.stages.get("eva", 0))

func _acc_mult(stage: int) -> float:
	return (3.0 + stage) / 3.0 if stage >= 0 else 3.0 / (3.0 - stage)



func _roll_magnitude(table: Array) -> Array:
	var total: = 0.0
	for row in table:
		total += float(row[2])
	var r: = randf() * total
	for row in table:
		r -= float(row[2])
		if r <= 0.0:
			return row
	return table[-1]


func _change_stage(c: Node, stat_k: String, delta_s: int, source: = "", user: Node = null) -> void :
	if c.has_meta("substitute_decoy"):
		return
	if delta_s == 0:
		return

	if delta_s < 0 and c.combat.mist_t > 0.0 and is_instance_valid(user) and user != c:
		Vfx.popup(c.head_pos(0.15), "MIST!", Color(0.88, 0.96, 1.0), 1.0, "stat_up", 1)
		return

	if delta_s < 0 and c.combat.guard:
		Vfx.popup(c.head_pos(0.15), "GUARDED!", Color(0.85, 0.95, 1.0), 1.0, "stat_up", 1)
		return
	var cur: int = c.stages.get(stat_k, 0)
	var nv: = clampi(cur + delta_s, -6, 6)
	var name: String = STAT_NAMES.get(stat_k, stat_k)
	var head: Vector3 = c.head_pos(0.15)
	if nv == cur:
		if source == "rage":
			return
		Vfx.popup(head, "%s won't go any %s!" % [name, "higher" if delta_s > 0 else "lower"], Color(0.8, 0.8, 0.8))
		return
	c.stages[stat_k] = nv
	effect_applied.emit(user if is_instance_valid(user) else c, c, source, "stage_" + stat_k, nv - cur)
	if source == "rage":
		c.combat.rage_builds = mini(c.combat.rage_builds + 1, 6)
		if is_instance_valid(c.combat.rage_fx):
			c.combat.rage_fx.build()
		Audio.play_at("sfx/battle/rage_build", c.global_position, -3.0, 1.0, true)
		return
	Audio.play_at("sfx/battle/stat_up" if delta_s > 0 else "sfx/battle/stat_down", c.global_position)
	Vfx.popup(head, name.to_upper(), Color.WHITE, 1.0, "stat_up" if delta_s > 0 else "stat_down", 1 if source == "belly_drum" else absi(nv - cur))
	if (source in Combatant.STATUS_GESTURES or source in ["sand_attack", "sweet_scent", "string_shot", "rock_tomb", "psych_up", "kinesis", "fake_tears"]) and delta_s < 0:
		Vfx.stat_down_arrows(c)
		if source == "sand_attack":
			c.play_status_gesture("reaction")
	elif source in ["calm_mind", "cosmic_power", "psych_up", "sharpen"] and delta_s > 0:
		Vfx.stat_up_arrows(c)
		c.play_status_gesture("reaction")
	elif (source in Combatant.DEFENSE_BUFFS or source in Combatant.OTHER_SELF_BUFFS) and delta_s > 0 and source not in ["belly_drum"]:
		Vfx.stat_up_arrows(c)
		c.play_status_gesture(source if source in Combatant.OTHER_SELF_BUFFS and source not in ["belly_drum", "amnesia", "dragon_dance"] else "reaction")
		if source not in ["bulk_up", "psych_up", "odor_sleuth", "belly_drum", "amnesia", "dragon_dance"]:
			Vfx.defense_buff_fx(c, source)
	else:
		play_stat_fx(c, stat_k, delta_s > 0, source)



func set_screen(user: Node, screen: String) -> bool:
	if user.combat.screens.has(screen):
		return false
	user.combat.screens[screen] = true
	effect_applied.emit(user, user, screen, "screen", 1)
	Audio.play_at("sfx/battle/stat_up", user.global_position)
	Vfx.popup(user.head_pos(0.15), screen.replace("_", " ").to_upper(), Color.WHITE, 1.0, "stat_up", 1)
	Vfx.stat_up_arrows(user)
	user.play_status_gesture("reaction")
	Vfx.defense_buff_fx(user, screen)
	return true




func set_guard(user: Node) -> bool:
	if user.combat.guard:
		return false
	user.combat.guard = true
	effect_applied.emit(user, user, "guard_spec", "guard", 1)
	Audio.play_at("sfx/battle/stat_up", user.global_position)
	Vfx.popup(user.head_pos(0.15), "GUARD SPEC.", Color(0.85, 0.95, 1.0), 1.0, "stat_up", 1)
	Vfx.stat_up_arrows(user)
	user.play_status_gesture("reaction")
	return true






func _play_cast_anim(user: Node, mv: Dictionary) -> void :
	var id: = String(mv.get("id", ""))
	if id in Combatant.DEFENSE_BUFFS or id in Combatant.OTHER_SELF_BUFFS:
		return
	if id in Combatant.STATUS_GESTURES:
		if id in ["attract", "growl", "scary_face", "screech", "metal_sound", "taunt"]:
			var role: = _role(fx_roles(mv), "user")
			Vfx.status_move_fx(user, String(role.fx))
		return


	if bool(mv.get("slam", false)) or bool(StyleA.params(mv).get("body_spin", false)):
		return
	var roles: = fx_roles(mv)
	if not roles.is_empty():
		var role: = _role(roles, "user")
		if not role.is_empty():
			var h: float = user.look_height() if user.has_method("look_height") else 1.0
			Vfx.pmd_fx(String(role.fx), user.global_position + Vector3(0, h * 0.4, 0), user.aim_dir(), role)
		return
	var anim: = String(mv.get("anim", ""))
	if anim == "" or String(mv.get("anim_at", "target")) != "user":
		return
	var h: float = user.look_height() if user.has_method("look_height") else 1.0
	Vfx.flipbook(anim, user.global_position + Vector3(0, h * 0.4, 0), h, String(mv.get("type", "normal")))




static func healing_shares(amount: int) -> Array[int]:
	var n: = mini(6, maxi(0, amount))
	var shares: Array[int] = []
	for i in n:
		shares.append(amount / n + (1 if i < amount % n else 0))
	return shares


func _drain_flow(user: Node, target: Node, amount: int, move_id: = "") -> void :
	if not is_instance_valid(user) or not user.alive():
		return
	var pending: = int(user.get_meta("drain_pending", 0))
	amount = mini(maxi(0, amount), maxi(0, user.max_hp - user.hp - pending))
	if amount == 0:


		if move_id != "leech_seed" and is_instance_valid(target):
			Vfx.moon_drain(user, target, [0, 0, 0, 0, 0, 0])
		return
	var budget: = {"left": amount}
	user.set_meta("drain_pending", pending + amount)
	var fx: = Vfx.moon_drain(user, target, healing_shares(amount))
	fx.mote_arrived.connect( func(i: int, share: int):
		budget.left -= share
		if not is_instance_valid(user):
			return
		user.set_meta("drain_pending", maxi(0, int(user.get_meta("drain_pending", 0)) - share))
		if not user.alive():
			return
		var gained: = mini(share, maxi(0, user.max_hp - user.hp))
		if gained > 0:
			user.heal(gained, {"move": move_id, "kind": "drain"})
			fx.gains[i] = gained)
	fx.tree_exiting.connect( func():
		if is_instance_valid(user):
			user.set_meta("drain_pending", maxi(0, int(user.get_meta("drain_pending", 0)) - int(budget.left))))



func _play_hit_anim(user: Node, target: Node, mv: Dictionary) -> void :


	if String(mv.id) in ["twister", "dragon_breath", "dragon_rage", "fire_blast", "heat_wave", "astonish", "absorb", "mega_drain", "giga_drain", "leech_life", "supersonic", "confusion"]:
		return

	if not (StyleA.params(mv).get("chain_bolt", {}) as Dictionary).is_empty():
		return
	var accent: = bool(StyleA.params(mv).hit_fx)

	if not (StyleA.params(mv).get("wind_hit", {}) as Dictionary).is_empty():
		return
	if ( not (StyleA.params(mv).get("burst", {}) as Dictionary).is_empty() or bool(StyleA.params(mv).get("petal_storm", false))\
	or not (StyleA.params(mv).get("stream_art", {}) as Dictionary).is_empty() or String(StyleA.params(mv).get("aoe_art", "")) != "") and not accent:
		return


	var style_kind: = String(mv.get("kind", "")) == "dash"\
	or (String(mv.get("kind", "")) == "multi_arc" and mv.has("style_a"))
	if (style_kind and not accent) or String(mv.id) in Combatant.WIND_MOVES:
		return
	var roles: = fx_roles(mv)
	var role: = _role(roles, "hit")

	var anim: = String(mv.get("anim", ""))
	var pack: = _legacy_fx(mv) and anim != "" and String(mv.get("anim_at", "target")) == "target"
	if role.is_empty() and not pack:
		return
	var uk: = user.get_instance_id()
	var key: = "%d:%d" % [uk, target.get_instance_id()]
	var gen: = int(_cast_gen.get(uk, 0))
	if int(_anim_played.get(key, -1)) == gen:
		return
	_anim_played[key] = gen
	var h: float = target.look_height() if target.has_method("look_height") else 1.0
	var at: Vector3 = target.global_position + Vector3(0, h * 0.4, 0)
	if accent and not role.is_empty():

		var e: Dictionary = Vfx.PmdFx.entry(String(role.fx))
		role = role.duplicate()
		role["scale"] = h * 1.15 / (float(e.frame[1]) * Vfx.PmdFx.FX_PIXEL_M)
		at = target.global_position + Vector3(0, h * 0.52, 0)
	if not role.is_empty():
		Vfx.pmd_fx(String(role.fx), at, target.global_position - user.global_position, role)
	else:
		Vfx.flipbook(anim, at, h, String(mv.get("type", "normal")))




func play_status_fx(target: Node3D, status: String, at_head: = false) -> void :
	var role: = status_role(status)
	if role.is_empty():
		return
	var h: float = target.look_height() if target.has_method("look_height") else 1.0
	var at: Vector3 = target.global_position + Vector3(0, (h + 0.2) if at_head else h * 0.4, 0)
	Vfx.pmd_fx(String(role.fx), at, _aim(target), role)




const STAT_FX_TINT: = {"acid_armor": Color("b060e0")}


func play_stat_fx(target: Node3D, stat_k: String, up: bool, source: = "") -> void :
	var role: = stat_role(stat_k, up)
	if role.is_empty():
		return
	if STAT_FX_TINT.has(source):
		role = role.duplicate()
		role["tint"] = STAT_FX_TINT[source]
	var h: float = target.look_height() if target.has_method("look_height") else 1.0
	Vfx.pmd_fx(String(role.fx), target.global_position + Vector3(0, h * 0.4, 0), _aim(target), role)



func _aim(target: Node3D) -> Vector3:
	return target.aim_dir() if target.has_method("aim_dir") else Vector3.FORWARD


func _in_cone(user: Node, t: Node, dir: Vector3, r: float, half_angle: float, padding: = 0.4) -> bool:
	if t == user.combat.holder():
		return true
	var to: Vector3 = t.global_position - user.global_position
	to.y = 0.0
	var d: = to.length()

	if d > r + padding * Dex.dist_scale:
		return false
	return d < 0.6 * Dex.dist_scale or dir.angle_to(to / d) <= half_angle




func _arc_cast(user: Node, mv: Dictionary, dir: Vector3, miss: Node = null) -> void :
	if user.combat.start_arc_step(dir, String(mv.id) == "astonish", float(mv.get("range", 1.8))):
		await user.combat.wait_arc_step()
		if not is_instance_valid(user) or not user.alive():
			return
		user.facing = dir
	_arc(user, mv, dir, miss)


func _arc(user: Node, mv: Dictionary, dir: Vector3, miss: Node = null, final: = true, splits: = {}, idx: = -1, only: Node = null) -> void :
	var r: = float(mv.get("range", 1.8))
	var half: = deg_to_rad(float(mv.get("angle", 90))) / 2.0
	var steel: = String(mv.get("fx", "")) == "steel_claw"
	var legacy: = _legacy_fx(mv)


	var reach: float = minf(r * 0.7, 1.2)
	var at: Vector3 = user.global_position + dir * reach + Vector3(0, 0.7, 0)
	if not steel and legacy:
		Vfx.slash(at, Dex.type_color(mv.type))
	var drew: = false
	var hit_count: = 0
	for t in targets_of(user):
		if only != null and t != only:
			continue
		if t != miss and _in_cone(user, t, dir, r, half):
			var to: Vector3 = t.global_position - user.global_position
			to.y = 0.0
			var d: Vector3 = to.normalized() if to.length() > 0.01 else dir
			if steel and legacy:

				Vfx.steel_claw(t.global_position + Vector3(0, 0.45, 0), d)
				if final:
					Vfx.steel_glint(t.global_position + Vector3(0, 0.45, 0))
				else:
					Vfx.burst(t.global_position + Vector3(0, 0.45, 0), Color(1.0, 0.95, 0.8), 5, 0.2, 3.0)
				drew = true
			hit(user, t, mv, d, 1.0, final, _split_for(splits, t, idx))
			hit_count += 1
	if steel and legacy and not drew:
		Vfx.steel_claw(user.global_position + dir * reach + Vector3(0, 0.45, 0), dir)
	elif ( not _role(fx_roles(mv), "tip").is_empty() or hit_count == 0)\
	and (bool(StyleA.params(mv).whiff_fx) or String(mv.get("kind", "")) != "multi_arc"):



		var h: float = user.look_height() if user.has_method("look_height") else 1.0
		play_reach_fx(user, mv, user.global_position + dir * reach + Vector3(0, h * 0.4, 0), dir)





func play_reach_fx(user: Node, mv: Dictionary, at: Vector3, aim: Vector3) -> void :
	var roles: = fx_roles(mv)
	var role: = _role(roles, "tip")
	if role.is_empty():
		role = _role(roles, "hit")
	if role.is_empty():
		return
	Vfx.pmd_fx(String(role.fx), at, aim, role)



func play_dash_reach_fx(user: Node, mv: Dictionary, dir: Vector3) -> void :
	if not is_instance_valid(user) or not bool(StyleA.params(mv).whiff_fx):
		return
	var h: float = user.look_height() if user.has_method("look_height") else 1.0
	play_reach_fx(user, mv, user.global_position + dir * 0.6 + Vector3(0, h * 0.4, 0), dir)











func resolve_dynamic(user: Node, mv: Dictionary) -> Dictionary:
	var dyn: = String(mv.get("dynamic", ""))
	if dyn == "" or not is_instance_valid(user) or user.mon == null:
		return mv
	if dyn == "facade":

		var FA: = preload("res://scripts/stats/facade_rule.gd")
		var st: = String(user.status)
		var rfa: = mv.duplicate(true)
		rfa["power"] = FA.power(st)
		rfa["windup"] = FA.windup(st)
		if FA.boosted(st):
			rfa["_facade"] = st
		return rfa
	if dyn == "return" or dyn == "frustration":


		var FM: = preload("res://scripts/stats/friendship_moves.gd")
		var rf: = mv.duplicate(true)
		rf["power"] = FM.power(dyn, int(user.mon.friend))
		rf["_fr_tier"] = FM.tier(dyn, int(user.mon.friend))
		if dyn == "frustration":
			rf["windup"] = maxf(0.26 * float(FM.ANGER_MARKS[int(rf["_fr_tier"])]), 0.1)
		if dyn == "return":
			var sa: Dictionary = (rf.get("style_a", {}) as Dictionary).duplicate()
			sa["hop"] = float(FM.RETURN_HOP[int(rf["_fr_tier"])])
			rf["style_a"] = sa
		return rf
	if dyn != "hidden_power":
		return mv
	var hp: Dictionary = preload("res://scripts/stats/hidden_power.gd").of(user.mon.ivs)
	var r: = mv.duplicate(true)
	r["type"] = hp.type
	r["power"] = hp.power
	r["category"] = hp.category
	return r




func flight_time(mv: Dictionary, dist: float, fixed_s: float) -> float:
	if mv.has("speed"):
		return clampf(dist / maxf(float(mv.speed) * Dex.dist_scale, 1.0), 0.12, 2.5)
	return fixed_s




func _orbs(user: Node, mv: Dictionary, dir: Vector3, miss: Node = null) -> void :
	var foe = user.opponent
	var aim_pt: Vector3 = user.global_position + dir.normalized() * float(mv.get("range", 6.0))
	if is_instance_valid(foe) and foe.alive() and not is_instance_valid(miss):
		aim_pt = foe.global_position
	var reach: = float(mv.get("range", 6.0))
	var to_aim: Vector3 = aim_pt - user.global_position
	to_aim.y = 0.0
	if to_aim.length() > reach:
		aim_pt = user.global_position + to_aim.normalized() * reach
	to_aim = aim_pt - user.global_position
	to_aim.y = 0.0
	var flight: = flight_time(mv, to_aim.length(), float(StyleA.params(mv).orbs.get("flight_ms", 260.0)) / 1000.0)
	var chest: Vector3 = Vector3.UP * (foe.look_height() * 0.5 if is_instance_valid(foe) else user.look_height() * 0.5)
	Vfx.style_a_orbs_release(user, aim_pt + chest, flight, is_instance_valid(miss))
	await Battle.fight_wait(flight)
	if not is_instance_valid(user) or not user.alive() or is_instance_valid(miss):
		return
	if not is_instance_valid(foe) or not foe.alive():
		return
	var off: Vector3 = foe.global_position - aim_pt
	off.y = 0.0
	if off.length() > 0.8 + float(foe.body_radius()):
		return
	var to: Vector3 = foe.global_position - user.global_position
	to.y = 0.0
	hit(user, foe, mv, to.normalized() if to.length() > 0.01 else dir)


func _whip(user: Node, mv: Dictionary, dir: Vector3, miss: Node = null) -> void :
	var cfg: = WhipSweep.config(StyleA.params(mv).get("vines", {}))
	var reach: = Dex.whip_reach(user.species, mv)
	var tip_r: = float(mv.get("tip_radius", 0.6))
	var m: = mv.duplicate()
	m["hits"] = 2
	var splits: = {}
	var aim: Vector3 = user.aim_dir() if user.has_method("aim_dir") else dir
	var h: float = user.look_height() if user.has_method("look_height") else 1.0
	var bulb: Vector3 = user.sprite.global_position + Vector3.UP * h * 0.7 + aim * h * 0.04
	var victims: = whip_victims(user, mv, aim, reach, tip_r, miss)
	var plan: Array = []
	var used: = 0
	for pair in maxi(victims.size(), 1):
		var victim = victims[pair] if pair < victims.size() else null
		var tgt: Vector3 = bulb + aim * reach
		var radius: = 0.4
		if is_instance_valid(victim):
			tgt = victim.global_position + Vector3.UP * victim.look_height() * 0.52
			radius = maxf(0.3, victim.look_height() * 0.3)
		var flat: = tgt - bulb
		flat.y = 0.0
		var a: = flat.normalized() if flat.length() > 0.05 else aim
		for v in 2:
			var k: = pair * 2 + v
			var arc: = WhipSweep.arc(cfg, k)
			var u_hit: = WhipSweep.hit_u(arc, bulb, a, tgt, radius)
			var launch: = float(cfg.lag_ms) * k / 1000.0
			Vfx.style_a_vine_whip(user, victim, aim, reach, k, cfg, launch, u_hit)
			plan.append({"victim": victim, "at": launch + float(cfg.sweep_ms) / 1000.0 * u_hit})
			used += 1
	Vfx.style_a_vine_whip_drop_pending(user)
	plan.sort_custom( func(x, y): return float(x.at) < float(y.at))

	var last_of: = {}
	for i in plan.size():
		if is_instance_valid(plan[i].victim):
			last_of[plan[i].victim.get_instance_id()] = i
	var now: = 0.0
	var count: = {}
	for i in plan.size():
		await Battle.fight_wait(maxf(float(plan[i].at) - now, 0.0))
		now = float(plan[i].at)
		if not is_instance_valid(user) or not user.alive() or (i > 0 and not user.combat.can_act(true)):
			return
		var victim = plan[i].victim
		if is_instance_valid(victim) and victim.alive()\
		and user.global_position.distance_to(victim.global_position) <= reach + tip_r:
			var id: int = victim.get_instance_id()
			var n: int = int(count.get(id, 0))
			count[id] = n + 1
			var to: Vector3 = victim.global_position - user.global_position
			to.y = 0.0
			hit(user, victim, m, to.normalized() if to.length() > 0.01 else aim, 1.0, last_of.get(id, -1) == i, _split_for(splits, victim, n))




func whip_victims(user: Node, mv: Dictionary, aim: Vector3, reach: float, tip_r: float, miss: Node = null) -> Array:
	var pairs: = maxi(Dex.whip_tips(user.species, mv) / 2, 1)
	var cands: Array = []
	for t in targets_of(user):
		if t == miss or not is_instance_valid(t) or not t.alive():
			continue
		var to_t: Vector3 = t.global_position - user.global_position
		to_t.y = 0.0
		var d: = to_t.length()
		if d > reach + tip_r or d < 0.01 or to_t.normalized().dot(aim) < 0.5:
			continue
		cands.append(t)
	cands.sort_custom( func(a, b):
		var pa: bool = a == user.opponent
		var pb: bool = b == user.opponent
		if pa != pb:
			return pa
		return user.global_position.distance_to(a.global_position) < user.global_position.distance_to(b.global_position))
	return cands.slice(0, pairs)




func _whip_victim(user: Node, aim: Vector3, reach: float, tip_r: float, miss: Node) -> Node:
	var best: Node = null
	var best_ahead: = INF
	for t in targets_of(user):
		if t == miss or not is_instance_valid(t) or not t.alive():
			continue
		var to_t: Vector3 = t.global_position - user.global_position
		to_t.y = 0.0
		var ahead: float = to_t.dot(aim)
		if ahead < 0.0:
			continue
		if (to_t - aim * minf(ahead, reach)).length() > tip_r:
			continue
		if ahead < best_ahead:
			best = t
			best_ahead = ahead
	return best


func _multi_arc(user: Node, mv: Dictionary, miss: Node = null) -> void :
	var splits: = {}
	if bool(StyleA.params(mv).get("volley", false)):
		await _seed_volley(user, mv, miss, splits)
		return
	await _multi_arc_contacts(user, mv, miss, splits)


	var rampage: = bool(StyleA.params(mv).get("rampage", false))
	if bool(StyleA.params(mv).get("thrash", false)) or rampage:
		Vfx.style_a_thrash_event(user, "end")
		if is_instance_valid(user) and user.alive() and not splits.is_empty():
			if user.apply_status("confusion", user):
				effect_applied.emit(user, user, String(mv.id), "status_confusion", 1)
				Vfx.popup(user.global_position + Vector3(0, user.look_height() * 1.3, 0), "CONFUSED!", _status_color("confusion"), 1.0, "status")


	if String(mv.id) == "close_combat" and is_instance_valid(user):
		for state in splits.values():
			if state.has("total"):
				for stat in ["def", "spd"]:
					if int(user.stages.get(stat, 0)) > -6:
						_change_stage(user, stat, -1, "close_combat")
				break




func _lunges(mv: Dictionary) -> bool:
	if String(mv.get("kind", "")) != "multi_arc":
		return false
	var sa: = StyleA.params(mv)
	return not (bool(sa.get("volley", false)) or bool(sa.get("needles", false)) or not (sa.get("icicles", {}) as Dictionary).is_empty()\
	or bool(sa.get("comet", false)) or bool(sa.close_barrage))


func _multi_arc_contacts(user: Node, mv: Dictionary, miss: Node, splits: Dictionary) -> void :
	var hits: = int(mv.get("hits", 3))



	var d: Vector3 = user.aim_dir()
	if is_instance_valid(miss):
		d = _miss_dir(user, miss, mv, d)
	var lunge: = mv.duplicate()
	lunge["kind"] = "dash"


	if not mv.has("style_a"):
		lunge["style_a"] = {"hop": 0.25, "ghosts": 0, "spark": 0.8, "debris": 6, "hit_fx": true, "whiff_fx": false}
	lunge["full_contact"] = true



	lunge["range"] = float(mv.get("range", 0.9))
	lunge["speed"] = float(mv.get("charge_speed", 10.0))
	user.combat.hop_to_reach(user.opponent)
	user.start_dash(lunge, d, miss)
	user.play_move_anim(lunge)
	user.combat.dash_splits = splits
	var waited: = 0.0
	while is_instance_valid(user) and waited < 2.0 and not user.combat.dash_over():
		await Battle.fight_wait(0.02)
		waited += 0.02


	var landed: = false
	var intended: Node = null
	for k in splits:
		if splits[k] is Dictionary and splits[k].has("total"):
			landed = true
			if intended == null:
				intended = instance_from_id(k)
	if not is_instance_valid(user) or not user.combat._dash_hit or not landed:
		return



	var ported: = mv.has("style_a")
	if ported and not _combo_target_ok(user, intended):
		return
	if _lunges(mv) and hits > 1 and user.has_method("play_move_anim"):
		user.play_move_anim(mv)
	for i in range(1, hits):
		var interval: = float(mv.get("interval", 0.2))
		var stepping: = false
		if ported:


			if not is_instance_valid(user) or not user.combat.can_act(true) or not _combo_target_ok(user, intended):
				return
			d = user.aim_dir()
			if is_instance_valid(miss):
				d = _miss_dir(user, miss, mv, d)
			stepping = user.combat.start_arc_step(d, false, 1.5)
		await Battle.fight_wait(interval)
		if not is_instance_valid(user) or not user.combat.can_act(true):
			return
		if ported:
			if not _combo_target_ok(user, intended):
				return
		elif is_instance_valid(user.opponent) and not user.opponent.alive():
			return
		d = user.aim_dir()
		if is_instance_valid(miss):
			d = _miss_dir(user, miss, mv, d)
		if stepping:
			await user.combat.wait_arc_step()
			if not is_instance_valid(user) or not user.combat.can_act(true)\
			or (ported and not _combo_target_ok(user, intended)):
				return


		if user.combat.start_arc_step(d, false, 1.5):
			await user.combat.wait_arc_step()
			if not is_instance_valid(user) or not user.combat.can_act(true)\
			or (ported and not _combo_target_ok(user, intended)):
				return
		if ported and not _combo_target_ok(user, intended):
			return

		if not is_instance_valid(intended):
			return
		_arc(user, mv, d, miss, i == hits - 1, splits, i, intended)






func _seed_volley(user: Node, mv: Dictionary, miss: Node, splits: Dictionary) -> void :
	var hits: = int(mv.get("hits", 3))
	var interval: = float(mv.get("interval", 0.16))
	var vsa: = StyleA.params(mv)
	var flight: = float(vsa.flight_ms) / 1000.0
	if is_instance_valid(user.opponent):
		flight = flight_time(mv, user.global_position.distance_to(user.opponent.global_position), flight)
	var own_art: = not (vsa.icicles as Dictionary).is_empty()
	var needles: = bool(vsa.needles)
	var boulders: = bool(vsa.boulders)
	var eggs: = bool(vsa.eggs)
	var original_target = user.opponent
	for i in hits:
		if bool(mv.get("power_per_hit", false)) and not _combo_target_ok(user, original_target):
			return
		if not is_instance_valid(user) or not user.combat.can_act(true):
			return
		var d: Vector3 = user.aim_dir()
		if is_instance_valid(miss):
			d = _miss_dir(user, miss, mv, d)
		var foe = user.opponent
		if is_instance_valid(foe) and needles:
			Vfx.style_a_needle(user, foe, i, flight, float(vsa.get("needle_scale", 1.0)), String(vsa.get("needle_art", "needle")))
		elif is_instance_valid(foe) and boulders:
			Vfx.style_a_boulder(user, foe, i, flight)
		elif is_instance_valid(foe) and eggs:
			Vfx.style_a_egg_shot(user, foe, i, flight)
		elif is_instance_valid(foe) and not own_art:
			Vfx.style_a_seed_shot(user, foe)
		await Battle.fight_wait(flight)
		if not is_instance_valid(user) or not user.alive():
			return
		if bool(mv.get("power_per_hit", false)) and not _combo_target_ok(user, original_target):
			return
		_arc(user, mv, user.aim_dir() if not is_instance_valid(miss) else d, miss, i == hits - 1, splits, i)
		if i < hits - 1:
			await Battle.fight_wait(maxf(interval - flight, 0.0))




func _combo_target_ok(user: Node, target) -> bool:
	return is_instance_valid(target) and target.alive()\
	and is_instance_valid(user.opponent) and user.opponent == target




func _split_for(splits: Dictionary, target: Node, idx: int) -> Dictionary:
	if idx < 0 or not is_instance_valid(target):
		return {}
	var key: int = target.get_instance_id()
	if not splits.has(key):
		splits[key] = {}
	splits[key]["idx"] = idx
	return splits[key]


func _projectiles(user: Node, mv: Dictionary, dir: Vector3, homing: bool, miss: Node = null) -> void :
	var shots: Array[Node] = []
	var n: = int(mv.get("count", 1))
	var spread: = deg_to_rad(float(mv.get("spread", 0.0)))
	var roles: = fx_roles(mv)
	var legacy: = _legacy_fx(mv)
	var travel: = _role(roles, "travel") if not roles.is_empty() else {}
	var sa: Dictionary = StyleA.params(mv)
	var art: = String(sa.get("art", ""))
	if art != "" and art not in ["fire_blast", "dragon_rage", "air_cutter"]:
		var ch: float = user.look_height() if user.has_method("look_height") else 1.0
		Vfx.style_a_cue(user.global_position + Vector3(0, ch * 0.54, 0) + dir.normalized() * ch * 0.56, 
			String(mv.get("type", "normal")), ch, dir)
	var air_targets: Array = targets_of(user).filter( func(t): return t.global_position.distance_to(user.global_position) <= float(mv.range)) if art == "air_cutter" else []
	if art == "air_cutter":
		n = air_targets.size()
	for i in n:
		if not is_instance_valid(user):
			return
		var d: = dir
		if art in ["swift", "magical_leaf"]:
			d = dir
		elif homing and not mv.has("drain") and n > 1:


			d = dir.rotated(Vector3.UP, randf_range(-1.3, 1.3))
		elif n > 1:
			d = dir.rotated(Vector3.UP, lerpf( - spread / 2.0, spread / 2.0, float(i) / (n - 1)))
		var p: = Node3D.new()
		p.set_script(ProjectileScript)
		if art == "razor_leaf":


			p.leaf_i = i
			p.launch_delay = 0.0 if i == 0 else (0.04 if i == 2 else 0.08)
			p.final_hit = i == 1
		var shot_mv: = mv
		if art == "air_slash":


			p.leaf_i = i
			p.launch_delay = 0.16 * i
			p.final_hit = i == n - 1
		if art == "air_slash":
			shot_mv = mv.duplicate()
			shot_mv["power"] = float(mv.get("power", 0)) / float(maxi(n, 1))
			if i < n - 1:
				shot_mv.erase("effect")
		if art in ["swift", "magical_leaf"]:


			p.leaf_i = i
			p.final_hit = i == n - 1
			var mult: Array = sa.get("star_power", [])
			if i < mult.size():
				shot_mv = mv.duplicate()
				shot_mv["power"] = float(mv.get("power", 0)) * float(mult[i])
		var air_miss: Node = miss
		if art == "air_cutter":
			var foe: Node3D = air_targets[i]
			var source: Vector3 = user.global_position + Vector3.UP * user.look_height() * 0.4
			d = (foe.global_position + Vector3.UP * foe.look_height() * 0.4 - source).normalized()
			air_miss = miss if foe == user.opponent else null
			if foe != user.opponent and not Battle.online_guest and not bool(mv.get("_show", false)):
				var acc: = float(mv.accuracy) * accuracy_scale * _acc_mult(acc_stage(user)) / _acc_mult(evasion_stage(foe))
				if debug_force_miss or randf() * 100 >= acc:
					air_miss = foe
					_announce_miss(user, foe, mv)
			if air_miss == foe:
				d = _miss_dir(user, foe, mv, d)
			p.only_target = foe
		p.setup(user, shot_mv, d, homing)
		shots.append(p)
		p.miss_target = air_miss
		p.hide_body = not travel.is_empty() or art != "" or bool(mv.get("hide_body", false))
		p.legacy_fx = legacy and art == ""
		root().add_child(p)
		var hh: float = user.look_height() if user.has_method("look_height") else 1.0
		p.global_position = user.global_position + Vector3(0, hh * 0.4, 0) + d * 0.5
		if art == "air_cutter" and is_instance_valid(p._art):
			p._art.body_h = air_targets[i].look_height()
		var launch: Dictionary = sa.get("launch", {})
		if not launch.is_empty():
			p.global_position = user.global_position + Vector3(0, hh * float(launch.up), 0) + d.normalized() * hh * float(launch.fwd)
		if not travel.is_empty() and String(mv.id) not in ["supersonic", "fire_blast", "dragon_rage"]:
			if String(mv.id) == "leech_life":
				travel = travel.duplicate()
				travel["scale"] = hh * 0.44 / (32.0 * Vfx.PmdFx.FX_PIXEL_M)
			Vfx.pmd_fx_travel(p, String(travel.fx), d, travel)
		elif String(mv.get("anim", "")) != "" and String(mv.get("anim_at", "")) == "travel":
			var h: float = user.look_height() if user.has_method("look_height") else 1.0
			Vfx.flipbook_travel(p, String(mv.get("anim", "")), h, String(mv.get("type", "normal")))
		if homing and i < n - 1:
			await Battle.fight_wait(0.08)

	for shot in shots:
		while is_instance_valid(user) and is_instance_valid(shot) and not shot.cooldown_resolved:
			await get_tree().physics_frame





const STREAM_FRONT_SPEED: = 25.0
const STREAM_MOUTH_AHEAD: = 0.55


const STREAM_RANGE_PAD: = 0.4

func _mouth(user: Node, aim: Vector3, h: = 0.5) -> Vector3:
	var hh: float = user.look_height() if user.has_method("look_height") else 1.0
	return user.global_position + Vector3(0, hh * h, 0) + aim * STREAM_MOUTH_AHEAD * Dex.dist_scale




func _stream_lock(user: Node, dir: Vector3, half: float, r: float, padding: = 0.4) -> Node:
	var best: Node = null
	var best_dot: = -2.0
	for t in targets_of(user):
		if not _in_cone(user, t, dir, r, half, padding):
			continue
		var to: Vector3 = t.global_position - user.global_position
		to.y = 0.0
		var dot: = dir.dot(to.normalized()) if to.length_squared() > 0.0001 else 1.0
		if dot > best_dot:
			best_dot = dot
			best = t
	return best





const STREAM_TURN_SPEED: = 0.0
var _stream_tracks: = {}

static func _stream_target_live(target: Variant) -> bool:
	return is_instance_valid(target) and target.alive() and target.hp > 0 and target.global_position.is_finite()

func _physics_process(delta: float) -> void :
	for user in _stream_tracks.keys():
		if not is_instance_valid(user) or not user.is_inside_tree():
			_stream_tracks.erase(user)
			continue
		var state: Dictionary = _stream_tracks[user]
		var dt: float = delta * user.combat.battle_speed()
		if state.finished:
			state.tail -= dt
			if state.tail <= 0.0:
				_stream_tracks.erase(user)
			continue
		var target = state.target
		if user.confusion_t > 0.0 or not _stream_target_live(target):
			continue
		var desired: Vector3 = target.global_position - user.global_position
		desired.y = 0.0
		if desired.length_squared() > 0.0001:
			var angle: float = state.aim.signed_angle_to(desired.normalized(), Vector3.UP)
			state.aim = state.aim.rotated(Vector3.UP, clampf(angle, - STREAM_TURN_SPEED * dt, STREAM_TURN_SPEED * dt)).normalized()




func _stream_aim(user: Node, dir: Vector3, lock: Variant) -> Vector3:
	if _stream_tracks.has(user):
		return _stream_tracks[user].aim
	if user.confusion_t > 0.0:
		return dir


	var t: Node = lock if is_instance_valid(lock) and lock.alive() else null
	if t == null:
		return dir
	var to: Vector3 = t.global_position - user.global_position
	to.y = 0.0
	return to.normalized() if to.length_squared() > 0.0001 else dir





func _flame_front(user: Node, target: Node, r: float, travel: float, t: float, gated: bool, front_reach: = -1.0) -> bool:
	if not gated:
		return true
	return _flame_eta(user, target, r, travel, t, front_reach) <= 0.0




func _flame_eta(user: Node, target: Node, r: float, travel: float, t: float, front_reach: = -1.0) -> float:
	var to: Vector3 = target.global_position - user.global_position
	to.y = 0.0
	var reach: = front_reach if front_reach >= 0.0 else r + STREAM_RANGE_PAD * Dex.dist_scale
	var arrived: = travel * (to.length() - STREAM_MOUTH_AHEAD * Dex.dist_scale) / maxf(reach, 0.001)
	return arrived - t



func _breath_mouth(user: Node3D, heading: Vector3) -> Vector3:
	return user.sprite.global_position + Vector3.UP * user.look_height() * 0.7 + heading * STREAM_MOUTH_AHEAD * Dex.dist_scale

func _breath_point(target: Node3D, heading: Vector3) -> Vector3:
	return target.sprite.global_position + Vector3.UP * target.look_height() * 0.5 - heading * target.look_height() * 0.1

func _breath_axis(user: Node3D, heading: Vector3, lock: Variant) -> Vector3:
	if user.confusion_t <= 0.0 and is_instance_valid(lock) and lock.alive():
		var to: Vector3 = _breath_point(lock, heading) - _breath_mouth(user, heading)
		var flat: = Vector2(to.x, to.z).length()
		return (heading * flat + Vector3.UP * to.y).normalized() if flat > 0.0001 else heading
	return heading



var stream_clash: Node
func _stream_clash() -> Node:
	if stream_clash == null:
		stream_clash = StreamClash.new()
		add_child(stream_clash)
	return stream_clash


func _stream(user: Node, mv: Dictionary, dir: Vector3, miss: Node = null) -> void :
	if String(mv.id) == "twister":
		await _twister(user, mv, dir, miss)
		return
	if bool(StyleA.params(mv).get("petal_storm", false)):
		await _petal_storm(user, mv, dir, miss)
		return
	var heat: = String(mv.id) == "heat_wave"
	var breath: = String(mv.id) == "dragon_breath"
	var breath_fx: Control = null
	var arrivals: = {}
	var slots: = {}
	var generation: int = user.combat.prepare_gen
	var heat_fx: Control = null
	var sart: Dictionary = StyleA.params(mv, user.species).get("stream_art", {})
	var art_fx: Control = null
	var dur: = float(mv.get("duration", 1.0))
	var tick: = float(mv.get("tick", 0.15))
	var r: = float(mv.get("range", 5.0))
	var half: = deg_to_rad(float(mv.get("angle", 35))) / 2.0
	var col: = Dex.type_color(mv.type)
	user.root_t = maxf(user.root_t, dur + float(mv.get("recharge", 0.0)))
	var once: = bool(mv.get("once", false))
	var already: = {}
	var em: GPUParticles3D = null
	if _legacy_fx(mv):
		em = Vfx.emitter(col, 70, 0.4, r / 0.4, 0.18, rad_to_deg(half), Vector3(0, 0, -1), Vector3.ZERO)
		root().add_child(em)
		em.global_position = _mouth(user, dir)
		em.look_at(em.global_position + dir, Vector3.UP)
		em.emitting = true




	var travel: = maxf(r / maxf(Dex.front_speed(mv, STREAM_FRONT_SPEED), 0.1), 0.05)


	if breath:
		dur += travel
		user.root_t = maxf(user.root_t, dur)
	var stream: Dictionary = fx_roles(mv).get("stream", {}).duplicate()
	if not stream.is_empty():
		stream["travel"] = travel
	var has_art: = not stream.is_empty()
	var beam_art: = VfxBeam.beam_for(String(mv.id)) != ""
	var sweep: = String(mv.id) in Combatant.SWEEP_MOVES
	var padding: = 0.0 if sweep else STREAM_RANGE_PAD
	var front_reach: = r - STREAM_MOUTH_AHEAD * Dex.dist_scale if sweep else r + STREAM_RANGE_PAD * Dex.dist_scale
	if sweep:
		dur = travel + 0.001


	var nticks: = maxi(1, int(round(float(mv.get("duration", dur)) / tick))) if not (sweep or once) else 1


	var counted: = not (sweep or once or breath) and nticks > 1
	if counted and mv.has("hits"):
		nticks = maxi(1, int(mv.hits))
	var tick_count: = {}
	var ticks_done: = false
	var splits: = {}
	var mv_split: = mv
	if nticks > 1 and float(mv.get("power", 0)) > 0.0:
		mv_split = mv.duplicate()
		mv_split["hits"] = nticks


	if beam_art:
		var bstart: Vector3 = user.global_position + Vector3(0, 0.7, 0)
		var reach: = r
		for tg in targets_of(user):
			if _in_cone(user, tg, dir, r, half, padding):
				var along: float = (tg.global_position - user.global_position).dot(dir)
				reach = minf(reach, maxf(along, 1.0))
		VfxBeam.aim(String(mv.id), bstart, dir, reach, "", dur)
		Audio.play_at(VfxBeam.sfx_for(String(mv.id)), user.global_position)
		Vfx.shake(0.25)
	var gated: = has_art or beam_art or not sart.is_empty()
	var lock: Node = _stream_lock(user, dir, half, r, padding) if gated and miss == null else null
	if counted:

		var reach_to: = front_reach
		if is_instance_valid(lock):
			reach_to = minf(front_reach, user.global_position.distance_to(lock.global_position) + 0.5)
		dur = maxf(dur, travel * reach_to / maxf(front_reach, 0.001) + float(nticks) * tick + 0.05)
		user.root_t = maxf(user.root_t, dur)
	var track: = {"target": lock, "had_target": is_instance_valid(lock), "aim": dir, "finished": false, "tail": 0.6}
	_stream_tracks[user] = track
	var jet_sfx: = String(StyleA.params(mv).get("sfx", ""))
	if jet_sfx != "" and is_instance_valid(user):
		Audio.play_at(jet_sfx, user.global_position)
	if not sart.is_empty():


		var art_travel: = travel
		var art_reach: = front_reach


		var through: = String(mv.id) != "flamethrower"
		if through:
			art_reach = maxf(front_reach, _arena_edge(user, dir))
			art_travel = maxf(travel * art_reach / maxf(front_reach, 0.001), 0.05)
		elif is_instance_valid(lock):
			art_travel = maxf(travel * minf(front_reach, user.global_position.distance_to(lock.global_position)) / maxf(front_reach, 0.001), 0.05)
		art_fx = Vfx.style_a_stream_art(user, lock, dir, sart, art_reach, art_travel, dur, tick)
		if art_fx != null:
			art_fx.through = through
		if art_fx != null and miss == null and float(mv.get("power", 0)) > 0.0:
			_stream_clash().register(user, mv, art_fx)

	var jet: Node3D = null

	var mh: = float(stream.get("mouth_h", 0.72))
	if has_art:
		if breath:
			breath_fx = Vfx.dragon_breath(user, lock, dir)
			breath_fx.reach = front_reach
			breath_fx.travel = travel
		elif heat:
			heat_fx = Vfx.heat_wave(user, lock, dir)
			heat_fx.reach = front_reach
			heat_fx.travel = travel
			heat_fx.tick = tick
			heat_fx.duration = dur
		elif sweep:
			Vfx.stream_sweep(user, lock, dir, String(mv.id), front_reach, travel)
		elif String(stream.get("style", "")) == "jet":
			jet = _stream_jet(user, mv, dir, r, stream, lock, travel, mh)
		else:
			_stream_puffs(user, mv, dir, r, half, stream, lock)
	var t: = 0.0
	while t < dur:
		if not is_instance_valid(user):
			break
		if breath and ( not is_instance_valid(breath_fx) or breath_fx.is_queued_for_deletion()):
			break
		if user.combat.prepare_gen != generation or (track.had_target and not _stream_target_live(lock)):
			break
		if not user.can_act():
			if breath and user.combat.can_act(true):

				await Battle.fight_wait(0.02)
				t += 0.02
				continue
			break

		var aim: = _stream_aim(user, dir, lock)
		if em != null:
			em.global_position = _mouth(user, aim)
			em.look_at(em.global_position + aim, Vector3.UP)
		if jet != null and is_instance_valid(jet):
			var mfrom: = _mouth(user, aim, mh)
			VfxBeam.place_jet(jet, mfrom, _jet_dir(user, aim, lock, mh), r + STREAM_RANGE_PAD * Dex.dist_scale)


		var wake: = minf(tick, dur - t) if heat or breath or counted else tick
		for tg in targets_of(user):
			if tg == miss:
				continue
			if stream_clash != null and stream_clash.blocked(user):
				continue
			if not _in_cone(user, tg, aim, r, half, padding):
				continue
			if once and already.has(tg):
				continue
			var breath_slot: = -1
			var front_arrived: = _flame_front(user, tg, r, travel, t, gated, front_reach)
			if breath:
				var contact_vector: = _breath_point(tg, aim) - _breath_mouth(user, aim)
				var distance: = contact_vector.length()
				var axis: = _breath_axis(user, aim, lock)
				var beam_length: = front_reach
				if user.confusion_t <= 0.0 and is_instance_valid(lock) and lock.alive():
					beam_length = minf(beam_length, _breath_mouth(user, aim).distance_to(_breath_point(lock, aim)))
				if distance > beam_length + 0.001 or (distance > 0.001 and axis.angle_to(contact_vector / distance) > half):
					continue
				var eta: = travel * distance / maxf(front_reach, 0.001)
				front_arrived = t + 0.001 >= eta
				if not arrivals.has(tg):
					arrivals[tg] = eta
				breath_slot = int(floor((t - float(arrivals[tg]) + 0.001) / tick))
				if breath_slot >= nticks:
					continue
				if breath_slot >= 0:
					wake = minf(wake, maxf(float(arrivals[tg]) + (breath_slot + 1) * tick - t, 0.001))
				if breath_slot < 0 or breath_slot <= int(slots.get(tg, -1)):
					wake = minf(wake, maxf(float(arrivals[tg]) - t, 0.001)) if breath_slot < 0 else wake
					continue
			if front_arrived:
				var hslot: = -1
				if counted:
					hslot = int(tick_count.get(tg, 0))
					if hslot >= nticks:
						continue
					tick_count[tg] = hslot + 1
				if breath:
					slots[tg] = breath_slot
				if once:
					already[tg] = true

				if nticks > 1 and mv_split != mv:
					var last: bool = (breath_slot == nticks - 1) if breath else ((hslot == nticks - 1) if hslot >= 0 else t + tick >= dur - 0.001)
					var slot: int = breath_slot if breath else (hslot if hslot >= 0 else mini(int(t / tick + 0.001), nticks - 1))


					if hit(user, tg, mv_split, aim, 1.0, last, _split_for(splits, tg, slot)) and not last\
					and is_instance_valid(tg) and tg.get("combat") != null:
						tg.combat.root_t = maxf(tg.combat.root_t, tick + STREAM_HOLD_PAD)
				else:
					hit(user, tg, mv, aim, 1.0, t + tick >= dur)
			else:


				wake = minf(wake, maxf((travel * _breath_mouth(user, aim).distance_to(_breath_point(tg, aim)) / maxf(front_reach, 0.001) - t) if breath else _flame_eta(user, tg, r, travel, t, front_reach), 0.06))
		if sweep:
			wake = minf(wake, maxf(travel - t, 0.001))
		if not tick_count.is_empty() and tick_count.values().all( func(v): return int(v) >= nticks):
			ticks_done = true
			break
		await Battle.fight_wait(wake)
		t += wake
	track.finished = true
	if mv.has("recoil_stage") and is_instance_valid(user) and user.alive():

		var rs: Dictionary = mv.recoil_stage
		_change_stage(user, String(rs.stat), int(rs.stages), String(mv.id))
	if stream_clash != null and is_instance_valid(user):
		stream_clash.unregister(user)
	if is_instance_valid(breath_fx):
		breath_fx.finish(t < dur or not is_instance_valid(user) or user.combat.prepare_gen != generation)
	if is_instance_valid(heat_fx):
		heat_fx.finish((t < dur and not ticks_done) or not is_instance_valid(user) or user.combat.prepare_gen != generation)
	if is_instance_valid(art_fx):
		art_fx.finish((t < dur and not ticks_done) or not is_instance_valid(user))


	if is_instance_valid(em):
		em.emitting = false
		Battle.fight_timer(0.6).timeout.connect(em.queue_free)




func _twister(user: Node, mv: Dictionary, dir: Vector3, miss: Node) -> void :
	var generation: int = user.combat.prepare_gen
	var duration: = float(mv.duration)
	var tick: = float(mv.tick)
	var reach: = float(mv.range)
	var half: = deg_to_rad(float(mv.angle)) * 0.5
	var lock: Node = _stream_lock(user, dir, half, reach) if miss == null and user.confusion_t <= 0.0 else null
	var fx: Control = Vfx.twister(user, lock, dir)
	fx.duration = duration
	fx.travel = maxf(reach / Dex.front_speed(mv, STREAM_FRONT_SPEED), 0.05)
	fx.reach = reach + STREAM_RANGE_PAD * Dex.dist_scale
	fx.latch()
	var m: = mv.duplicate()
	var count: = maxi(1, int(round(duration / tick)))
	m["hits"] = count
	var splits: = {}
	var slots: = {}
	var elapsed: = 0.0
	user.root_t = maxf(user.root_t, duration)
	while elapsed < duration:
		if not is_instance_valid(user) or not is_instance_valid(fx) or fx.is_queued_for_deletion():
			return
		if not Battle.in_battle or Battle.pause_for_evolution or not user.alive() or user.is_queued_for_deletion() or user.combat.prepare_gen != generation:
			fx.finish(true)
			return
		if not user.can_act():
			if not user.combat.can_act(true):
				fx.finish(true)
				return

		else:
			var slot: = mini(int(floor(elapsed / tick + 0.001)), count - 1)
			var centre: Vector3 = fx.front(elapsed)
			for target in targets_of(user):
				if not user.can_act():
					break
				if target == miss or not is_instance_valid(target) or not target.alive():
					continue
				if not _in_cone(user, target, dir, reach, half, STREAM_RANGE_PAD):
					continue
				var delta: Vector3 = target.global_position - centre
				if delta.y > fx.body_h * 1.15 or delta.y + target.look_height() < 0.0:
					continue
				delta.y = 0.0

				if delta.length() > fx.body_h * 0.55 + target.look_height() * 0.2:
					continue
				if slot <= int(slots.get(target, -1)):
					continue
				slots[target] = slot
				hit(user, target, m, dir, 1.0, slot == count - 1, _split_for(splits, target, slot))
		var wake: = minf(0.02, duration - elapsed)
		await Battle.fight_wait(wake)
		if is_instance_valid(fx):
			elapsed = fx.age
		else:
			return
	if is_instance_valid(fx):
		fx.finish(false)






func _petal_storm(user: Node, mv: Dictionary, dir: Vector3, miss: Node) -> void :
	var dur: = float(mv.get("duration", 1.8))
	var tick: = float(mv.get("tick", 0.12))
	var rad: = float(mv.get("radius", 8.0))
	var nticks: = maxi(1, int(round(dur / tick)))
	var m: = mv.duplicate()
	m["hits"] = nticks
	var splits: = {}
	user.root_t = maxf(user.root_t, dur)
	Vfx.style_a_petal_storm(user, rad, dur)
	for i in nticks:
		if not is_instance_valid(user) or not user.alive() or not user.combat.can_act(true):
			return
		var aim: Vector3 = user.aim_dir() if user.has_method("aim_dir") else dir
		for t in targets_of(user):
			if t == miss or not is_instance_valid(t) or not t.alive():
				continue
			var to: Vector3 = t.global_position - user.global_position
			to.y = 0.0
			if to.length() > rad:
				continue
			hit(user, t, m, to.normalized() if to.length() > 0.01 else aim, 1.0, i == nticks - 1, _split_for(splits, t, i))
		await Battle.fight_wait(tick)





func _stream_jet(user: Node, mv: Dictionary, dir: Vector3, r: float, cfg: Dictionary, lock: Node, 
		travel: float, mh: float) -> Node3D:
	var aim: = _stream_aim(user, dir, lock)
	return VfxBeam.flame_jet(_mouth(user, aim, mh), _jet_dir(user, aim, lock, mh), 
		r + STREAM_RANGE_PAD * Dex.dist_scale, cfg, travel, float(mv.get("duration", 1.0)))





func _arena_edge(user: Node, dir: Vector3) -> float:
	var r: Rect2 = Battle.arena_rect
	var d: = Vector2(dir.x, dir.z)
	if r.size.x <= 0.0 or d.length_squared() < 0.0001:
		return 0.0
	d = d.normalized()
	var p: = Vector2(user.global_position.x, user.global_position.z)
	var t: = INF
	if d.x > 0.0001: t = minf(t, (r.end.x - p.x) / d.x)
	elif d.x < -0.0001: t = minf(t, (r.position.x - p.x) / d.x)
	if d.y > 0.0001: t = minf(t, (r.end.y - p.y) / d.y)
	elif d.y < -0.0001: t = minf(t, (r.position.y - p.y) / d.y)
	return maxf(t, 0.0) + 1.0 if t < INF else 0.0


func _jet_dir(user: Node, aim: Vector3, lock: Variant, mh: = 0.72) -> Vector3:
	var t: Node = lock if is_instance_valid(lock) and lock.alive() else null
	if t == null:
		return aim
	var hh: float = t.look_height() * 0.5 if t.has_method("look_height") else 0.5
	var to: Vector3 = t.global_position + Vector3(0, hh, 0) - _mouth(user, aim, mh)
	var flat: = Vector2(to.x, to.z).length()
	return (aim * flat + Vector3.UP * to.y).normalized() if flat > 0.0001 else aim











func _stream_puffs(user: Node, mv: Dictionary, dir: Vector3, r: float, half: float, cfg: Dictionary, 
		lock: Variant) -> void :
	var fx: = String(cfg.get("fx", ""))
	if fx == "":
		return
	var every: = maxf(float(cfg.get("every", 0.03)), 0.02)
	var travel: = maxf(float(cfg.get("travel", 0.25)), 0.05)
	var spread: = clampf(float(cfg.get("spread", 1.0)), 0.0, 1.0)
	var fade_at: = clampf(float(cfg.get("fade", 0.6)), 0.0, 1.0)
	var dur: = float(mv.get("duration", 1.0))
	for i in int(ceil(dur / every)):
		var delay: = i * every
		if delay <= 0.0:
			_spawn_puff(user, dir, r, half, spread, fx, cfg, travel, fade_at, lock)
		else:
			Battle.fight_timer(delay).timeout.connect(
				_spawn_puff.bind(user, dir, r, half, spread, fx, cfg, travel, fade_at, lock))


	var extra = cfg.get("extra")
	if extra is Dictionary and String(extra.get("fx", "")) != "":
		for i in int(ceil(dur / every)):
			var ed: = i * every
			if ed <= 0.0:
				_spawn_puff(user, dir, r, half, spread, String(extra.fx), extra, travel, fade_at, lock)
			else:
				Battle.fight_timer(ed).timeout.connect(_spawn_puff.bind(user, dir, r, half, spread, 
					String(extra.fx), extra, travel, fade_at, lock))
	var smoke: = String(cfg.get("smoke", ""))
	if smoke == "":
		return
	var s_every: = maxf(float(cfg.get("smoke_every", 0.12)), 0.04)
	for i in int(ceil(dur / s_every)):
		var sd: = i * s_every
		if sd <= 0.0:
			_spawn_smoke(user, dir, r, cfg, lock)
		else:
			Battle.fight_timer(sd).timeout.connect(_spawn_smoke.bind(user, dir, r, cfg, lock))






func _spawn_puff(user: Node, dir: Vector3, r: float, half: float, spread: float, fx: String, 
		cfg: Dictionary, travel: float, fade_at: float, lock: Variant) -> void :
	if not is_instance_valid(user) or not user.alive() or (is_instance_valid(lock) and not lock.alive()):
		return

	var aim: = _stream_aim(user, dir, lock)
	var mouth: Vector3 = _mouth(user, aim)
	var d: Vector3 = aim.rotated(Vector3.UP, randf_range( - half * spread, half * spread))
	var role: = cfg.duplicate()
	role["over"] = travel
	var puff: Node3D = Vfx.pmd_fx(fx, mouth, d, role)
	if puff == null:
		return
	var reach: = r + STREAM_RANGE_PAD * Dex.dist_scale
	var hh: float = user.look_height() * 0.5 if user.has_method("look_height") else 0.5
	var spr: = puff.get_node_or_null("Sprite")


	var step: = func(p: float):
		if is_instance_valid(puff) and is_instance_valid(user):
			puff.global_position = mouth.lerp(
				user.global_position + Vector3(0, hh, 0) + _stream_aim(user, dir, lock) * reach, p)
	var tw: = Battle.fight_tween(puff)
	tw.tween_method(step, 0.0, 1.0, travel)
	var grow: Array = cfg.get("body_scale", [])
	if spr != null and grow.size() == 2:
		var base: float = spr.pixel_size
		spr.pixel_size = base * float(grow[0])
		tw.parallel().tween_property(spr, "pixel_size", base * float(grow[1]), travel)
	if spr != null and fade_at < 1.0:
		tw.parallel().tween_property(spr, "modulate:a", 0.0, travel * (1.0 - fade_at)).set_delay(travel * fade_at)
	var glow: = float(cfg.get("glow", 0.0))
	if glow <= 0.0:
		return
	var grole: = {"blend": "add", "scale": float(cfg.get("scale", 1.0)) * glow, 
		"range": cfg.get("range", [0, 0]), "over": travel}
	var g: Node3D = Vfx.pmd_fx(fx, mouth, d, grole)
	if g == null:
		return
	var gspr: = g.get_node_or_null("Sprite")
	var gstep: = func(p: float):
		if is_instance_valid(g) and is_instance_valid(user):
			g.global_position = mouth.lerp(
				user.global_position + Vector3(0, hh, 0) + _stream_aim(user, dir, lock) * reach, p)
	var gtw: = Battle.fight_tween(g)
	gtw.tween_method(gstep, 0.0, 1.0, travel)
	if gspr != null:
		gspr.modulate = Color(1, 1, 1, float(cfg.get("glow_alpha", 0.35)))
		gtw.parallel().tween_property(gspr, "modulate:a", 0.0, travel * 0.6).set_delay(travel * 0.4)





func _spawn_smoke(user: Node, dir: Vector3, r: float, cfg: Dictionary, lock: Variant) -> void :
	if not is_instance_valid(user) or not user.alive():
		return
	var smoke: = String(cfg.get("smoke", ""))
	if smoke == "":
		return
	var aim: = _stream_aim(user, dir, lock)
	var at: Vector3 = _mouth(user, aim) + aim * r * randf_range(0.25, 0.9)
	at.y += randf_range(0.0, 0.5)
	var scale: = float(cfg.get("smoke_scale", 0.5))
	var rise: = float(cfg.get("smoke_rise", 1.2))
	for off in [Vector3.ZERO, Vector3(0, 0.35, 0)]:
		var sp: Node3D = Vfx.pmd_fx(smoke, at + off, Vector3.UP, {"fx": smoke, "scale": scale})
		if sp == null:
			continue
		var tw: = Battle.fight_tween(sp)
		tw.tween_property(sp, "global_position", at + off + Vector3(0, rise, 0), 0.6)
		var spr: = sp.get_node_or_null("Sprite")
		if spr != null:

			spr.modulate = Color(0.3, 0.3, 0.34, 0.8)
			tw.parallel().tween_property(spr, "modulate:a", 0.0, 0.6)






func magnitude_radius(level: int) -> float:
	return 1.5 + 2.5 * (clampf(float(level), 4.0, 10.0) - 4.0) / 6.0


func magnitude_windup(level: int) -> float:
	return 0.2 + (clampf(float(level), 4.0, 10.0) - 4.0) / 6.0 * 0.2



const TAIL_POUND: = 0.3

const SLAM_CROUCH: = 0.28

const SLAM_SPEED: = 1.5


func _aoe_self(user: Node, mv: Dictionary) -> void :
	if bool(StyleA.params(mv).get("petal_storm", false)):
		await _petal_storm(user, mv, user.aim_dir() if user.has_method("aim_dir") else Vector3.RIGHT, null)
		return
	if bool(mv.get("uproar", false)):
		await _uproar(user, mv)
		return
	if bool(mv.get("arena", false)):
		await _arena_cloud(user, mv)
		return
	if bool(StyleA.params(mv).get("body_spin", false)):
		await _rapid_spin(user, mv)
		return
	var quake: = String(mv.get("fx", "")) == "quake"
	var rad: = float(mv.get("radius", 4.0))
	var col: = Dex.type_color(mv.type)
	var windup: = float(mv.get("windup", 0.4))
	var mag: = int(mv.get("mag_level", 7))
	if quake:
		windup = magnitude_windup(mag)


	var qa: = StyleA.params(mv, user.species)
	var slam: bool = bool(mv.get("slam", false)) and not bool(qa.no_slam) and user.combat._can_launch_jump()
	if bool(qa.quake_tremble):
		user.play_status_gesture("quake_tremble")

	var pound: bool = bool(mv.get("slam", false)) and not bool(qa.no_slam) and not slam and user.combat.walks()\
	and (user.combat.jump_height <= 0.0 or user.combat.weight_kg > Combatant.JUMP_MAX_KG)
	if pound:
		user.play_status_gesture("tail_pound")

	var apex: = 1.0
	if slam:
		apex = (1.5 + 0.5 * (clampf(float(mag), 4.0, 10.0) - 4.0) / 6.0) if quake else 1.7
	var slam_air: float = user.combat.slam_air_time(apex, SLAM_SPEED) if slam else 0.0
	var crouch: = SLAM_CROUCH if slam else 0.0
	user.root_t = maxf(user.root_t, windup + crouch + slam_air + (TAIL_POUND if pound else 0.0) + 0.2)


	var tell_col: = col
	if quake:
		tell_col = Color(0.85, 0.4, 0.05).lerp(Color(1.0, 0.08, 0.04), clampf((float(mag) - 4.0) / 6.0, 0.0, 1.0))
	var tell: = Vfx.quake_tell(user.global_position, rad, tell_col)

	var prep: = windup + crouch
	var tau: = 0.0
	while tau < prep:
		if not is_instance_valid(user) or not user.alive():
			_drop_tell(tell)
			return
		var f: = tau / maxf(prep, 0.01)
		Vfx.shake(0.04 + 0.22 * f)
		if quake:
			var a: = randf() * TAU
			Vfx.burst(user.global_position + Vector3(cos(a), 0, sin(a)) * rad * 0.92 + Vector3(0, 0.1, 0), 
				Color(0.5, 0.42, 0.32), 5, 0.4, 1.8, 0.12, 90.0, Vector3.UP, Vector3(0, -4, 0), 0.2)
		if tau >= windup:
			user.combat.body.squash = user.combat.JUMP_SQUASH
		await Battle.fight_wait(0.15)
		tau += 0.15
	if not is_instance_valid(user) or not user.alive():
		_drop_tell(tell)
		return

	if slam:
		if user.combat.start_slam_jump(apex, SLAM_SPEED):
			while is_instance_valid(user) and user.alive() and user.combat.air_t > 0.0:
				Vfx.shake(0.14)
				await Battle.fight_wait(0.05)
		if not is_instance_valid(user) or not user.alive():
			_drop_tell(tell)
			return
	if pound:

		await Battle.fight_wait(TAIL_POUND * 0.5)
		if is_instance_valid(user) and user.alive():
			Vfx.burst(user.global_position + Vector3(0, 0.1, 0), Color(0.72, 0.66, 0.54), 8, 0.3, 1.2, 0.12, 80.0, Vector3.UP, Vector3(0, -4, 0), 0.4)
			Vfx.shake(0.2)
		await Battle.fight_wait(TAIL_POUND * 0.5)
		if not is_instance_valid(user) or not user.alive():
			_drop_tell(tell)
			return
	_drop_tell(tell)
	var c: Vector3 = user.global_position
	if not (qa.quake as Dictionary).is_empty():
		var reach: = minf(rad, 5.0)
		Vfx.style_a_quake(c, user.look_height(), reach)
	elif slam:
		Vfx.quake_slam(c, rad, col, apex)
	elif bool(StyleA.params(mv).get("blast", false)):
		Vfx.style_a_blast(c, user.look_height(), rad)
	else:
		Vfx.shockwave(c, rad, col)
	Vfx.shake(0.5 if not slam else 0.55 + 0.18 * apex)
	if _legacy_fx(mv):
		Vfx.burst(c + Vector3(0, 0.1, 0), col, 40, 0.6, 5.0, 0.16, 80.0, Vector3.UP, Vector3(0, -9, 0), rad * 0.6)
	var ground: = String(mv.get("type", "")) == "ground"
	for t in targets_of(user, mv):


		if ground and t.is_airborne():
			dodge_tell(t, mv.id)
			continue
		var to: Vector3 = t.global_position - c
		to.y = 0.0
		if to.length() <= rad:
			hit(user, t, mv, to.normalized() if to.length() > 0.01 else Vector3.BACK)


	if bool(mv.get("self_destruct", false)) and is_instance_valid(user) and user.alive():
		await Battle.fight_wait(0.3)
		if is_instance_valid(user) and user.alive():
			user.take_damage(user.hp, Vector3.ZERO, 0.0, {"source": user, "move": String(mv.id), "kind": "self_destruct"})




const UPROAR_WAVES: = 3
const UPROAR_GAP: = 0.65
func _uproar(user: Node, mv: Dictionary) -> void :
	var rad: = float(mv.get("radius", 6.0))
	var windup: = float(mv.get("windup", 0.4))

	var shout: = bool(mv.get("shout", false))
	var waves: int = int(mv.get("waves", UPROAR_WAVES))
	user.root_t = maxf(user.root_t, windup + waves * UPROAR_GAP + 0.2)
	if shout:
		Vfx.endeavor_aura(user, windup + 0.9, false, "normal")
	await Battle.fight_wait(windup)
	if not is_instance_valid(user) or not user.alive():
		return
	if not shout:
		user.combat.uproar_t = waves * UPROAR_GAP + 0.3
	for i in waves:
		if not is_instance_valid(user) or not user.alive():
			break
		Vfx.style_a_uproar(user, user.look_height(), i)
		Vfx.shake(0.12 + 0.05 * i)
		await Battle.fight_wait(0.2)
		if not is_instance_valid(user) or not user.alive():
			break
		var c: Vector3 = user.global_position
		for n in ([] if shout else get_tree().get_nodes_in_group("combatant")):
			if n != user and is_instance_valid(n) and n.alive() and String(n.status) == "sleep"\
			and Vector2(n.global_position.x - c.x, n.global_position.z - c.z).length() <= rad:
				n.combat.clear_status()
				_status_say(n, "%s woke up!" % _name_of(n), Dex.type_color("normal"))
		for t in targets_of(user, mv):
			var to: Vector3 = t.global_position - c
			to.y = 0.0
			if to.length() <= rad:
				hit(user, t, mv, to.normalized() if to.length() > 0.01 else Vector3.BACK)
		await Battle.fight_wait(UPROAR_GAP - 0.2)
	if is_instance_valid(user) and not shout:
		user.combat.uproar_t = 0.0






func _arena_cloud(user: Node, mv: Dictionary) -> void :
	var windup: = float(mv.get("windup", 0.3))
	user.root_t = maxf(user.root_t, windup + 0.7)
	await Battle.fight_wait(windup)
	if not is_instance_valid(user) or not user.alive():
		return
	Vfx.style_a_arena_fog(user, "gas" if String(mv.id) == "poison_gas" else "smog")
	await Battle.fight_wait(0.45)
	if not is_instance_valid(user) or not user.alive():
		return
	var acc: = float(mv.get("accuracy", 0.0))
	for n in get_tree().get_nodes_in_group("combatant"):
		if n == user or not is_instance_valid(n) or not n.alive():
			continue
		var to: Vector3 = n.global_position - user.global_position
		to.y = 0.0
		var d: Vector3 = to.normalized() if to.length() > 0.01 else user.aim_dir()
		var eff: = acc * accuracy_scale * _acc_mult(acc_stage(user)) / _acc_mult(evasion_stage(n))
		if acc > 0.0 and (debug_force_miss or (eff < 100.0 and randf() * 100.0 >= eff)):
			_announce_miss(user, n, mv)
			continue
		hit(user, n, mv, d)





func _rapid_spin(user: Node, mv: Dictionary) -> void :
	var rad: = float(mv.get("radius", 4.0))
	user.root_t = maxf(user.root_t, 0.65)
	user.play_status_gesture("rapid_spin")
	await Battle.fight_wait(0.13)
	if not is_instance_valid(user) or not user.alive():
		return
	Vfx.status_move_fx(user, "gust_wind")
	await Battle.fight_wait(maxf(float(mv.get("windup", 0.2)) - 0.13, 0.0))
	if not is_instance_valid(user) or not user.alive():
		return
	var c: Vector3 = user.global_position
	var back: = Vector3.ZERO
	if is_instance_valid(user.opponent):
		back = (c - user.opponent.global_position)
		back.y = 0.0
		back = back.normalized()
	Vfx.style_a_dust(c, user.look_height(), back, 4, 0.8, 0.4, 0.0)
	for t in targets_of(user):
		var to: Vector3 = t.global_position - c
		to.y = 0.0
		if to.length() <= rad:
			hit(user, t, mv, to.normalized() if to.length() > 0.01 else Vector3.BACK)



func _drop_tell(tell) -> void :
	if is_instance_valid(tell):
		tell.queue_free()



func _aim_point(user: Node, dir: Vector3, r: float, miss: Node = null, miss_offset: = 3.0) -> Vector3:
	if is_instance_valid(user.opponent) and user.opponent.alive():
		var p: Vector3 = user.opponent.global_position
		if user.global_position.distance_to(p) <= r:
			if is_instance_valid(miss):
				var side: = Vector3( - dir.z, 0.0, dir.x) * (1.0 if randf() < 0.5 else -1.0)
				p += side * miss_offset + dir * randf_range(-0.8, 0.8)
			return Vector3(p.x, 0.0, p.z)
	var q: Vector3 = user.global_position + dir * r * 0.6
	return Vector3(q.x, 0.0, q.z)










const PSY_LIFT: = 1.0
const PSY_RISE: = 0.2
const PSY_HOLD: = 0.3
const PSY_FLY: = 0.5
const PSY_CONE_DEG: = 35.0
const ProjectileClash: = preload("res://scripts/projectile_clash.gd")




static func psy_grips(species: String) -> int:
	var sp: = Dex.species(species)
	if not "psychic" in (sp.get("types", []) as Array):
		return 1
	var spa: = int((sp.get("base", {}) as Dictionary).get("spa", 0))
	return 3 if spa >= 150 else (2 if spa >= 125 else 1)





func psy_pick(user: Node, dir: Vector3, rng: float, n: int, shots: bool) -> Array:
	var cands: Array = []
	var fwd: = Vector3(dir.x, 0.0, dir.z).normalized()
	var cos_cone: = cos(deg_to_rad(PSY_CONE_DEG))
	var front: = func(at: Vector3) -> float:
		var to: Vector3 = at - user.global_position
		to.y = 0.0
		var d: = to.length()
		if d > rng or (d > 0.3 and to.normalized().dot(fwd) < cos_cone):
			return -1.0
		return d
	for t in targets_of(user):
		var d: float = front.call(t.global_position)
		if d >= 0.0:
			cands.append({"d": d, "body": t, "shot": null})
	if shots:
		for p in get_tree().get_nodes_in_group("clash_shot"):
			if not ProjectileClash.eligible(p) or not is_instance_valid(p.user) or p.user.side == user.side:
				continue
			var d: float = front.call(p.global_position)
			if d >= 0.0:
				cands.append({"d": d, "body": p.user, "shot": p})
	cands.sort_custom( func(a, b): return float(a.d) < float(b.d))
	var out: Array = []
	var seen: Dictionary = {}
	for c in cands:
		if out.size() >= n:
			break
		if seen.has(c.body.get_instance_id()):
			continue
		seen[c.body.get_instance_id()] = true
		out.append(c)
	if out.is_empty() and is_instance_valid(user.opponent) and user.opponent.alive()\
	and user.global_position.distance_to(user.opponent.global_position) <= rng:
		out.append({"d": 0.0, "body": user.opponent, "shot": null})
	return out


func _psy_grip(user: Node, mv: Dictionary, dir: Vector3, miss: Node = null) -> void :
	var windup: = float(mv.get("windup", 0.5))
	var rng: = float(mv.get("range", 8.0))
	var n: = psy_grips(String(user.species))
	Vfx.timed_aura(user, "_psychic_light", windup + PSY_RISE + PSY_HOLD + 0.3)
	for e in psy_pick(user, dir, rng, n, false):
		Vfx.timed_aura(e.body, "_psychic_light", windup + 0.1)
	await Battle.fight_wait(windup)
	if not is_instance_valid(user) or not user.alive():
		return
	for e in psy_pick(user, dir, rng, n, true):
		var t: Node = e.body
		if t == miss:
			Vfx.aura_restore(t)
			continue
		var p = e.shot
		if p != null and is_instance_valid(p):
			var res: = ProjectileClash.verdict(expected_damage(user, t, mv), ProjectileClash.shot_damage(self, t, user, p.mv))
			if res == ProjectileClash.B_WINS:
				Vfx.aura_restore(t)
				Vfx.popup(user.head_pos(0.15), "PSYCHIC FAILED", Color("ffc8ff"), 1.0, "miss")
				continue
			var at: Vector3 = p.global_position
			p.clashing = true
			p.clash_end()
			if res == ProjectileClash.DRAW:
				Vfx.pmd_fx("puff_white", at, dir, {"scale": 1.2})
				Vfx.popup(at + Vector3(0, 0.4, 0), "CLASH!", Color(1.0, 0.91, 0.63), 1.0, "miss")
				Vfx.aura_restore(t)
				continue
			Vfx.pmd_fx("puff_purple", at, dir, {"scale": 1.2})
		if t.is_evading():
			dodge_tell(t)
			Vfx.aura_restore(t)
			continue
		_psy_throw(user, t, mv)




func grip_throw(user: Node, t: Node, dmg: int, tint: Color) -> void :
	_psy_throw(user, t, {"id": "wrap_throw", "name": "Throw", "type": "normal", "category": "physical", 
		"kind": "clash", "power": 1.0, "knockback": 8.0, "_counter_damage": dmg}, tint, false)


func _psy_throw(user: Node, t: Node, mv: Dictionary, ghost_tint: = Color(1.0, 0.55, 1.0), aura: = true) -> void :
	var away: Vector3 = t.global_position - user.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.05 else user.aim_dir()
	var dist: = Combatant.knock_distance(float(mv.get("knockback", 4.0)), type_effectiveness(mv, t))
	var fly: = clampf(PSY_FLY * sqrt(dist / 4.5), 0.2, PSY_FLY)
	var to: Vector3 = t.global_position + away * dist
	if Battle.arena_rect.has_area():
		var r: Rect2 = Battle.arena_rect.grow(-0.6)
		to.x = clampf(to.x, r.position.x, r.end.x)
		to.z = clampf(to.z, r.position.y, r.end.y)
	var hmv: = mv.duplicate()
	hmv["knockback"] = 0.0
	if aura:
		Vfx.timed_aura(t, "_psychic_light", PSY_RISE + PSY_HOLD + fly + 0.3)
	t.psy_toss(PSY_LIFT, PSY_RISE, PSY_HOLD, to, fly, func():
		if is_instance_valid(user):
			hit(user, t, hmv, away))

	await Battle.fight_wait(PSY_RISE + PSY_HOLD)
	var g: = 0
	var el: = 0.0
	while el < fly and is_instance_valid(t) and t.alive():
		if t.sprite != null:
			g += 1
			Vfx.style_a_afterimage(t.sprite, t.sprite.global_position, 1 + g % 4, {"ghost_tint": ghost_tint, "ghosts": 4})
		await Battle.fight_wait(0.05)
		el += 0.05
	if not is_instance_valid(t) or not t.alive():
		return
	var feet: = Vector3(to.x, t.ground_y(), to.z)
	Vfx.style_a_seismic_ground(feet, t.look_height())
	Vfx.style_a_impact(feet, t.look_height(), Vector3.ZERO, 0.8, 6, Color("e8dcc8"), true, Color(0, 0, 0, 0), false)


func _aoe_target(user: Node, mv: Dictionary, dir: Vector3, miss: Node = null) -> void :
	if bool(mv.get("grip", false)):
		await _psy_grip(user, mv, dir, miss)
		return
	var windup: = float(mv.get("windup", 1.0))
	var rad: = float(mv.get("radius", 2.0))


	var ground: = String(mv.get("type", "")) == "ground"
	var cleared: Array = []
	if ground:
		for t in targets_of(user):
			if is_instance_valid(t) and t.combat.is_airborne():
				cleared.append(t)
	var col: = Dex.type_color(mv.type)
	var p: = _aim_point(user, dir, float(mv.get("range", 10.0)), miss, rad + randf_range(0.9, 1.5))
	var tele: = Vfx.disc(rad, Color(col.r, col.g, col.b, 0.3))
	root().add_child(tele)
	tele.global_position = p + Vector3(0, 0.03, 0)
	tele.visible = not bool((StyleA.params(mv).get("aoe_cfg", {}) as Dictionary).get("no_tell", false))
	var pulse: = Battle.fight_tween(tele).set_loops()
	pulse.tween_property(tele, "scale", Vector3(0.85, 1, 0.85), 0.15)
	pulse.tween_property(tele, "scale", Vector3.ONE, 0.15)
	var sky = null
	if bool(StyleA.params(mv).get("sky_strike", false)):
		var sh: float = user.opponent.look_height() if is_instance_valid(user.opponent) else 1.0
		sky = Vfx.style_a_thunder(p, sh, windup, user)
	var art_kind: = String(StyleA.params(mv).get("aoe_art", ""))
	if art_kind != "":
		var ah: float = user.opponent.look_height() if is_instance_valid(user.opponent) else 1.0
		sky = Vfx.style_a_aoe_art(art_kind, user, p, ah, windup, StyleA.params(mv).get("aoe_cfg", {}))
	await Battle.fight_wait(windup)
	if sky != null and is_instance_valid(sky) and bool(StyleA.params(mv).get("sky_strike", false)):

		await Battle.fight_wait(sky.CALL)
	tele.queue_free()
	if not is_instance_valid(user):
		return
	var fx: = String(mv.get("fx", ""))
	if fx == "rock_drop":
		await _rock_tomb(user, mv, p, rad)
		return
	if fx == "psy_rings":
		_psy_strike(user, mv, p, rad)
		return
	if sky != null and is_instance_valid(sky):
		var struck: Array = []
		for t in targets_of(user, mv):
			var d: Vector3 = t.global_position - p
			d.y = 0.0
			if d.length() <= rad:
				struck.append(t)
		sky.strike(struck)
		Vfx.shake(0.3)


		var land_ms: = float((StyleA.params(mv).get("aoe_cfg", {}) as Dictionary).get("land_ms", 0.0))
		if land_ms > 0.0:
			await Battle.fight_wait(land_ms / 1000.0)
			if not is_instance_valid(user):
				return
	elif float(mv.get("power", 0)) > 0.0:
		if VfxBeam.sky(mv.id, p) == null:
			Vfx.bolt(p, col)
		Vfx.shake(0.3)
	elif String(mv.id) in ["stun_spore", "sleep_powder"]:
		var hh: float = user.opponent.look_height() if is_instance_valid(user.opponent) else 1.0
		Vfx.moon_fx(String(mv.id), p, hh).radius = rad
	elif _legacy_fx(mv):
		Vfx.burst(p + Vector3(0, 0.4, 0), col, 50, 1.2, 1.5, 0.14, 180.0, Vector3.UP, Vector3(0, -0.5, 0), rad * 0.8)
	for t in targets_of(user, mv):
		if ground and (t in cleared or t.combat.is_airborne()):
			dodge_tell(t, mv.id)
			continue
		var to: Vector3 = t.global_position - p
		to.y = 0.0
		if to.length() <= rad:
			hit(user, t, mv, to.normalized() if to.length() > 0.01 else dir)



func _body_radius(c: Node) -> float:
	if is_instance_valid(c):
		var cs: = c.get_node_or_null("CollisionShape3D")
		if cs != null and cs.shape is CapsuleShape3D:
			return (cs.shape as CapsuleShape3D).radius
	return 0.35








func _rock_tomb(user: Node, mv: Dictionary, p: Vector3, rad: float) -> void :
	var trap: = float(mv.get("trap", 2.0))
	var avoid: Array = []
	for f in [user, user.opponent]:
		if is_instance_valid(f):
			avoid.append({"pos": f.global_position, "r": _body_radius(f)})
	var hh: float = user.opponent.look_height() if is_instance_valid(user.opponent) else 1.0
	Vfx.tomb_rocks(p, hh, avoid, trap)
	var splits: = {}
	var elapsed: = 0.0
	var landings: = maxi(1, int(mv.get("hits", 7)))
	for i in landings:
		var land: = 0.35 + 0.1 * i if i < landings - 1 else 1.2
		await Battle.fight_wait(land - elapsed)
		elapsed = land
		if not is_instance_valid(user):
			return
		for t in targets_of(user):
			if not is_instance_valid(t) or not t.alive():
				continue
			var to: Vector3 = t.global_position - p
			to.y = 0.0
			if to.length() > rad:
				continue
			var last: = i == landings - 1
			hit(user, t, mv, to.normalized() if to.length() > 0.01 else Vector3.BACK, 1.0, last, _split_for(splits, t, i))
			if last and is_instance_valid(t) and t.alive():
				t.combat.entomb(trap)
				Vfx.popup(t.head_pos(0.15), "Trapped!", Dex.type_color("rock"), 1.0, "status")
		if i == landings - 1:
			Vfx.tomb_cracks(Vector3(p.x, user.global_position.y, p.z), hh)



func _psy_strike(user: Node, mv: Dictionary, p: Vector3, rad: float) -> void :
	for t in targets_of(user):
		var to: Vector3 = t.global_position - p
		to.y = 0.0
		if to.length() <= rad:
			hit(user, t, mv, to.normalized() if to.length() > 0.01 else Vector3.BACK)


const SPORE_FLIGHT_TIME: = 0.6


func _spore_bomb(user: Node, mv: Dictionary) -> void :
	var flight: bool = bool(mv.get("spore_flight", false)) and Battle.arena_rect.has_area()\
	and not is_instance_valid(user.combat.binding) and user.combat.trap_t <= 0.0
	if flight:

		var mid: = Vector3.ZERO
		var n: = 0
		for t in get_tree().get_nodes_in_group("combatant"):
			if is_instance_valid(t) and t.alive():
				mid += t.global_position
				n += 1
		mid /= maxf(n, 1)
		var r: Rect2 = Battle.arena_rect.grow(-1.0)
		await user.fly_to(Vector3(clampf(mid.x, r.position.x, r.end.x), user.global_position.y, clampf(mid.z, r.position.y, r.end.y)), SPORE_FLIGHT_TIME)
		if not is_instance_valid(user) or not user.alive():
			return
	var fx = Vfx.style_a_spore_bomb(user, String(mv.effect.get("status", "scent")), flight)
	var attempted: Dictionary = {}
	while is_instance_valid(fx) and is_instance_valid(user):
		if not Battle.online_guest and not bool(mv.get("_show", false)) and fx.age >= fx.BURST and fx.age < fx.END:
			for target in get_tree().get_nodes_in_group("combatant"):
				if target == user or not is_instance_valid(target) or not target.alive():
					continue
				if String(mv.id) == "sweet_scent" and target.side == user.side:
					continue
				var key: int = target.get_instance_id()
				if attempted.has(key) or not fx.covers(target.global_position):
					continue
				attempted[key] = true
				var accuracy: = float(mv.get("accuracy", 0.0))
				var side: = Battle.ally_acc_mult if Battle.in_battle and Battle.allies.has(user) else 1.0
				var chance: = 1.0 if accuracy <= 0.0 else accuracy * 0.01 * accuracy_scale * side * _acc_mult(acc_stage(user)) / _acc_mult(evasion_stage(target))
				if debug_force_miss or randf() >= chance:
					_announce_miss(user, target, mv)
				else:
					hit(user, target, mv, Vector3.ZERO)
		await get_tree().physics_frame


func _zone(user: Node, mv: Dictionary, dir: Vector3, miss: Node = null) -> void :
	if bool(mv.get("spore_bomb", false)):
		_spore_bomb(user, mv)
		return
	if mv.has("trap_frac"):
		await _vortex_zone(user, mv, dir, miss)
		return
	var rad: = float(mv.get("radius", 2.0))
	var dur: = float(mv.get("duration", 4.0))
	var tick: = float(mv.get("tick", 0.5))
	var col: = Dex.type_color(mv.type)
	var p: = _aim_point(user, dir, float(mv.get("range", 7.0)), miss, rad + randf_range(0.9, 1.5))
	var disc: = Vfx.disc(rad, Color(col.r, col.g, col.b, 0.18))
	root().add_child(disc)
	disc.global_position = p + Vector3(0, 0.03, 0)


	var trapped: Array = []
	if String(StyleA.params(mv).get("aoe_art", "")) == "sand_pit":
		var zh: float = user.opponent.look_height() if is_instance_valid(user.opponent) else 1.0
		Vfx.style_a_sand_pit(user, p, zh, dur, tick, rad)
	if mv.has("trap"):
		for tg in targets_of(user):
			var to0: Vector3 = tg.global_position - p
			to0.y = 0.0
			if to0.length() <= rad:
				tg.combat.entomb(float(mv.trap))
				trapped.append(tg)
	var cloud: GPUParticles3D = null
	if String(mv.id) == "poison_powder":
		var hh: float = user.opponent.look_height() if is_instance_valid(user.opponent) else 1.0
		Vfx.moon_fx("poison_powder", p, hh).radius = rad
	elif _legacy_fx(mv):
		cloud = Vfx.emitter(col, 60, 1.6, 0.4, 0.2, 180.0, Vector3.UP, Vector3(0, 0.3, 0), rad * 0.9)
		root().add_child(cloud)
		cloud.global_position = p + Vector3(0, 0.6, 0)
		cloud.emitting = true
	var t: = 0.0
	while t < dur and is_instance_valid(user):
		for tg in targets_of(user):
			var to: Vector3 = tg.global_position - p
			to.y = 0.0
			if to.length() <= rad:
				hit(user, tg, mv, Vector3.ZERO)
		await Battle.fight_wait(tick)
		t += tick

	if not is_instance_valid(user):
		for tg in trapped:
			if is_instance_valid(tg):
				tg.combat.entomb(0.0)

	if is_instance_valid(cloud):
		cloud.emitting = false
	if is_instance_valid(disc):
		Battle.fight_tween(disc).tween_property(disc, "scale", Vector3(0.01, 1, 0.01), 0.4)
	Battle.fight_timer(1.8).timeout.connect( func():
		if is_instance_valid(cloud):
			cloud.queue_free()
		if is_instance_valid(disc):
			disc.queue_free())







func _vortex_zone(user: Node, mv: Dictionary, dir: Vector3, miss: Node = null) -> void :
	var rad: = float(mv.get("radius", 1.1))
	var dur: = float(mv.get("duration", 10.0))
	var tick: = float(mv.get("tick", 2.0))
	var tell: = float(mv.get("tell", 0.6))
	var fire: = String(mv.get("id", "")) == "fire_spin"
	var p: = _aim_point(user, dir, float(mv.get("range", 7.0)), miss, rad + randf_range(0.9, 1.5))
	var disc: = Vfx.disc(rad, Color(1.0, 0.16, 0.08, 0.36) if fire else Color(0.78, 0.6, 0.3, 0.36))
	root().add_child(disc)
	disc.global_position = p + Vector3(0, 0.03, 0)
	disc.scale = Vector3(0.05, 1.0, 0.05)
	Battle.fight_tween(disc).tween_property(disc, "scale", Vector3.ONE, tell)
	if fire:
		Vfx.style_a_fire_toss(user, p)
	await Battle.fight_wait(tell)
	if not is_instance_valid(user) or not user.alive():
		if is_instance_valid(disc):
			disc.queue_free()
		return
	var states: = {}
	var trapped: Array = []
	for tg in targets_of(user):
		var to0: Vector3 = tg.global_position - p
		to0.y = 0.0
		if to0.length() <= rad and not tg.combat.is_airborne():
			trapped.append(tg)

	var dmat: StandardMaterial3D = (disc.mesh as CylinderMesh).material
	dmat.albedo_color = Color(0.16, 0.08, 0.05, 0.42) if fire else Color(0.35, 0.25, 0.12, 0.4)
	for tg in trapped:
		hit(user, tg, mv, Vector3.ZERO)
		if not is_instance_valid(tg) or not tg.alive():
			continue
		var st: = {"left": maxi(1, int(round(dur / tick))), "frac": float(mv.get("trap_frac", 0.0625)), 
			"mult": float(mv.get("escape_mult", 1.25)), "cancel": mv.get("cancel_types", []), "released": false, 
			"move": String(mv.id)}
		states[tg] = st
		tg.combat.entomb(dur + 0.5, st)
		if fire:
			Vfx.style_a_fire_vortex(tg, st, dur)
	if not fire and states.has(user.opponent):
		Vfx.style_a_sand_pit(user, p, user.opponent.look_height(), dur, tick, rad, states[user.opponent])
	var n: = maxi(1, int(round(dur / tick)))
	for i in n:
		await Battle.fight_wait(tick)
		var any: = false
		for tg in states:
			var st: Dictionary = states[tg]
			if not is_instance_valid(tg) or not tg.alive() or bool(st.released):
				continue
			if not is_instance_valid(user):
				continue
			any = true
			st.left = int(st.left) - 1
			if not Battle.online_guest:
				var dmg: = maxi(1, int(float(tg.max_hp) * float(st.frac)))
				Vfx.popup(tg.head_pos(0.6), "-%d" % dmg, Dex.type_color(String(mv.type)), 1.0, "status")
				tg.take_damage(dmg, Vector3.ZERO, 0.0, {"kind": "trap", "source": user})
		if not any or not is_instance_valid(user):
			break
	for tg in states:
		var st: Dictionary = states[tg]
		if is_instance_valid(tg) and not bool(st.released):
			st.released = true
			tg.combat.entomb(0.0)
	if is_instance_valid(disc):
		Battle.fight_tween(disc).tween_property(disc, "scale", Vector3(0.01, 1, 0.01), 0.4)
	Battle.fight_timer(0.6).timeout.connect( func():
		if is_instance_valid(disc):
			disc.queue_free())



func _quench(user: Node, mv: Dictionary) -> void :
	var z: Dictionary = user.combat.trap_zone
	if z.is_empty() or not String(mv.get("type", "")) in (z.get("cancel", []) as Array):
		return
	z["released"] = true
	user.combat.entomb(0.0)
	Vfx.popup(user.head_pos(0.6), "PUT OUT!", Dex.type_color(String(mv.type)), 1.0, "status")



func _attract(user: Node, mv: Dictionary) -> void :
	user.play_status_gesture("growl")
	if Battle.online_guest or bool(mv.get("_show", false)):
		return
	for target in targets_of(user):
		if target.global_position.distance_to(user.global_position) > float(mv.get("radius", 6.0)):
			continue
		if target.combat.infatuate(user):
			Vfx.pet_hearts(target)
			_status_say(target, "IN LOVE!", Color("f2a9cc"))
			effect_applied.emit(user, target, "attract", "status_infatuation", 1)
		else:
			var reason: = "Already in love!" if target.combat.is_infatuated() else "Attract failed: opposite sexes required!"
			_status_say(target, reason, Color(0.8, 0.8, 0.8))






func _roar(user: Node, mv: Dictionary) -> void :
	user.play_status_gesture("growl")
	Vfx.status_move_fx(user, "growl")
	Audio.cry(user.species, user.global_position)
	var foe: Node = null
	var best: = INF
	for t in targets_of(user):
		var d: float = t.global_position.distance_to(user.global_position)
		if d < best:
			best = d
			foe = t
	if foe == null:
		return
	if Battle.can_force_switch(foe):
		foe.play_status_gesture("reaction")
		effect_applied.emit(user, foe, String(mv.id), "force_switch", 1)
		Battle.force_switch(foe)
	else:
		_status_say(foe, "NO EFFECT", Color(0.8, 0.8, 0.8))




func _sing(user: Node, mv: Dictionary) -> void :
	Vfx.sing_notes(user)
	var listeners: = targets_of(user)
	for target in listeners:
		Vfx.sing_notes(target)
	await Battle.fight_wait(0.6)
	if not is_instance_valid(user) or not user.alive() or not Battle.in_battle or Battle.online_guest or bool(mv.get("_show", false)):
		return
	for target in listeners:
		if not is_instance_valid(target) or not target.alive():
			continue
		var accuracy: = float(mv.get("accuracy", 55.0)) * accuracy_scale * _acc_mult(acc_stage(user)) / _acc_mult(evasion_stage(target))
		var eligible: bool = target in targets_of(user) and target.combat.protect_t <= 0.0
		var lands: bool = eligible and not debug_force_miss and randf() * 100.0 < accuracy
		var slept: bool = lands and randf() < status_scale and target.apply_status("sleep", user)
		var result: = "FALLS ASLEEP" if slept else "IT FAILED!"
		Vfx.popup(target.head_pos(0.15), result, 
			_status_color("sleep") if slept else Color(0.85, 0.85, 0.9), 1.0, "status" if slept else "info")
		if slept:
			effect_applied.emit(user, target, "sing", "status_sleep", 1)
		hit_landed.emit(user, target, {"move": "sing", "damage": 0, "status": "sleep" if slept else "", "result": result, "cast_id": int(mv.get("_cast_id", 0))})


func _debuff(user: Node, mv: Dictionary) -> void :
	if (mv.get("effect", {}) as Dictionary).has("force_switch"):
		_roar(user, mv)
		return
	if String(mv.id) == "attract":
		_attract(user, mv)
		return
	if mv.has("torment"):
		_torment(user, mv)
		return
	if bool(mv.get("flatter", false)):
		_flatter(user, mv)
		return
	if bool(mv.get("swagger", false)):
		_swagger(user, mv)
		return
	if bool(mv.get("tickle", false)):
		await _tickle(user, mv)
		return
	if mv.has("encore"):
		_encore(user, mv)
		return
	if mv.has("cloud"):
		_smokescreen(user, mv)
		return
	var rad: = float(mv.get("radius", 6.0))
	if String(mv.id) == "feather_dance":
		await _feather_dance(user, mv, rad)
		return
	if mv.has("taunt"):
		_taunt(user, mv)
		return
	var gesture: = String(mv.get("id", "")) in Combatant.STATUS_GESTURES
	if gesture:
		user.play_status_gesture(String(mv.id))
	else:
		Vfx.shockwave(user.global_position, rad, Dex.type_color(mv.type), 0.15)
	for t in targets_of(user):
		if t.global_position.distance_to(user.global_position) <= rad:
			if t.combat.protect_t > 0.0:
				_protect_block(user, t, mv, t.global_position - user.global_position)
				continue
			var before: int = t.stages.get(String(mv.stat), 0)
			_change_stage(t, String(mv.stat), int(mv.stages), String(mv.get("id", "")), user)
			if gesture:
				if String(mv.id) == "leer":
					Vfx.leer_rays(user, t)
				if int(t.stages.get(String(mv.stat), 0)) != before:
					t.play_status_gesture("reaction")







const GLARE_LAND: = 0.35

func _glare(user: Node, mv: Dictionary, dir: Vector3, miss: Node = null) -> void :
	var target: Node = miss if miss != null else (user.opponent if is_instance_valid(user.opponent) and user.opponent.alive() else null)
	Vfx.status_move_fx(user, "leer")
	if target == null or target.global_position.distance_to(user.global_position) > float(mv.get("range", 8.0)):
		return
	Vfx.status_move_fx(target, "mean_look")
	await Battle.fight_wait(GLARE_LAND)
	if miss != null or not is_instance_valid(user) or not is_instance_valid(target) or not target.alive():
		return
	var to: Vector3 = target.global_position - user.global_position
	to.y = 0.0
	hit(user, target, mv, to.normalized() if to.length() > 0.01 else dir)



const SNATCH_PULL: = 0.5



func _snatcher(user: Node, mv: Dictionary) -> Node:
	if bool(mv.get("_snatched", false)) or String(mv.get("kind", "")) != "self_buff":
		return null
	if String(mv.id) in ["imprison", "grudge", "mimic", "mirror_move", "metronome", "follow_me", "substitute", "snatch", "splash", "stockpile", "swallow", 
			"rain_dance", "water_sport", "mud_sport", "sweet_scent", "sunny_day", "hail", "sandstorm"]\
			or bool(mv.get("blink", false)) or mv.has("protect") or bool(mv.get("haze", false)):
		return null
	for n in targets_of(user):
		if n.combat.snatch_t > 0.0:
			return n
	return null



const HAZE_RESET: = 0.6

func _haze(user: Node) -> void :
	var rect: Rect2 = Battle.arena_rect if Battle.in_battle and Battle.arena_rect.has_area()\
	else Rect2(user.global_position.x - 7.0, user.global_position.z - 5.0, 14.0, 10.0)
	user.play_status_gesture("stockpile")
	Vfx.haze_fog(user, rect)
	await Battle.fight_timer(HAZE_RESET).timeout
	if not is_instance_valid(user):
		return
	for n in get_tree().get_nodes_in_group("combatant"):
		if not is_instance_valid(n) or not n.alive() or n.has_meta("substitute_decoy"):
			continue
		var changed: = false
		for k in n.stages.keys():
			if int(n.stages[k]) != 0:
				n.stages[k] = 0
				changed = true
		if changed:
			Vfx.popup(n.head_pos(0.15), "STATS RESET", Color(0.86, 0.9, 1.0), 1.0, "status")
			effect_applied.emit(user, n, "haze", "reset", 1)




func _encore(user: Node, mv: Dictionary) -> void :
	user.play_status_gesture("encore")
	var t: Node = user.opponent if is_instance_valid(user.opponent) and user.opponent.alive() and user.opponent.side != user.side else null
	if t == null or not t in targets_of(user):
		return
	if t.combat.protect_t > 0.0:
		_protect_block(user, t, mv, t.global_position - user.global_position)
		return
	var last: = String(t.combat.cast_move.get("id", ""))
	if last == "" or last in ["encore", "mimic", "mirror_move", "sketch", "struggle", "transform"] or Dex.move(last).get("kind", "") == "" or t.combat.encore_t > 0.0:
		Vfx.popup(t.head_pos(0.15), "BUT IT FAILED!", Color(0.85, 0.85, 0.9), 1.0, "miss")
		return
	t.combat.encore_t = float(mv.encore)
	t.combat.encore_move = last
	if is_instance_valid(t.combat.encore_fx):
		t.combat.encore_fx.queue_free()
	Vfx._ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_encore.gd").new()
	fx.user = user
	fx.target = t
	Vfx._sa_root.add_child(fx)
	t.combat.encore_fx = fx
	effect_applied.emit(user, t, "encore", "encore_" + last, 1)




const FLATTER_LAND: = 0.55

func _flatter(user: Node, mv: Dictionary) -> void :
	user.play_status_gesture("taunt")
	var t: Node = user.opponent if is_instance_valid(user.opponent) and user.opponent.alive() and user.opponent.side != user.side else null
	if t == null or not t in targets_of(user):
		return
	if t.combat.protect_t > 0.0:
		_protect_block(user, t, mv, t.global_position - user.global_position)
		return
	Vfx.flatter_spotlight(t, FLATTER_LAND + 0.25)
	await Battle.fight_wait(FLATTER_LAND)
	if not is_instance_valid(t) or not t.alive():
		return
	_change_stage(t, "spa", 2, "flatter", user)
	if t.combat.confuse():
		Vfx.popup(t.head_pos(0.3), "CONFUSED!", Dex.type_color("psychic"), 1.0, "status")
	effect_applied.emit(user, t, "flatter", "confusion", 1)





const SWAGGER_LAND: = 0.45

func _swagger(user: Node, mv: Dictionary) -> void :
	user.play_status_gesture("taunt")
	var t: Node = user.opponent if is_instance_valid(user.opponent) and user.opponent.alive() and user.opponent.side != user.side else null
	if t == null or not t in targets_of(user):
		return
	if t.combat.protect_t > 0.0:
		_protect_block(user, t, mv, t.global_position - user.global_position)
		return
	if not Battle.online_guest and not bool(mv.get("_show", false)):
		var eff: = float(mv.get("accuracy", 100.0)) * accuracy_scale * _acc_mult(acc_stage(user)) / _acc_mult(evasion_stage(t))
		if debug_force_miss or (eff < 100.0 and randf() * 100.0 >= eff):
			_announce_miss(user, t, mv)
			return
	for k in 3:
		var mark = Vfx.emote("anger", t.head_pos(0.05) + Vector3((k - 1) * 0.22 * t.look_height(), 0.0, 0.0), 0.8, 0.9)
		if mark == null:
			break
	await Battle.fight_wait(SWAGGER_LAND)
	if not is_instance_valid(t) or not t.alive():
		return
	_change_stage(t, "atk", 2, "swagger", user)
	Vfx.stat_up_arrows(t)
	if t.combat.confuse():
		Vfx.popup(t.head_pos(0.3), "CONFUSED!", Dex.type_color("psychic"), 1.0, "status")
	effect_applied.emit(user, t, "swagger", "confusion", 1)



const TICKLE_LAND: = 0.8
func _tickle(user: Node, mv: Dictionary) -> void :
	user.play_status_gesture("taunt")
	var t: Node = user.opponent if is_instance_valid(user.opponent) and user.opponent.alive() and user.opponent.side != user.side else null
	if t == null or not t in targets_of(user):
		return
	if t.combat.protect_t > 0.0:
		_protect_block(user, t, mv, t.global_position - user.global_position)
		return
	if not Battle.online_guest and not bool(mv.get("_show", false)):
		var eff: = float(mv.get("accuracy", 100.0)) * accuracy_scale * _acc_mult(acc_stage(user)) / _acc_mult(evasion_stage(t))
		if debug_force_miss or (eff < 100.0 and randf() * 100.0 >= eff):
			_announce_miss(user, t, mv)
			return
	Vfx.style_a_tickle(user, t)
	await Battle.fight_wait(TICKLE_LAND)
	if not is_instance_valid(t) or not t.alive():
		return
	Vfx.popup(t.head_pos(0.3), "ha ha!", Color(1.0, 0.92, 0.62), 1.0, "status")
	for k in ["atk", "def"]:
		_change_stage(t, k, -1, "tickle", user)
	effect_applied.emit(user, t, "tickle", "stat_down", 2)



func _torment(user: Node, mv: Dictionary) -> void :
	user.play_status_gesture("taunt")
	var t: Node = user.opponent if is_instance_valid(user.opponent) and user.opponent.alive() and user.opponent.side != user.side else null
	if t == null or not t in targets_of(user):
		return
	if t.combat.protect_t > 0.0:
		_protect_block(user, t, mv, t.global_position - user.global_position)
		return
	t.combat.torment_t = float(mv.torment)
	if not is_instance_valid(t.combat.torment_fx):
		t.combat.torment_fx = Vfx.torment_cloud(user, t)
	effect_applied.emit(user, t, "torment", "torment", 1)


func _taunt(user: Node, mv: Dictionary) -> void :
	user.play_status_gesture("taunt")
	for t in targets_of(user):
		if t.combat.protect_t > 0.0:
			_protect_block(user, t, mv, t.global_position - user.global_position)
			continue
		t.combat.taunt_by = user
		t.combat.taunt_t = float(mv.taunt)
		t.opponent = user
		Vfx.popup(t.head_pos(0.15), "TAUNTED!", Color("ff8a8a"), 1.0, "status")
		t.play_status_gesture("reaction")
		effect_applied.emit(user, t, String(mv.id), "taunt", 1)




const FEATHER_LAND: = 0.85

func _feather_dance(user: Node, mv: Dictionary, rad: float) -> void :
	var foes: Array = []
	for t in targets_of(user):
		if t.global_position.distance_to(user.global_position) <= rad:
			foes.append(t)
	user.play_status_gesture("feather_dance")
	if foes.is_empty():
		return
	Vfx._ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_feather_dance.gd").new()
	fx.user = user
	fx.foes = foes
	Vfx._sa_root.add_child(fx)
	await Battle.fight_wait(FEATHER_LAND)
	if not is_instance_valid(user):
		return
	for t in foes:
		if not is_instance_valid(t) or not t.alive():
			continue
		if t.combat.protect_t > 0.0:
			_protect_block(user, t, mv, t.global_position - user.global_position)
			continue
		var before: int = t.stages.get(String(mv.stat), 0)
		_change_stage(t, String(mv.stat), int(mv.stages), String(mv.id), user)
		if int(t.stages.get(String(mv.stat), 0)) != before:
			t.play_status_gesture("reaction")




func _smokescreen(user: Node, mv: Dictionary) -> void :
	var cfg: Dictionary = mv.cloud
	for c in get_tree().get_nodes_in_group("smoke_cloud"):
		if is_instance_valid(c) and c.owner_side == user.side:
			c.queue_free()
	var fx: = preload("res://scripts/vfx_smoke_cloud.gd").new()
	Vfx.root().add_child(fx)
	fx.setup(user, cfg)





func _counter_guard(user: Node, mv: Dictionary) -> void :
	var c: Combatant = user.combat
	var guard: = float(mv.get("guard", 1.5))
	var mirror: = String(mv.get("counter_kind", "physical")) == "special"
	c.counter_state = {"fired": false, "dmg": 0, "attacker": null, "kind": "special" if mirror else "physical"}
	c.root_t = maxf(c.root_t, guard)
	var pane: Control = null
	if mirror:
		pane = Vfx.style_a_mirror_coat(user, guard)
	else:
		c.body.squash = Combatant.JUMP_SQUASH
		Vfx.windup_dust(user, c.prepare_gen)
		var bang = Vfx.emote("bang", user.head_pos(0.05), 1.0, 0.9)
		if bang != null:
			var h: float = user.look_height()
			bang.get_parent().remove_child(bang)
			user.add_child(bang)
			bang.position = Vector3(0.0, h + 0.1, 0.0)
	var t: = 0.0
	while t < guard and is_instance_valid(user) and user.alive() and not bool(c.counter_state.get("fired", false)):
		if not mirror:
			c.body.squash = Combatant.JUMP_SQUASH
		await Battle.fight_wait(0.03)
		t += 0.03
	if not is_instance_valid(user):
		return
	var st: Dictionary = c.counter_state
	c.counter_state = {}
	if not user.alive():
		return
	c.root_t = 0.0
	if bool(st.get("fired", false)):
		if mirror:
			await _mirror_strike(user, mv, st, pane)
		else:
			await _counter_strike(user, mv, st)
	else:
		_status_say(user, "FAILED", Color(0.8, 0.8, 0.8))



func _mirror_strike(user: Node, mv: Dictionary, st: Dictionary, pane: Control) -> void :
	var foe = st.attacker
	if not is_instance_valid(foe) or not foe.alive():
		return
	if is_instance_valid(pane):
		pane.reflect(foe)
	Vfx.popup(user.head_pos(0.15), "MIRROR COAT!", Dex.type_color("psychic"), 1.2, "status")
	await Battle.fight_wait(0.28)
	if not is_instance_valid(user) or not is_instance_valid(foe) or not foe.alive():
		return
	var cm: = mv.duplicate(true)
	cm["_counter_damage"] = int(st.dmg) * 2
	cm["kind"] = "aoe_target"
	var to: Vector3 = foe.global_position - user.global_position
	to.y = 0.0
	hit(user, foe, cm, to.normalized() if to.length() > 0.01 else user.aim_dir())


func _counter_strike(user: Node, mv: Dictionary, st: Dictionary) -> void :
	var foe = st.attacker
	if not is_instance_valid(foe) or not foe.alive():
		return
	var cm: = mv.duplicate(true)
	cm["_counter_damage"] = int(st.dmg) * 2
	var to: Vector3 = foe.global_position - user.global_position
	to.y = 0.0
	var dir: Vector3 = to.normalized() if to.length() > 0.01 else user.aim_dir()
	user.facing = dir
	user.opponent = foe
	Vfx.popup(user.head_pos(0.15), "COUNTER!", Dex.type_color("fighting"), 1.2, "status")
	user.combat.hop_to_reach(foe)
	user.start_dash(cm, dir, null)
	while is_instance_valid(user) and user.alive() and not user.combat.dash_over():
		await get_tree().physics_frame



func _anger_marks(user: Node, tier: int) -> void :
	var n: = int(preload("res://scripts/stats/friendship_moves.gd").ANGER_MARKS[clampi(tier, 0, 3)])
	for i in n:
		if not is_instance_valid(user) or not user.alive():
			return
		var mark = Vfx.emote("anger", user.head_pos(0.05), 0.9, 0.3)
		if mark != null:
			var h: float = user.look_height()
			mark.get_parent().remove_child(mark)
			user.add_child(mark)
			mark.position = Vector3(0.12 * h, h + 0.05, 0.0)
		await Battle.fight_wait(0.26)




func _rest(user: Node, mv: Dictionary) -> void :
	if not user.combat.begin_rest(float(mv.get("rest", 3.0))):
		Vfx.popup(user.head_pos(0.15), "But it failed!", Color(0.85, 0.87, 0.95), 1.0, "status")
		return
	effect_applied.emit(user, user, String(mv.id), "rest", 1)



func _protect(user: Node, mv: Dictionary) -> void :
	user.combat.protect_t = float(mv.get("protect", 1.5))
	Vfx.style_a_protect(user, user.combat.protect_t, bool(mv.get("protect_eye", false)))
	effect_applied.emit(user, user, String(mv.id), "protect", 1)




func _protect_block(user: Node, target: Node, mv: Dictionary, dir: Vector3) -> void :
	crash_damage(user, target, mv)
	var away: = Vector3(dir.x, 0.0, dir.z).normalized()
	Vfx.evade_fx("ring", target.global_position + Vector3(0, 0.5 * target.look_height(), 0) + away * -0.25 * target.look_height(), target.look_height())
	Vfx.style_a_protect_flash(target)
	Vfx.popup(target.head_pos(0.15), "Protected!", Color(0.78, 0.94, 1.0), 1.0, "status")
	if String(mv.get("kind", "")) in ["dash", "arc", "multi_arc"] and user.has_method("whiff_stumble"):
		user.whiff_stumble(dir)




func _clones(user: Node, mv: Dictionary) -> void :
	user.combat.clear_decoys()
	var n: = int(mv.get("count", 3))
	var h: float = user.look_height()



	var total: = n + 1
	var gap: = 1.15 * h
	var bow: = 0.2 * h
	var spots: Array = []
	var mid: = float(total - 1) / 2.0
	for k in total:
		var d: = float(k) - mid
		spots.append([d * gap, bow * (d * d)])
	var fwd: Vector3 = user.facing
	if is_instance_valid(user.opponent):
		fwd = user.opponent.global_position - user.global_position
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var right: = fwd.cross(Vector3.UP)
	var reachable: Array = []
	for k in total:
		var w: Vector3 = fwd * float(spots[k][1]) + right * float(spots[k][0])
		if w.length() < 0.05 or user.combat._evade_clear(w.normalized(), w.length()):
			reachable.append(k)
	if reachable.is_empty():
		reachable.append(total / 2)

	var rng: = RandomNumberGenerator.new()
	if Battle.online:
		rng.seed = hash([String(user.species), int(user.combat.cast_n), int(user.side)])
	else:
		rng.randomize()
	var mine: int = reachable[rng.randi() % reachable.size()]
	var w_mine: Vector3 = fwd * float(spots[mine][1]) + right * float(spots[mine][0])
	user.global_position += Vector3(w_mine.x, 0.0, w_mine.z)
	var slot: = 0
	for k in total:
		if k == mine:
			continue
		var d: = Node3D.new()
		d.set_script(preload("res://scripts/decoy.gd"))
		d.owner_body = user
		d.slot = slot
		d.side = float(spots[k][0]) - float(spots[mine][0])
		d.ahead = float(spots[k][1]) - float(spots[mine][1])
		slot += 1
		user.add_child(d)
		user.combat.decoys.append(d)
	var before: int = int(user.stages.get("spe", 0))
	_change_stage(user, "spe", int(mv.get("speed_stages", 2)), String(mv.id))
	user.combat.decoy_speed = int(user.stages.get("spe", 0)) - before
	effect_applied.emit(user, user, String(mv.id), "decoys", n)




func _pick_decoy(target: Node, mv: Dictionary):
	if not is_instance_valid(target) or identified(target) or not (String(mv.kind) in MISSABLE):
		return null
	var live: Array = target.combat.live_decoys()
	if live.is_empty():
		return null
	var pick: = randi() % (live.size() + 1)
	return live[pick] if pick < live.size() else null




func _decoy_hit(user: Node, decoy: Node, mv: Dictionary) -> void :
	var dist: float = user.global_position.distance_to(decoy.ground_pos())
	var reach: = float(mv.get("range", 8.0)) + 1.0
	if String(mv.kind) in ["dash", "arc", "multi_arc", "whip"]:
		reach = maxf(reach, 3.0)
	if dist > reach:
		return
	var delay: = 0.2
	match String(mv.kind):
		"projectile":
			delay = dist / maxf((float(mv.get("speed", 12.0)) * Dex.dist_scale), 1.0)
		"dash":
			delay = minf(dist, float(mv.get("range", 3.0))) / maxf((float(mv.get("speed", 12.0)) * Dex.dist_scale), 1.0)
		"aoe_target":
			delay = float(mv.get("windup", 0.6)) + 0.1
		"orbs":
			delay = flight_time(mv, dist, float(StyleA.params(mv).orbs.get("flight_ms", 260.0)) / 1000.0)
	await Battle.fight_wait(clampf(delay, 0.12, 1.2))
	if is_instance_valid(decoy) and not decoy.popped:
		decoy_popped.emit(decoy.owner_body, decoy.slot)
		decoy.pop()









static func wrap35() -> Dictionary:
	return {"id": "wrap_clash", "name": "Wrap", "type": "normal", "category": "physical", "kind": "clash", 
		"power": preload("res://scripts/bind_hold.gd").WRAP_POWER}






func grip_clash(binder: Node, foe: Node, foe_mv: Dictionary) -> int:
	var wrap: = wrap35()
	if not foe_mv.is_empty() and float(foe_mv.get("power", 0.0)) > 0.0 and type_effectiveness(foe_mv, binder) > 1.0:
		return preload("res://scripts/bind_hold.gd").Grip.FREE
	var theirs: Dictionary = foe_mv.duplicate(true) if not foe_mv.is_empty() else wrap
	theirs.erase("accuracy")
	return preload("res://scripts/bind_hold.gd").verdict(
		expected_damage(binder, foe, wrap), expected_damage(foe, binder, theirs))


func _bind_contact(user: Node, target: Node, mv: Dictionary, dir: Vector3) -> bool:
	if target.combat.protect_t > 0.0:
		_protect_block(user, target, mv, dir)
		return false

	var cur = user.combat.binding
	var same_cast: bool = is_instance_valid(cur) and cur.ranged and not cur.reaching and String(mv.kind) == "whip"\
	and int(cur.move.get("_cast_id", -1)) == int(mv.get("_cast_id", -2))
	if (is_instance_valid(user.combat.binding) and not same_cast) or is_instance_valid(target.combat.binding)\
	or is_instance_valid(user.combat.seismic_throw) or is_instance_valid(target.combat.seismic_throw):
		return false

	var grab: = BodySize.contact(user.combat.body_radius(), target.combat.body_radius()) + 0.1
	if user.global_position.distance_to(target.global_position) > (float(mv.range) if String(mv.kind) == "whip" else grab):
		return false
	var BindHold: = preload("res://scripts/bind_hold.gd")
	if Dex.too_big_to_coil(user, target):
		BindHold.slip_fx(Vfx, target)
		return false
	var foe_mv: Dictionary = mv.get("_foe_move", {})
	var grip: int = grip_clash(user, target, foe_mv)
	if not foe_mv.is_empty():
		_grip_clash_moment(user, target, mv, foe_mv, grip)
	if grip == BindHold.Grip.FREE:
		BindHold.broke_free_fx(Vfx, target, Color("#5fd05a") if String(mv.kind) == "whip" else Color("ffe890"))
		return false
	var hold: = preload("res://scripts/bind_hold.gd").new()
	hold.grip = grip
	hold.setup(user, target, mv, dir)
	(get_tree().current_scene if get_tree().current_scene != null else get_tree().root).add_child(hold)
	user.enter_impact(0.07, "attacker")
	target.enter_impact(0.07, "target")
	var sa: = StyleA.params(mv, user.species)
	sa["knockback"] = 0.0
	target.style_a_hit(dir, 0.07, sa)
	Vfx.style_a_impact(target.global_position, target.look_height(), dir, 1.0, 10, Color(0, 0, 0, 0), true, Color(0, 0, 0, 0), true, -1.0, 
		BodySize.impact_back(target.combat.body_radius(), target.look_height()))
	Vfx.flash_white(target, 0.115)
	Vfx.camera_punch()
	Vfx.shake(0.04 * target.look_height(), 0.24)
	hit_landed.emit(user, target, {"move": mv.id, "damage": 0, "eff": type_effectiveness(mv, target), "capture": true, "cast_id": int(mv.get("_cast_id", 0))})
	return true



func grip_of(user: Node) -> Node:
	if not is_instance_valid(user) or not is_instance_valid(user.combat.binding):
		return null
	var h: Node = user.combat.binding
	return h if h.user == user and not h.reaching and not h.released else null



func grip_action_name(user: Node) -> String:
	var h: = grip_of(user)
	if h == null:
		return ""
	return "Throw" if h.grip == preload("res://scripts/bind_hold.gd").Grip.BLOCKED else "Release"





const HOLD_KINDS: = ["projectile", "homing", "stream", "aoe_target", "zone", "orbs", "debuff_aoe", "self_buff"]
const CONTACT_KINDS: = ["dash", "arc", "multi_arc"]
func usable_while_holding(user: Node, mv: Dictionary) -> bool:
	var h: = grip_of(user)
	if h == null:
		return true
	if not h.ranged:
		return String(mv.get("kind", "")) in CONTACT_KINDS and float(mv.get("power", 0.0)) > 0.0
	return String(mv.get("kind", "")) in HOLD_KINDS and not bool(mv.get("blink", false))\
	and not bool(mv.get("spore_flight", false)) and String(mv.get("id", "")) not in ["vine_whip"]



func grip_action(user: Node, h: Node, feedback: bool) -> bool:
	if h.grip == preload("res://scripts/bind_hold.gd").Grip.BLOCKED:
		return h.throw()
	h.release(true)
	if feedback:
		Vfx.popup(user.head_pos(0.9), "Released", Color(0.85, 0.95, 0.85), 0.9, "status")
	return true




func _grip_hit_fx(foe: Node, binder: Node, mv: Dictionary, dir: Vector3, crit: bool) -> void :
	var hold: Node = foe.combat.binding
	var h: float = foe.look_height()
	var back: = - dir
	Vfx.style_a_impact(foe.global_position, h, back, 1.3 if crit else 1.0, 8, Color(0, 0, 0, 0), true, Color(0, 0, 0, 0), true, -1.0, 
		BodySize.impact_back(foe.combat.body_radius(), h))
	Vfx.shake(0.03 * h, 0.16)
	if is_instance_valid(hold) and hold.has_method("jolt"):
		hold.jolt()






func _grip_clash_moment(user: Node, target: Node, mv: Dictionary, foe_mv: Dictionary, grip: int) -> void :
	var ProjectileClash: = preload("res://scripts/projectile_clash.gd")
	var lock: = 0.32 if grip == preload("res://scripts/bind_hold.gd").Grip.SLOWED else 0.2
	var h: float = target.look_height()
	var at: Vector3 = target.global_position + Vector3.UP * h * 0.5
	var fx: Control = Vfx.style_a_clash(at, h, Dex.type_color(String(mv.get("type", "normal"))), 
		Dex.type_color(String(foe_mv.get("type", "normal"))), target.ground_y())
	if fx != null:
		fx.lock()
	user.enter_impact(lock, "attacker")
	target.enter_impact(lock, "target")
	var t: = 0.0
	var n: = 0
	while t < lock:
		await get_tree().physics_frame
		if not (is_instance_valid(user) and is_instance_valid(target) and user.alive() and target.alive()):
			if is_instance_valid(fx):
				fx.queue_free()
			return
		t += get_physics_process_delta_time() * Battle.fight_speed()
		n += 1
		if n % 6 == 0:
			Vfx.shake((0.008 + 0.012 * t / lock) * h)
	ProjectileClash._blow(fx, Vfx, at, h, 0.9, 2.6, 0.2, "", Color.WHITE)


func _bind_reach(user: Node, mv: Dictionary, dir: Vector3, miss: Node) -> void :


	var cands: Array = whip_victims(user, mv, dir, float(mv.range), 0.0, null)
	if cands.is_empty() and is_instance_valid(user.opponent):
		cands = [user.opponent]
	var lead: Control = null
	var root: Node = get_tree().current_scene if get_tree().current_scene != null else get_tree().root
	for t in cands:
		var to: Vector3 = t.global_position - user.global_position
		to.y = 0.0
		var hold: = preload("res://scripts/bind_hold.gd").new()
		hold.setup_reach(user, t, mv, to.normalized() if to.length() > 0.01 else dir, miss if miss == t else null, lead)
		root.add_child(hold)
		if lead == null:
			lead = hold
	while is_instance_valid(lead) and lead.reaching:
		await get_tree().physics_frame



func _disable(user: Node, mv: Dictionary) -> void :
	var target: Node = user.opponent if is_instance_valid(user.opponent) else null
	if target == null or not target in targets_of(user) or target.global_position.distance_to(user.global_position) > float(mv.range):
		_status_say(user, "BUT IT FAILED!", Color("c4bbd5"))
		return
	var last: = String(target.combat.cast_move.get("id", ""))
	if not is_instance_valid(user) or not user.alive() or user.recalling or not is_instance_valid(target) or not target.alive() or target.recalling or not Battle.in_battle:
		return
	if Battle.online_guest or bool(mv.get("_show", false)):
		return
	if target.combat.protect_t > 0.0:
		_protect_block(user, target, mv, target.global_position - user.global_position)
		return
	var accuracy: = float(mv.accuracy) * accuracy_scale * _acc_mult(acc_stage(user)) / _acc_mult(evasion_stage(target))
	if last == "" or last == "struggle" or Dex.move(last).is_empty() or target.combat.disable_t > 0.0 or debug_force_miss or randf() * 100.0 >= accuracy:
		_status_say(target, "BUT IT FAILED!", Color("c4bbd5"))
		return
	target.combat.disable_t = float(mv.disable)
	target.combat.disable_move = last
	target.combat.disable_fx = Vfx.disable_seal(target)
	target.play_status_gesture("reaction")
	_status_say(target, "%s DISABLED" % String(Dex.move(last).name).to_upper(), Color("e3cbff"))
	effect_applied.emit(user, target, "disable", "disable_" + last, 1)
	hit_landed.emit(user, target, {"move": "disable", "damage": 0, "result": "DISABLED", "cast_id": int(mv.get("_cast_id", 0))})



func _mean_look(user: Node, mv: Dictionary) -> void :
	var target: Node = user.opponent if is_instance_valid(user.opponent) else null
	if target == null or not target in targets_of(user) or target.global_position.distance_to(user.global_position) > float(mv.range):
		_status_say(user, "BUT IT FAILED!", Color("c4bbd5"))
		return
	if target.combat.protect_t > 0.0:
		_protect_block(user, target, mv, target.global_position - user.global_position)
		return
	if target.combat.mean_look_active():
		_status_say(target, "BUT IT FAILED!", Color("c4bbd5"))
		return
	if Battle.online_guest or bool(mv.get("_show", false)):
		Vfx.status_move_fx(target, "mean_look")
		return
	target.combat.mean_look_t = float(mv.mean_look)
	target.combat.mean_look_source = user
	target.combat.mean_look_fx = Vfx.mean_look_eye(target, String(mv.get("mean_look_art", "eye")))
	target.play_status_gesture("reaction")
	effect_applied.emit(user, target, "mean_look", "escape_lock", 1)
	hit_landed.emit(user, target, {"move": "mean_look", "damage": 0, "result": "TRAPPED", "cast_id": int(mv.get("_cast_id", 0))})




func _sleep_talk(user: Node) -> void :
	var pool: Array = []
	for id in user.combat.moves:
		var sid: = String(id)
		var m: = Dex.move(sid)
		if m.is_empty() or sid in ["sleep_talk", "snore", "mimic", "metronome", "sky_attack"] or bool(m.get("asleep_only", false)):
			continue
		pool.append(sid)
	if pool.is_empty():
		_status_say(user, "BUT IT FAILED!", Color("c4d5cc"))
		return
	var picked: String = pool.pick_random()
	var chosen: = resolve_dynamic(user, Dex.move_for(picked, String(user.species))).duplicate(true)
	_status_say(user, "Sleep Talk: %s!" % String(chosen.name), Color("b9c7ff"))
	effect_applied.emit(user, user, "sleep_talk", "called_" + picked, 1)
	user.combat.sleep_act_t = maxf(user.combat.sleep_act_t, SLEEP_ACT)
	await _execute(user, chosen)




func terrain_type(user: Node) -> String:
	if user.combat.surface() != Water.Surface.GROUND:
		return "water"
	if "rock" in Battle.active_fields(user.global_position) or Game._in_cave(user):
		return "rock"
	if "tall_grass" in Battle.active_fields(user.global_position):
		return "grass"
	return "normal"


func _camouflage(user: Node, mv: Dictionary) -> void :
	var t: = terrain_type(user)
	user.combat.types = [t]
	Vfx.style_a_camouflage(user, Dex.type_color(t))
	Vfx.popup(user.head_pos(0.2), "TYPE: %s" % t.to_upper(), Dex.type_color(t).lightened(0.3), 1.0, "status")
	effect_applied.emit(user, user, "camouflage", t, 1)




func _refresh(user: Node, mv: Dictionary) -> void :
	if String(user.status) not in ["poison", "burn", "paralysis"]:
		_status_say(user, "BUT IT FAILED!", Color("c4d5cc"))
		return
	Vfx.style_a_refresh(user, user.look_height())
	user.play_status_gesture("reaction")
	await Battle.fight_wait(0.55)
	if not is_instance_valid(user) or not user.alive() or not Battle.in_battle or String(user.status) not in ["poison", "burn", "paralysis"]:
		return
	user.clear_status()
	if user.get("mon") != null and user.mon != null:
		user.mon.status = ""
	Vfx.popup(user.head_pos(0.15), "CURED!", Color("c8e8af"), 1.0, "status")
	effect_applied.emit(user, user, "refresh", "cure_status", 1)



func _aromatherapy(user: Node, mv: Dictionary) -> void :
	user.play_status_gesture("stockpile")
	var fx: = Vfx.style_a_spore_bomb(user, "cure")
	await Battle.fight_wait(fx.FULL)
	if not is_instance_valid(user) or not user.alive() or user.recalling or not Battle.in_battle or not is_instance_valid(fx) or Battle.online_guest or bool(mv.get("_show", false)):
		return
	var cured: = false
	for target in get_tree().get_nodes_in_group("combatant"):
		if not is_instance_valid(target) or target.side != user.side or not target.alive() or target.recalling:
			continue
		if String(target.status) in ["poison", "burn", "paralysis", "sleep", "freeze"]:
			target.clear_status()
			Vfx.popup(target.head_pos(0.15), "CURED!", Color("c8e8af"), 1.0, "status")
			effect_applied.emit(user, target, "aromatherapy", "cure_status", 1)
			hit_landed.emit(user, target, {"move": "aromatherapy", "damage": 0, "result": "CURED", "cast_id": int(mv.get("_cast_id", 0))})
			cured = true
	var party: Array = Game.party if user.side == 0 else Battle.trainer_battle.get("mons", [])
	for mon in party:
		if mon != null and String(mon.status) in ["poison", "burn", "paralysis", "sleep", "freeze"]:
			mon.status = ""
			cured = true
	if user.side == 0:
		Game.party_changed.emit()
	if not cured:
		_status_say(user, "BUT IT FAILED!", Color("b9c8b0"))




func _psych_up(user: Node, mv: Dictionary) -> void :
	var target: Node = user.opponent if is_instance_valid(user.opponent) else null
	if target == null or target not in targets_of(user) or target.global_position.distance_to(user.global_position) > float(mv.range):
		_status_say(user, "BUT IT FAILED!", Color("c4d5cc"))
		return
	var any: = false
	for k in user.stages:
		if int(target.stages.get(k, 0)) != 0:
			any = true
	if not any:
		_status_say(user, "BUT IT FAILED!", Color("c4d5cc"))
		return
	Vfx.timed_aura(user, "_psychic_light", 1.2)
	Vfx.timed_aura(target, "_psychic_light", 1.2)
	await Battle.fight_wait(0.6)
	if not is_instance_valid(user) or not user.alive() or not is_instance_valid(target) or not target.alive() or not Battle.in_battle:
		return
	for k in user.stages.keys():
		var delta: int = int(target.stages.get(k, 0)) - int(user.stages.get(k, 0))
		if delta != 0:
			_change_stage(user, String(k), delta, "psych_up")
	effect_applied.emit(user, target, "psych_up", "copied", 1)




func _role_play(user: Node, mv: Dictionary) -> void :
	var target: Node = user.opponent if is_instance_valid(user.opponent) else null
	if target == null or target not in targets_of(user) or target.global_position.distance_to(user.global_position) > float(mv.range)\
	or user.mon == null or target.mon == null or String(target.mon.ability) == "" or String(target.mon.ability) == String(user.mon.ability):
		_status_say(user, "BUT IT FAILED!", Color("c4d5cc"))
		return
	if target.combat.protect_t > 0.0:
		_protect_block(user, target, mv, target.global_position - user.global_position)
		return
	var copied: = String(target.mon.ability)
	Vfx.style_a_role_play(user, target, String(target.mon.ability_name))
	await Battle.fight_wait(0.95)
	if not is_instance_valid(user) or not user.alive() or user.mon == null or not Battle.in_battle:
		return
	user.mon.ability_override = copied
	effect_applied.emit(user, target, "role_play", "copied_" + copied, 1)



func _kinesis(user: Node, mv: Dictionary) -> void :
	var target: Node = user.opponent if is_instance_valid(user.opponent) else null
	var reach: = float(mv.get("range", mv.get("radius", 6.0)))
	if target == null or target not in targets_of(user) or target.global_position.distance_to(user.global_position) > reach:
		_status_say(user, "BUT IT FAILED!", Color("c4d5cc"))
		return
	Vfx.style_a_kinesis(user, target)
	await Battle.fight_wait(1.05)
	if not is_instance_valid(user) or not user.alive() or not is_instance_valid(target) or not target.alive() or not Battle.in_battle or Battle.online_guest:
		return
	if target.combat.protect_t > 0.0:
		_protect_block(user, target, mv, target.global_position - user.global_position)
		return
	var accuracy: = float(mv.get("accuracy", 100.0)) * accuracy_scale * _acc_mult(acc_stage(user))
	if debug_force_miss or randf() * 100.0 >= accuracy:
		_announce_miss(user, target, mv)
		return
	target.play_status_gesture("reaction")
	_change_stage(target, "acc", int(mv.get("stages", -1)), "kinesis", user)



func _destiny_bond(user: Node) -> void :
	var foe: Node = user.opponent if is_instance_valid(user.opponent) else null
	if foe == null or user.combat.destiny_bond:
		_status_say(user, "BUT IT FAILED!", Color("c4d5cc"))
		return
	user.combat.destiny_bond = true
	user.combat.bond_fx = Vfx.style_a_chain(user, foe)
	user.play_status_gesture("reaction")
	_status_say(user, "DESTINY BOND!", Color("b68cde"))
	effect_applied.emit(user, foe, "destiny_bond", "bond", 1)



func _flourish_buff(user: Node, mv: Dictionary) -> void :
	var id: = String(mv.id)
	user.play_status_gesture(id)
	if id == "amnesia":
		Vfx.style_a_amnesia(user)
		await Battle.fight_wait(0.8)
	else:
		Vfx.style_a_dragon_dance(user)
		await Battle.fight_wait(1.5)
	if not is_instance_valid(user) or not user.alive():
		return
	for k in mv.stats:
		_change_stage(user, String(k), int(mv.stats[k]), id)



const NIGHTMARE_TICK: = 2.0
func _nightmare(user: Node, mv: Dictionary) -> void :
	var target: Node = user.opponent if is_instance_valid(user.opponent) else null
	if target == null or target not in targets_of(user) or target.global_position.distance_to(user.global_position) > float(mv.range)\
	or target.combat.status != "sleep" or target.combat.nightmare:
		_status_say(user, "BUT IT FAILED!", Color("c4d5cc"))
		return
	if target.combat.protect_t > 0.0:
		_protect_block(user, target, mv, target.global_position - user.global_position)
		return
	target.combat.nightmare = true
	var fx: = Vfx.style_a_nightmare(target)
	effect_applied.emit(user, target, "nightmare", "nightmare", 1)
	while is_instance_valid(target) and target.alive() and target.combat.status == "sleep" and Battle.in_battle and not target.recalling:
		await Battle.fight_wait(NIGHTMARE_TICK)
		if not is_instance_valid(target) or not target.alive() or target.combat.status != "sleep" or not Battle.in_battle:
			break
		var lost: int = maxi(1, int(target.max_hp / 4))
		if is_instance_valid(fx):
			fx.pulse()
		Vfx.popup(target.head_pos(0.5), "-%d" % lost, Color("c79bff"))
		target.take_damage(lost, Vector3.ZERO, 0.0, {"source": user, "move": "nightmare", "kind": "nightmare"})
	if is_instance_valid(target):
		target.combat.nightmare = false




const LOCK_SECONDS: = 6.0
func is_locked(user: Node, target: Node) -> bool:
	return is_instance_valid(user) and is_instance_valid(target) and user.combat.lock_t > 0.0 and user.combat.lock_target == target


func _mind_reader(user: Node, mv: Dictionary) -> void :
	var target: Node = user.opponent if is_instance_valid(user.opponent) else null
	if target == null or target not in targets_of(user) or target.global_position.distance_to(user.global_position) > float(mv.range):
		_status_say(user, "BUT IT FAILED!", Color("c4d5cc"))
		return
	if target.combat.protect_t > 0.0:
		_protect_block(user, target, mv, target.global_position - user.global_position)
		return
	Vfx.timed_aura(user, "_psychic_light", 1.2)
	Vfx.timed_aura(target, "_psychic_light", 1.2)
	user.combat.lock_target = target
	user.combat.lock_t = LOCK_SECONDS
	target.combat.root_t = maxf(target.combat.root_t, LOCK_SECONDS)
	Vfx.style_a_lockon(user, target)
	_status_say(target, "LOCKED ON!", Color("ff8a7a"))
	effect_applied.emit(user, target, "mind_reader", "locked", 1)
	await Battle.fight_wait(0.5)




const MEMENTO_FLIGHT: = 1.4
const SPITE_PP: = 10.0
const NIGHT_SHADE_TELL: = 0.6



const MIST_SECONDS: = 10.0


func _mist(user: Node, mv: Dictionary) -> void :
	var side: Array = []
	for b in get_tree().get_nodes_in_group("combatant"):
		if is_instance_valid(b) and b.alive() and b.side == user.side:
			b.combat.mist_t = MIST_SECONDS
			side.append(b)
	Vfx.style_a_mist(side)
	Vfx.popup(user.head_pos(0.5), "MIST!", Color("e8f6ff"), 1.2, "status")
	effect_applied.emit(user, user, "mist", "side", side.size())



func _conversion(user: Node, mv: Dictionary) -> void :
	var options: Array = []
	for id in user.combat.moves:
		if id == "conversion" or Dex.move(String(id)).is_empty():
			continue
		var t: = String(Dex.move(String(id)).get("type", ""))
		if t != "" and t not in user.types and t not in options:
			options.append(t)
	if options.is_empty():
		_status_say(user, "BUT IT FAILED!", Color("c4d5cc"))
		return
	_become_type(user, String(options.pick_random()), "conversion")



func _conversion_2(user: Node, mv: Dictionary) -> void :
	var last: = String(user.combat.last_hit_type)
	var options: Array = []
	if last != "":
		for t in Dex.all_types():
			if t not in user.types and Dex.effectiveness(last, [t]) < 1.0:
				options.append(t)
	if options.is_empty():
		_status_say(user, "BUT IT FAILED!", Color("c4d5cc"))
		return
	_become_type(user, String(options.pick_random()), "conversion_2")


func _become_type(user: Node, t: String, id: String) -> void :
	user.combat.types = [t]
	Vfx.style_a_camouflage(user, Dex.type_color(t))
	Vfx.popup(user.head_pos(0.2), "TYPE: %s" % t.to_upper(), Dex.type_color(t).lightened(0.3), 1.0, "status")
	effect_applied.emit(user, user, id, t, 1)




func _perish_song(user: Node, mv: Dictionary) -> void :
	var doomed: Array = []
	for b in get_tree().get_nodes_in_group("combatant"):
		if is_instance_valid(b) and b.alive() and b.combat.perish_n <= 0 and b.get("mon") != null:
			doomed.append(b)
	if doomed.is_empty():
		_status_say(user, "BUT IT FAILED!", Color("c4d5cc"))
		return

	for b in doomed:
		Vfx.sing_notes(b)
	await Battle.fight_wait(0.6)
	if not is_instance_valid(user) or not user.alive() or not Battle.in_battle or Battle.online_guest or bool(mv.get("_show", false)):
		return
	doomed = doomed.filter( func(b): return is_instance_valid(b) and b.alive() and b.combat.perish_n <= 0)
	for b in doomed:
		b.combat.perish_n = 3
		b.combat.perish_t = Combatant.PERISH_TICK
	Vfx.style_a_perish(user, doomed)
	Vfx.popup(user.head_pos(0.5), "PERISH SONG!", Color("d8b4fe"), 1.2, "status")
	effect_applied.emit(user, user, "perish_song", "doomed", doomed.size())




const BATON_KEYS: = ["stages", "crit_stage", "confusion_t", "perish_n", "perish_t"]


func baton_state(user: Node) -> Dictionary:
	var out: = {}
	for k in BATON_KEYS:
		var v = user.combat.get(k)
		out[k] = v.duplicate() if v is Dictionary else v
	return out


func baton_apply(body: Node, state: Dictionary) -> void :
	for k in BATON_KEYS:
		var v = state.get(k)
		if v is Dictionary:
			body.combat.get(k).merge(v, true)
		elif v != null:
			body.combat.set(k, v)


func _baton_pass(user: Node, mv: Dictionary) -> void :
	if not Battle.can_force_switch(user):
		_status_say(user, "BUT IT FAILED!", Color("c4d5cc"))
		return
	var state: = baton_state(user)
	Vfx.popup(user.head_pos(0.5), "BATON PASS!", Color("ffe9a8"), 1.2, "status")
	await Battle.fight_wait(0.3)
	if not is_instance_valid(user) or not Battle.can_force_switch(user):
		return
	var next: Node = null
	if user == Battle.partner:
		var c: Array = Battle._party_switch_candidates()
		await Battle._switch_fighter(int(c[0]), true)
		next = Battle.partner
	else:
		var t: Array = Battle._trainer_switch_candidates()
		Battle._foe_switching = true
		await Battle._send_trainer_mon(int(t[0]))
		Battle._foe_switching = false
		next = Battle.wild
	if is_instance_valid(next):
		baton_apply(next, state)
		Vfx.popup(next.head_pos(0.5), "PASSED ON!", Color("ffe9a8"), 1.0, "status")
		effect_applied.emit(user, next, "baton_pass", "passed", 1)




func _recycle(user: Node, mv: Dictionary) -> void :
	var item: = String(user.combat.consumed_item)
	if user.get("mon") == null or user.mon == null or item == "" or String(user.mon.held) != "":
		_status_say(user, "BUT IT FAILED!", Color("c4d5cc"))
		return
	Vfx.style_a_recycle(user)
	await Battle.fight_wait(0.9)
	if not is_instance_valid(user) or not user.alive() or not Battle.in_battle or String(user.mon.held) != "":
		return
	user.mon.held = item
	user.combat.consumed_item = ""
	Vfx.popup(user.head_pos(0.5), ItemsData.item_name(item), Color("b8f0a8"), 1.0, "heal")
	effect_applied.emit(user, user, "recycle", "item", 1)



func _fake_tears(user: Node, mv: Dictionary) -> void :
	var target: Node = user.opponent if is_instance_valid(user.opponent) else null
	if target == null or target not in targets_of(user) or target.global_position.distance_to(user.global_position) > float(mv.range):
		_status_say(user, "BUT IT FAILED!", Color("c4d5cc"))
		return
	if target.combat.protect_t > 0.0:
		_protect_block(user, target, mv, target.global_position - user.global_position)
		return
	Vfx.style_a_tears(user, target)
	await Battle.fight_wait(0.75)
	if not is_instance_valid(user) or not is_instance_valid(target) or not target.alive() or not Battle.in_battle or Battle.online_guest:
		return
	if target.combat.protect_t > 0.0:
		_protect_block(user, target, mv, target.global_position - user.global_position)
		return
	_change_stage(target, "spd", -2, "fake_tears", user)
	effect_applied.emit(user, target, "fake_tears", "spd", -2)



func _spikes(user: Node, mv: Dictionary) -> void :
	var target: Node = user.opponent if is_instance_valid(user.opponent) else null
	if target == null or target not in targets_of(user) or target.global_position.distance_to(user.global_position) > float(mv.range):
		_status_say(user, "BUT IT FAILED!", Color("c4d5cc"))
		return
	var centre: Vector3 = target.global_position
	centre.y = target.ground_y() if target.has_method("ground_y") else centre.y
	var field: Node3D = null
	for f in get_tree().get_nodes_in_group("spikes_field"):
		if is_instance_valid(f) and f.side == user.side and Vector2(f.global_position.x - centre.x, f.global_position.z - centre.z).length() < 3.0:
			field = f
			break
	if field == null:
		field = preload("res://scripts/spikes_field.gd").new()
		field.side = user.side
		(get_tree().current_scene if get_tree().current_scene != null else get_tree().root).add_child(field)
		field.global_position = centre
	field.add_layer()
	effect_applied.emit(user, target, "spikes", "layers", int(field.layers))



func _spite(user: Node, mv: Dictionary) -> void :
	var target: Node = user.opponent if is_instance_valid(user.opponent) else null
	if target == null or target not in targets_of(user) or target.global_position.distance_to(user.global_position) > float(mv.range):
		_status_say(user, "BUT IT FAILED!", Color("c4d5cc"))
		return
	if target.combat.protect_t > 0.0:
		_protect_block(user, target, mv, target.global_position - user.global_position)
		return
	Vfx.status_move_fx(target, "mean_look")
	await Battle.fight_wait(0.7)
	if not is_instance_valid(target) or not target.alive() or not Battle.in_battle or Battle.online_guest:
		return
	var c = target.combat
	var lost: = minf(SPITE_PP, c.pp_max)
	c.pp_max -= lost
	c.stamina = minf(c.stamina, c.pp_max)
	if target.get("mon") != null and target.mon != null:
		target.mon.pp = c.pp_max
	Vfx.popup(target.head_pos(0.6), "-%d PP" % int(lost), Color("d8b4fe"), 1.0, "status")
	effect_applied.emit(user, target, "spite", "pp", int(lost))




func _night_shade(user: Node, mv: Dictionary) -> void :
	var target: Node = user.opponent if is_instance_valid(user.opponent) else null
	if target == null or target not in targets_of(user) or target.global_position.distance_to(user.global_position) > float(mv.range):
		_status_say(user, "BUT IT FAILED!", Color("c4d5cc"))
		return
	Vfx.timed_aura(user, "_psychic_light", NIGHT_SHADE_TELL + 0.2)
	Vfx.timed_aura(target, "_psychic_light", NIGHT_SHADE_TELL + 0.7)
	Vfx.style_a_night_shade(user, target, NIGHT_SHADE_TELL)
	await Battle.fight_wait(NIGHT_SHADE_TELL + 0.12)
	if not is_instance_valid(user) or not is_instance_valid(target) or not target.alive() or not Battle.in_battle or Battle.online_guest:
		return
	var hmv: = mv.duplicate(true)
	hmv["kind"] = "aoe_target"
	var dir: Vector3 = target.global_position - user.global_position
	dir.y = 0.0
	hit(user, target, hmv, dir.normalized() if dir.length() > 0.05 else Vector3.RIGHT)


func _memento(user: Node, mv: Dictionary) -> void :
	var target: Node = user.opponent if is_instance_valid(user.opponent) else null
	if target == null or target not in targets_of(user) or target.global_position.distance_to(user.global_position) > float(mv.range):
		_status_say(user, "BUT IT FAILED!", Color("c4d5cc"))
		return
	Vfx.style_a_memento(user, target)
	await Battle.fight_wait(0.5)
	if is_instance_valid(user):
		user.play_status_gesture("melt")
	await Battle.fight_wait(MEMENTO_FLIGHT - 0.5)
	if not is_instance_valid(user) or not is_instance_valid(target) or not target.alive() or not Battle.in_battle or Battle.online_guest:
		if is_instance_valid(user):
			user.cancel_status_gesture()
		return
	if target.combat.protect_t > 0.0:
		user.cancel_status_gesture()
		_protect_block(user, target, mv, target.global_position - user.global_position)
		return
	if target.has_method("is_evading") and target.is_evading():
		user.cancel_status_gesture()
		dodge_tell(target)
		return
	_change_stage(target, "atk", -2, "memento", user)
	_change_stage(target, "spa", -2, "memento", user)
	effect_applied.emit(user, target, "memento", "drained", 2)
	user.combat.endure_t = 0.0
	user.take_damage(user.hp, Vector3.ZERO, 0.0, {"kind": "memento"})



const FUTURE_DELAY: = 2.2
func _future_sight(user: Node, mv: Dictionary) -> void :
	var target: Node = user.opponent if is_instance_valid(user.opponent) else null
	if target == null or target not in targets_of(user) or target.global_position.distance_to(user.global_position) > float(mv.range):
		_status_say(user, "BUT IT FAILED!", Color("c4d5cc"))
		return
	Vfx.timed_aura(user, "_psychic_light", 1.5)
	Vfx.style_a_future_sight(user, target, FUTURE_DELAY)
	await Battle.fight_wait(FUTURE_DELAY)
	if not is_instance_valid(user) or not is_instance_valid(target) or not target.alive() or not Battle.in_battle or Battle.online_guest:
		return
	var hmv: = mv.duplicate(true)
	hmv["kind"] = "aoe_target"
	var dir: Vector3 = target.global_position - user.global_position
	dir.y = 0.0
	hit(user, target, hmv, dir.normalized() if dir.length() > 0.05 else Vector3.RIGHT)



func _trick(user: Node, mv: Dictionary) -> void :
	var target: Node = user.opponent if is_instance_valid(user.opponent) else null
	if target == null or target not in targets_of(user) or target.global_position.distance_to(user.global_position) > float(mv.range)\
	or user.mon == null or target.mon == null:
		_status_say(user, "BUT IT FAILED!", Color("c4d5cc"))
		return
	var mine: = String(user.mon.held)
	var theirs: = String(target.mon.held)
	if mine == "" and theirs == "":
		_status_say(user, "BUT IT FAILED!", Color("c4d5cc"))
		return
	if target.combat.protect_t > 0.0:
		_protect_block(user, target, mv, target.global_position - user.global_position)
		return
	Vfx.style_a_trick(user, target, mine != "", theirs != "")
	await Battle.fight_wait(1.4)
	if not is_instance_valid(user) or not is_instance_valid(target) or not Battle.in_battle:
		return
	user.mon.held = theirs
	target.mon.held = mine
	_status_say(user, "TRICK!", Color("d8b4fe"))
	effect_applied.emit(user, target, "trick", "swapped", 1)



func _foresight(user: Node, mv: Dictionary) -> void :
	var target: Node = user.opponent if is_instance_valid(user.opponent) else null
	if target == null or not target in targets_of(user) or target.global_position.distance_to(user.global_position) > float(mv.range):
		_status_say(user, "BUT IT FAILED!", Color("c4d5cc"))
		return
	var fx: = Vfx.foresight_scan(user, target, String(mv.id) == "odor_sleuth")
	await Battle.fight_wait(0.5)
	if not is_instance_valid(user) or not user.alive() or user.recalling or not is_instance_valid(target) or not target.alive() or target.recalling or not Battle.in_battle:
		return
	if target not in targets_of(user) or target.global_position.distance_to(user.global_position) > float(mv.range):
		return
	if Battle.online_guest or bool(mv.get("_show", false)):
		return
	if target.combat.protect_t > 0.0:
		_protect_block(user, target, mv, target.global_position - user.global_position)
		return
	var accuracy: = float(mv.accuracy) * accuracy_scale * _acc_mult(acc_stage(user))
	if debug_force_miss or randf() * 100.0 >= accuracy:
		_announce_miss(user, target, mv)
		return
	target.combat.foresight = true
	fx.landed = true
	target.play_status_gesture("reaction")
	_status_say(target, "IDENTIFIED!", Color("e7dfaa"))
	effect_applied.emit(user, target, String(mv.id), "identified", 1)
	hit_landed.emit(user, target, {"move": String(mv.id), "damage": 0, "result": "IDENTIFIED", "cast_id": int(mv.get("_cast_id", 0))})
