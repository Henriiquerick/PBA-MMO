extends CharacterBody3D


const ROW_VEC: = [Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)]
const WALK_CYCLE: = [0, 1, 0, 2]
const SpriteLook: = preload("res://scripts/sprite_look.gd")
const EncounterRate: = preload("res://scripts/encounter_rate.gd")
const FlashlightScript: = preload("res://scripts/world/flashlight.gd")
const BreederLevel: = preload("res://scripts/stats/breeder_level.gd")
const MountRig: = preload("res://scripts/mount_rig.gd")
const CyclingRoad: = preload("res://scripts/cycling_road.gd")





const SHEETS: = {
	"red": {"walk": "res://assets/sprites/trainer.png", "run": "res://assets/sprites/trainer_run.png", "bike": "res://assets/sprites/trainer_bike.png"}, 
	"green": {"walk": "res://assets/sprites/trainer_green.png", "run": "res://assets/sprites/trainer_green_run.png", "bike": "res://assets/sprites/trainer_green_bike.png"}, 
}

var _walk_tex: Texture2D
var _run_tex: Texture2D

var _bike_tex: Texture2D

@export var walk_speed: = 4.0
@export var run_speed: = 7.0

@export var bike_speed: = 8.0


const WATER_LAYER: = 8

var controls_enabled: = true
var row: = 0
var _grass: Array = []

var _grace: = 0.0

var _cave_dist: = 0.0

var _steps_since: = 0

var _new_tile: = false
var _dist: = 0.0
var _anim_t: = 0.0
var _step_t: = 0.0
var _focus_npc: Node3D
var hopping: = false

var mount: Node3D = null


const SHORE_REACH: = 2.2




static func shore_hop_reach(from: Vector3, dry: Vector2) -> bool:
	return dry.is_finite() and dry.distance_to(Vector2(from.x, from.z)) <= SHORE_REACH





func _shore_clear(land: Vector3) -> bool:
	var space: = get_world_3d().direct_space_state
	var mask: = collision_mask
	var skip: Array[RID] = [get_rid()]
	if mount != null and mount is CollisionObject3D:
		skip.append((mount as CollisionObject3D).get_rid())
	var flat: = Vector3(land.x - global_position.x, 0.0, land.z - global_position.z)
	var inland: = flat.normalized() if flat.length() > 0.01 else Vector3.ZERO
	var ray: = PhysicsRayQueryParameters3D.create(Vector3(global_position.x, land.y + 0.7, global_position.z), 
		land + Vector3(0, 0.7, 0), mask, skip)
	if not space.intersect_ray(ray).is_empty():
		return false
	var ball: = SphereShape3D.new()
	ball.radius = 0.4
	var q: = PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = mask
	q.exclude = skip
	for at in [land, land + inland * 1.0]:
		q.transform = Transform3D(Basis(), at + Vector3(0, 0.85, 0))
		if not space.intersect_shape(q, 1).is_empty():
			return false
	return true



var _ride_mode: = "land"
var _ride_notice_at: = -3000

var _was_wet: = false
var _last_water_contact: = Vector3.INF

var _ride_slot: = -1

func _water_surface_y() -> float:
	for r: Rect2 in Game.water_rects():
		if r.has_point(Vector2(global_position.x, global_position.z)):
			return Game.water_level_of(r, global_position.y)
	return global_position.y



func look_height() -> float:
	return mount.look_height() if mount != null else 1.6


func water_contact() -> bool:
	return mount != null and mount.water_contact()




func _mount_splash(entering: bool) -> void :
	var k: = 1.0 if entering else 0.7
	var w: = clampf(float(mount.weight) / 40.0, 0.75, 1.5) if mount != null else 1.0
	Audio.play_at("sfx/world/splash_in" if entering else "sfx/world/splash_out", global_position, -6.0)
	var vfx: = get_node_or_null("/root/Vfx")
	if vfx != null:
		vfx.water_splash(self, entering, clampf(k * w, 0.25, 1.8), clampf(k, 0.45, 0.95), 
			Vector3.INF if entering else _last_water_contact)



func _update_mount_water(delta: float, dir: Vector3, moving: bool) -> void :
	if mount == null:
		return
	var wet: = _ride_mode != "land" and not hopping\
	and Water.surface(Game.water_rects(), global_position.x, global_position.z) != Water.Surface.GROUND\
	and global_position.y <= _water_surface_y() + 0.06
	if wet:
		_last_water_contact = Vector3(global_position.x, _water_surface_y(), global_position.z)
	if wet != _was_wet:
		_was_wet = wet
		_mount_splash(wet)
	mount.surfing = wet
	mount.tick(delta, dir, moving)
	var seat: Vector3 = mount.seat()
	sprite.position = seat - Vector3(0.0, minf(mount.sink(), maxf(seat.y, 0.0)), 0.0)
	sprite.frame = row * 3



var seat_offset: = Vector3(0.0, 0.0, 0.0)


var seat_rows: = 29

var seated: = false:
	set(v):
		seated = v
		if not v:

			sprite.region_enabled = false
			sprite.hframes = 3
			sprite.vframes = 4
			sprite.offset = Vector2(0.0, 16.0)



func _pose_seated() -> void :
	velocity = Vector3.ZERO
	sprite.texture = _walk_tex
	sprite.hframes = 1
	sprite.vframes = 1
	sprite.region_enabled = true
	sprite.region_rect = Rect2(0.0, row * 32.0, 32.0, seat_rows)
	sprite.offset = Vector2(0.0, 32.0 - seat_rows * 0.5)
	sprite.position = seat_offset


const FLY_HEIGHT: = 3.0

var _hold_armed: = false


var debug_move: = Vector2.ZERO

var debug_speed: = 0.0



const TRAIL_STEP: = 0.4
const TRAIL_MAX: = 64


const TRAIL_BREAK: = 4.0

var _trail: Array[Vector3] = []

var script_move: = Vector2.ZERO


var pilot: Node3D = null
const PILOT_GAP: = 1.3
const PILOT_TRAIL_STEP: = 0.35

const PILOT_TAP_PX: = 90.0
var _pilot_trail: Array[Vector3] = []

var _rig: Node3D



func _camera_yaw() -> float:
	if not is_instance_valid(_rig):
		_rig = get_tree().get_first_node_in_group("camera_rig") as Node3D
	return float(_rig._yaw_off) if _rig != null else 0.0

var script_speed: = 0.0

@onready var sprite: Sprite3D = $Sprite3D
@onready var alert: Label3D = $Alert






var debug_physics_move: = false


func _ready() -> void :


	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF if not debug_physics_move\
	else Node.PHYSICS_INTERPOLATION_MODE_ON
	reset_physics_interpolation.call_deferred()


	process_priority = -10
	add_to_group("player")
	alert.visible = false
	collision_mask |= WATER_LAYER
	var key: = "green" if Game.state.is_green() else "red"
	_walk_tex = load(SHEETS[key]["walk"])
	_run_tex = load(SHEETS[key]["run"])
	_bike_tex = load(SHEETS[key]["bike"])
	sprite.texture = _walk_tex
	if Game.biking and _indoors():
		Game.biking = false
	SpriteLook.setup(sprite)
	Game.battle_ended.connect(_on_battle_ended)
	Game.battle_started.connect(_on_battle_started)



func _on_battle_started(_partner = null, _wild = null) -> void :


	stop_pilot()
	Game.biking = false


	if mount != null and (mount.air or _mount_fights()):
		dismount(true)



func rides_water() -> bool:
	return mount != null and _ride_mode != "land"


func _mount_fights() -> bool:
	var c = Game.companions.get(_ride_slot) if Game.companions != null else null
	return c != null and (c == Battle.partner or Battle.allies.has(c))



func _on_battle_ended(_result: String) -> void :
	_grace = EncounterRate.GRACE_M
	_steps_since = 0
	var driven: = int(Battle.get("_piloted_lead"))
	if driven >= 0:
		Battle._piloted_lead = -1
		_resume_pilot(driven)





func _resume_pilot(slot: int) -> void :
	var t0: = Time.get_ticks_msec()
	while is_inside_tree() and Time.get_ticks_msec() - t0 < 4000:
		await get_tree().process_frame
		if not is_inside_tree() or Battle.in_battle or pilot != null or mount != null:
			return
		if not Game.state.is_out(slot) or Game.party[slot].hp <= 0:
			return
		var c = Game.companions.get(slot)
		if Game.is_busy() or not _pilot_ok(c):
			continue
		start_pilot(c)
		return


func _process(delta: float) -> void :
	if not debug_physics_move:
		_advance(delta)


func _physics_process(delta: float) -> void :
	if debug_physics_move:
		_advance(delta)




func _advance(delta: float) -> void :
	if seated:

		velocity = Vector3.ZERO
		_pose_seated()
		return
	_enforce_cycling_road()
	if controls_enabled:
		_poll_registered()
	if hopping:

		velocity = Vector3.ZERO
		return
	var input: = Vector2.ZERO
	var yaw: = _camera_yaw()
	if controls_enabled:


		input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if debug_move != Vector2.ZERO:
			input = debug_move.rotated(deg_to_rad(yaw))
	var pilot_gap: = 0.0
	if pilot != null:
		if not _pilot_ok(pilot):
			stop_pilot()
		else:

			var follow: = _pilot_follow()
			input = follow.rotated(deg_to_rad(yaw)) if follow != Vector2.ZERO else Vector2.ZERO
			pilot_gap = global_position.distance_to(pilot.global_position)
	if script_move != Vector2.ZERO:
		input = script_move.rotated(deg_to_rad(yaw))


	var world_dir: = input.rotated( - deg_to_rad(yaw)) if yaw != 0.0 else input
	var speed: = run_speed if Input.is_action_pressed("run") else walk_speed
	if script_speed > 0.0 and script_move != Vector2.ZERO:
		speed = script_speed
	if debug_move != Vector2.ZERO and debug_speed > 0.0:
		speed = debug_speed
	if Game.biking:
		speed = bike_speed
	if pilot != null and pilot_gap > 3.0:
		speed = run_speed
	if mount != null:
		speed = float(mount.speed)
	velocity.x = world_dir.x * speed
	velocity.z = world_dir.y * speed
	if pilot != null and mount == null and velocity.length() > 0.01 and _ground_at(global_position.x, global_position.z):


		var step: = global_position + Vector3(velocity.x, 0.0, velocity.z).normalized() * 0.6
		if not _ground_at(step.x, step.z):
			velocity.x = 0.0
			velocity.z = 0.0
	if mount != null and String(mount.mode) == "both" and _ride_mode == "land" and velocity.length() > 0.01:
		var ahead: = global_position + velocity.normalized() * 0.8
		if not _ground_at(ahead.x, ahead.z):
			_ride_badge_notice("Fuchsia", String(mount.species))
	if mount != null and _ride_mode == "water" and velocity.length() > 0.01:


		var rects: = Game.water_rects()
		var wet_now: = Water.surface(rects, global_position.x, global_position.z) != Water.Surface.GROUND
		var next: = global_position + Vector3(velocity.x, 0.0, velocity.z) * delta
		if wet_now and Water.surface(rects, next.x, next.z) == Water.Surface.GROUND:
			velocity.x = 0.0
			velocity.z = 0.0
	if mount != null and mount.air:



		var target: = _ground_below() + FLY_HEIGHT
		velocity.y = clampf((target - global_position.y) * 5.0, -14.0, 9.0)
	elif is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= 20.0 * delta
	move_and_slide()
	_record_trail()

	var moving: = input.length() > 0.1

	var want: = _bike_tex if Game.biking else (_run_tex if (moving and Input.is_action_pressed("run")) else _walk_tex)
	if sprite.texture != want:
		sprite.texture = want
	if moving:
		row = SpriteLook.facing_row(input, row)
		_anim_t += delta * speed * 1.5
		if controls_enabled and is_on_floor():
			Game.egg_walk(Vector2(velocity.x, velocity.z).length() * delta)


		if pilot == null and not _grass.is_empty() and not (mount != null and mount.air):
			var d: = Vector2(velocity.x, velocity.z).length() * delta
			_dist += d
			if _grace > 0.0:
				_grace = maxf(_grace - d, 0.0)
			while _dist >= EncounterRate.STEP_M:
				_dist -= EncounterRate.STEP_M
				_grass_step()
		elif pilot == null and mount != null and mount.surfing and not mount.air\
		and Game.surface_at(global_position.x, global_position.z) != Water.Surface.GROUND:

			var d: = Vector2(velocity.x, velocity.z).length() * delta
			_dist += d
			if _grace > 0.0:
				_grace = maxf(_grace - d, 0.0)
			while _dist >= EncounterRate.STEP_M:
				_dist -= EncounterRate.STEP_M
				_surf_step()
		elif pilot == null and _grass.is_empty() and (mount == null or not (mount.air or mount.surfing)):


			_cave_dist += Vector2(velocity.x, velocity.z).length() * delta
			while _cave_dist >= EncounterRate.STEP_M:
				_cave_dist -= EncounterRate.STEP_M
				_cave_step()
	else:
		_anim_t = 0.0
	var step_gap: = 0.2 if Game.biking else (0.24 if Input.is_action_pressed("run") else 0.32)
	if moving and controls_enabled and is_on_floor():
		_step_t += delta
		if _step_t >= step_gap:
			_step_t = 0.0
			var indoors: = get_tree().current_scene != null and get_tree().current_scene.scene_file_path.contains("interiors")
			Audio.play("sfx/world/step_wood" if indoors else "sfx/world/step_grass", -8.0)
			if Game.state.repel_steps > 0:
				Game.state.repel_steps -= 1
				if Game.state.repel_steps == 0:
					Game._msg("Repel's effect wore off...")
	else:
		_step_t = step_gap
	var col: int = WALK_CYCLE[int(_anim_t) % 4] if moving else 0
	sprite.frame = row * 3 + col
	if mount != null:


		var wet: bool = _ride_mode != "land" and not _ground_at(global_position.x, global_position.z)


		if wet and _ride_mode == "both" and is_on_wall() and not hopping:
			var dry: = Water.nearest_ground(Game.water_rects(), global_position.x, global_position.z)



			if shore_hop_reach(global_position, dry):
				var land: = Vector3(dry.x, Game.ground_y(Vector3(dry.x, global_position.y + 2.0, dry.y), global_position.y) + 0.02, dry.y)


				if _shore_clear(land):
					hop(land, true)
					return
		_update_mount_water(delta, Vector3(world_dir.x, 0.0, world_dir.y), moving)
	else:
		sprite.position = Vector3.ZERO
	if controls_enabled and not Game.is_busy() and Input.is_action_just_pressed("pilot"):
		toggle_pilot()
	if pilot != null:
		_pilot_grass()
	if pilot != null:


		_pilot_actions()
		if pilot != null:
			_keep_pilot_camera()
		return
	_update_npc_focus()
	_update_inspect()

	if mount != null and controls_enabled and (Input.is_action_just_pressed("ride")\
	or (Controls.is_touch() and Input.is_action_just_pressed("interact"))):
		dismount()
		if mount == null:
			return
	var picnic: = get_tree().get_first_node_in_group("picnic")
	if controls_enabled and not Game.is_busy() and picnic != null and is_instance_valid(picnic.cooking) and picnic.cooking.can_open() and Input.is_action_just_pressed("interact"):
		picnic.cooking.open_cook()
		return
	if controls_enabled and _focus_npc and not Game.is_busy():
		if _focus_npc.is_in_group("wild"):
			if Input.is_action_just_pressed("interact"):
				Battle.engage(_focus_npc)
		elif _focus_npc.is_in_group("cornered"):
			if Input.is_action_just_pressed("interact"):
				await Game.ask_rescue(_focus_npc)
		elif _focus_npc.is_in_group("wounded"):
			if Input.is_action_just_pressed("interact"):

				await Game.heal_wounded(_focus_npc)
		elif _focus_npc.is_in_group("friend"):

			if Input.is_action_just_pressed("interact"):
				Game.interact_friend(_focus_npc)
		elif _focus_npc.is_in_group("companion"):


			if Input.is_action_just_pressed("ride"):
				if mount_up(_focus_npc.follow_slot):
					return
			elif Input.is_action_just_pressed("interact"):
				_hold_armed = true
			elif _hold_armed and Input.is_action_just_released("interact"):
				_hold_armed = false
				if _focus_npc.has_method("asking") and _focus_npc.asking():
					Game.rest_with(_focus_npc.follow_slot)
				else:
					Game.pet(_focus_npc.follow_slot)
		elif _focus_npc.has_method("sit_down"):
			if Input.is_action_just_pressed("interact"):
				_focus_npc.sit_down(self)
		elif Input.is_action_just_pressed("interact"):
			Game.start_dialogue(_focus_npc)




func _update_inspect() -> void :
	var t: Node3D = _inspect_target()
	if t != null and Input.is_action_pressed("inspect"):
		Game.open_observe(t)
	else:
		Game.close_observe()




func _inspect_target() -> Node3D:
	if not controls_enabled or Game.is_busy() or not BreederLevel.inspect_visible(Game.state.breeder_level()):
		return null
	var f: = _focus_npc
	if f != null and is_instance_valid(f) and (f.is_in_group("wild") or f.is_in_group("cornered") or f.is_in_group("wounded") or f.is_in_group("friend")):
		return f
	var best: Node3D = null
	var best_d: = 4.0
	for n in get_tree().get_nodes_in_group("statue"):
		if not is_instance_valid(n) or n.mon == null or not n.is_visible_in_tree():
			continue
		var to: Vector3 = n.global_position - global_position
		to.y = 0.0
		var d: = to.length()
		if d < best_d and (d < 1.3 or facing_vector().dot(to / maxf(d, 0.001)) > 0.5):
			best = n
			best_d = d
	return best




const ENGAGE_RANGE: = 3.5
const ENGAGE_RANGE_WATER: = 4.5




func focus_target() -> Node3D:
	return _focus_npc



func _update_npc_focus() -> void :
	var camp: = get_tree().get_first_node_in_group("picnic")
	if controls_enabled and camp != null and is_instance_valid(camp.cooking) and camp.cooking.can_open():
		_focus_npc = camp.cooking
		var camp_hud: = Game.get_hud()
		if camp_hud != null:
			camp_hud.show_interact_prompt(_focus_npc)
		return
	var best: Node3D = null
	var best_d: = INF
	for n in get_tree().get_nodes_in_group("npc"):
		var to: Vector3 = n.global_position - global_position
		to.y = 0.0
		var d: = to.length()

		var reach: float = n.focus_reach() if n.has_method("focus_reach") else 2.0
		var facing_it: bool = facing_vector().dot(to / maxf(d, 0.001)) > 0.4
		if d < reach and (d < reach - 0.7 or facing_it):

			var score: float = d - (2.0 if reach > 2.0 else 0.0)
			if score < best_d:
				best = n
				best_d = score



	var wild_found: = false
	if not Game.party.is_empty():
		for w in get_tree().get_nodes_in_group("wild"):
			if not w.visible or not w.alive() or w.peace_timer > 0.0:
				continue
			var to: Vector3 = w.global_position - global_position
			to.y = 0.0
			var d: = to.length()
			var reach: = ENGAGE_RANGE_WATER if (w.combat and w.combat.swimmer) else ENGAGE_RANGE
			if d < reach and (d < 1.3 or facing_vector().dot(to / maxf(d, 0.001)) > 0.5):
				wild_found = true
				if d < best_d:
					best = w
					best_d = d

	for v in get_tree().get_nodes_in_group("cornered"):
		var tv: Vector3 = v.global_position - global_position
		tv.y = 0.0
		var dv: = tv.length()
		if dv < 2.4 and dv < best_d and (dv < 1.6 or facing_vector().dot(tv / maxf(dv, 0.001)) > 0.3):
			best = v
			best_d = dv

	for w in get_tree().get_nodes_in_group("wounded"):
		var tw: Vector3 = w.global_position - global_position
		tw.y = 0.0
		var dw: = tw.length()
		if dw < 2.0 and dw < best_d and (dw < 1.3 or facing_vector().dot(tw / maxf(dw, 0.001)) > 0.4):
			best = w
			best_d = dw


	for f in get_tree().get_nodes_in_group("friend"):
		var to: Vector3 = f.global_position - global_position
		to.y = 0.0
		var d: = to.length()
		if d < 2.0 and d < best_d and (d < 1.3 or facing_vector().dot(to / maxf(d, 0.001)) > 0.4):
			best = f
			best_d = d

	if not wild_found:
		for c in get_tree().get_nodes_in_group("companion"):
			var to: Vector3 = c.global_position - global_position
			to.y = 0.0
			var d: = to.length()
			if d < 2.0 and d < best_d and (d < 1.3 or facing_vector().dot(to / maxf(d, 0.001)) > 0.4):
				best = c
				best_d = d
	if best != _focus_npc:
		_focus_npc = best

	var hud: = Game.get_hud()
	var hidden: bool = _focus_npc != null and _focus_npc.has_method("prompt_hidden") and _focus_npc.prompt_hidden()
	if _focus_npc and controls_enabled and not hidden:
		if hud and hud.has_method("show_interact_prompt"):
			hud.show_interact_prompt(_focus_npc)
	elif hud and hud.has_method("hide_interact_prompt"):
		hud.hide_interact_prompt()


func face_toward(pos: Vector3) -> void :
	var v: = pos - global_position
	if absf(v.x) > absf(v.z):
		row = 1 if v.x < 0.0 else 2
	else:
		row = 0 if v.z > 0.0 else 3
	sprite.frame = row * 3


func _grass_step(patch: Node = null) -> void :
	if not controls_enabled or Game.is_busy() or Game.state.repel_steps > 0:
		return
	var driven: = patch != null
	if patch == null:
		patch = _grass[-1]
	if not driven and patch.has_method("rustle_step"):
		patch.rustle_step(global_position, facing_vector())
	if Debug.no_encounters or Debug.no_grass_battles or Game.night_prologue_active():
		return
	if EncounterRate.grace_blocks(_grace):
		return
	var rate: = Encounters.table_rate(patch.encounter_table)

	var first: = _new_tile
	_new_tile = false
	if _steps_since < EncounterRate.cooldown_steps(rate):
		_steps_since += 1
		if randf() >= EncounterRate.COOLDOWN_BYPASS:
			return

	if first and randf() >= EncounterRate.NEW_TILE_GATE:
		return
	if randf() < EncounterRate.per_step_chance(rate):
		_steps_since = 0
		Encounters.grass_encounter(self, patch.encounter_table)




func _cave_step() -> void :
	if not controls_enabled or Game.is_busy() or Game.state.repel_steps > 0:
		return
	if Debug.no_encounters or Debug.no_grass_battles or Game.night_prologue_active():
		return
	var zone: = Encounters.cave_zone_at(global_position)
	if zone.is_empty():
		return
	_grace = maxf(_grace - EncounterRate.STEP_M, 0.0)
	if EncounterRate.grace_blocks(_grace):
		return
	var table: String = zone.table
	var rate: = Encounters.table_rate(table)
	if _steps_since < EncounterRate.cooldown_steps(rate):
		_steps_since += 1
		if randf() >= EncounterRate.COOLDOWN_BYPASS:
			return
	if randf() < EncounterRate.per_step_chance(rate):
		_steps_since = 0
		Encounters.cave_encounter(self, table)



func _surf_step() -> void :
	if not controls_enabled or Game.is_busy() or Game.state.repel_steps > 0:
		return
	if Debug.no_encounters or Debug.no_grass_battles or Game.night_prologue_active():
		return
	if EncounterRate.grace_blocks(_grace):
		return
	var zone: = Encounters.surf_zone_at(global_position)
	if zone.is_empty():
		return
	var table: String = zone.table
	var rate: = Encounters.table_rate(table)
	if _steps_since < EncounterRate.cooldown_steps(rate):
		_steps_since += 1
		if randf() >= EncounterRate.COOLDOWN_BYPASS:
			return
	if randf() < EncounterRate.per_step_chance(rate):
		_steps_since = 0
		Encounters.surf_encounter(self, table)



func enter_grass(area: Node) -> void :
	if not _grass.has(area):
		if _grass.is_empty():
			_new_tile = true
		_grass.append(area)
		Audio.play("sfx/world/grass_rustle", -4.0)


func exit_grass(area: Node) -> void :
	_grass.erase(area)


func facing_vector() -> Vector3:
	return ROW_VEC[row]




func trail_point(metres: float) -> Vector3:
	if _trail.is_empty():
		return global_position
	var acc: = 0.0
	for i in range(1, _trail.size()):
		acc += Vector2(_trail[i - 1].x - _trail[i].x, _trail[i - 1].z - _trail[i].z).length()
		if acc >= metres:
			return _trail[i]
	return _trail[-1]




func _record_trail() -> void :
	var here: = global_position
	if not _trail.is_empty():
		var moved: = Vector2(here.x - _trail[0].x, here.z - _trail[0].z).length()
		if moved < TRAIL_STEP:
			return
		if moved > TRAIL_BREAK:
			_trail.clear()
	_trail.push_front(here)
	if _trail.size() > TRAIL_MAX:
		_trail.resize(TRAIL_MAX)









func toggle_pilot() -> void :
	if pilot != null:
		stop_pilot()
		return
	var pick: Node3D = _focus_npc if _focus_npc != null and _focus_npc.is_in_group("companion") else null
	if pick == null:
		var best: = INF
		for c in get_tree().get_nodes_in_group("companion"):
			var d: float = c.global_position.distance_to(global_position)
			if _pilot_ok(c) and d < best:
				best = d
				pick = c
	start_pilot(pick)



func _pilot_ok(c) -> bool:
	return c != null and is_instance_valid(c) and c.is_in_group("companion")\
	and c.mode == Creature.Mode.FOLLOW and int(c.get("friend")) < 0 and not c.evolving\
	and not (c.combat != null and c.combat.fish)


func start_pilot(c: Node3D) -> bool:
	if mount != null or Game.biking or hopping:
		return false
	if not _pilot_ok(c):
		if c == null:
			var nh: = Game.get_hud()
			if nh != null and nh.has_method("show_notice"):
				nh.show_notice("Control", "No POKéMON is out of its BALL.", "")
		return false
	if c.has_method("clear_act"):
		c.clear_act()
	c.piloted = true
	c.add_collision_exception_with(self)
	pilot = c
	_pilot_trail = [global_position, c.global_position]
	_keep_pilot_camera()
	return true


func stop_pilot() -> void :
	if pilot == null:
		return
	if is_instance_valid(pilot):
		pilot.piloted = false
		for b in pilot.get_collision_exceptions():
			pilot.remove_collision_exception_with(b)
	pilot = null
	_focus_npc = null
	_pilot_trail.clear()
	if not is_instance_valid(_rig):
		_rig = get_tree().get_first_node_in_group("camera_rig") as Node3D
	if _rig != null and _rig.get("target") != self and _rig.has_method("focus_follow") and not Battle.in_battle:
		_rig.focus_follow(self)




var _pilot_last: = Vector3.INF
var _pilot_patch: Node = null


func _pilot_grass() -> void :
	var at: Vector3 = pilot.global_position
	var here: Node = null
	for g in get_tree().get_nodes_in_group("tall_grass"):
		if g.encounters_enabled and g._footprint().has_point(Vector2(at.x, at.z)):
			here = g
	if here != _pilot_patch and here != null and _pilot_patch == null:
		_new_tile = true
		Audio.play("sfx/world/grass_rustle", -4.0)
	_pilot_patch = here
	if here == null:
		_pilot_last = Vector3.INF
		return
	if _pilot_last.is_finite():
		var d: = Vector2(at.x - _pilot_last.x, at.z - _pilot_last.z).length()
		if d < 1.0:
			_dist += d
			if _grace > 0.0:
				_grace = maxf(_grace - d, 0.0)
			while _dist >= EncounterRate.STEP_M:
				_dist -= EncounterRate.STEP_M
				_grass_step(here)
	_pilot_last = at




func _pilot_actions() -> void :
	for w in get_tree().get_nodes_in_group("wild"):
		if w is PhysicsBody3D and w.global_position.distance_to(pilot.global_position) < 4.0:
			pilot.add_collision_exception_with(w)
	var w: = _pilot_wild() if controls_enabled and not Game.is_busy() else null
	if w == null and controls_enabled and not Game.is_busy():
		w = _pilot_device()
	if w != _focus_npc:
		_focus_npc = w
	var hud: = Game.get_hud()
	if w != null and hud and hud.has_method("show_interact_prompt"):
		hud.show_interact_prompt(w)
	elif hud and hud.has_method("hide_interact_prompt"):
		hud.hide_interact_prompt()
	if not controls_enabled or Game.is_busy():
		return
	if Input.is_action_just_pressed("ride") and MountRig.can_ride(String(pilot.species)):
		var slot: = int(pilot.follow_slot)
		stop_pilot()
		mount_up(slot)
		return
	if w != null and Input.is_action_just_pressed("interact"):
		if w.is_in_group("pilot_device"):
			Game.start_dialogue(w)
		else:
			Battle.engage(w)



func _pilot_device() -> Node3D:
	var best: Node3D = null
	var best_d: = 1.6
	for n in get_tree().get_nodes_in_group("pilot_device"):
		var to: Vector3 = n.global_position - pilot.global_position
		to.y = 0.0
		if to.length() < best_d:
			best = n
			best_d = to.length()
	return best



func _pilot_wild() -> Node3D:
	if Game.party.is_empty():
		return null
	var best: Node3D = null
	var best_d: = INF
	var face: Vector3 = pilot.get("facing") if pilot.get("facing") is Vector3 else Vector3.ZERO
	for w in get_tree().get_nodes_in_group("wild"):
		if not w.visible or not w.alive() or w.peace_timer > 0.0 or w.flying or w.away:
			continue
		var to: Vector3 = w.global_position - pilot.global_position
		to.y = 0.0
		var d: = to.length()
		var reach: = ENGAGE_RANGE_WATER if (w.combat and w.combat.swimmer) else ENGAGE_RANGE
		if d < reach and d < best_d and (d < 1.6 or face.dot(to / maxf(d, 0.001)) > 0.5):
			best = w
			best_d = d
	return best



func _keep_pilot_camera() -> void :
	if Game.is_busy() or Battle.in_battle:
		return
	if not is_instance_valid(_rig):
		_rig = get_tree().get_first_node_in_group("camera_rig") as Node3D
	if _rig != null and _rig.get("target") != pilot and _rig.has_method("focus_follow"):
		_rig.focus_follow(pilot)




func _pilot_follow() -> Vector2:
	var at: Vector3 = pilot.global_position

	if (_pilot_trail.is_empty() or _pilot_trail[-1].distance_to(at) > PILOT_TRAIL_STEP) and _ground_at(at.x, at.z):
		_pilot_trail.append(at)
		if _pilot_trail.size() > 96:
			_pilot_trail.pop_front()
	var gap: = global_position.distance_to(at)


	if gap < PILOT_GAP:
		return Vector2.ZERO

	var near: = 0
	var near_d: = INF
	for i in _pilot_trail.size():
		var d: = Vector2(_pilot_trail[i].x - global_position.x, _pilot_trail[i].z - global_position.z).length()
		if d < near_d:
			near_d = d
			near = i
	if near > 0:
		_pilot_trail = _pilot_trail.slice(near)
	var aim: Vector3 = _pilot_trail[mini(1, _pilot_trail.size() - 1)]
	var to: = Vector2(aim.x - global_position.x, aim.z - global_position.z)
	if to.length() < 0.05:
		to = Vector2(at.x - global_position.x, at.z - global_position.z)
	return to.normalized()



func _unhandled_input(e: InputEvent) -> void :
	if not (e is InputEventScreenTouch and e.pressed) or not controls_enabled or Game.is_busy():
		return
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	if pilot != null:
		if _tap_hits(cam, self, e.position):
			stop_pilot()
			get_viewport().set_input_as_handled()
		return
	for c in get_tree().get_nodes_in_group("companion"):
		if _pilot_ok(c) and _tap_hits(cam, c, e.position):
			if start_pilot(c):
				get_viewport().set_input_as_handled()
			return


func _tap_hits(cam: Camera3D, body: Node3D, at: Vector2) -> bool:
	var mid: = body.global_position + Vector3(0.0, 0.6, 0.0)
	return not cam.is_position_behind(mid) and cam.unproject_position(mid).distance_to(at) < PILOT_TAP_PX


func _exit_tree() -> void :
	stop_pilot()


func mount_up(slot: int) -> bool:
	stop_pilot()
	if mount != null:
		return false
	if on_cycling_road():
		Game._msg("No POKéMON rides on the CYCLING ROAD.")
		return false
	var sp: = ""
	var c = Game.companions.get(slot) if Game.companions != null else null
	var mon = null
	if slot >= 0 and slot < Game.party.size():
		mon = Game.party[slot]
	elif c != null and is_instance_valid(c):
		mon = c.mon
	if c != null and is_instance_valid(c):
		sp = String(c.species)
	elif mon != null:
		sp = String(mon.species)
	var rig: = MountRig.new()

	if not rig.setup(sp, mon != null and bool(mon.shiny)):
		rig.queue_free()
		return false
	if rig.air and not Game.flags.get("volcano_badge", false):
		_ride_badge_notice("Cinnabar", sp)
		rig.queue_free()
		return false
	var ride_mode: = String(rig.mode)
	if ride_mode != "land" and not Game.flags.get("soul_badge", false):

		var at: Vector3 = c.global_position if is_instance_valid(c) else global_position
		if ride_mode == "water" or not _ground_at(at.x, at.z):
			_ride_badge_notice("Fuchsia", sp)
			rig.queue_free()
			return false
		ride_mode = "land"
	Game.biking = false
	add_child(rig)
	mount = rig
	_ride_mode = ride_mode
	if c != null and is_instance_valid(c):


		global_position = Vector3(c.global_position.x, c.global_position.y, c.global_position.z)
		reset_physics_interpolation()
	if _ride_mode != "land":
		collision_mask &= ~ WATER_LAYER
	_ride_slot = slot
	if c != null and is_instance_valid(c):
		c.visible = false
		c.set_physics_process(false)
	return true


func _ride_badge_notice(city: String, species: String) -> void :
	var now: = Time.get_ticks_msec()
	if now - _ride_notice_at < 3000:
		return
	_ride_notice_at = now
	var hud: = Game.get_hud()
	if hud != null and hud.level_card != null and not hud.level_card.is_showing():
		hud.level_card.show_card("RIDE", "Requires %s Medal" % city, species)



func _dismount_notice(species: String) -> void :
	var hud: = Game.get_hud()
	if hud != null and hud.level_card != null and not hud.level_card.is_showing():
		hud.level_card.show_card("RIDE", "You must be closer to land to dismount", species)







func riding_slot() -> int:
	return _ride_slot



func is_flying() -> bool:
	return mount != null and mount.air




func _landing_spot() -> Vector3:
	if not _ground_at(global_position.x, global_position.z):
		return Vector3.INF
	return Vector3(global_position.x, _ground_below() + 0.02, global_position.z)



func _shore_spot() -> Vector3:
	var dry: = Water.nearest_ground(Game.water_rects(), global_position.x, global_position.z)
	if not dry.is_finite():
		return Vector3(global_position.x, _ground_below() + 0.02, global_position.z)
	var g: = Transitions.ground_y(Vector3(dry.x, global_position.y + 2.0, dry.y), _ground_below())
	return Vector3(dry.x, g + 0.02, dry.y)




func _beside(at: Vector3) -> Vector3:
	for i in 8:
		var a: = TAU * float(i) / 8.0
		var t: = at + Vector3(cos(a), 0.0, sin(a)) * 1.2
		var g: = Transitions.ground_y(Vector3(t.x, at.y + 2.0, t.z), at.y)
		if is_finite(g) and absf(g - at.y) < 0.8:
			return Vector3(t.x, g + 0.02, t.z)
	return at





func stow_mount() -> void :
	if mount == null:
		return
	mount.queue_free()
	mount = null
	sprite.position = Vector3.ZERO
	var c = Game.companions.get(_ride_slot) if Game.companions != null else null
	if c != null and is_instance_valid(c):
		c.visible = true
		c.set_physics_process(true)
	if _ride_mode != "land":
		collision_mask |= WATER_LAYER
		_ride_mode = "land"
	_ride_slot = -1


func dismount(force: = false) -> void :
	if mount == null:
		return


	if not force and _ride_mode != "land" and not _ground_at(global_position.x, global_position.z):
		var bank: = Water.nearest_ground(Game.water_rects(), global_position.x, global_position.z)
		if not shore_hop_reach(global_position, bank):
			_dismount_notice(String(mount.species))
			return
	var was_air: bool = mount.air
	var land_to: = Vector3.INF
	if was_air:
		land_to = _landing_spot()
		if not land_to.is_finite():
			if not force:
				Game._msg("There is no ground to land on here.")
				return
			land_to = _shore_spot()
	mount.queue_free()
	mount = null
	if was_air:
		_land(land_to)
	sprite.position = Vector3.ZERO
	var c = Game.companions.get(_ride_slot) if Game.companions != null else null
	if c != null and is_instance_valid(c):
		if was_air:
			c.global_position = _beside(land_to)
			Transitions.reset_interp(c)
		c.visible = true
		c.set_physics_process(true)
	if _ride_mode != "land":
		collision_mask |= WATER_LAYER
		_ride_mode = "land"

		var dry: = Water.nearest_ground(Game.water_rects(), global_position.x, global_position.z)
		if dry.is_finite() and Vector2(dry.x - global_position.x, dry.y - global_position.z).length() > 0.05:
			var to: = Vector3(dry.x, Transitions.ground_y(Vector3(dry.x, global_position.y + 2.0, dry.y), global_position.y) + 0.02, dry.y)
			hop(to, true)
	_ride_slot = -1
	_hold_armed = false


func walk_to(pos: Vector3, timeout: = 8.0, speed: = 0.0) -> void :
	script_speed = speed


	var passing: Array = []
	for n in get_tree().get_nodes_in_group("npc"):
		if n is PhysicsBody3D:
			add_collision_exception_with(n)
			passing.append(n)
	var t: = 0.0
	while is_inside_tree() and t < timeout:
		var d: = Vector2(pos.x - global_position.x, pos.z - global_position.z)
		if d.length() < 0.15:
			break
		script_move = d.normalized() * clampf(d.length() * 2.0, 0.35, 1.0)
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	script_move = Vector2.ZERO
	script_speed = 0.0
	for n in passing:
		if is_instance_valid(n):
			remove_collision_exception_with(n)





func hop(to: Vector3, water: = false) -> void :
	if hopping:
		return
	hopping = true
	if mount != null:
		_update_mount_water(0.0, Vector3.ZERO, false)
	elif water:
		_mount_splash(false)
		_was_wet = false
	if not water:
		Audio.play("sfx/world/ledge_hop")
	controls_enabled = false
	velocity = Vector3.ZERO
	var mask: = collision_mask
	collision_mask = 0
	var from: = global_position
	var arc: = func(t: float) -> void :
		global_position = from.lerp(to, t) + Vector3(0, sin(t * PI) * 0.6, 0)
		if mount != null:
			_update_mount_water(0.0, Vector3.ZERO, false)
	var tw: = create_tween()
	tw.tween_method(arc, 0.0, 1.0, 0.4)
	await tw.finished
	velocity = Vector3.ZERO
	Audio.play("sfx/world/ledge_land")
	collision_mask = mask
	hopping = false
	if not Game.is_busy():
		controls_enabled = true




func _ground_below() -> float:
	var from: = global_position + Vector3(0, 2.0, 0)
	var q: = PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -14.0, 0))
	q.exclude = [get_rid()]
	q.collision_mask = collision_mask
	var hit: = get_world_3d().direct_space_state.intersect_ray(q)
	return float(hit["position"].y) if hit else global_position.y - FLY_HEIGHT



func _land(to: Vector3) -> void :
	if hopping:
		return
	hopping = true
	controls_enabled = false
	velocity = Vector3.ZERO
	var mask: = collision_mask
	collision_mask = 0
	var tw: = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(self, "global_position", to, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	collision_mask = mask
	hopping = false
	if not Game.is_busy():
		controls_enabled = true


func show_alert(on: bool) -> void :
	alert.visible = on




func _poll_flashlight() -> void :
	if Input.is_action_just_pressed("flashlight"):
		FlashlightScript.use(get_parent())






func _ground_at(x: float, z: float) -> bool:
	return Game.surface_at(x, z) == Water.Surface.GROUND



func on_cycling_road() -> bool:
	return not _indoors() and Game.item_count("bicycle") > 0 and CyclingRoad.contains(global_position.x, global_position.z)



func _enforce_cycling_road() -> void :
	if Game.biking or Battle.in_battle or hopping or not on_cycling_road():
		return
	if mount != null:
		dismount(true)
	Game.biking = true



func _indoors() -> bool:
	var s: = get_tree().current_scene
	return s != null and s.scene_file_path.contains("interiors")



func toggle_bike() -> String:
	if Game.biking:
		if on_cycling_road():
			return "You can't get off here."
		Game.biking = false
		return ""
	if mount != null or _indoors() or hopping or Battle.in_battle or Game.is_busy()\
	or not _ground_at(global_position.x, global_position.z):
		return "You can't use it here."
	Game.biking = true
	return ""





func _poll_registered() -> void :
	if Input.is_action_just_pressed("flashlight"):
		FlashlightScript.use(get_parent())
		return
	if not Input.is_action_just_pressed("registered"):
		return
	if Game.registered_item == "":
		FlashlightScript.use(get_parent())
		return
	var r: Dictionary = Progression.use_registered()
	var text: = String(r.get("text", ""))
	if text == "":
		return
	var hud = Game.get_hud()
	if hud != null and hud.has_method("open_dialog"):
		hud.open_dialog("", PackedStringArray([text]))
