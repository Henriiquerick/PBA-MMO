class_name Creature
extends CharacterBody3D



signal fainted(creature: Creature)

signal damage_applied(amount: int, details: Dictionary)
signal healing_applied(amount: int, details: Dictionary)

enum Behaviour{PASSIVE, FLEE, AGGRESSIVE}


enum Mode{WANDER, BATTLE_AI, PLAYER, FAINTED, IDLE, FOLLOW, DUMMY, REMOTE, PUPPET}

const FIGHT_MODES: = [Mode.BATTLE_AI, Mode.PLAYER, Mode.DUMMY, Mode.REMOTE, Mode.PUPPET]







enum Act{NONE, COME, ORBIT, NAP, PLAY, SIT, ASK, REST, CHAT, FETCH}


const ROLE_COLORS: = {"auto": Color(0.9, 0.9, 0.9), "brawler": Color(1.0, 0.45, 0.35), 
	"caster": Color(0.45, 0.7, 1.0), "flyer": Color(0.5, 0.95, 0.6)}

const Dex: = preload("res://scripts/dex.gd")
const StatCalc: = preload("res://scripts/stats/stat_calc.gd")
const DashRun: = preload("res://scripts/combat/dash_run.gd")
const PokemonSprites: = preload("res://scripts/pokemon_sprites.gd")
const MonScript: = preload("res://scripts/stats/mon.gd")
const Temper: = preload("res://scripts/wild_temperament.gd")
const WildActs: = preload("res://scripts/wild_acts.gd")
const WildPoi: = preload("res://scripts/wild_poi.gd")
const WildFriendScript: = preload("res://scripts/wild_friend.gd")
const WildFriendBarScript: = preload("res://scripts/wild_friend_bar.gd")
const WildNameplateScript: = preload("res://scripts/ui/wild_nameplate.gd")
const WildWoundedScript: = preload("res://scripts/wild_wounded.gd")
const WildWoundedFxScript: = preload("res://scripts/wild_wounded_fx.gd")
const WildMark: = preload("res://scripts/wild_mark.gd")
const PmdFx: = preload("res://scripts/vfx_pmd.gd")
const Flail: = preload("res://scripts/flail.gd")
const BodySize: = preload("res://scripts/combat/body_size.gd")
const GRAVITY: = 20.0
const TRAMPOLINE_MIN_FALL: = 2.5

const SQUASH_RECOVER: = 2.6




const BOB_HOVER: = 0.11
const BOB_FLY: = 0.16
const BOB_HOVER_SPEED: = 3.6
const BOB_FLY_SPEED: = 4.6


const PP_REGEN: = 0.1


const PMD_FAINT_TIME: = 0.3
const PMD_FAINT_SCALE: = Vector3(1.15, 0.55, 1.15)
const PMD_FAINT_TINT: = Color(0.55, 0.55, 0.55)
const HOP_TAKEOFF_HOLD: = 0.06
const HOP_LAND_HOLD: = 0.08

@export var species: = "Critter"

@export var sprite_texture: Texture2D

@export var card_texture: Texture2D
@export var level: = 3
@export var behaviour: Behaviour = Behaviour.PASSIVE
@export var move_speed: = 2.5


@export var wander_radius: = 3.0

@export var trainer_owned: = false
@export var owner_name: = ""
@export var talk_lines: PackedStringArray = PackedStringArray()



@export var requires_flag: = ""

var is_wild: = true

var static_uid: = ""

var static_arena_center: = Vector3.INF
var static_arena_size: = Vector2.ZERO

var static_arena_lead: = Vector3.INF

var static_wide_camera: = false

var boss_adds: Array = []
var boss_ai_tier: = ""



var mon: RefCounted
var max_hp: = 0
var hp: = 0
var mode: Mode = Mode.WANDER:
	set(value):
		if mode == Mode.FAINTED and value != Mode.FAINTED:
			_pmd_faint_reset()
		if value != Mode.WANDER:
			_amb_end()
			_asleep = false
		if value in FIGHT_MODES and is_inside_tree():
			PokemonSprites.want_full(look_species(), is_shiny())
		mode = value
		_refresh_draw_mode()
var facing: = Vector3(0, 0, 1)
var peace_timer: = 0.0
const TEMPER_MAX: = 8.0
const TEMPER_BORED: = 25.0
var _temper_t: = 0.0
var _bored_t: = 0.0



var combat: Combatant

var immortal: = false

var recalling: = false

var hp_floor: = 0

var evolving: = false


var opponent: Creature:
	get:
		return combat.opponent
	set(value):
		combat.opponent = value
var types: Array:
	get:
		return combat.types
	set(value):
		combat.types = value
var stats: Dictionary:
	get:
		return combat.stats
	set(value):
		combat.stats = value
var stages: Dictionary:
	get:
		return combat.stages
	set(value):
		combat.stages = value
var moves: Array:
	get:
		return combat.moves
	set(value):
		combat.moves = value
var move_cd: Dictionary:
	get:
		return combat.move_cd
	set(value):
		combat.move_cd = value
var gcd_t: float:
	get:
		return combat.gcd_t
	set(value):
		combat.gcd_t = value
var sprinting: bool:
	get:
		return combat.sprinting
	set(value):
		combat.sprinting = value
var selected_move: String:
	get:
		return combat.selected_move
	set(value):
		combat.selected_move = value
var ai_uses_moves: bool:
	get:
		return combat.ai_uses_moves
	set(value):
		combat.ai_uses_moves = value
var ai_think_scale: float:
	get:
		return combat.ai_think_scale
	set(value):
		combat.ai_think_scale = value
var side: int:
	get:
		return combat.side
	set(value):
		combat.side = value
var pp_base: float:
	get:
		return combat.pp_base
	set(value):
		combat.pp_base = value
var pp_max: float:
	get:
		return combat.pp_max
	set(value):
		combat.pp_max = value
var stamina: float:
	get:
		return combat.stamina
	set(value):
		combat.stamina = value
var crit_stage: int:
	get:
		return combat.crit_stage
	set(value):
		combat.crit_stage = value
var stagger_t: float:
	get:
		return combat.stagger_t
	set(value):
		combat.stagger_t = value
var status: String:
	get:
		return combat.status
	set(value):
		combat.status = value
var status_t: float:
	get:
		return combat.status_t
	set(value):
		combat.status_t = value
var confusion_t: float:
	get:
		return combat.confusion_t
	set(value):
		combat.confusion_t = value
var leech_source: Creature:
	get:
		return combat.leech_source
	set(value):
		combat.leech_source = value
var stun_t: float:
	get:
		return combat.stun_t
	set(value):
		combat.stun_t = value
var root_t: float:
	get:
		return combat.root_t
	set(value):
		combat.root_t = value
var evasion_t: float:
	get:
		return combat.evasion_t
	set(value):
		combat.evasion_t = value
var evasion: float:
	get:
		return combat.evasion
	set(value):
		combat.evasion = value
var dummy_style: int:
	get:
		return combat.dummy_style
	set(value):
		combat.dummy_style = value
var dash_t: float:
	get:
		return combat.dash_t
	set(value):
		combat.dash_t = value
var dash_dir: Vector3:
	get:
		return combat.dash_dir
	set(value):
		combat.dash_dir = value
var dash_speed: float:
	get:
		return combat.dash_speed
	set(value):
		combat.dash_speed = value
var dash_move: Dictionary:
	get:
		return combat.dash_move
	set(value):
		combat.dash_move = value
var dash_miss: Node:
	get:
		return combat.dash_miss
	set(value):
		combat.dash_miss = value
var last_hit_by: Creature:
	get:
		return combat.last_hit_by
	set(value):
		combat.last_hit_by = value
var _status_tick: float:
	get:
		return combat._status_tick
	set(value):
		combat._status_tick = value

var _home: = Vector3.ZERO
var _wander_to: = Vector3.ZERO




var light_roam: = false
var offscreen_far: = false
var _wander_t: = 0.0

var _flee_cd: = 0.0
var _cry_t: = 0.0
static var _last_cry_ms: = -100000

var _amb: = ""
var _amb_t: = 0.0
var _amb_cd: = -1.0
var _amb_fx: = 0.0
var _amb_mark: Node3D = null
var _amb_deform: = Vector2.ONE
var _amb_body_t: = 0.0
var _amb_applied: = Vector2.ONE
var _amb_to: = Vector3.INF


var _amb_slot: = {}
var _amb_lift: = Vector3.ZERO
var _amb_lift_applied: = Vector3.ZERO
var _amb_walk_t: = 0.0
const AMB_WALK_MAX: = 20.0
var _wild_pois_cache: Array = []
var _wild_pois_ready: = false



var friend: = -1
var friend_bar: Node3D = null
var _fidget_t: = 0.0
var _fidget_to: = Vector3.INF
var _stuck_s: = 0.0
var _last_seen_pos: = Vector3.ZERO


var seated: = false


var wounded: = ""
var wounded_fx: Node3D = null
var _amb_partner: Creature = null


var _asleep: = false
var _woken: = false
var _wake_at: = -1.0
var _anim_t: = 0.0
var _battle_ground_speed: = 0.0
var _water_travel: = Vector3.ZERO

var _ghost_t: = 0.0
var _evade_ghost_n: = 0
var _evade_pushed: = false
var _evade_arrived: = false
var _landing_dust_raised: = false
var _prot_was: = false
var _snap_t: = 0.0
var _acting_was: = false
var _fade_t: = 1.0
var _tell_t: = 0.0
var _tell_total: = 0.0
var _look_on: = false
var _translucent: = false
var _land_was: = false


var _pmd_anim: = ""
var _pmd_t: = 0.0
var _pmd_oneshot: = false
var _pmd_hold: = -1
var _pmd_hold_dash: = false


var _pmd_run_anim: = false
var _pmd_swing_after_run: = false
var _pmd_lunge_anim: = ""
var _pmd_swing_map: = false
var _pmd_swing_from: = 0.0
var _pmd_hold_t: = 0.0
var _wind_t: = -1.0
var _wind_released: = false
var _wind_lift: = 0.15
var _wind_hold: = 0.0
var _wind_feet: = {}
var _pmd_flap_t: = 0.0

var _pmd_collapse_t: = -1.0


var _pmd_anchor: = Vector2.ZERO
var _pmd_walking: = false



var _pmd_hop_t: = -1.0
var _pmd_hop_land: = false
var _pmd_hop_was_air: = false
var _pmd_hop_prev_y: = 0.0

var squash: = 0.0


var _ground_y: = 0.0


var _on_water_platform: = false


var _water_platform: Node = null


var _sunk_pad: Node = null


var _trampoline: Node = null
var _was_airborne: = false


var _faint_land: = Vector3.INF


var _strafe: = 1.0
var _talking: = false

var observed: = false

var follow_slot: = 0


var trail_slot: = 0


var act: Act = Act.NONE
var _act_left: = 0.0
var _act_angle: = INF
var _come_hop: = false
var _napping: = false


var sit_target: = Vector3.INF
var sit_stop_distance: = 0.35


var chase_goal: = Vector3.INF
var chase_lead: = false


var fetch_target: = Vector3.INF

var _bubble_t: = 0.0

var _zzz_t: = 0.0


var ring_slot: = 0
var ring_count: = 1
var ring_radius: = 1.8

var come_radius: = 1.2

var night: = false

var _bump_vel: = Vector3.ZERO
var _bump_t: = 0.0

var _bob_phase: = randf() * TAU
var _bob_t_vis: = 0.0

var _callout_hide_until: = 0

var hopping: = false



var leaving: = false

var herd: Node = null



var visit_left: = -1.0
var visit_cb: = Callable()
var visit_to: = Vector3.INF
var _visit_began: = false
var _visit_acted: = false


var flying: = false
var away: = false
var flyer: Node = null
var _leave_to: = Vector3.INF
var _leave_t: = 0.0
var _vanishing: = false

@onready var sprite: Sprite3D = $Sprite3D
@onready var label: Label3D = $Label3D
var _wild_nameplate: Control






func set_home_here() -> void :
	_home = Vector3(global_position.x, 0.0, global_position.z)
	_wander_to = _home


func _exit_tree() -> void :
	_amb_release_slot()
	Creatures.remove(self)

func _ready() -> void :

	if requires_flag != "" and not bool(_game().flags.get(requires_flag, false)):
		queue_free()
		return
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	reset_physics_interpolation.call_deferred()
	combat = Combatant.new(self)
	if mon:
		species = mon.species
		level = mon.level
		apply_species(false)
	else:
		apply_species(true)
	collision_mask |= 2

	_home = Vector3(global_position.x, 0.0, global_position.z)
	_wander_to = _home
	_strafe = 1.0 if randf() < 0.5 else -1.0
	if trainer_owned:
		add_to_group("npc")
		label.modulate = Color(1.0, 0.9, 0.6)
	elif is_wild:
		add_to_group("wild")
		var plate_layer: = CanvasLayer.new()
		plate_layer.name = "WildNameplate"
		plate_layer.layer = 0
		add_child(plate_layer)
		_wild_nameplate = WildNameplateScript.new()
		_wild_nameplate.body = self
		plate_layer.add_child(_wild_nameplate)
	else:
		combat.side = 0
		collision_layer = 0
		label.modulate = Color(0.6, 0.85, 1.0)
	_ground_y = global_position.y
	refresh_label()
	Creatures.add(self)
	_refresh_draw_mode()
	if mode in FIGHT_MODES:
		PokemonSprites.want_full(look_species(), is_shiny())




func apply_species(full_heal: = true) -> void :
	if mon == null or mon.species != species or mon.level != level:
		mon = MonScript.create(species, level, null, Debug.shiny)
	mon.recalc()
	if full_heal:
		mon.heal_full()
	sync_from_mon()
	var sp: = Dex.species(species)
	if not sp.is_empty():
		combat.types = sp.get("types", ["normal"]).duplicate()
		combat.swimmer = bool(sp.get("swimmer", false))
		combat.fish = bool(sp.get("fish", false))
		combat.pad = bool(sp.get("pad", false))
		combat.swim_sink = Dex.swim_sink(species)
		if combat.moves.is_empty():
			combat.moves = mon.active_moves().duplicate() if not mon.active_moves().is_empty() else sp.get("moves", []).duplicate()
			combat.loadout = mon.active_loadout
	apply_look()


var _look: = {}

var _body_radius: = BodySize.R_MIN

var transformed_species: = ""
var _transform_restore: Dictionary = {}


func look_species() -> String:
	return transformed_species if transformed_species != "" else species



func is_shiny() -> bool:
	return transformed_species == "" and mon != null and mon.shiny


func transform_into(target: Creature) -> bool:
	if not is_instance_valid(target) or target == self or not target.alive()\
	or transformed_species != "" or target.transformed_species != "":
		return false
	for key in ["types", "stats", "stages", "moves"]:
		_transform_restore[key] = combat.get(key).duplicate(true)
		combat.set(key, target.combat.get(key).duplicate(true))
	for key in ["crit_stage", "swimmer", "fish", "pad", "swim_sink", "selected_move"]:
		_transform_restore[key] = combat.get(key)
		combat.set(key, target.combat.get(key))
	transformed_species = target.species
	combat.selected_move = ""
	apply_look()
	return true


func clear_transform() -> void :
	if transformed_species == "":
		return
	transformed_species = ""
	for key in _transform_restore:
		combat.set(key, _transform_restore[key])
	_transform_restore.clear()

	if mon != null:
		for key in StatCalc.BATTLE_STATS:
			combat.stats[key] = int(mon.stats.get(key, 10))
		combat.moves = mon.active_moves().duplicate()
		combat.loadout = mon.active_loadout
	apply_look()



func apply_look() -> void :
	if sprite == null:
		return
	_pmd_faint_reset()
	if card_texture != null:
		_look = PokemonSprites.apply_look(sprite, PokemonSprites.card(card_texture))
	else:
		_look = PokemonSprites.apply(sprite, look_species(), is_shiny())
	preload("res://scripts/world/legendary_aura.gd").setup(sprite, look_species() if card_texture == null else "")
	_pmd_anim = ""
	_pmd_hop_t = -1.0
	_pmd_hop_was_air = false
	_pmd_anchor = Vector2(0.0, float(_look.get("offset_y", 0.0)))
	_look_base = _look
	if combat != null:
		combat.locomotion = Dex.locomotion(look_species())
		combat.weight_kg = Dex.weight_kg(look_species())
	_apply_cast_scale()





var cast_scale: = 1.0
var _look_base: = {}


func set_cast_scale(k: float) -> void :
	if is_equal_approx(k, cast_scale):
		return
	cast_scale = k
	if not _look_base.is_empty():
		_apply_cast_scale()


func _apply_cast_scale() -> void :
	_look = _look_base
	if not is_equal_approx(cast_scale, 1.0):
		_look = _look_base.duplicate()
		_look["pixel_size"] = float(_look_base.get("pixel_size", 0.045)) * cast_scale
		_look["visible_m"] = float(_look_base.get("visible_m", 1.0)) * cast_scale
	if sprite != null:
		sprite.pixel_size = float(_look.get("pixel_size", sprite.pixel_size))
	_fit_look()
	if combat != null:

		combat.jump_height = Dex.jump_height(look_species())
		combat.jump_time = Combatant.jump_time_for(combat.jump_height)
		var fh: = Dex.fly_height(look_species())
		if fh > 0.0:
			combat.fly_height = fh * cast_scale





func _fit_look() -> void :
	var vis: float = _look.get("visible_m", 1.0)
	label.position.y = vis + 0.4
	_fit_body(vis)





func _fit_body(vis: float) -> void :
	_body_radius = BodySize.radius(look_species()) * cast_scale
	var cs: = get_node_or_null("CollisionShape3D") as CollisionShape3D
	if cs == null:
		return
	if cs.shape == null or not (cs.shape is CapsuleShape3D) or not cs.shape.resource_local_to_scene:
		var cap: = CapsuleShape3D.new()
		cap.resource_local_to_scene = true
		cs.shape = cap
	var shape: = cs.shape as CapsuleShape3D
	shape.radius = _body_radius

	shape.height = maxf(vis, _body_radius * 2.0)
	cs.position.y = shape.height * 0.5



func base_tint() -> Color:
	return _look.get("tint", Color.WHITE)





func bounce(height: float) -> void :
	velocity.y = sqrt(2.0 * GRAVITY * maxf(height, 0.0))





func on_water_platform() -> bool:
	return _on_water_platform



func on_sunk_pad() -> bool:
	return _sunk_pad != null and is_instance_valid(_sunk_pad)



func _update_water_platform() -> void :
	_on_water_platform = false
	_water_platform = null
	_sunk_pad = null
	_trampoline = null
	if not is_on_floor():
		return
	for i in get_slide_collision_count():
		var c: = get_slide_collision(i)
		if c.get_normal().dot(Vector3.UP) < 0.6:
			continue
		var col: = c.get_collider()


		if col != null and combat != null and col.has_method("add_load"):
			col.add_load(combat.weight_kg)
			if bool(col.get("submerged")):
				_sunk_pad = col
		if col != null and col.is_in_group("trampoline"):
			_trampoline = col
		elif col != null and col.is_in_group("water_platform"):
			_on_water_platform = true
			_water_platform = col
		return




func _has_collision_shape() -> bool:
	for owner in get_shape_owners():
		if shape_owner_get_shape_count(owner) > 0:
			return true
	return false



func look_height() -> float:
	return _look.get("visible_m", 1.0)




func body_radius() -> float:
	return _body_radius






func ground_y() -> float:
	return _ground_y



func _float_ground() -> void :
	if not _battle().in_battle:
		_ground_y = _game().ground_y(Vector3(global_position.x, global_position.y + 3.0, global_position.z), _ground_y)



func head_pos(extra: = 0.0) -> Vector3:
	return global_position + Vector3(0, look_height() + extra, 0)



func may_start(mv: Dictionary) -> bool:
	return combat.may_start(mv)



func sync_from_mon() -> void :
	_pmd_faint_reset()
	for k in StatCalc.BATTLE_STATS:
		combat.stats[k] = int(mon.stats.get(k, 10))
	max_hp = mon.max_hp
	hp = clampi(mon.hp, 0, max_hp)
	combat.pp_base = mon.pp_base
	combat.pp_max = clampf(mon.pp, 0.0, combat.pp_base)
	combat.stamina = combat.pp_max
	combat.fly_pp_base = combat.pp_base
	combat.fly_pp = combat.fly_pp_base
	combat.sync_status_from_mon()
	refresh_label()




func speed_factor() -> float:
	return combat.speed_factor()


func recovery_factor() -> float:
	return combat.recovery_factor()


func battle_move_speed() -> float:
	return combat.battle_move_speed()


func gain_evs_from(defeated: Node, show_popup: = true) -> Dictionary:
	return combat.gain_evs_from(defeated, show_popup)


func min_move_cost() -> float:
	return combat.min_move_cost()


func out_of_pp() -> bool:
	return combat.out_of_pp()


func stagger() -> void :
	combat.stagger()


func restore_pp() -> void :
	combat.restore_pp()


func crit_stat(k: String, attacking: bool) -> float:
	return combat.crit_stat(k, attacking)


func stat(k: String) -> float:
	return combat.stat(k)


func alive() -> bool:
	return mode != Mode.FAINTED and is_inside_tree()


func can_act() -> bool:
	return combat.can_act()





func _update_impact_shake() -> void :
	if sprite == null:
		return
	if combat.in_impact():
		if not combat.impact_shaking:
			combat.impact_shaking = true
			combat._off_base_x = sprite.offset.x
		var amp: = 0.05 if combat.impact_role == "target" else 0.018
		var k: = combat.impact_t / maxf(combat.impact_total, 0.001)
		combat._shake_sign = - combat._shake_sign
		sprite.offset.x = combat._off_base_x + amp * k * combat._shake_sign / maxf(sprite.pixel_size, 0.0001)
	else:
		combat.impact_shaking = false



func enter_impact(secs: float, role: = "target") -> void :
	combat.enter_impact(secs, role)






var _sa_breath_release: = -1.0
var _sa_breath_gen: = 0
var _sa_role: = ""
var _sa_heat: = false
var _sa_barrage: = false
var _sa_t: = 0.0
var _sa_stop: = 0.0
var _sa_h: = 1.0
var _sa_side: = 1.0
var _sa_dir: = Vector3.RIGHT
var _sa_skid: = false
var _sa_skid_cfg: Dictionary = {}
var _sa_pin: Dictionary = {}
var _sa_seismic: = false
var _sa_squeeze: Dictionary = {}
var _sa_tumble: Dictionary = {}
var _sa_cut: Dictionary = {}
var _sa_rolled: = false
var _sa_dashing: = false
var _sa_leaning: = false
const DASH_LEAN: = 0.16
var _status_billboard: = -1
var _status_rotation: = Vector3.ZERO
var _status_gesture: = ""
var _status_gesture_t: = 0.0
var _sa_kb: = 0.27



func _cam_side(v: Vector3) -> float:
	var s: = v.x if v != Vector3.ZERO else 1.0
	if is_inside_tree():
		var cam: = get_viewport().get_camera_3d()
		if cam != null:
			s = v.dot(cam.global_transform.basis.x)
	return 1.0 if s >= 0.0 else -1.0




func style_a_hit(dir: Vector3, stop: float, sa: = {}) -> void :
	_sa_breath_release = -1.0
	cancel_status_gesture()
	cancel_wind_move()
	_sa_heat = bool(sa.get("heat_haze", false))
	_sa_barrage = bool(sa.get("close_barrage", false))
	_sa_kb = float(sa.get("knockback", 0.27))
	_sa_role = "target"
	_sa_t = 0.0
	_sa_stop = maxf(stop, 0.0)
	_sa_h = look_height()
	_sa_side = _cam_side(dir)
	_sa_dir = dir
	_sa_skid = false
	_sa_skid_cfg = sa.get("skid", {})
	_sa_pin = sa.get("pin", {})
	_sa_seismic = bool(sa.get("seismic_toss", false))
	_sa_squeeze = sa.get("squeeze", {})
	_sa_tumble = sa.get("tumble", {})
	_sa_cut = sa.get("cut_through", {})
	_sa_rolled = false
	if not _sa_pin.is_empty():
		combat.cancel_knock()



func begin_wind_move(lift: = 0.15, hold: = 0.0) -> void :
	_wind_t = 0.0
	_wind_released = false
	_wind_lift = lift
	_wind_hold = hold
	squash = 0.0
	if combat.can_fly():
		var wings: = PokemonSprites.resolve_chain(look_species(), ["Fly", "Hover"])
		if wings != "":
			_pmd_play(wings, false)


func release_wind_move() -> void :
	_wind_t = 0.0
	_wind_released = true


func cancel_wind_move() -> void :
	if _wind_t < 0.0:
		return
	_wind_t = -1.0
	_wind_released = false
	squash = 0.0
	if sprite != null:
		sprite.position.y = 0.0
		sprite.scale = Vector3.ONE


func _wind_land_at() -> float:
	return maxf(1.0, _wind_hold)


func _wind_land_len() -> float:
	return 0.42 if _wind_hold > 0.0 else 0.2


func _wind_body(delta: float) -> void :
	if _wind_t < 0.0:
		return
	if not alive() or combat.stagger_t > 0.0 or combat.status == "sleep":
		cancel_wind_move()
		return
	_wind_t += delta * combat.battle_speed()
	squash = 0.0
	sprite.scale = Vector3.ONE
	if combat.can_fly():
		var prep: = clampf(1.0 - combat.prepare_t / combat.prepare_total, 0.0, 1.0)
		var k: = _wind_lift / 0.15
		var lift: = k * (0.15 * (1.0 - pow(1.0 - prep, 3.0)) + 0.1 * sin(PI * prep))
		if _wind_released:


			var land: = 1.0 - clampf((_wind_t - _wind_land_at()) / _wind_land_len(), 0.0, 1.0)
			lift = k * (0.15 + 0.015 * sin(_wind_t * 10.0)) * land * land * land

		sprite.position.y += look_height() * lift
	elif not _wind_released:

		var p: = clampf(1.0 - combat.prepare_t / combat.prepare_total, 0.0, 1.0)
		sprite.scale = Vector3.ONE.lerp(Vector3(1.18, 0.8, 1.0), 1.0 - pow(1.0 - p, 3.0))
	if _wind_released and _wind_t >= _wind_land_at() + _wind_land_len():
		cancel_wind_move()



func play_status_gesture(id: String) -> void :
	_status_gesture = id
	_status_gesture_t = 0.0
	_sa_dashing = false
	squash = 0.0
	sprite.position.x = 0.0


func cancel_status_gesture() -> void :
	_status_roll(0.0)
	_status_gesture = ""
	squash = 0.0
	if sprite != null:
		sprite.scale = Vector3.ONE
		sprite.position.x = 0.0




func _dance(t: float) -> void :
	if t < 0.2:
		sprite.scale = Vector3(1.0 + 0.18 * t / 0.2, 1.0 - 0.2 * t / 0.2, 1.0)
		return
	var beat: = fmod(t - 0.2, 0.32) / 0.32
	var jump: = sin(PI * beat)
	var side: = -1.0 if int((t - 0.2) / 0.32) % 2 == 0 else 1.0
	sprite.position.y += look_height() * 0.28 * jump
	sprite.position.x = look_height() * 0.09 * side * jump
	_status_roll(side * 0.12 * jump)
	sprite.scale = Vector3(1.0 - 0.08 * jump + 0.18 * pow(beat, 8), 1.0 + 0.15 * jump - 0.2 * pow(beat, 8), 1)


func _status_body(delta: float) -> bool:
	var preparing: = combat.prepare_t > 0.0 and (combat.prepare_id in Combatant.STATUS_GESTURES or combat.prepare_id in Combatant.DEFENSE_BUFFS or combat.prepare_id in Combatant.OTHER_SELF_BUFFS)
	if not preparing and _status_gesture == "":
		return false
	squash = 0.0
	_status_roll(0.0)
	if preparing:
		var p: = clampf(1.0 - combat.prepare_t / combat.prepare_total, 0.0, 1.0)
		if combat.prepare_id == "rain_dance":
			_dance(p * combat.prepare_total)
			return true
		var e: = 1.0 - pow(1.0 - p, 3.0)
		sprite.scale = Vector3.ONE.lerp(Vector3(1.18, 0.8, 1.0), e)
		sprite.position.x = - _cam_side(aim_dir()) * 0.1 * look_height() * e
		return true
	_status_gesture_t += delta * combat.battle_speed()
	var t: = _status_gesture_t
	var duration: = 0.42 if _status_gesture in ["growl", "scary_face", "taunt"] else 0.3
	if _status_gesture in Combatant.OTHER_SELF_BUFFS or _status_gesture == "reaction":
		duration = 1.0 if _status_gesture == "focus_energy" else 0.65
	if _status_gesture == "bulk_up":
		duration = 0.9
	elif _status_gesture == "belly_drum":
		duration = 1.45
	elif _status_gesture == "amnesia":
		duration = 1.2
	elif _status_gesture == "melt":
		duration = 4.0
	elif _status_gesture == "dragon_dance":
		duration = 1.7
	if _status_gesture == "tail_whip":
		duration = 0.24
	elif _status_gesture == "encore":
		duration = 0.5
	elif _status_gesture == "feather_dance":
		duration = 0.84
	elif _status_gesture == "rapid_spin":
		duration = 0.65
	elif _status_gesture == "quake_tremble":
		duration = 0.62
	elif _status_gesture == "tail_pound":
		duration = 0.75
	sprite.position.x = 0.0
	sprite.scale = Vector3.ONE
	if t >= duration or not alive() or combat.stagger_t > 0.0 or combat.status == "sleep":
		_status_gesture = ""
		return true
	if _status_gesture == "encore":
		var hop: = absf(sin(t / duration * PI * 3.0))
		sprite.position.y += look_height() * 0.13 * hop
		sprite.scale = Vector3(1.0, 1.0 + 0.08 * hop, 1.0)
	elif _status_gesture == "feather_dance":
		_dance(t)
	elif _status_gesture in ["growl", "scary_face", "growth", "taunt", "stockpile"]:
		var p: = clampf(t / 0.065, 0.0, 1.0) if t < 0.065 else clampf((t - 0.065) / 0.355, 0.0, 1.0)
		var swell: = 1.0 - pow(1.0 - p, 3.0)
		if t >= 0.065:
			swell = 1.0 - swell
		var amount: = 0.3
		sprite.scale = Vector3(1.0 + amount * swell, 1.0 + amount * swell, 1.0)
	elif _status_gesture == "meditate":
		sprite.position.y += look_height() * 0.165 * sin(PI * t / duration)
		_status_roll(0.04125 * sin(t / 0.18))
		sprite.scale = Vector3(1.0 - 0.04 * sin(PI * t / duration), 1.0 + 0.04 * sin(PI * t / duration), 1)
	elif _status_gesture == "agility":
		sprite.position.x = look_height() * sin(t / 0.055) * 0.16 * maxf(0, 1 - t / 0.26)
		_status_roll( - sprite.position.x / look_height() * 0.3)
	elif _status_gesture == "charge":
		sprite.position.x = look_height() * 0.018 * sin(t * 90.0) * maxf(0, 1.0 - t / 0.42)
		_status_roll(0.1 * sin(t / 0.065) * maxf(0, 1.0 - t / 0.42))
	elif _status_gesture == "quake_tremble":


		var amp: = (1.0 - pow(1.0 - clampf(t / 0.3, 0.0, 1.0), 3.0)) if t < 0.3 else 1.0 - clampf((t - 0.3) / 0.32, 0.0, 1.0)
		var ph: = sin(t * 75.0)
		sprite.scale = Vector3(1.0 + 0.18 * amp * ph, 1.0 - 0.18 * amp * ph, 1.0)
		sprite.position.x = look_height() * 0.03 * amp * sin(t * 140.0)
	elif _status_gesture == "tail_pound":


		var sy: = 1.0
		var sx: = 1.0
		if t < 0.3:
			var k: = t / 0.3
			sy = 1.0 - 0.2 * k
			sx = 1.0 + 0.12 * k
			sprite.position.x = look_height() * 0.02 * k * sin(t * 140.0)
		elif t < 0.6:
			var beat: = absf(sin((t - 0.3) / 0.15 * PI))
			var up: = fmod(t - 0.3, 0.15) < 0.075
			sy = (0.8 + 0.38 * beat) if up else (0.8 - 0.12 * beat)
			sx = (1.12 - 0.2 * beat) if up else (1.12 + 0.13 * beat)
		else:
			var k: = clampf((t - 0.6) / 0.15, 0.0, 1.0)
			sy = lerpf(0.65, 1.0, 1.0 - pow(1.0 - k, 3.0))
			sx = lerpf(1.3, 1.0, 1.0 - pow(1.0 - k, 3.0))
		sprite.scale = Vector3(sx, sy, 1.0)
	elif _status_gesture == "bulk_up":

		var pump: = absf(sin(clampf(t / duration, 0.0, 1.0) * TAU))
		sprite.scale = Vector3(1.0 + 0.16 * pump, 1.0 + 0.1 * pump, 1.0)
	elif _status_gesture == "belly_drum":

		var q: = fposmod(t, 0.35) / 0.35
		var beat: = sin(clampf(q / 0.6, 0.0, 1.0) * PI) if t < 1.4 else 0.0
		sprite.scale = Vector3(1.0 + 0.1 * beat, 1.0 - 0.14 * beat, 1.0)
	elif _status_gesture == "melt":

		var m: = clampf(t / 0.9, 0.0, 1.0)
		m = m * m * (3.0 - 2.0 * m)
		sprite.scale = Vector3(1.0 + 0.4 * m, maxf(1.0 - 0.9 * m, 0.1), 1.0)
	elif _status_gesture == "amnesia":

		var y: = sin(clampf(t / duration, 0.0, 1.0) * PI)
		sprite.scale = Vector3(1.0 - 0.04 * y, 1.0 + 0.07 * y, 1.0)
	elif _status_gesture == "dragon_dance":

		sprite.position.x = sin(clampf(t / duration, 0.0, 1.0) * TAU * 2.0) * look_height() * 0.3
	elif _status_gesture == "focus_energy":
		sprite.scale = Vector3(1.0 - 0.04 * sin(PI * clampf(t / 0.42, 0, 1)), 1.0 + 0.08 * sin(PI * clampf(t / 0.42, 0, 1)), 1)
	elif _status_gesture == "splash":
		_status_roll(sin(t / 0.13) * (1.0 - t / duration) * 0.18)
	elif _status_gesture == "tail_whip":
		sprite.scale.x = 0.84 + 0.16 * absf(cos(TAU * t / duration))
	elif _status_gesture == "rapid_spin":


		var turn: = cos(clampf(t / duration, 0.0, 1.0) * TAU * 3.0)
		sprite.scale = Vector3(signf(turn) * maxf(absf(turn), 0.05), 1.0, 1.0)
	elif _status_gesture in ["reaction", "curse", "helping_hand", "foresight", "odor_sleuth", "psych_up", "water_sport", "mud_sport"]:
		var p: = t / duration
		var wob: = sin(p * PI * 4.0) * (1.0 - p) * 0.08
		sprite.scale = Vector3(1.0 + wob, 1.0 - absf(wob), 1.0)
	else:
		var p: = t / duration
		sprite.scale = Vector3(1.0 + 0.1 * (1.0 - p), 1.0 - 0.08 * (1.0 - p), 1.0)
	return true





func _squeeze_target(sq: Dictionary) -> void :
	var ms: = _sa_t * 1000.0
	var hold: = float(sq.get("hold_ms", 560.0))
	if ms < hold:
		var sx: = float(sq.get("sx", 0.78)) + float(sq.get("sx_amp", 0.04)) * sin(ms * float(sq.get("sx_rate", 0.05)))
		sprite.scale = Vector3(sx, float(sq.get("sy", 1.14)), 1.0)
		var stop_ms: = _sa_stop * 1000.0
		if ms > stop_ms:
			var p: = clampf((ms - stop_ms) / 300.0, 0.0, 1.0)
			sprite.position.x = _sa_side * _sa_kb * _sa_h * (1.0 - pow(1.0 - p, 3.0))
	else:
		sprite.scale = Vector3.ONE





func _pin_target(pin: Dictionary) -> void :
	var t: = _sa_t * 1000.0
	var flat_until: = maxf(float(pin.get("flat_ms", 300.0)), _sa_stop * 1000.0)
	var recover: = maxf(float(pin.get("recover_ms", 650.0)), flat_until + 1.0)
	var k: = clampf((t - flat_until) / (recover - flat_until), 0.0, 1.0)
	var sq: Array = pin.get("flatten", [1.35, 0.55])
	sprite.scale = Vector3(lerpf(float(sq[0]), 1.0, k), lerpf(float(sq[1]), 1.0, k), 1.0)


	sprite.position.x = _sa_side * float(pin.get("dx", -0.08)) * _sa_h * (1.0 - k)





func _tumble_ms(t: Dictionary) -> float:
	return (float(t.get("ms", 380.0)) + float(t.get("recover_ms", 300.0))) / 1000.0

func _tumble_target(t: Dictionary) -> void :
	var roll: = float(t.get("ms", 380.0)) / 1000.0
	var rec: = maxf(float(t.get("recover_ms", 300.0)) / 1000.0, 0.001)
	var u: = clampf((_sa_t - _sa_stop) / roll, 0.0, 1.0)
	var back: = 1.0 - clampf((_sa_t - _sa_stop - roll) / rec, 0.0, 1.0)

	_sa_rolled = true
	_roll_center( - _sa_side * float(t.get("angle", 2.2)) * u * back, 
		_sa_h * float(t.get("lift", 0.25)) * sin(PI * u) * back)



func style_a_attack(dir: Vector3, stop: float) -> void :
	if bool(combat._sa.spin):
		_roll_center(0.0, 0.0)
	_sa_role = "attacker"
	_sa_t = 0.0
	_sa_stop = maxf(stop, 0.0)
	_sa_h = look_height()
	_sa_side = _cam_side(dir)
	var pin: Dictionary = combat._sa.get("pin", {})
	_sa_pin = pin
	_sa_cut = combat._sa.get("cut_through", {})
	if not pin.is_empty():
		_play_pin_pose(pin)




		var tc: = Color(String(pin.get("tint", "#d14d54")))
		_vfx().red_silhouette(self, float(pin.get("tint_ms", 300.0)) / 1000.0, tc)




func _play_pin_pose(pin: Dictionary) -> void :
	var name: = String(pin.get("atk_pose", ""))
	var a: Dictionary = _pmd().get(name, {})
	if name == "" or a.is_empty() or a.texture == null:
		return
	var frames: = maxi(int(a.get("frames", 1)), 1)
	var frame: = clampi(int(float(pin.get("atk_phase", 0.55)) * float(frames)), 0, frames - 1)
	_pmd_play(name, true, frame, false, maxf(float(pin.get("atk_hold_ms", 490.0)) / 1000.0, 0.01))
	_pmd_frame(frame)




var _pop: = {"t": -1.0}

func pop(delay: float, dur: float, h: float) -> void :
	_pop = {"t": - delay, "dur": dur, "h": h}

func _pop_body(delta: float) -> void :
	if sprite == null or float(_pop.t) == -1.0 and not _pop.has("dur"):
		return
	_pop.t = float(_pop.t) + delta * combat.battle_speed()
	if float(_pop.t) >= float(_pop.dur) or not alive():
		_pop = {"t": -1.0}
	elif float(_pop.t) > 0.0:
		sprite.position.y += float(_pop.h) * look_height() * sin(PI * float(_pop.t) / float(_pop.dur))


var _heal_bounces: Array[float] = []

func heal_bounce() -> void :
	_heal_bounces.append(0.0)





var _status_posed: = false

func _status_posture() -> void :
	if sprite == null or combat == null:
		return
	var fx: = get_node_or_null("StatusFx")
	var p: Dictionary = fx.pose() if fx != null and fx.has_method("pose") else {}
	if p.is_empty():
		if _status_posed:
			_status_posed = false
			sprite.scale = Vector3.ONE
			_status_roll(0.0)
		return
	_status_posed = true
	sprite.scale = Vector3(float(p.get("sx", 1.0)), float(p.get("sy", 1.0)), 1.0)

	sprite.position.y += float(p.get("lift", 0.0)) * look_height()
	_status_roll(float(p.get("lean", 0.0)))




var sink: = 0.0


func _sink_body() -> void :
	if sink != 0.0 and sprite != null:
		sprite.position.y -= look_height() * sink
	if sprite != null and (fx_lift != 0.0 or fx_deform != Vector2.ONE or _fx_applied != Vector2.ONE or fx_roll != 0.0 or _fx_rolled):
		_fx_body()
	if jitter_x != 0.0 and sprite != null:
		sprite.position.x += look_height() * jitter_x




var fx_lift: = 0.0
var fx_roll: = 0.0
var fx_deform: = Vector2.ONE
var _fx_applied: = Vector2.ONE
var _fx_scale: = Vector3.ZERO
var _fx_rolled: = false


func _fx_body() -> void :
	if fx_deform != Vector2.ONE or _fx_applied != Vector2.ONE:



		var carried: = _fx_applied if sprite.scale.is_equal_approx(_fx_scale) else Vector2.ONE
		sprite.scale.x = sprite.scale.x / carried.x * fx_deform.x
		sprite.scale.y = sprite.scale.y / carried.y * fx_deform.y
		_fx_applied = fx_deform
		_fx_scale = sprite.scale
	var base_y: = sprite.position.y + look_height() * fx_lift
	if fx_roll != 0.0 or _fx_rolled:
		_roll_center(fx_roll, base_y)
		_fx_rolled = not is_zero_approx(fx_roll)
	else:
		sprite.position.y = base_y




var jitter_x: = 0.0


func _heal_body(delta: float) -> void :
	if sprite == null or _heal_bounces.is_empty():
		return
	var lift: = 0.0
	for i in range(_heal_bounces.size() - 1, -1, -1):
		_heal_bounces[i] += delta * combat.battle_speed()
		if _heal_bounces[i] >= 0.24 or not alive():
			_heal_bounces.remove_at(i)
		else:
			lift = maxf(lift, 0.18 * look_height() * sin(PI * _heal_bounces[i] / 0.24))


	sprite.position.y += lift


var _moon_age: = 0.0
var _moon_move: = ""

func moon_squeeze(id: String) -> void :
	_moon_move = id
	_moon_age = 0.0

func _moon_body(delta: float) -> void :
	if _moon_move == "" or sprite == null:
		return
	_moon_age += delta * combat.battle_speed()
	var duration: = 0.42 if _moon_move == "astonish" else 1.4
	if _moon_age >= duration:
		_moon_move = ""
		sprite.scale = Vector3.ONE
		return
	var squeeze: = 0.0
	if _moon_move == "astonish":
		if _moon_age < 0.055:
			squeeze = 0.45 * (1.0 - pow(1.0 - _moon_age / 0.055, 3.0))
		elif _moon_age < 0.13:
			squeeze = 0.45
		else:
			squeeze = 0.45 * pow(1.0 - (_moon_age - 0.13) / 0.29, 3.0)
	else:
		squeeze = 0.48 * pow(sin(PI * _moon_age / duration), 0.65)
	sprite.scale = Vector3(1.0 - squeeze, 1.0 + squeeze * 0.15 if _moon_move == "astonish" else 1.0, 1.0)
	squash = 0.0


func _style_a_body(delta: float) -> void :
	if sprite == null or combat == null:
		return
	if _sa_role != "":
		_sa_t += delta
		squash = 0.0
		var pin: = _sa_pin
		if _sa_role == "target":
			if _sa_heat:
				var q: = clampf(_sa_t / 0.3, 0.0, 1.0)
				var wob: = 0.1 * cos(q * 22.0) * (1.0 - q)
				sprite.scale = Vector3(1.0 + wob, 1.0 - wob, 1.0)
				sprite.position.x = sin(q * 30.0) * (1.0 - q) * _sa_h * (8.0 / 76.0)
			elif _sa_seismic:
				sprite.scale = Vector3(1.35, 0.55, 1.0) if _sa_t < 0.18 else Vector3.ONE
			elif _sa_barrage and _sa_t < 0.18:
				var q: = _sa_t / 0.18
				sprite.scale = Vector3(1.12 - 0.08 * q, 0.9 + 0.08 * q, 1.0)
			elif not _sa_squeeze.is_empty():
				_squeeze_target(_sa_squeeze)
			elif _sa_t < _sa_stop:
				sprite.scale = Vector3(0.82, 1.11, 1.0)
			else:
				if not _sa_skid:
					_sa_skid = true
					if not _sa_skid_cfg.is_empty():
						var back: = - _sa_dir.normalized() * (_sa_h * float(_sa_skid_cfg.get("back", 0.625)))
						_vfx().style_a_dust(global_position, _sa_h, back, int(_sa_skid_cfg.get("count", 7)), 
							float(_sa_skid_cfg.get("size", 0.7)), float(_sa_skid_cfg.get("ms", 500)) / 1000.0, 
							float(_sa_skid_cfg.get("stagger_ms", 70)) / 1000.0)
				if not pin.is_empty():
					_pin_target(pin)
				else:
					var p: = clampf((_sa_t - _sa_stop) / 0.3, 0.0, 1.0)
					var settle: = 1.0 - clampf((_sa_t - _sa_stop - 0.32) / 0.1, 0.0, 1.0)
					sprite.position.x = _sa_side * _sa_kb * _sa_h * (1.0 - pow(1.0 - p, 3.0)) * settle
					var wob: = (1.0 - p) * 0.18 * cos(p * 14.0)
					sprite.scale = Vector3(1.0 + wob, 1.0 - wob * 0.8, 1.0)
					if not _sa_tumble.is_empty():
						_tumble_target(_sa_tumble)
		else:
			if bool(combat._sa.get("seismic_toss", false)):
				sprite.scale = Vector3(1.2, 0.8, 1.0) if _sa_t < 0.14 else Vector3.ONE
			elif _sa_t < _sa_stop:
				sprite.scale = Vector3(0.86, 1.12, 1.0)
			elif not pin.is_empty():


				sprite.scale = Vector3.ONE
				sprite.position.x = 0.0
			elif not _sa_cut.is_empty():
				sprite.position.x = 0.0
				sprite.scale = Vector3.ONE
			else:
				var p: = clampf((_sa_t - _sa_stop) / 0.32, 0.0, 1.0)
				var settle: = 1.0 - clampf((_sa_t - _sa_stop - 0.32) / 0.1, 0.0, 1.0)
				var off: = (0.23 * sin(PI * minf(1.0, p * 1.4)) * (1.0 - p)\
				+ 0.15 * (1.0 - pow(1.0 - p, 3.0))) * _sa_h * settle
				sprite.position.x = - _sa_side * off
				var wob: = 0.12 * (1.0 - p) * cos(p * 9.0)
				sprite.scale = Vector3(1.0 + wob, 1.0 - wob * 0.8, 1.0)

				var hf: Dictionary = combat._sa.get("head_first", {})
				if not hf.is_empty():
					var decay: = maxf(float(hf.get("decay_ms", 300.0)) / 1000.0, 0.001)
					_status_roll(float(hf.get("lean_dash", 0.2)) * (1.0 - clampf((_sa_t - _sa_stop) / decay, 0.0, 1.0)))
				var wb_settle: Dictionary = combat._sa.get("wind_back", {})
				if not wb_settle.is_empty():
					var sm: = maxf(float(wb_settle.get("settle_ms", 300.0)) / 1000.0, 0.001)
					_status_roll( - _sa_side * float(wb_settle.get("settle", 0.4)) * (1.0 - clampf((_sa_t - _sa_stop) / sm, 0.0, 1.0)))

		var span: = 0.42
		if not pin.is_empty():
			span = maxf(float(pin.get("recover_ms", 650.0)) / 1000.0, _sa_stop + 0.42)
		if not _sa_squeeze.is_empty():
			span = maxf(span, float(_sa_squeeze.get("hold_ms", 560.0)) / 1000.0)
		if not _sa_tumble.is_empty():
			span = maxf(span, _sa_stop + _tumble_ms(_sa_tumble))
		if not _sa_cut.is_empty():
			var cut_s: = (float(_sa_cut.get("delay_ms", 40.0)) + float(_sa_cut.get("ms", 260.0))
				+ float(_sa_cut.get("hold_ms", 300.0)) + float(_sa_cut.get("return_ms", 220.0))) / 1000.0
			span = maxf(span, _sa_stop + cut_s + 0.02)
		if _sa_t > span:
			sprite.scale = Vector3.ONE
			sprite.position.x = 0.0
			if _sa_rolled:
				_sa_rolled = false
				_roll_center(0.0, 0.0)
			if not (combat._sa.get("wind_back", {}) as Dictionary).is_empty():
				_status_roll(0.0)
			_sa_role = ""
		return
	if _sa_breath_release >= 0.0 and ( not combat.can_act(true) or combat.prepare_gen != _sa_breath_gen):
		_sa_breath_release = -1.0
	if _status_body(delta):
		return
	if _sa_breath_release >= 0.0:
		_sa_breath_release += delta
		var r: = clampf(_sa_breath_release / 0.16, 0.0, 1.0)
		var back: = pow(1.0 - r, 3.0)
		sprite.scale = Vector3(1.0 + 0.1 * back, 1.0 - 0.1 * back, 1.0)
		sprite.position.x = - _cam_side(aim_dir()) * look_height() * (0.08 * back + 0.03 * sin(PI * r))
		squash = 0.0
		if r >= 1.0:
			_sa_breath_release = -1.0
		return


	var h: = look_height()
	if combat.prepare_t > 0.0 and StyleA.windup(combat.prepare_move):
		var p: = 1.0 - combat.prepare_t / maxf(combat.prepare_total, 0.001)
		var e: = 1.0 - pow(1.0 - clampf(p, 0.0, 1.0), 3.0)
		if combat.prepare_id in ["dragon_breath", "twister"]:
			sprite.scale = Vector3.ONE.lerp(Vector3(1.1, 0.9, 1.0), e)
			sprite.position.x = - _cam_side(aim_dir()) * 0.08 * h * e
			squash = 0.0
			return
		var hf: Dictionary = StyleA.params(combat.prepare_move, species).get("head_first", {})
		if not hf.is_empty():

			var sq: Array = hf.get("squash", [1.1, 0.9])
			sprite.scale = Vector3(float(sq[0]), float(sq[1]), 1.0)
			sprite.position.x = - _cam_side(aim_dir()) * float(hf.get("back", 0.14)) * h * e
			_status_roll(float(hf.get("lean_windup", 0.35)) * e)
		else:
			var rise: Dictionary = StyleA.params(combat.prepare_move, species).get("rise", {})
			if not rise.is_empty():

				sprite.scale = Vector3(1.0 + 0.14 * e, 1.0 + float(rise.get("stretch", 0.1)) * e, 1.0)
				sprite.position.y = h * float(rise.get("prep_h", 0.12)) * e
			else:

				if combat.walks() and not combat.floats() and not _pmd_in_jump():
					e = StyleA.windup_compression(p)
				sprite.scale = Vector3.ONE.lerp(Vector3(1.18, 0.8, 1.0), e)
			sprite.position.x = - _cam_side(aim_dir()) * 0.1 * h * e

		var wb: Dictionary = StyleA.params(combat.prepare_move, species).get("wind_back", {})
		if not wb.is_empty():
			_status_roll( - _cam_side(aim_dir()) * float(wb.get("prep", -0.45)) * e)
		if String(combat.prepare_id) == "focus_punch":

			var fe_ms: = (float(combat.prepare_total) - float(combat.prepare_t)) * 1000.0
			sprite.position.x += sin(fe_ms * 0.07) * h * 0.03 * e
		if String(combat.prepare_id) in ["flail", "reversal"]:


			var fk: = Flail.visual_k(Flail.power(hp, max_hp))
			var elapsed_ms: = (float(combat.prepare_total) - float(combat.prepare_t)) * 1000.0
			sprite.position.x += sin(elapsed_ms * 0.09) * h * 0.025 * fk
		squash = 0.0
		_sa_dashing = true
		return
	if combat.is_leaping():


		var leap_turns: = float(combat._sa.get("leap_spin", 0.0))
		if leap_turns > 0.0:
			var f1: = maxf(float(combat.get("_leap_f1")), 0.001)
			var u: = clampf(float(combat.get("_leap_u")) / f1, 0.0, 1.0)
			var q: = u * u * (3.0 - 2.0 * u)
			_sa_dashing = true
			squash = 0.0
			_roll_center( - _cam_side(facing) * TAU * leap_turns * q, 0.0)
		elif _sa_dashing:
			_sa_dashing = false
			_roll_center(0.0, 0.0)
		return
	if not combat._dash_style_a:
		return
	if combat.dash_t <= 0.0:
		if _sa_dashing:
			_sa_dashing = false
			sprite.scale = Vector3.ONE
			sprite.position.x = 0.0
			if _sa_leaning:
				_sa_leaning = false
				_status_roll(0.0)
			if not (combat._sa.get("body_flash", {}) as Dictionary).is_empty():
				sprite.modulate = base_tint()
			if not (combat._sa.get("head_first", {}) as Dictionary).is_empty():
				_status_roll(0.0)
			if float(combat._sa.get("hop_lean", 0.0)) > 0.0:
				_status_roll(0.0)
			if not (combat._sa.get("wind_back", {}) as Dictionary).is_empty():
				_status_roll(0.0)
			if combat._dash_hop or not (combat._sa.get("rise", {}) as Dictionary).is_empty():
				sprite.position.y = 0.0
			if bool(combat._sa.spin):
				_roll_center(0.0, 0.0)
		return
	_sa_dashing = true
	squash = 0.0
	var v: = pow(combat.dash_progress(), Combatant.SA_TRAVEL_EXP - 1.0)
	var run_look: = not combat._dash_run.is_empty()
	if run_look:

		v = maxf(v, 0.55 * clampf((combat.dash_total - combat.dash_t) / 0.1, 0.0, 1.0))
	sprite.scale = Vector3(1.0 + 0.32 * v, 1.0 - 0.18 * v, 1.0)


	var own_roll: bool = not (combat._sa.get("head_first", {}) as Dictionary).is_empty()\
	or float(combat._sa.get("hop_lean", 0.0)) > 0.0 or bool(combat._sa.spin)
	if run_look and not own_roll:
		_status_roll( - _cam_side(combat.dash_dir) * DASH_LEAN * clampf((combat.dash_total - combat.dash_t) / 0.1, 0.0, 1.0))
		_sa_leaning = true


	var tw: Dictionary = combat._sa.get("twist", {})
	if not tw.is_empty():
		sprite.scale.y *= float(tw.get("base", 0.62)) + float(tw.get("amp", 0.38))\
		* absf(cos(combat.dash_progress() * float(tw.get("rate", 34.0))))
	sprite.position.x = 0.0



	var bf: Dictionary = combat._sa.get("body_flash", {})
	if not bf.is_empty():
		var per: = maxf(float(bf.get("period_ms", 50.0)) / 1000.0, 0.001)
		var on: = int((combat.dash_total - combat.dash_t) / per) % 2 == 0
		var mul = bf.get("mul", [1.45, 1.38, 0.55])
		sprite.modulate = base_tint() * (Color(float(mul[0]), float(mul[1]), float(mul[2])) if on else Color.WHITE)
	var hf_dash: Dictionary = combat._sa.get("head_first", {})
	if not hf_dash.is_empty():
		_status_roll(float(hf_dash.get("lean_dash", 0.2)))
	if combat._dash_hop:
		sprite.position.y = combat.dash_hop_m()
	var rise_dash: Dictionary = combat._sa.get("rise", {})
	if not rise_dash.is_empty():

		sprite.position.y = h * float(rise_dash.get("prep_h", 0.12)) * (1.0 - combat.dash_progress())
	var wb_dash: Dictionary = combat._sa.get("wind_back", {})
	if not wb_dash.is_empty():
		if run_look:


			var lq: = DashRun.lunge_q(combat._dash_run, combat.dash_progress())
			var lean0: = DASH_LEAN * clampf((combat.dash_total - combat.dash_t) / 0.1, 0.0, 1.0)
			var swing: = float(wb_dash.get("prep", -0.45)) + float(wb_dash.get("dash", 0.9))
			_status_roll( - _cam_side(combat.dash_dir) * lerpf(lean0, swing, 1.0 - pow(1.0 - lq, 3.0)))
			_sa_leaning = true
		else:

			var pe: = 1.0 - pow(1.0 - combat.dash_progress(), 3.0)
			_status_roll( - _cam_side(combat.dash_dir) * (float(wb_dash.get("prep", -0.45)) + float(wb_dash.get("dash", 0.9)) * pe))
	var lean: = float(combat._sa.get("hop_lean", 0.0))
	if lean > 0.0 and combat._dash_hop:

		_status_roll( - _cam_side(combat.dash_dir) * lean * sin(PI * combat.dash_progress()))
	if bool(combat._sa.spin):
		_roll_center(combat.dash_roll(combat.dash_progress()), combat.dash_hop_m() if combat._dash_hop else 0.0)
func in_impact() -> bool:
	return combat.in_impact()



func is_airborne() -> bool:
	return combat.is_airborne()




var npc_name: String:
	get:
		return ("%s's %s" % [owner_name, species]).to_upper() if owner_name != "" else species


func prompt_verb() -> String:
	if is_in_group("cornered"):
		return "Help"
	if wounded != "":
		return "Heal"
	if friend >= 0:


		return "Throw a Poké Ball" if WildFriendScript.can_catch(friend) else "Pet"
	if is_in_group("companion"):
		if act == Act.ASK:
			return "Rest with me"
		return "Pet"
	return "" if trainer_owned else "Battle!"



func asking() -> bool:
	return act == Act.ASK




func prompt_anchor() -> Vector3:
	var h: = look_height() * (sprite.scale.y if sprite else 1.0)
	return global_position + Vector3(0, h + 0.85, 0)


func talk_to(player: Node3D) -> PackedStringArray:
	_talking = true
	var to: = player.global_position - global_position
	to.y = 0.0
	if to.length() > 0.01:
		facing = to.normalized()
	if not talk_lines.is_empty():
		return talk_lines
	var cry: = species.substr(0, 4)
	return PackedStringArray(["%s: %s! %s!" % [species, cry, cry.to_lower()], "It seems used to people. It belongs to %s." % (owner_name if owner_name != "" else "someone")])


func finish_talk() -> void :
	_talking = false



func _game():
	return get_node("/root/Game")


func _battle():
	return get_node("/root/Battle")


func _moves():
	return get_node("/root/Moves")


func _vfx():
	return get_node("/root/Vfx")






func sim(delta: float) -> void :
	if flying or away:
		velocity = Vector3.ZERO
		return
	_physics_body(delta)
	_landing_dust_tick()





const SELF_SIM_MODES: = [Mode.PLAYER, Mode.BATTLE_AI, Mode.REMOTE, Mode.DUMMY]










func fights() -> bool:
	return mode in SELF_SIM_MODES



func advances_per_frame() -> bool:
	return fights() and is_inside_tree()




func _refresh_draw_mode() -> void :
	if advances_per_frame():
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	else:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	reset_physics_interpolation()






func _light_roam_ok() -> bool:
	return light_roam and is_wild and not trainer_owned and (mode == Mode.WANDER or mode == Mode.IDLE)\
	and not leaving and not hopping and not evolving and act == Act.NONE and _amb == "" and _bump_t <= 0.0\
	and (combat.locomotion == "ground" or combat.locomotion == "fly") and not combat.swimmer and not combat.floats()\
	and combat.status == "" and combat.air_t <= 0.0 and combat.dash_t <= 0.0 and combat._knock.length() < 0.01\
	and not combat.is_leaping() and not combat.is_pad_leaping() and not is_instance_valid(combat.binding)




func _light_step(delta: float) -> void :
	var prev: = global_position
	var h: = Vector3(velocity.x, 0.0, velocity.z) * delta
	if h.length_squared() > 1e-06:
		var np: = prev + h
		np.y = _game().ground_y(Vector3(np.x, prev.y + 1.0, np.z), prev.y)
		global_position = combat.water_clamp_from(prev, np)
		_ground_y = global_position.y





func sim_tier_locked() -> bool:
	return mode != Mode.IDLE and mode != Mode.WANDER
	if is_instance_valid(combat.binding):
		combat.binding.pose()
	_dig_jitter_body()
	_amb_deform_body()



func _landing_dust_tick() -> void :
	if mode == Mode.FAINTED or not combat.walks() or combat.floats():
		_landing_dust_raised = false
		return
	if hopping or combat.air_t > 0.0 or combat.is_leaping() or combat.is_pad_leaping()\
	or combat.dash_hop_m() > 0.001:
		_landing_dust_raised = true
	elif _landing_dust_raised and is_on_floor():
		_landing_dust_raised = false
		if combat.surface() == Water.Surface.GROUND:
			_vfx().turn_dust(self, 1.0, 0.9)




func _physics_body(delta: float) -> void :
	if is_instance_valid(combat.seismic_throw):
		velocity = Vector3.ZERO
		return
	_was_airborne = not is_on_floor()
	var light: = _light_roam_ok()
	var unseen: = light and offscreen_far
	if mode != Mode.PLAYER and mode != Mode.BATTLE_AI and mode != Mode.REMOTE:
		combat.sprinting = false
	if not unseen:
		_float_bob(delta * combat.battle_speed())
		_amb_lift_body(delta)


	combat.tick_impact(delta)
	_update_impact_shake()
	_style_a_body(delta)
	_wind_body(delta)
	_moon_body(delta)
	_heal_body(delta)
	_sink_body()
	_pop_body(delta)
	_status_posture()
	if mode == Mode.FAINTED:
		combat._finish_ace()
		if _swim_wake != null:
			_swim_wake.visible = false
		if sprite.material_overlay == _water_foam:
			sprite.material_overlay = null
		if not _pmd().is_empty():
			_pmd_tick(delta * combat.battle_speed())





		if combat.locomotion != "ground":
			var at_rest: = not _faint_land.is_finite() and global_position.y <= _ground_y + 0.01
			if not at_rest:
				var dest: Vector3 = _faint_land if _faint_land.is_finite()\
				else Vector3(global_position.x, _ground_y, global_position.z)
				var to: = dest - global_position
				var step: = Combatant.FAINT_FALL_SPEED * delta
				if to.length() <= step:
					global_position = dest
					_ground_y = dest.y
					_faint_land = Vector3.INF
				else:
					global_position += to.normalized() * step
		return
	if mode == Mode.IDLE:


		peace_timer = maxf(peace_timer - delta, 0.0)
		velocity.x = 0.0
		velocity.z = 0.0
		if not _pmd().is_empty() and not unseen:
			_pmd_tick(delta * combat.battle_speed())


		if combat.floats():
			_float_ground()
			combat.hold_altitude(delta)
			move_and_slide()
		elif light:
			velocity.y = 0.0
		elif _has_collision_shape():


			if is_on_floor():
				velocity.y = -0.5
			else:
				velocity.y -= GRAVITY * delta
			var prev_idle: = global_position
			move_and_slide()
			_update_water_platform()
			if is_on_floor() or not _was_airborne:
				global_position = combat.water_clamp(prev_idle)
			if is_on_floor():
				_ground_y = global_position.y
				combat.update_water_state()
		if not unseen:
			_water_visual(delta * combat.battle_speed(), false)
		return
	if mode == Mode.PUPPET:



		var pcd: = delta * combat.battle_speed()
		if squash != 0.0:
			squash = move_toward(squash, 0.0, SQUASH_RECOVER * pcd)
			sprite.scale = Vector3(1.0 - squash * 0.5, 1.0 + squash, 1.0 - squash * 0.5)
		_animate(pcd, Vector2(velocity.x, velocity.z).length() > 0.1)
		return
	if evolving:
		combat._finish_ace()
		velocity = Vector3.ZERO
		combat.dash_t = 0.0
		combat._lunge_t = 0.0
		return
	if _battle().pause_for_evolution and (mode == Mode.PLAYER or mode == Mode.BATTLE_AI or mode == Mode.REMOTE or mode == Mode.DUMMY):


		velocity = Vector3.ZERO
		return
	if hopping:

		velocity = Vector3.ZERO
		if not _pmd().is_empty():
			_pmd_tick(delta * combat.battle_speed())
		return
	combat.tick(delta)


	if combat.in_impact():
		velocity = Vector3.ZERO
		return
	var bsp: = combat.battle_speed()
	var want: = Vector3.ZERO
	var speed: = move_speed
	match mode:
		Mode.WANDER:
			want = _wander_logic(delta)
		Mode.BATTLE_AI:

			want = combat.battle_ai(delta * bsp) + combat.arena_push()
			if want.length() > 1.0:
				want = want.normalized()
			speed = move_speed * 1.4 * (Combatant.SPRINT_MULT if combat.sprinting else 1.0)
		Mode.PLAYER:
			combat.obedience_tick(delta)
			want = combat.player_input(delta)
			speed = Combatant.BATTLE_MOVE_SPEED * (Combatant.SPRINT_MULT if combat.sprinting else 1.0)
		Mode.REMOTE:


			want = combat.apply_intent(combat.remote_intent)
			speed = Combatant.BATTLE_MOVE_SPEED * (Combatant.SPRINT_MULT if combat.sprinting else 1.0)
			combat.remote_intent.jump = false
			combat.remote_intent.slot = -1
		Mode.FOLLOW:


			if piloted:
				want = _pilot_logic()
			else:
				want = _act_logic(delta) if act != Act.NONE else _follow_logic(delta)

			if _bump_t > 0.0 and not piloted:
				want += _bump_vel * (_bump_t / BUMP_TIME)
				_bump_t = maxf(0.0, _bump_t - delta)

			speed = 1.0
		Mode.DUMMY:
			want = combat.dummy_logic()
			speed = 2.5
	combat.drive_velocity(delta, want, speed, mode == Mode.BATTLE_AI or mode == Mode.PLAYER or mode == Mode.REMOTE or mode == Mode.DUMMY)

	if combat.air_t <= 0.0 and not combat.floats() and not combat.is_pad_leaping() and not light:
		if is_on_floor():
			velocity.y = -0.5
		else:
			velocity.y -= GRAVITY * delta
	var prev: = global_position
	var fall: = - velocity.y
	if light:
		_light_step(delta)
	else:
		move_and_slide()
		_update_water_platform()



	if _trampoline != null and _was_airborne and fall > TRAMPOLINE_MIN_FALL and _trampoline.has_method("bounce"):
		_trampoline.bounce(self)
	elif _on_water_platform and _was_airborne and _water_platform != null\
	and _water_platform.has_method("landed"):


		var heft: = clampf(sqrt(combat.weight_kg / 120.0), 0.2, 1.0) if combat != null else 1.0
		_water_platform.landed(clampf(fall / 5.0, 0.35, 1.1) * heft)





	if is_on_floor() or not _was_airborne:
		global_position = combat.water_clamp(prev)
	combat.clamp_arena()


	combat.thunder_border_touch()
	combat.teleport_disc_touch(delta)
	if combat.floats():
		_float_ground()
	elif is_on_floor():
		_ground_y = global_position.y
		combat.update_water_state()
	var land: = _evade_land_scale()
	if squash != 0.0 or land != Vector2.ONE or _land_was:
		squash = move_toward(squash, 0.0, SQUASH_RECOVER * delta * bsp)
		sprite.scale = Vector3((1.0 - squash * 0.5) * land.x, (1.0 + squash) * land.y, 1.0 - squash * 0.5)
	_land_was = land != Vector2.ONE
	_evade_look(delta * bsp)
	_whiff_body(delta * bsp)
	_water_travel = Vector3(global_position.x - prev.x, 0.0, global_position.z - prev.z)
	_battle_ground_speed = _water_travel.length() / maxf(delta * bsp, 0.0001)
	var cd: = delta * bsp
	if not unseen:
		_animate(cd, want.length() > 0.1 or combat._lunge_t > 0.0 or combat.dash_t > 0.0)
		_water_visual(cd, _battle_ground_speed > 0.2)




func apply_status(s: String, source: Creature = null) -> bool:
	return combat.apply_status(s, source)


func clear_status() -> void :
	combat.clear_status()


func heal(amount: int, details: Dictionary = {}) -> void :
	if mode == Mode.FAINTED:
		return
	var hp_before: = hp
	hp = mini(hp + amount, max_hp)
	if mon:
		mon.hp = hp
	if hp > hp_before:
		healing_applied.emit(hp - hp_before, details)
	_vfx().popup(head_pos(0.9), String(details.get("popup_text", "+%d" % amount)), Color(0.5, 1.0, 0.5), 1.0, "heal")
	refresh_label()




func _wander_logic(delta: float) -> Vector3:
	if observed:
		return Vector3.ZERO
	if leaving:
		return _leave_walk(delta)
	if _talking:
		return Vector3.ZERO
	_flee_cd = maxf(_flee_cd - delta, 0.0)
	var player: = get_tree().get_first_node_in_group("player") as Node3D
	if _sleep_logic(delta, player):
		return Vector3.ZERO
	var temper: = Temper.NONE
	if player and not trainer_owned and not _game().is_busy() and peace_timer <= 0.0:
		var to_p: = player.global_position - global_position
		to_p.y = 0.0
		var d: = to_p.length()

		temper = Temper.temper(behaviour, d)


		_bored_t = maxf(_bored_t - delta, 0.0)
		if temper != Temper.NONE and _bored_t <= 0.0:
			_temper_t += delta
			if _temper_t >= TEMPER_MAX:
				_temper_t = 0.0
				_bored_t = TEMPER_BORED
		elif temper == Temper.NONE:
			_temper_t = 0.0
		if _bored_t > 0.0:
			temper = Temper.NONE
		var act: = temper
		if act != Temper.NONE:
			_amb_end()
		if act == Temper.FACE:

			if d > 0.01:
				facing = to_p.normalized()
			_cry_t -= delta
			if _cry_t <= 0.0:

				_cry_t = randf_range(Temper.CRY_MIN, Temper.CRY_MAX) if _temper_cry(player.global_position) else Temper.CRY_RETRY
			return Vector3.ZERO
		if act == Temper.STEP and _flee_cd <= 0.0:

			_flee_cd = Temper.FLEE_COOLDOWN
			_wander_to = Temper.flee_target(global_position, player.global_position, _home, wander_radius, Temper.FLEE_STEP)
			_wander_t = Temper.FLEE_STEP / 0.6 + 0.5


	if temper == Temper.NONE and herd != null and is_instance_valid(herd):
		var hv = herd.steer(self)
		if hv != null:
			return hv
	if temper == Temper.NONE and visit_left >= 0.0 and not _visit_began:
		_visit_began = true
		if visit_cb.is_valid():
			visit_cb.call(self)
	if temper == Temper.NONE:
		var amb = _amb_logic(delta, player)
		if amb != null:
			return amb
		if visit_left >= 0.0 and visit_to.is_finite():
			return _visit_walk(player)
	_wander_t -= delta
	var v: = _wander_to - global_position
	v.y = 0.0
	if v.length() < 0.2:

		_wander_t = minf(_wander_t, randf_range(0.3, 1.0))
	if _wander_t <= 0.0:
		_wander_to = _wander_point()

		if is_wild and combat != null and combat.swimmer:
			_wander_to = combat.clamp_to_water(_wander_to)
		if randf() < 0.35:
			_wander_to = global_position


		v = _wander_to - global_position
		v.y = 0.0
		_wander_t = clampf(randf_range(0.6, 1.6) + v.length() / 0.6, 1.5, 30.0)
	if v.length() < 0.2:
		return Vector3.ZERO
	return v.normalized() * 0.6




func _temper_cry(player_pos: Vector3) -> bool:
	var others: Array = []
	for w in get_tree().get_nodes_in_group("wild"):
		var c: = w as Creature
		if c == null or c == self or c.behaviour != Behaviour.AGGRESSIVE or c.mode != Mode.WANDER or c.leaving:
			continue
		others.append(Vector2(c.global_position.x - player_pos.x, c.global_position.z - player_pos.z).length())
	var my_d: = Vector2(global_position.x - player_pos.x, global_position.z - player_pos.z).length()
	var now: = Time.get_ticks_msec()
	if not Temper.may_cry(my_d, others, now, _last_cry_ms):
		return false
	_last_cry_ms = now
	Audio.cry(species, global_position, 1.0, Temper.CRY_DB)
	Audio.play_at("sfx/world/wild_alert", global_position, -4.0, 1.0)
	return true








func _sleep_logic(delta: float, player: Node3D) -> bool:
	if not is_wild or trainer_owned:
		return false
	if _wake_at < 0.0:
		_wake_at = WildActs.wake_at_for(randf())
	if not WildActs.should_sleep(species, Clock.minutes, _wake_at):
		if _asleep:
			_amb_mark_clear()
		_asleep = false
		_woken = false
		return false
	var near: = player != null and WildActs.should_wake(_flat_d(player.global_position))
	if _asleep:
		if near:
			_asleep = false
			_woken = true
			_amb_mark_clear()
			return false


		if _amb_mark == null or not is_instance_valid(_amb_mark):
			_amb_mark = WildMark.spawn(get_parent(), self, "sleep")
		return true
	if _woken or near:
		_woken = _woken or near
		return false
	_amb_end()
	_asleep = true
	velocity.x = 0.0
	velocity.z = 0.0
	return true







func _amb_gate(player: Node3D) -> bool:
	if player == null or not is_wild or trainer_owned or leaving or _talking or observed or peace_timer > 0.0:
		return false
	if mode != Mode.WANDER or _game().is_busy():
		return false
	return WildActs.in_sight(_flat_d(player.global_position))




func _amb_logic(delta: float, player: Node3D) -> Variant:
	if not _amb_gate(player):
		_amb_end()
		return null
	var pv = player.get("velocity")
	var speed: float = Vector2(pv.x, pv.z).length() if pv is Vector3 else 0.0
	if _amb != "startle" and WildActs.startled(_flat_d(player.global_position), speed):
		_amb_end()
		_amb_set("startle", WildActs.STARTLE_HOLD)
		_amb_to = Temper.flee_target(global_position, player.global_position, _home, wander_radius, Temper.FLEE_STEP)
	if _amb == "":
		if _amb_cd < 0.0:
			_amb_cd = WildActs.gap(randf(), _poi_near_here())
		_amb_cd -= delta
		if _amb_cd > 0.0:
			return null
		_amb_cd = WildActs.gap(randf(), _poi_near_here())
		_amb_pick()
		if _amb == "":
			return null


	if _amb_slot.is_empty() or _amb_slot_arrived() or _amb_walk_t >= AMB_WALK_MAX:
		_amb_t -= delta
	else:
		_amb_walk_t += delta
	if _amb_t <= 0.0:
		_amb_end()
		return null
	_amb_body(delta)
	return _amb_walk(player)





func _amb_pick() -> void :
	var partner: = _amb_partner_near()
	var pois: = _pois_in_reach()
	var ctx: Dictionary = Encounters.ctx_at(global_position)
	var here: = {"partner": partner != null, "grass": _amb_grass_near(), "water": _amb_water_near(), 
		"pois": WildPoi.kinds(pois)}
	var act: = WildActs.choose(types, ctx.period, ctx.wet, here, randf())
	if act == "":
		return
	var t: = WildActs.hold(randf())
	var pair: = partner != null and (act == "play" or WildActs.PAIR_ACTS.has(act))
	_amb_set(act, t, partner if pair else null)
	if pair:
		partner._amb_set(act, t, self)
	elif not pois.is_empty():
		var slot: = _claim_poi_slot(act, pois)
		if not slot.is_empty():
			_amb_use_slot(slot, act)


func _amb_set(act: String, t: float, partner: Creature = null) -> void :
	_amb = act
	_amb_t = t
	_amb_deform = Vector2.ONE
	_amb_mark_clear()
	_amb_mark = WildMark.spawn(get_parent(), self, act)
	velocity.x = 0.0
	velocity.z = 0.0
	_amb_fx = 0.0
	_amb_partner = partner
	_amb_to = Vector3.INF
	match act:
		"run", "forage":
			_amb_to = _wander_point()
		"perch":
			_amb_to = _wander_point()
			bounce(0.5)
		"drink":
			var edge: = Water.nearest_point(_game().water_rects(), global_position.x, global_position.z)
			_amb_to = Vector3(edge.x, global_position.y, edge.y)
		"dig":
			bounce(0.25)


func _amb_end() -> void :
	if _amb == "":
		return
	var p: = _amb_partner
	_amb_mark_clear()
	_amb_deform = Vector2.ONE
	_amb = ""
	_amb_t = 0.0
	_amb_partner = null
	_amb_release_slot()
	_amb_cd = WildActs.gap(randf(), _poi_near_here())
	if p != null and is_instance_valid(p) and p._amb_partner == self:
		p._amb_end()



func _amb_walk(player: Node3D) -> Vector3:

	if not _amb_slot.is_empty():
		var to: = _amb_to - global_position
		to.y = 0.0
		if to.length() > 0.35:
			facing = to.normalized()
			return facing * WildActs.WALK_SPEED
		var face: = Vector3(float(_amb_slot.face.x), 0.0, float(_amb_slot.face.y))
		if face.length() > 0.01:
			facing = face.normalized()
		return Vector3.ZERO
	match _amb:
		"run", "startle":
			return _amb_go(_amb_to, WildActs.RUN_SPEED)
		"forage", "drink", "perch":
			return _amb_go(_amb_to, WildActs.WALK_SPEED)
		"play":
			if _amb_partner != null and is_instance_valid(_amb_partner):
				return _amb_go(_amb_partner.global_position, WildActs.CHASE_SPEED, 1.2)
		"curious":
			return _amb_go(player.global_position, WildActs.WALK_SPEED, WildActs.CURIOUS_STANDOFF)
		"faceoff", "groom":
			if _amb_partner != null and is_instance_valid(_amb_partner):
				var v: = _amb_partner.global_position - global_position
				if Vector2(v.x, v.z).length() > 0.01:
					facing = Vector3(v.x, 0.0, v.z).normalized()
	return Vector3.ZERO



func _amb_go(target: Vector3, speed: float, stop: = 0.3) -> Vector3:
	var v: = target - global_position
	v.y = 0.0
	if v.length() <= stop:
		return Vector3.ZERO
	facing = v.normalized()
	return facing * speed





func _amb_deform_body() -> void :
	if sprite == null:
		return
	if _amb_deform == Vector2.ONE and _amb_applied == Vector2.ONE:
		return
	sprite.scale.x = sprite.scale.x / _amb_applied.x * _amb_deform.x
	sprite.scale.y = sprite.scale.y / _amb_applied.y * _amb_deform.y
	_amb_applied = _amb_deform




func _amb_lift_body(delta: float) -> void :
	if sprite == null:
		return
	if _amb_lift == Vector3.ZERO and _amb_lift_applied == Vector3.ZERO:
		return

	var want: Vector3 = _amb_lift if (_amb_lift != Vector3.ZERO and _amb_slot_arrived()) else Vector3.ZERO
	var cur: Vector3 = _amb_lift_applied.move_toward(want, 3.0 * delta)


	sprite.position.x += cur.x - _amb_lift_applied.x
	sprite.position.z += cur.z - _amb_lift_applied.z
	sprite.position.y += cur.y
	_amb_lift_applied = cur





func _visit_walk(player: Node3D) -> Vector3:
	var to: = visit_to - global_position
	to.y = 0.0
	if to.length() > 0.4:
		facing = to.normalized()
		return facing * WildActs.WALK_SPEED
	if not _visit_acted:
		_visit_acted = true
		if _amb_gate(player):
			_amb_pick()
	return Vector3.ZERO




func visit_poi() -> bool:
	var pois: = _pois_in_reach()
	if pois.is_empty():
		return false
	var ctx: Dictionary = Encounters.ctx_at(global_position)
	var here: = {"partner": false, "grass": _amb_grass_near(), "water": _amb_water_near(), 
		"pois": WildPoi.kinds(pois)}
	for i in 8:
		var act: = WildActs.choose(types, ctx.period, ctx.wet, here, randf())
		if act == "":
			return false
		var slot: = _claim_poi_slot(act, pois)
		if slot.is_empty():
			continue
		_amb_set(act, randf_range(8.0, 12.0), null)
		_amb_use_slot(slot, act)
		return true
	return false



func visit_end() -> void :
	visit_left = -1.0
	visit_to = Vector3.INF
	_amb_end()



func visit_paused() -> bool:


	return flying or away or observed or _talking or _asleep or peace_timer > 0.0 or mode != Mode.WANDER or _amb == "startle"





func _zone_wild_pois() -> Array:
	if _wild_pois_ready:
		return _wild_pois_cache
	var n: = get_parent()
	while n != null:
		var w: = n.get_node_or_null("World")
		if w != null and w.get("data") is Dictionary and not (w.get("data") as Dictionary).is_empty():
			_wild_pois_cache = (w.get("data") as Dictionary).get("wild_pois", [])
			_wild_pois_ready = true
			break

		if n.has_meta("wild_pois"):
			_wild_pois_cache = n.get_meta("wild_pois")
			_wild_pois_ready = true
			break
		n = n.get_parent()
	return _wild_pois_cache



func _pois_in_reach() -> Array:
	var all: = _zone_wild_pois()
	if all.is_empty():
		return []
	return WildPoi.in_reach(all, Vector2(_home.x, _home.z), WildPoi.POI_REACH)



func _poi_near_here() -> bool:
	var all: = _zone_wild_pois()
	return not all.is_empty() and WildPoi.near_poi(all, Vector2(global_position.x, global_position.z))



func _claim_poi_slot(act: String, pois: Array) -> Dictionary:
	var here: = Vector2(global_position.x, global_position.z)
	var ordered: = pois.duplicate()
	ordered.sort_custom( func(a, b): return WildPoi.distance_to(a, here) < WildPoi.distance_to(b, here))
	for p in ordered:
		var kind: = String(p.get("kind", ""))
		if not WildActs.KIND_ACTS.get(kind, []).has(act):
			continue
		if act == "perch" and not WildPoi.perches_on_top(kind):
			continue
		for s in WildPoi.slots(p):
			if WildPoi.book().claim(String(s.key), get_instance_id()):
				return s
	return {}




func _amb_use_slot(slot: Dictionary, act: String) -> void :
	_amb_slot = slot
	_amb_walk_t = 0.0
	_amb_to = Vector3(float(slot.pos.x), global_position.y, float(slot.pos.y))
	_amb_lift = Vector3.ZERO
	var top: = float(slot.get("top", 0.0))
	if act == "perch" and top > 0.0:
		var inward: = Vector3(float(slot.face.x), 0.0, float(slot.face.y)) * float(slot.get("ring", 0.0))
		var local: = global_transform.basis.inverse() * inward
		_amb_lift = Vector3(local.x, top, local.z)



func _amb_slot_arrived() -> bool:
	if _amb_slot.is_empty():
		return true
	return Vector2(global_position.x - float(_amb_slot.pos.x), global_position.z - float(_amb_slot.pos.y)).length() <= 0.35



func _amb_release_slot() -> void :
	if not _amb_slot.is_empty():
		WildPoi.book().release(String(_amb_slot.get("key", "")), get_instance_id())
	_amb_slot = {}
	_amb_lift = Vector3.ZERO







func make_cornered() -> void :
	remove_from_group("wild")
	add_to_group("cornered")
	is_wild = false
	mode = Mode.IDLE
	set_home_here()
	refresh_label()



func make_statue() -> void :
	mode = Mode.IDLE
	remove_from_group("wild")
	add_to_group("statue")
	set_home_here()
	refresh_label()






func mock_lunge(target_pos: Vector3) -> void :
	var from: = global_position
	var dir: = target_pos - from
	dir.y = 0.0
	if dir.length() < 0.05:
		return
	dir = dir.normalized()
	facing = dir
	mock_attack()
	var to: = from + dir * clampf(dir.length() * 0.5, 0.3, 0.9)
	var tw: = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(self, "global_position", to, 0.12)
	tw.tween_property(self, "global_position", from, 0.22)


func mock_attack() -> void :
	var can: = PokemonSprites.resolve_chain(look_species(), ["Attack", "Strike"])
	if can != "":
		_pmd_play(can, true, 0, false, 0.0)


func mock_flinch() -> void :
	var can: = PokemonSprites.resolve_chain(look_species(), ["Hurt", "Cringe", "Pain"])
	if can != "":
		_pmd_play(can, true, 0, false, 0.0)



func disperse() -> void :


	remove_from_group("cornered")
	remove_from_group("statue")
	remove_from_group("wounded")
	leaving = true
	if sprite != null:
		var tw: = create_tween()
		tw.tween_property(sprite, "modulate:a", 0.0, 0.35)
		tw.tween_callback(queue_free)
	else:
		queue_free()



func is_boss() -> bool:
	var ev = Game.rescue_event if Game != null else null
	return ev != null and is_instance_valid(ev) and ev.boss == self







func make_wounded(cond: String) -> void :
	if not WildWoundedScript.is_condition(cond):
		return
	wounded = cond
	if mon != null:
		mon.make_good_specimen()
	is_wild = false
	remove_from_group("wild")
	add_to_group("wounded")
	set_home_here()
	mode = Mode.IDLE
	sprite.modulate = Color.WHITE
	if wounded_fx == null or not is_instance_valid(wounded_fx):
		wounded_fx = WildWoundedFxScript.new()
		wounded_fx.body = self
		wounded_fx.cond = cond
		get_parent().add_child(wounded_fx)
	refresh_label()





func shed_wounded() -> void :
	wounded = ""
	remove_from_group("wounded")
	if wounded_fx != null and is_instance_valid(wounded_fx):
		wounded_fx.queue_free()
	wounded_fx = null
	leaving = true
	_leave_t = 1.2
	_leave_to = global_position


func cure_wounded() -> void :
	wounded = ""
	remove_from_group("wounded")
	if wounded_fx != null and is_instance_valid(wounded_fx):
		wounded_fx.queue_free()
	wounded_fx = null
	sprite.modulate = Color.WHITE
	make_friend(WildWoundedScript.START_FRIEND)








func make_friend(f: int) -> void :
	friend = WildFriendScript.clamp_f(f)
	is_wild = false
	remove_from_group("wild")
	remove_from_group("cornered")
	remove_from_group("wounded")
	add_to_group("friend")
	_amb_end()
	mode = Mode.FOLLOW
	follow_slot = _friend_slot()
	set_home_here()
	if friend_bar == null or not is_instance_valid(friend_bar):
		friend_bar = WildFriendBarScript.new()
		friend_bar.body = self
		get_parent().add_child(friend_bar)
	refresh_label()
	if get_tree() != null:
		Game.track_friend(self)



func set_friend_value(f: int) -> void :
	friend = WildFriendScript.clamp_f(f)



func friend_bar_title() -> String:


	return str(species)



func _friend_slot() -> int:
	var n: = 0
	var tree: = get_tree()
	if tree == null:
		return 0
	for f in tree.get_nodes_in_group("friend"):
		if f != self:
			n += 1
	return n




func shed_friend() -> void :
	friend = -1
	remove_from_group("friend")
	if friend_bar != null and is_instance_valid(friend_bar):
		friend_bar.queue_free()
	friend_bar = null
	queue_free()



func _amb_mark_clear() -> void :
	if _amb_mark != null and is_instance_valid(_amb_mark):
		_amb_mark.queue_free()
	_amb_mark = null




func _amb_body(delta: float) -> void :
	var spec: Dictionary = WildActs.MARK.get(_amb, {})
	if spec.is_empty():
		_amb_deform = Vector2.ONE
		return
	match String(spec.deform):
		"breathe":
			var s: float = sin(_amb_body_t * TAU * 1.6)
			_amb_deform = Vector2(1.0 - 0.03 * s, 1.0 + 0.03 * s)
		"punch":
			if _amb_mark != null and is_instance_valid(_amb_mark):
				_amb_deform = WildActs.PUNCH_BODY[_amb_mark.frame_index() % 4]
		_:
			_amb_deform = Vector2.ONE
	_amb_body_t += delta



func _head_fx(fx: String) -> void :
	var e: Dictionary = PmdFx.entry(fx)
	if e.is_empty():
		return

	var role: = {"scale": WildActs.BUBBLE_H / (float(e.frame[1]) * PmdFx.FX_PIXEL_M), "billboard": true, "no_depth_test": true, "over": WildActs.FX_EVERY}
	_vfx().pmd_fx(fx, global_position + Vector3(0, look_height() + 0.2, 0), facing, role)


func _flat_d(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()



func _amb_partner_near() -> Creature:
	var best: Creature = null
	var best_d: = WildActs.PARTNER_RANGE
	for w in get_tree().get_nodes_in_group("wild"):
		var c: = w as Creature
		if c == null or c == self or c.species != species or c._amb != "" or c.mode != Mode.WANDER or c.leaving:
			continue
		var d: = _flat_d(c.global_position)
		if d <= best_d:
			best = c
			best_d = d
	return best



func _amb_grass_near() -> bool:
	for g in get_tree().get_nodes_in_group("tall_grass"):
		var half: Vector2 = g.size / 2.0
		var dx: = maxf(absf(global_position.x - g.global_position.x) - half.x, 0.0)
		var dz: = maxf(absf(global_position.z - g.global_position.z) - half.y, 0.0)
		if Vector2(dx, dz).length() <= WildActs.GRAZE_RANGE:
			return true
	return false



func _amb_water_near() -> bool:
	var rects: Array = _game().water_rects()
	return not rects.is_empty() and Water.distance_to_water(rects, global_position.x, global_position.z) <= WildActs.DRINK_RANGE





const LEAVE_WALK_MAX: = 12.0
const LEAVE_FADE: = 0.5
const LEAVE_SINK: = 0.6
const EMERGE_DROP: = 0.8

func leave_pool(to: Vector3) -> void :
	SpikeLog.mark("leave:%s" % String(species))
	leaving = true
	_leave_to = to
	_leave_t = LEAVE_WALK_MAX

	refresh_label()


func _leave_walk(delta: float) -> Vector3:
	var v: = _leave_to - global_position
	v.y = 0.0
	_leave_t -= delta
	if _leave_to.is_finite() and v.length() > 0.3 and _leave_t > 0.0:
		return v.normalized() * 0.6
	if not _vanishing:
		_vanishing = true
		remove_from_group("wild")
		refresh_label()
		_vanish(combat.swimmer)
	return Vector3.ZERO


func _vanish(sink: bool) -> void :
	SpikeLog.mark("vanish:%s" % String(species))
	var tw: = create_tween().set_parallel(true).set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for g in find_children("*", "GeometryInstance3D", true, false):
		tw.tween_property(g, "transparency", 1.0, LEAVE_FADE)
	if sink:
		tw.tween_property(self, "global_position:y", global_position.y - LEAVE_SINK, LEAVE_FADE)
	tw.chain().tween_callback(queue_free)



func emerge() -> void :
	SpikeLog.mark("emerge:%s" % String(species))
	var rest: = global_position
	global_position = rest + Vector3(0, - EMERGE_DROP, 0)
	reset_physics_interpolation()
	mode = Mode.IDLE
	var tw: = create_tween().set_parallel(true).set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for g in find_children("*", "GeometryInstance3D", true, false):
		g.transparency = 1.0
		tw.tween_property(g, "transparency", 0.0, LEAVE_FADE)
	tw.tween_property(self, "global_position", rest, LEAVE_FADE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback( func():
		if is_instance_valid(self) and mode == Mode.IDLE:
			mode = Mode.WANDER)





func _wander_point() -> Vector3:
	var space: = get_world_3d().direct_space_state
	var shape: = SphereShape3D.new()
	shape.radius = 0.5
	var q: = PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collide_with_areas = false
	for attempt in 8:
		var a: = randf() * TAU
		var r: = sqrt(randf()) * wander_radius
		var p: Vector3 = _home + Vector3(cos(a) * r, 0.0, sin(a) * r)
		var floor_ray: = PhysicsRayQueryParameters3D.create(
			Vector3(p.x, global_position.y + 4.0, p.z), Vector3(p.x, global_position.y - 4.0, p.z))
		floor_ray.collide_with_areas = false
		var floor_hit: = space.intersect_ray(floor_ray)
		if floor_hit.is_empty():
			continue
		p.y = floor_hit.position.y
		if absf(p.y - _ground_y) > 0.6:
			continue
		q.transform = Transform3D(Basis(), p + Vector3(0, 0.8, 0))
		if not space.intersect_shape(q, 1).is_empty():
			continue


		var look: = PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.8, 0), 
			p + Vector3(0, 0.8, 0), 1)
		look.collide_with_areas = false
		if space.intersect_ray(look).is_empty():
			return p
	return _home




const FOLLOW_LEAD: = 1.0
const FOLLOW_SPACING: = 0.9

const FOLLOW_STOP: = 0.35

const FOLLOW_SPEED: = 4.6
const FOLLOW_RUN: = 7.6

const FOLLOW_LOST: = 18.0


const ACT_COME_S: = 8.0
const ACT_ORBIT_S: = 6.0
const ACT_PLAY_S: = 8.0
const ORBIT_RATE: = 1.4

const BUMP_SPEED: = 1.5
const BUMP_TIME: = 0.1

const NIGHT_SPEED: = 0.5

const BUBBLE_REPEAT: = 0.9






var piloted: = false:
	set(v):
		piloted = v
		var cs: = get_node_or_null("CollisionShape3D") as CollisionShape3D
		if cs != null and cs.shape is CapsuleShape3D:
			(cs.shape as CapsuleShape3D).radius = minf(_body_radius, PILOT_RADIUS) if v else _body_radius
const PILOT_RADIUS: = 0.34


var pilot_push: = Vector3.ZERO




const PILOT_LEASH: = 10.0


func _pilot_logic() -> Vector3:
	if pilot_push != Vector3.ZERO:
		return pilot_push
	var p = get_tree().get_first_node_in_group("player")
	if p == null or not p.controls_enabled or _game().is_busy():
		return Vector3.ZERO
	var input: = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var yaw: float = p._camera_yaw()
	if yaw != 0.0:
		input = input.rotated( - deg_to_rad(yaw))
	var speed: float = p.run_speed if Input.is_action_pressed("run") else p.walk_speed
	var want: = Vector3(input.x, 0.0, input.y) * speed


	var away: = Vector3(global_position.x - p.global_position.x, 0.0, global_position.z - p.global_position.z)
	if away.length() >= PILOT_LEASH and want.dot(away) > 0.0:
		var out: = away.normalized()
		want -= out * want.dot(out)
	return want


func _follow_logic(delta: float) -> Vector3:

	var player = get_tree().get_first_node_in_group("player")
	if player == null:
		return Vector3.ZERO






	for l in get_tree().get_nodes_in_group("flat_ledge"):
		var me: Vector3 = l.to_local(global_position)
		if me.z < 0.0 and me.z > -0.8 and l.to_local(player.global_position).z > 0.0:
			var out: Vector3 = l.global_transform.basis.z.normalized()
			hop(global_position + out * 1.6)
			return Vector3.ZERO
	var player_still: = Vector2(player.velocity.x, player.velocity.z).length() < 0.1



	if friend >= 0:
		var moved: = global_position.distance_to(_last_seen_pos)
		_last_seen_pos = global_position
		var gap: = global_position.distance_to(player.global_position)
		if gap > WildFriendScript.distance(friend) + 1.0 and moved < 0.02:
			_stuck_s += delta
		else:
			_stuck_s = 0.0
		if _stuck_s > 2.5:
			_stuck_s = 0.0
			_to_trail(player)
			return Vector3.ZERO



	if player.controls_enabled and player.focus_target() == self and player_still:
		var look: Vector3 = player.global_position - global_position
		look.y = 0.0
		if look.length() > 0.01:
			facing = look.normalized()
		return Vector3.ZERO


	if combat != null and combat.fish:


		if global_position.distance_to(player.global_position) > FISH_RECALL:
			_game().recall(follow_slot)
			return Vector3.ZERO


		var spot: = Water.nearest_point_inside(_game().water_rects(), 
			player.global_position.x, player.global_position.z, 1.2)
		if not spot.is_finite():
			return Vector3.ZERO


		return _step_to(Vector3(spot.x, global_position.y, spot.y), 0.05)
	if global_position.distance_to(player.global_position) > FOLLOW_LOST:
		_to_trail(player)
		return Vector3.ZERO

	if player_still and friend >= 0 and not seated:
		return _friend_settle(player, delta)

	if player_still:
		var slot: = _step_to(_ring_target(player))
		if slot == Vector3.ZERO:
			var look: Vector3 = player.global_position - global_position
			look.y = 0.0
			if look.length() > 0.01:
				facing = look.normalized()
		return slot



	var lead: = _trail_lead()
	var target: Vector3 = player.trail_point(lead)



	if is_on_wall() and target.y < _ground_y - LEDGE_HOP_DROP:
		hop(target)
		return Vector3.ZERO
	return _step_to(target)





const SETTLE_BAND: = 0.5

const FISH_RECALL: = 9.0
const FIDGET_MIN: = 2.5
const FIDGET_MAX: = 6.0
const FIDGET_REACH: = 1.3

func _friend_settle(player, delta: float) -> Vector3:
	var off: Vector3 = global_position - player.global_position
	off.y = 0.0
	var d: = off.length()
	var want: float = WildFriendScript.distance(friend)
	if d > want + SETTLE_BAND or d < want - SETTLE_BAND:



		var dir: = off / d if d > 0.05 else facing
		return _step_to(player.global_position + dir.normalized() * want)
	if d > 0.01:
		facing = - off / d
	_fidget_t -= delta
	if _fidget_t <= 0.0:
		_fidget_t = randf_range(FIDGET_MIN, FIDGET_MAX)
		var a: = randf() * TAU
		var r: = randf_range(0.4, FIDGET_REACH)
		var spot: Vector3 = global_position + Vector3(cos(a), 0.0, sin(a)) * r

		var to_p: Vector3 = spot - player.global_position
		to_p.y = 0.0
		if to_p.length() > want:
			spot = player.global_position + to_p.normalized() * want
		_fidget_to = spot
	if _fidget_to != Vector3.INF and global_position.distance_to(_fidget_to) > 0.3:
		return _step_to(_fidget_to) * 0.45
	_fidget_to = Vector3.INF
	return Vector3.ZERO




func _ring_target(player) -> Vector3:
	var n: = maxi(ring_count, 1)
	var ang: = TAU * float(ring_slot) / float(n)
	var rad: = ring_radius
	if friend >= 0 and not seated:



		rad = maxf(ring_radius, WildFriendScript.distance(friend))
	var t: Vector3 = player.global_position + Vector3(cos(ang), 0.0, sin(ang)) * rad
	var g: float = _game().ground_y(t, player.global_position.y)
	if absf(g - player.global_position.y) > 0.6:
		return global_position
	t.y = g
	return t



func _step_to(target: Vector3, stop_distance: = FOLLOW_STOP) -> Vector3:
	var v: = target - global_position
	v.y = 0.0
	var d: = v.length()
	if d < stop_distance:
		return Vector3.ZERO
	var walk: = FOLLOW_SPEED
	var run: = FOLLOW_RUN
	if friend >= 0:


		walk = WildFriendScript.speed(friend)
		run = walk * 1.6
	return v / d * clampf(d * 2.0, walk, run) * clampf(d / 0.8, 0.3, 1.0) * _speed_scale()


func _speed_scale() -> float:
	return NIGHT_SPEED if night else 1.0



func mood() -> String:
	return MonScript.mood(mon.friend) if mon != null else "Content"





func set_act(a: Act) -> void :
	sit_stop_distance = FOLLOW_STOP
	act = a
	_act_left = 0.0
	_act_angle = INF
	_come_hop = false
	_napping = a == Act.NAP or a == Act.REST
	_zzz_t = 0.0
	_bubble_t = 0.0
	sit_target = Vector3.INF
	match a:
		Act.COME:
			_act_left = ACT_COME_S
		Act.ORBIT:
			_act_left = ACT_ORBIT_S
		Act.PLAY:
			_act_left = ACT_PLAY_S
		_:
			_act_left = 0.0
	if _napping or a == Act.ASK or a == Act.SIT or a == Act.CHAT:
		velocity = Vector3.ZERO




func clear_act() -> void :
	sit_stop_distance = FOLLOW_STOP
	act = Act.NONE
	_act_left = 0.0
	_come_hop = false
	_napping = false
	_zzz_t = 0.0
	_bubble_t = 0.0
	sit_target = Vector3.INF
	chase_goal = Vector3.INF
	chase_lead = false
	fetch_target = Vector3.INF




func _act_logic(delta: float) -> Vector3:
	var player = get_tree().get_first_node_in_group("player")
	if player == null:
		return Vector3.ZERO
	if _act_left > 0.0:
		_act_left -= delta
		if _act_left <= 0.0:
			clear_act()
			return Vector3.ZERO
	match act:
		Act.NAP, Act.REST:

			_zzz_t -= delta
			if _zzz_t <= 0.0:
				_zzz_t = 1.2
				_moves().play_status_fx(self, "sleep", true)
			return Vector3.ZERO
		Act.ASK:

			var ask: Vector3 = player.global_position - global_position
			ask.y = 0.0
			if ask.length() > 0.01:
				facing = ask.normalized()
			_bubble_t -= delta
			if _bubble_t <= 0.0:
				_bubble_t = BUBBLE_REPEAT
				_vfx().popup(global_position + Vector3(0, look_height() + 0.6, 0), "...", 
					Color.WHITE, 1.0, "info", 0, str(get_instance_id()))
			return Vector3.ZERO
		Act.SIT:


			if not sit_target.is_finite():
				return Vector3.ZERO
			return _step_to(sit_target, sit_stop_distance)
		Act.CHAT:
			return Vector3.ZERO
		Act.FETCH:

			if not fetch_target.is_finite():
				return Vector3.ZERO
			return _step_to(fetch_target)
		Act.COME:
			var to: Vector3 = player.global_position - global_position
			to.y = 0.0
			var d: float = to.length()
			if d <= come_radius:
				if to.length() > 0.01:
					facing = to.normalized()

				if not _come_hop and (mood() == "Happy" or mood() == "Devoted"):
					_come_hop = true
					react_pet()
				return Vector3.ZERO
			return to.normalized() * FOLLOW_SPEED * _speed_scale()
		Act.ORBIT:
			if not is_finite(_act_angle):
				var off: Vector3 = global_position - player.global_position
				_act_angle = atan2(off.z, off.x)
			_act_angle += ORBIT_RATE * delta
			var t: Vector3 = player.global_position + Vector3(cos(_act_angle), 0.0, sin(_act_angle)) * ring_radius
			var g: float = _game().ground_y(t, player.global_position.y)
			if absf(g - player.global_position.y) > 0.6:
				return Vector3.ZERO
			return _step_to(Vector3(t.x, g, t.z))
		Act.PLAY:


			if chase_goal.is_finite():
				return _step_to(chase_goal)
			var partner: Node3D = _nearest_companion()
			if partner == null:
				return Vector3.ZERO
			var to: Vector3 = partner.global_position - global_position
			to.y = 0.0
			if to.length() < 0.6:
				return Vector3.ZERO
			return to.normalized() * FOLLOW_RUN * 0.45 * _speed_scale()
	return Vector3.ZERO



func _nearest_companion() -> Node3D:
	var best: Node3D = null
	var best_d: = INF
	for n in get_tree().get_nodes_in_group("companion"):
		if n == self or not is_instance_valid(n):
			continue
		var d: = global_position.distance_to(n.global_position)
		if d < best_d:
			best_d = d
			best = n
	return best




func bump(dir: Vector3) -> void :
	if _bump_t > 0.0 or act == Act.NAP or act == Act.ASK or act == Act.SIT or act == Act.REST\
	or act == Act.CHAT or act == Act.FETCH:
		return
	dir.y = 0.0
	if dir.length() < 0.001:
		return
	_bump_vel = dir.normalized() * BUMP_SPEED
	_bump_t = BUMP_TIME
	squash = -0.15



const LEDGE_HOP_DROP: = 0.4




func hop(to: Vector3) -> void :
	if hopping:
		return
	hopping = true
	velocity = Vector3.ZERO
	Audio.play_at("sfx/world/ledge_hop", global_position, -6.0)
	var mask: = collision_mask
	collision_mask = 0
	var from: = global_position
	var tw: = create_tween()
	tw.tween_method( func(t): global_position = from.lerp(to, t) + Vector3(0, sin(t * PI) * 0.6, 0), 0.0, 1.0, 0.4)
	await tw.finished
	collision_mask = mask
	velocity = Vector3.ZERO
	hopping = false




func fly_to(to: Vector3, secs: float) -> void :
	if hopping:
		return
	hopping = true
	velocity = Vector3.ZERO
	var from: = global_position
	var d: = to - from
	d.y = 0.0
	if d.length() > 0.1:
		facing = d.normalized()
	var tw: = create_tween()
	tw.set_speed_scale(_battle().fight_speed())
	tw.tween_method( func(t: float): global_position = from.lerp(to, t) + Vector3(0, sin(t * PI) * 0.5, 0), 0.0, 1.0, secs)\
	.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	velocity = Vector3.ZERO
	hopping = false





func psy_toss(lift: float, rise: float, hold: float, to: Vector3, fly: float, on_throw: Callable) -> void :
	if hopping:
		return
	hopping = true
	velocity = Vector3.ZERO
	var from: = global_position
	var top: = from + Vector3(0, lift, 0)
	var land: = Vector3(to.x, from.y, to.z)
	var tw: = create_tween()
	tw.set_speed_scale(_battle().fight_speed())
	tw.tween_method( func(t: float): global_position = from.lerp(top, 1.0 - pow(1.0 - t, 3.0)), 0.0, 1.0, rise)
	tw.tween_method( func(t: float): global_position = top + Vector3(sin(t * 70.0) * 0.03, 0, 0), 0.0, hold, hold)
	await tw.finished
	on_throw.call()
	if not is_instance_valid(self) or not alive():
		hopping = false
		return
	var tw2: = create_tween()
	tw2.set_speed_scale(_battle().fight_speed())
	tw2.tween_method( func(t: float):
		var e: = 1.0 - pow(1.0 - t, 2.0)
		var p: = top.lerp(land, e)
		p.y = lerpf(top.y, land.y, t * t) + sin(t * PI) * minf(0.6, 0.15 * from.distance_to(land))
		global_position = p, 0.0, 1.0, fly)
	tw2.tween_method( func(t: float): global_position = land + Vector3(0, sin(t * PI) * 0.12, 0), 0.0, 1.0, 0.2)
	await tw2.finished
	global_position = land
	velocity = Vector3.ZERO
	hopping = false



func react_pet() -> void :
	if hopping or sprite == null:
		return
	hopping = true
	var from: = global_position
	var tw: = create_tween()
	tw.tween_method( func(t): global_position = from + Vector3(0, sin(t * PI) * 0.25, 0), 0.0, 1.0, 0.35)
	await tw.finished
	global_position = from
	hopping = false
	squash = -0.2
	_vfx().pet_hearts(self)



func react_feed() -> void :
	if hopping or sprite == null:
		return
	hopping = true
	var from: = global_position
	var tw: = create_tween()
	tw.tween_method( func(t): global_position.y = from.y + absf(sin(t * PI * 2.0)) * 0.07, 0.0, 1.0, 0.4)
	await tw.finished
	global_position = from
	hopping = false
	var mouth: = global_position + facing * 0.3 + Vector3(0, look_height() * 0.5, 0)
	_vfx().pmd_fx("puff_white", mouth, facing, {"scale": 0.5})



func _to_trail(player) -> void :
	global_position = player.trail_point(_trail_lead())




func _trail_lead() -> float:
	if friend >= 0:
		return WildFriendScript.distance(friend) + follow_slot * FOLLOW_SPACING
	return FOLLOW_LEAD + trail_slot * FOLLOW_SPACING




func reset_battle_mods() -> void :
	combat.reset_battle_mods()


func hold_attacks(secs: float) -> void :
	combat.hold_attacks(secs)


func aim_dir() -> Vector3:
	return combat.aim_dir()



func start_dash(mv: Dictionary, dir: Vector3, miss: Node = null) -> void :
	combat.start_dash(mv, dir, miss)



func struggle() -> void :
	combat.struggle()



func clear_cooldowns() -> void :
	combat.clear_cooldowns()





func take_damage(amount: int, dir: Vector3, knock: = 8.0, opts: = {}) -> float:
	if mode == Mode.FAINTED:
		return 0.0
	if recalling:
		return 0.0
	if evolving:
		if amount > 0:
			_vfx().popup(head_pos(1.0), "No effect!", Color(0.8, 0.9, 1.0), 0.9)
		return 0.0


	if amount > 0 and dir.length_squared() > 0.0:
		var crit: bool = opts is Dictionary and bool(opts.get("crit", false))
		var eff: float = float(opts.get("eff", 1.0)) if opts is Dictionary else 1.0
		var heavy: bool = float(amount) * 3.0 > float(maxi(max_hp, 1))
		if crit or eff > 1.0 or heavy or combat.prepare_id == "focus_punch":
			combat.interrupt_prepare()
		_pmd_hurt()
	var hp_before: = hp
	var src = opts.get("source") if opts is Dictionary else null
	var imp: = 0.0

	if amount > 0 and dir.length_squared() > 0.0 and src != null and is_instance_valid(src):
		imp = Combatant.impact_secs(float(amount) / float(maxi(max_hp, 1)), 
			bool(opts.get("crit", false)), float(opts.get("eff", 1.0)), 
			amount >= hp_before, bool(opts.get("final", true)), true, float(opts.get("stop_base", 0.07)))
		if opts is Dictionary and opts.has("stop") and float(opts.stop) >= 0.0:
			imp = float(opts.stop)
		if imp > 0.0:
			combat.enter_impact(imp, "target")
			if src.has_method("enter_impact"):
				src.enter_impact(imp, "attacker")



	var hp_hit: = amount
	var grab: Node = null
	var grab_mv: Dictionary = {}
	if amount > 0 and is_instance_valid(src):
		var grabs: Array = []
		if is_instance_valid(combat.binding):
			grabs.append(combat.binding)
		grabs.append_array(combat.extra_bindings)
		for h in grabs:
			if is_instance_valid(h) and h.user == self and h.foe == src and not h.reaching:
				grab = h
				break
		if grab != null:
			grab_mv = Dex.move_for(String(opts.get("move", "")) if opts is Dictionary else "", String(src.species))

			if grab.ranged and String(grab_mv.get("kind", "")) in ["dash", "arc", "multi_arc"]:
				hp_hit = maxi(1, int(ceil(float(amount) * 0.5)))

	var endure: = combat.endure_t > 0.0 and not (opts is Dictionary and String(opts.get("kind", "")) == "destiny_bond")
	hp = maxi(hp - hp_hit, mini(hp, maxi(hp_floor, 1 if endure else 0)))
	if endure and hp == 1 and hp_before > 1 and hp_hit >= hp_before:
		_vfx().popup(head_pos(0.9), "ENDURED!", Color("ffe890"), 1.0, "status")
		_vfx().timed_aura(self, "_gold", 0.6)
	if grab != null and is_instance_valid(grab):
		grab.foe_hit(src, grab_mv)
	if is_instance_valid(combat.binding):
		combat.binding.damaged(self)
	if mon:
		mon.hp = hp

	var k: = dir * knock * Combatant.KNOCKBACK_SCALE * sqrt(cast_scale)
	if hp < hp_before:
		damage_applied.emit(hp_before - hp, opts if opts is Dictionary else {})
	combat.check_held_berry()
	if combat.in_impact():
		combat.queue_knock(k)
	else:
		combat._knock = k


	if amount > 0 and not (opts is Dictionary and bool(opts.get("grip", false))):


		_vfx().flash_white(self, maxf(imp, 0.12))
	refresh_label()
	if hp == 0:
		if immortal:
			hp = max_hp
			if mon:
				mon.hp = hp
			_vfx().popup(head_pos(1.1), "KO! (refilled)", Color(1, 0.4, 0.4))
			refresh_label()
			return imp
		combat.resolve_grudge(opts if opts is Dictionary else {})
		combat.resolve_destiny_bond()
		_faint()
	return imp


func _faint() -> void :
	cancel_status_gesture()
	combat.disable_t = 0.0
	combat.disable_move = ""
	combat.imprison_t = 0.0
	combat.grudge = false
	combat.restore_mimic()
	combat.cancel_binding()
	combat.clear_rage()
	Audio.play_at("sfx/pokemon/faint", global_position)
	Audio.cry(species, global_position, 0.7)
	mode = Mode.FAINTED
	_faint_land = _faint_land_point()
	if combat != null:
		combat._dig_surface()
	_pmd_faint()
	$CollisionShape3D.set_deferred("disabled", true)
	label.visible = false
	fainted.emit(self)
	if is_wild and not get_meta("persist_fainted", false):
		var tw: = create_tween()
		tw.tween_property(sprite, "modulate:a", 0.0, 0.8)
		tw.tween_callback(queue_free)





func _faint_land_point() -> Vector3:
	if combat.locomotion == "ground":
		return Vector3.INF
	var g: Node = _game()
	if g == null:
		return Vector3(global_position.x, _ground_y, global_position.z)
	if g.surface_at(global_position.x, global_position.z) != Water.Surface.GROUND:
		var p: Vector2 = Water.nearest_ground(g.water_rects(), global_position.x, global_position.z)
		if p.is_finite():
			var gy: float = g.ground_y(Vector3(p.x, global_position.y + 3.0, p.y), _ground_y)
			return Vector3(p.x, gy, p.y)
	return Vector3(global_position.x, _ground_y, global_position.z)



func hide_label_for(secs: float) -> void :
	_callout_hide_until = Time.get_ticks_msec() + int(secs * 1000.0)
	refresh_label()





func hide_nameplate_now() -> void :
	if _wild_nameplate != null:
		_wild_nameplate.requested = false
		_wild_nameplate.visible = false


func refresh_label() -> void :
	hide_nameplate_now()
	if label == null:
		return
	if _callout_hide_until > Time.get_ticks_msec():
		label.visible = false
		return
	if trainer_owned:
		label.text = npc_name
		label.visible = true
		return
	var in_fight: = mode == Mode.BATTLE_AI or mode == Mode.PLAYER or mode == Mode.REMOTE or mode == Mode.DUMMY





	label.visible = not (leaving and not is_in_group("wild")) and mode != Mode.FAINTED and (is_wild or in_fight)\
	and not (_amb_mark != null and is_instance_valid(_amb_mark))\
	and friend < 0 and wounded == ""

	var g: Node = _battle()
	if g and g.in_battle and (g.allies.has(self) or self == g.wild or g.extra_foes.has(self) or g.guest_allies.has(self)):
		label.visible = false
	var st: = ("  [%s]" % combat.status.to_upper()) if combat.status != "" else ""
	if combat.wet:
		st += "  [WET]"
	if combat.stagger_t > 0.0:
		st += "  [EXHAUSTED]"
	if in_fight:
		label.text = "%s Lv%d  %d/%d%s" % [species, level, hp, max_hp, st]
	else:
		label.text = "%s Lv%d" % [species, level]
		if _wild_nameplate != null and is_wild and not trainer_owned and mon != null:
			_wild_nameplate.update_mon(mon)
			_wild_nameplate.requested = label.visible
			label.visible = false










var _dig_jitter: = 0.0
var _dig_jit_last: = 0.0
var _dig_jit_sum: = 0.0


func set_dig_jitter(x: float) -> void :
	_dig_jitter = x


static func dig_jitter_apply(spr: Sprite3D, h: float, x: float, last: float, sum: float) -> Array:
	if is_equal_approx(spr.position.x, sum):
		spr.position.x -= last * h
	spr.position.x += x * h
	return [x, spr.position.x]


func _dig_jitter_body() -> void :
	if sprite == null or (_dig_jitter == 0.0 and _dig_jit_last == 0.0):
		return
	var r: = dig_jitter_apply(sprite, look_height(), _dig_jitter, _dig_jit_last, _dig_jit_sum)
	_dig_jit_last = float(r[0])
	_dig_jit_sum = float(r[1])


func _float_bob(cd: float) -> void :
	if sprite == null or combat == null or not combat.floats():
		if sprite != null and sprite.position.y != 0.0:
			sprite.position.y = 0.0
		return
	var flying: = combat.can_fly()
	_bob_t_vis += cd * (BOB_FLY_SPEED if flying else BOB_HOVER_SPEED)
	sprite.position.y = sin(_bob_t_vis + _bob_phase) * (BOB_FLY if flying else BOB_HOVER)






func _screen_facing() -> Vector3:
	var visual: = facing
	if _status_gesture == "tail_whip":
		visual = visual.rotated(Vector3.UP, TAU * clampf(_status_gesture_t / 0.24, 0.0, 1.0))
	if not is_inside_tree():
		return visual
	var rig: Node = get_tree().get_first_node_in_group("camera_rig")
	if rig == null:
		return visual
	var yaw: = float(rig._yaw_off)
	if yaw == 0.0:
		return visual
	var d: = Vector2(visual.x, visual.z).rotated(deg_to_rad(yaw))
	return Vector3(d.x, 0.0, d.y)


func _animate(delta: float, moving: bool) -> void :
	if _look.is_empty():
		apply_look()
	if not _pmd().is_empty():
		_pmd_tick(delta)
		if Engine.get_physics_frames() % 15 == 0:
			refresh_label()
		return
	_anim_t += delta * ((11.0 if combat.sprinting else 7.0) if moving else (1.0 if act == Act.ASK else 2.0))
	var step: = int(_anim_t) if combat.status != "sleep" else 0
	PokemonSprites.animate(sprite, _look, _screen_facing(), step)
	if Engine.get_physics_frames() % 15 == 0:
		refresh_label()





func _pmd() -> Dictionary:
	return _look.get("pmd", {})




func play_move_anim(mv: Dictionary) -> void :
	if String(mv.get("id", "")) in Combatant.STATUS_GESTURES or String(mv.get("id", "")) in Combatant.DEFENSE_BUFFS or String(mv.get("id", "")) in Combatant.OTHER_SELF_BUFFS:
		return
	if String(mv.get("id", "")) in Combatant.WIND_MOVES and combat.can_fly():
		if _wind_t < 0.0:
			var wl: Dictionary = StyleA.params(mv).get("wing_lift", {})
			begin_wind_move(float(wl.get("lift", 0.15)), float(wl.get("hold", 0.0)))
		release_wind_move()
		return
	if _pmd().is_empty():
		return
	var chains: = PokemonSprites.pmd_anims()
	var chain: Array = chains.moves.get(String(mv.get("id", "")), chains.kinds.get(String(mv.get("kind", "")), []))
	var pose: = String(StyleA.params(mv, species).pose)
	if pose != "":
		chain = [pose] + chain
	var name: = PokemonSprites.resolve_chain(look_species(), chain)
	if name == "":
		return
	if _pmd_oneshot and _pmd_anim == PokemonSprites.resolve_chain(look_species(), chains.states.hurt):
		return
	var flap: Dictionary = chains.get("flap", {})
	if String(mv.get("id", "")) in flap.get("moves", []):
		var wings: = PokemonSprites.resolve_chain(look_species(), flap.get("chain", []))
		if wings != "":
			_pmd_play(wings, true)
			_pmd_flap_t = maxf(float(mv.get("duration", 0.0)), float(flap.get("secs", 0.7)))
			return
	_pmd_swing_after_run = false
	var a: Dictionary = _pmd()[name]
	var kind: = String(mv.get("kind", ""))
	var swoop: Array = chains.get("swoop", {}).get("moves", [])
	var run_walk: = PokemonSprites.resolve_chain(look_species(), chains.states.move)
	if kind == "dash" and String(mv.get("id", "")) in swoop:
		_pmd_play(name, true)
	elif kind == "dash" and DashRun.uses_run(mv) and run_walk != "":


		_pmd_play(run_walk, false)
		_pmd_run_anim = true
		_pmd_lunge_anim = name
		_pmd_swing_after_run = pose != "" and name == pose
	elif kind == "dash" and pose != "" and name == pose:
		_pmd_play(name, true, int(a.hit), true, 0.0)
		_pmd_swing_map = true
		_pmd_swing_from = float(StyleA.params(mv, species).pose_from)
	elif kind == "dash" and DashRun.uses_run(mv):


		var walk: = PokemonSprites.resolve_chain(look_species(), chains.states.move)
		if walk != "":
			_pmd_play(walk, false)
			_pmd_run_anim = true
			_pmd_lunge_anim = name
		else:
			_pmd_play(name, true, int(a.rush), true, 0.0)
	elif kind == "dash":
		_pmd_play(name, true, int(a.rush), true, 0.0)
	elif kind == "stream":
		if String(mv.id) in ["dragon_breath", "twister"]:
			_sa_breath_release = 0.0
			_sa_breath_gen = combat.prepare_gen
		var hold: = Dex.stream_active_time(mv) - Dex.prepare_time(mv) if String(mv.id) == "dragon_breath" else float(mv.get("duration", 0.0))
		_pmd_play(name, true, int(a.hit), false, hold)
	else:
		_pmd_play(name, true)




func play_prepare_pose(name: String, secs: float, frame: = -1) -> void :
	var a: Dictionary = _pmd().get(name, {})
	if a.is_empty():
		return
	_pmd_play(name, true, frame if frame >= 0 else int(a.get("hit", 0)), false, maxf(secs, 0.01))



func evade_anims() -> Array:
	var out: Array = []
	for name in Combatant.EVADE_ANIMS:
		if _pmd().has(String(name)):
			out.append(String(name))
	return out




func play_evade_anim(name: String) -> bool:
	if not _pmd().has(name):
		return false
	_pmd_play(name, true, -1, false, Combatant.EVADE_BURST)
	return true



func is_evading() -> bool:
	return combat.evade_invuln_t > 0.0 or combat.pad_hop_dodging()




const EVADE_OWNER_PLAYER: = Color(0.561, 0.941, 1.0)
const EVADE_OWNER_FOE: = Color(0.835, 0.549, 1.0)
const EVADE_AMBER: = Color(1.0, 0.702, 0.278)
const EVADE_OWNER_MIX: = 0.42
const EVADE_EXPOSED_MIX: = 0.32
const EVADE_GHOST_PERIOD: = 0.028
const EVADE_FADE: = 0.2
const EVADE_SNAP: = 0.055
const EVADE_BLINK: = Vector2(0.06, 0.1)



func evade_push_off() -> void :
	if combat.walks() and not combat.floats() and is_on_floor():
		_vfx().turn_dust(self, 1.15, 0.95)



func evade_tell(secs: float) -> void :
	_tell_total = secs
	_tell_t = secs
	_vfx().evade_fx("tell", global_position + Vector3(0, look_height() * 1.15, 0), look_height(), EVADE_OWNER_FOE, secs / maxf(combat.battle_speed(), 0.1))





func _evade_look(dt: float) -> void :
	var prot: = combat.evade_invuln_t > 0.0
	var acting: = combat.evade_t > 0.0
	var owner: = EVADE_OWNER_PLAYER if mode == Mode.PLAYER else EVADE_OWNER_FOE
	if acting and not _acting_was:
		_evade_pushed = false
		_evade_arrived = false
		_evade_ghost_n = 0
		_ghost_t = 0.0
	var u: = combat._evade_motion_u

	if acting and not _evade_pushed:
		_evade_pushed = true
		evade_push_off()
	if acting and _evade_pushed and not _evade_arrived and u >= Combatant.EVADE_BURST:
		_evade_arrived = true
		evade_push_off()


	if prot and acting and u < Combatant.EVADE_BURST\
	and _evade_ghost_n < 5:
		_ghost_t -= dt
		if _ghost_t <= 0.0:
			_ghost_t = EVADE_GHOST_PERIOD
			_evade_ghost_n += 1
			var hold: = maxf(Combatant.EVADE_BURST - u, 0.0) / maxf(combat.battle_speed(), 0.1)
			_vfx().evade_ghost(sprite, owner, 0.55 * (1.0 - float(_evade_ghost_n) / 6.0), hold, 0.22)
	if _prot_was and not prot:
		_snap_t = EVADE_SNAP
		_vfx().evade_fx("flecks", global_position + Vector3(0, look_height() * 0.5, 0), look_height(), Color(1.0, 1.0, 0.94), 0.26)
	_prot_was = prot
	if _acting_was and not acting:
		_fade_t = 0.0
	elif not acting:
		_fade_t += dt
	_acting_was = acting
	var blink: = false
	if _tell_t > 0.0:
		_tell_t -= dt
		var el: = _tell_total - _tell_t
		blink = el >= EVADE_BLINK.x and el < EVADE_BLINK.y
	var base: = base_tint()
	var white: = false
	var col: = base
	var alpha: = 1.0
	var on: = true
	if prot:
		col = base * Color.WHITE.lerp(owner, EVADE_OWNER_MIX)
		alpha = 0.62
	elif _snap_t > 0.0:
		_snap_t -= dt
		white = true
	elif blink:
		white = true
	elif acting:
		var td: = (Combatant.EVADE_TOTAL - combat.evade_t) * 1000.0
		var a: = EVADE_EXPOSED_MIX * (0.55 + 0.45 * sin(td * 0.03))
		col = base * Color.WHITE.lerp(EVADE_AMBER, a)
	elif _fade_t < EVADE_FADE:
		col = base * Color.WHITE.lerp(EVADE_AMBER, EVADE_EXPOSED_MIX * (1.0 - _fade_t / EVADE_FADE))
	else:
		on = false
	if not on:
		if _look_on:
			_look_on = false
			_translucent = false
			_set_white(false)
			sprite.modulate = base
			sprite.shaded = true
			sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		return
	_look_on = true
	if prot != _translucent:
		_translucent = prot
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED if prot else SpriteBase3D.ALPHA_CUT_DISCARD
	_set_white(white)
	sprite.shaded = not white
	sprite.modulate = base if white else Color(col.r, col.g, col.b, alpha)


var _white_on: = false




func _set_white(on: bool) -> void :
	if on == _white_on:
		return
	_white_on = on
	set_fx_tint(Color.WHITE if on else Color(1, 1, 1, 0))



func _evade_land_scale() -> Vector2:
	if combat.evade_t <= 0.0 or combat._evade_motion_u >= Combatant.EVADE_BURST:
		return Vector2.ONE
	return Vector2(0.92, 1.12)




var _whiff_t: = 0.0
const WHIFF_STUMBLE: = 0.36




func whiff_stumble(dir: Vector3) -> void :
	combat.whiff_stumble(dir)


func whiff_stumble_now(dir: Vector3) -> void :
	_whiff_t = WHIFF_STUMBLE
	_vfx().style_a_dust(global_position, look_height(), - dir.normalized(), 3, 1.0, 0.5, 0.06)


func whiff_stumbling() -> bool:
	return _whiff_t > 0.0


func _whiff_body(delta: float) -> void :
	if _whiff_t <= 0.0 or sprite == null:
		return
	_whiff_t = maxf(_whiff_t - delta * combat.battle_speed(), 0.0)
	var q: = 1.0 - _whiff_t / WHIFF_STUMBLE
	var w: = 0.16 * (1.0 - q) * cos(q * 12.0)
	sprite.scale = Vector3(1.0 + w, 1.0 - w, 1.0)
	sprite.position.y += 0.1 * look_height() * sin(PI * q)



func _pmd_hurt() -> void :
	if _pmd().is_empty():
		return
	_pmd_play(PokemonSprites.resolve_chain(look_species(), PokemonSprites.pmd_anims().states.hurt), true)





func _pmd_faint() -> void :
	if _pmd().is_empty() or _pmd().has("Faint"):
		return
	_pmd_collapse_t = 0.0
	_pmd_play("Hurt", true)




func _pmd_collapse(delta: float) -> void :
	if _pmd_collapse_t < 0.0 or _pmd_oneshot or _pmd_collapse_t >= PMD_FAINT_TIME:
		return
	_pmd_collapse_t = minf(_pmd_collapse_t + delta, PMD_FAINT_TIME)
	var k: = _pmd_collapse_t / PMD_FAINT_TIME
	sprite.scale = Vector3.ONE.lerp(PMD_FAINT_SCALE, k)
	var c: = base_tint().lerp(PMD_FAINT_TINT, k)
	sprite.modulate = Color(c.r, c.g, c.b, sprite.modulate.a)



func _pmd_faint_reset() -> void :
	if _pmd_collapse_t < 0.0:
		return
	_pmd_collapse_t = -1.0
	if sprite != null:
		sprite.scale = Vector3.ONE
		sprite.modulate = base_tint()



func _pmd_tick(delta: float) -> void :
	var pmd: = _pmd()
	if pmd.is_empty():
		return
	_pmd_update_walking()
	if _pmd_run_anim:
		if combat.dash_over() or combat._dash_run.is_empty():
			_pmd_run_anim = false
		elif DashRun.lunge_q(combat._dash_run, combat.dash_progress()) > 0.0 and pmd.has(_pmd_lunge_anim):
			var la: Dictionary = pmd[_pmd_lunge_anim]
			if _pmd_swing_after_run:
				_pmd_swing_after_run = false
				_pmd_run_anim = false
				_pmd_play(_pmd_lunge_anim, true, int(la.hit), true, 0.0)
				_pmd_swing_map = true
				_pmd_swing_from = clampf(float(combat._dash_run.t_run) / maxf(float(combat._dash_run.total), 0.001), 0.0, 0.99)
			else:
				_pmd_play(_pmd_lunge_anim, true, int(la.rush), true, 0.0)
	if _pmd_hop_tick(delta):
		return
	if _pmd_anim == "" or not pmd.has(_pmd_anim):
		_pmd_play(_pmd_state_anim(), false)
	if not pmd.has(_pmd_anim):
		return
	var a: Dictionary = pmd[_pmd_anim]
	if sprite.texture != a.texture:
		_pmd_bind(_pmd_anim)
	if _pmd_oneshot:
		if _pmd_hold >= 0:
			if _pmd_hold_dash:
				if combat.dash_t <= 0.0 and combat._lunge_t <= 0.0:
					_pmd_end()
					return
			else:
				_pmd_hold_t -= delta
				if _pmd_hold_t <= 0.0:
					_pmd_end()
					return
			if _pmd_swing_map:
				var dp: = combat.dash_progress()
				if bool(combat._sa.get("sole_print", false)):
					_pmd_frame(_pmd_frame_at(a.durations, (0.1 + 0.8 * minf(dp, 0.99999)) * _pmd_total(a)))
				elif bool(combat._sa.get("comet", false)) or bool(combat._sa.get("close_barrage", false)):
					_pmd_frame(_pmd_frame_at(a.durations, (0.12 + 0.78 * minf(dp, 0.99999)) * _pmd_total(a)))
				elif bool(combat._sa.get("roundhouse", false)):

					_pmd_frame(_pmd_frame_at(a.durations, minf(dp, 0.99999) * _pmd_total(a)))
				elif dp < _pmd_swing_from:
					_pmd_frame(0)
				else:
					var q: = clampf((dp - _pmd_swing_from) / maxf(1.0 - _pmd_swing_from, 0.001), 0.0, 1.0)
					_pmd_frame(mini(2 + int(q * 3.99), _pmd_hold))
			else:
				_pmd_frame(_pmd_hold)
			return
		if _pmd_flap_t > 0.0:
			_pmd_flap_t -= delta
			if _pmd_flap_t <= 0.0:
				_pmd_end()
				return
		elif _pmd_t >= _pmd_total(a):
			_pmd_end()
			return
	else:
		var want: = _pmd_state_anim()
		if want != "" and want != _pmd_anim:
			_pmd_play(want, false)
			a = pmd[_pmd_anim]
	_pmd_t += delta * _pmd_rate()
	var total: = _pmd_total(a)
	var t: = _pmd_t
	if mode == Mode.FAINTED:
		t = minf(t, total)
		_pmd_collapse(delta)
	elif t >= total:
		t = fmod(t, total)
	_pmd_frame(_pmd_frame_at(a.durations, t))


func _weighted_battle_walk() -> bool:
	return mode in [Mode.PLAYER, Mode.REMOTE, Mode.BATTLE_AI, Mode.DUMMY]\
	and combat.walks() and not combat.floats()



func _pmd_update_walking() -> void :
	var speed: = _battle_ground_speed if _weighted_battle_walk() else Vector2(velocity.x, velocity.z).length()
	_pmd_walking = speed > (0.15 if _pmd_walking else 0.35)




func _pmd_rate() -> float:
	if flying:
		return 1.0
	if _wind_t >= 0.0 and combat.can_fly():
		return 1.0 if (_wind_released and _wind_t > _wind_hold) else 3.0
	if _pmd_run_anim and _pmd_anim == "Walk":
		return DashRun.ANIM_X
	if _pmd_anim == "Walk":
		if _weighted_battle_walk():

			return _battle_ground_speed / maxf(move_speed, 0.1)
		return clampf(Vector2(velocity.x, velocity.z).length() / maxf(move_speed, 0.1), 0.6, 2.0)
	if _pmd_flap_t > 0.0:
		return float(PokemonSprites.pmd_anims().get("flap", {}).get("rate", 2.0))
	var r: = float(PokemonSprites.pmd_anims().get("rates", {}).get(_pmd_anim, 1.0))
	return r * 0.5 if act == Act.ASK else r



func _pmd_state_anim() -> String:
	var st: Dictionary = PokemonSprites.pmd_anims().states
	if mode == Mode.FAINTED:
		return _pmd_pick(st.faint)
	if flying:
		return _pmd_pick(["Fly", "Hover"])
	if combat.stagger_t > 0.0:
		return _pmd_pick(st.stagger)
	if combat.status == "sleep" or _napping or _asleep or _amb == "rest":
		return _pmd_pick(st.sleep)
	if _wind_t >= 0.0 and combat.can_fly():
		return _pmd_pick(["Fly", "Hover"])
	if combat.prepare_t > 0.0:
		return _pmd_pick(st.prepare)
	if combat.floats():

		return _pmd_pick(st.fly)
	if _pmd_in_jump():
		return _pmd_pick(st.airborne)
	if _pmd_walking:
		return _pmd_pick(st.move)
	return _pmd_pick(st.idle)




func _pmd_in_jump() -> bool:
	return is_airborne() or hopping or (combat != null and combat.air_t > 0.0)









func _pmd_hop_tick(delta: float) -> bool:
	var hop: Dictionary = _pmd().get("Hop", {})
	if hop.is_empty() or combat == null or combat.floats():
		return false
	if _pmd_oneshot and _pmd_anim != "Hop":
		return false
	var frames: = int(hop.get("frames", 0))
	if frames <= 0:
		return false
	var hf: Dictionary = PokemonSprites.pmd_anims().get("hop_frames", {})
	var rise: = clampi(int(hf.get("rise", 1)), 0, frames - 1)
	var fall: = clampi(int(hf.get("fall", 5)), 0, frames - 1)
	var airborne: = _pmd_in_jump()
	if airborne and not _pmd_hop_was_air:
		_pmd_hop_t = HOP_TAKEOFF_HOLD
		_pmd_hop_land = false
		_pmd_hop_prev_y = global_position.y
	elif not airborne and _pmd_hop_was_air:
		_pmd_hop_t = HOP_LAND_HOLD
		_pmd_hop_land = true
	_pmd_hop_was_air = airborne
	if _pmd_hop_t >= 0.0:
		_pmd_hop_t -= delta
		_pmd_play("Hop", false)
		_pmd_frame(0)
		if _pmd_hop_t <= 0.0:
			_pmd_hop_t = -1.0
			if _pmd_hop_land:
				_pmd_hop_land = false
				_pmd_play(_pmd_state_anim(), false)
		return true
	if not airborne:
		return false
	var dy: = global_position.y - _pmd_hop_prev_y
	_pmd_hop_prev_y = global_position.y
	_pmd_play("Hop", false)
	_pmd_frame(rise if dy > 0.0 else fall)
	return true



func _pmd_pick(chain: Array) -> String:
	var name: = PokemonSprites.resolve_chain(look_species(), chain)
	return name if name != "" else _pmd_anim




func _pmd_play(name: String, oneshot: bool, hold: = -1, hold_dash: = false, hold_t: = 0.0) -> void :
	if name == _pmd_anim and not oneshot and not _pmd_oneshot:
		return
	var a: Dictionary = _pmd().get(name, {})
	if a.is_empty():
		return
	if a.texture == null:
		PokemonSprites.want_full(look_species(), is_shiny())
		return
	_pmd_anim = name
	_pmd_t = 0.0
	_pmd_oneshot = oneshot
	_pmd_hold = hold
	_pmd_hold_dash = hold_dash
	_pmd_swing_map = false
	_pmd_run_anim = false
	_pmd_hold_t = hold_t
	_pmd_flap_t = 0.0
	_pmd_bind(name)
	_pmd_frame(0)


func _pmd_bind(name: String) -> void :
	var a: Dictionary = _pmd()[name]
	sprite.texture = a.texture
	sprite.hframes = int(a.frames)
	sprite.vframes = int(a.dirs)



func _pmd_end() -> void :
	_pmd_oneshot = false
	_pmd_hold = -1
	_pmd_hold_dash = false
	_pmd_hold_t = 0.0
	_pmd_swing_map = false
	_pmd_swing_from = 0.0
	_pmd_play(_pmd_state_anim(), false)




func _pmd_frame(frame: int) -> void :
	var a: Dictionary = _pmd()[_pmd_anim]
	var frames: = int(a.frames)
	var row: = 0
	if int(a.dirs) > 1:
		var f: = _screen_facing()
		row = posmod(int(round(atan2(f.x, f.z) / (PI / 4.0))), 8) % int(a.dirs)
	var f: = clampi(frame, 0, frames - 1)
	sprite.frame = row * frames + f
	_pmd_place(a, row, f)




func _pmd_place(a: Dictionary, row: int, frame: int) -> void :
	var rows: Array = a.get("anchor", [])
	if rows.is_empty():
		_pmd_anchor = Vector2(0.0, float(_look.get("offset_y", 0.0)))
	else:
		var pts: Array = rows[clampi(row, 0, rows.size() - 1)]
		var p: Array = pts[clampi(frame, 0, pts.size() - 1)]
		_pmd_anchor = Vector2(float(a.w) / 2.0 - float(p[0]), float(p[1]) - float(a.h) / 2.0)
	if _wind_t >= 0.0 and combat.can_fly() and _pmd_anim in ["Fly", "Hover"]:


		var key: = "%s:%d" % [_pmd_anim, row]
		if not _wind_feet.has(key):
			var image: Image = a.texture.get_image()
			var bottom: = 0
			for i in int(a.frames):
				var box: = image.get_region(Rect2i(i * int(a.w), row * int(a.h), int(a.w), int(a.h))).get_used_rect()
				bottom = maxi(bottom, box.end.y)
			_wind_feet[key] = bottom
		_pmd_anchor.y = float(_wind_feet[key]) - float(a.h) / 2.0
	sprite.offset = _pmd_anchor


static func _pmd_total(a: Dictionary) -> float:
	var total: = 0.0
	for d in a.durations:
		total += float(d)
	return maxf(total, 1.0 / 60.0)


static func _pmd_frame_at(durs: Array, t: float) -> int:
	var acc: = 0.0
	for i in durs.size():
		acc += float(durs[i])
		if t < acc:
			return i
	return maxi(0, durs.size() - 1)








var _water_t: = 0.0
const WATER_FOAM: = preload("res://shaders/sprite_water_foam.gdshader")
const SwimWake: = preload("res://scripts/vfx_swim_wake.gd")
var _water_foam: ShaderMaterial
var _foam_on: = false
var _fx_tint: = Color(1, 1, 1, 0)
var _swim_wake: MeshInstance3D

var _in_water: = false




func _water_splash(k: float, entering: = true) -> void :
	var w: = clampf(combat.weight_kg / 40.0, 0.75, 1.5) if combat != null else 1.0
	_vfx().water_splash(self, entering, clampf(k * w, 0.25, 1.8), clampf(k, 0.45, 0.95))


func _water_visual(delta: float, moving: bool) -> void :
	if sprite == null or combat == null or _look.is_empty():
		return
	_water_t += delta
	var s: = combat.surface()
	var contact: = combat.water_contact()
	if contact != _in_water:
		_in_water = contact
		Audio.play_at("sfx/world/splash_in" if _in_water else "sfx/world/splash_out", global_position, -6.0)
		var exit_weight: = 0.35 if combat._pad_leap_kind == "climb" and combat.is_pad_leaping() else 0.7
		_water_splash(1.0 if _in_water else exit_weight, _in_water)
	var px: float = maxf(float(_look.get("pixel_size", 0.045)), 0.001)

	var base_y: float = _pmd_anchor.y if not _pmd().is_empty() else float(_look.get("offset_y", 0.0))
	var sink: = 0.0
	var flop: = 0.0
	var h: float = look_height()
	if contact and s == Water.Surface.SHALLOW:
		sink = Water.WADE_SINK * h
	elif contact and s == Water.Surface.DEEP:
		if combat.swimmer:
			var frac: float = combat.swim_sink if combat.swim_sink >= 0.0 else Water.SWIM_SINK
			sink = lerpf(frac, 1.1, combat.water_entry_sink()) * h
		else:
			sink = Water.WADE_SINK * h
	elif combat.is_pad_leaping():
		if combat._pad_leap_kind == "climb":
			sink = Water.WADE_SINK * h * (1.0 - smoothstep(0.25, 1.0, combat._pad_leap_t))
		elif combat._pad_leap_kind == "exit":
			var frac: float = combat.swim_sink if combat.swim_sink >= 0.0 else Water.SWIM_SINK
			sink = frac * h * (1.0 - smoothstep(0.0, 0.25, combat._pad_leap_t))
	if combat.fish and s == Water.Surface.GROUND and moving:
		flop = absf(sin(_water_t * 9.0)) * h * 0.28
	sink += combat.dig_sink_m()
	sprite.offset.y = base_y - (sink - flop) / px
	_water_ripple(s)
	if _swim_wake == null and s != Water.Surface.GROUND and combat.swimmer:
		_swim_wake = SwimWake.new()
		add_child(_swim_wake)
	if _swim_wake != null:
		_swim_wake.update_wake(self, _water_travel if moving else Vector3.ZERO, delta, s, _water_surface_y())


func _water_surface_y() -> float:
	var water_y: = ground_y() + 0.04
	for rect in _game().water_rects():
		if rect.has_point(Vector2(global_position.x, global_position.z)):
			return _game().water_level_of(rect, water_y)
	return water_y




func _water_ripple(s: int) -> void :
	var on: = s != Water.Surface.GROUND and combat.walks() and not combat.floats()\
	and combat.water_contact() and combat.water_entry_sink() < 0.6
	_foam_on = on
	_sync_sprite_overlay()





func set_fx_tint(c: Color) -> void :
	_fx_tint = c
	_sync_sprite_overlay()


func _sync_sprite_overlay() -> void :
	if not _foam_on and _fx_tint.a <= 0.0:
		if sprite.material_overlay == _water_foam:
			sprite.material_overlay = null
		return
	if _water_foam == null:
		_water_foam = ShaderMaterial.new()
		_water_foam.shader = WATER_FOAM
	sprite.material_overlay = _water_foam
	_water_foam.set_shader_parameter("source_tex", sprite.texture)
	_water_foam.set_shader_parameter("billboard_mode", sprite.billboard)
	_water_foam.set_shader_parameter("tint_color", _fx_tint)
	_water_foam.set_shader_parameter("foam_amount", 1.0 if _foam_on else 0.0)
	if _foam_on:
		_water_foam.set_shader_parameter("water_y", _water_surface_y())
		_water_foam.set_shader_parameter("pixel_size", float(_look.get("pixel_size", 0.025)) * sprite.scale.y)
		_water_foam.set_shader_parameter("phase", _water_t)


func _status_roll(angle: float) -> void :
	if is_zero_approx(angle):
		if _status_billboard >= 0:
			sprite.billboard = _status_billboard
			sprite.rotation = _status_rotation
			_status_billboard = -1
		return
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	if _status_billboard < 0:
		_status_billboard = sprite.billboard
		_status_rotation = sprite.rotation
	var back: = cam.global_basis.z
	back.y = 0.0
	back = back.normalized()
	var right: = Vector3.UP.cross(back).normalized()
	var scale_now: = sprite.scale
	sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sprite.global_basis = (Basis(right, Vector3.UP, back) * Basis(Vector3.BACK, angle)).scaled_local(scale_now)




var _roll_off0: = Vector2.ZERO
var _roll_active: = false


func _roll_center(angle: float, base_y: float) -> void :
	_status_roll(angle)
	if is_zero_approx(angle):
		if _roll_active:
			sprite.offset = _roll_off0
			_roll_active = false
		sprite.position.y = base_y
		return
	if not _roll_active:
		_roll_off0 = sprite.offset
		_roll_active = true
	var hc: = look_height() * 0.5
	sprite.offset = _roll_off0 - Vector2(0.0, hc / maxf(sprite.pixel_size * sprite.scale.y, 0.0001))
	sprite.position.y = base_y + hc
