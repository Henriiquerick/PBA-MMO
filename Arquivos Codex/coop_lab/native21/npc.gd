extends CharacterBody3D



enum Action{NONE, HEAL, SHOP, TUTOR, GIFT, CLUB, SALESMAN, TRADE, DAYCARE}

const WALK_CYCLE: = [0, 1, 0, 2]
const ROW_VEC: = [Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)]
const SpriteLook: = preload("res://scripts/sprite_look.gd")

@export var npc_name: = "Villager"
@export var sprite_sheet: Texture2D


@export var walk_columns: = 3

@export var tint: = Color(1, 1, 1, 1)

@export var bob_height: = 0.0
@export_range(0.1, 4.0) var bob_speed: = 1.1

@export var swim_sink: = 0.0

@export_range(0, 2) var look_mode: = 0
@export var lines: PackedStringArray = PackedStringArray(["Hello there!"])

@export var wander_radius: = 0.0

@export var action: Action = Action.NONE

@export var gift: = ""

@export var gift_label: = ""

@export_range(1, 99) var gift_count: = 1
@export var gift_requires_flags: PackedStringArray = PackedStringArray()
@export var gift_ready_lines: PackedStringArray = PackedStringArray()

@export var aide_gift: = ""

@export var trade_wants: = ""
@export var trade_gives: = ""


@export var trade_nickname: = ""
@export var trade_ot: = ""

@export var trade_flag: = ""

@export var shop_id: = ""

@export var after_heal_lines: PackedStringArray = PackedStringArray(["There! You and your Pokémon are looking great. Take care now!"])
@export_enum("Down", "Left", "Right", "Up") var start_facing: = 0


@export var lying: = false

@export var requires_flag: = ""

@export var hidden_by_flag: = ""

@export var done_flag: = ""
@export var done_lines: PackedStringArray = PackedStringArray()


@export var story_event: = ""


var scripted: = false
var _walk_target = null
const SCRIPT_SPEED: = 2.4


@export var script_speed: = SCRIPT_SPEED




const STALL_LIMIT: = 1.0
var _stall_for: = 0.0
var _stall_from = null
var _passed_through: Array = []




signal walk_timed_out(npc: Node, target: Vector3)

var talking: = false
var row: = 0
var _home: = Vector3.ZERO
var _target: = Vector3.ZERO
var _t: = 0.0
var _anim: = 0.0

var _rig: Node3D
var _sprite_y: = 0.0
var _look_t: = 1.0

@onready var sprite: Sprite3D = $Sprite3D





var debug_physics_move: = false


func _ready() -> void :
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF if not debug_physics_move\
	else Node.PHYSICS_INTERPOLATION_MODE_ON
	reset_physics_interpolation.call_deferred()
	if (requires_flag != "" and not Game.flags.get(requires_flag, false)) or (hidden_by_flag != "" and Game.flags.get(hidden_by_flag, false)):
		queue_free()
		return
	if hidden_by_flag != "":


		var watch: = Timer.new()
		watch.wait_time = 0.5
		watch.autostart = true
		watch.timeout.connect( func():

			if Game.flags.get(hidden_by_flag, false) and not Game.talking and not Game.cutscene:
				queue_free())
		add_child(watch)
	add_to_group("npc")
	if sprite_sheet:
		sprite.texture = sprite_sheet
	sprite.hframes = walk_columns
	if tint != Color(1, 1, 1, 1):
		sprite.modulate = tint
	SpriteLook.setup(sprite)
	row = start_facing
	_home = global_position
	_target = _home
	sprite.frame = display_row() * walk_columns
	if lying:
		_lie_down()
	_sprite_y = sprite.position.y - swim_sink
	sprite.position.y = _sprite_y




func _lie_down() -> void :
	sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sprite.rotation = Vector3(0.0, 0.0, - PI * 0.5)
	sprite.offset = Vector2.ZERO
	sprite.position = Vector3(0, 0.35, 0)
	sprite.modulate = Color(0.72, 0.72, 0.8)
	var cs: = $CollisionShape3D as CollisionShape3D
	if cs:
		var box: = BoxShape3D.new()
		box.size = Vector3(1.7, 0.6, 0.7)
		cs.shape = box
		cs.position = Vector3(0, 0.3, 0)


func prompt_verb() -> String:
	return "Talk"



func prompt_anchor() -> Vector3:
	return global_position + Vector3(0, 0.9 if lying else 1.25, 0)


var _zone_wait: Node = null
var _zone_checked: = false


func _find_zone() -> Node:
	var n: = get_parent()
	while n != null:
		if n.get("is_built") != null:
			return n
		n = n.get_parent()
	return null


func _process(delta: float) -> void :
	if not debug_physics_move:
		_advance(delta)


func _physics_process(delta: float) -> void :
	if debug_physics_move:
		_advance(delta)




func _advance(delta: float) -> void :



	if not _zone_checked:
		_zone_checked = true
		_zone_wait = _find_zone()
	if _zone_wait != null and not _zone_wait.is_built:
		return
	var v: = Vector3.ZERO
	var spd: = 1.4
	if _walk_target != null:
		var dw: Vector3 = _walk_target - global_position
		dw.y = 0.0
		if dw.length() < 0.12:
			_walk_target = null
		else:
			v = dw.normalized()
			spd = script_speed
	elif not talking and not scripted and wander_radius > 0.0:
		_t -= delta
		if _t <= 0.0:
			_t = randf_range(2.0, 5.0)
			_target = _home + Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)) * wander_radius
			if randf() < 0.4:
				_target = global_position
		var d: = _target - global_position
		d.y = 0.0
		if d.length() > 0.15:
			v = d.normalized()
	if look_mode > 0 and v == Vector3.ZERO and not talking and not scripted and _walk_target == null and not Game.cutscene:
		_look_t -= delta
		if _look_t <= 0.0:
			_look_t = randf_range(1.6, 3.4)
			row = (1 if row != 1 else 2) if look_mode == 2 else (row + randi_range(1, 3)) % 4
	if swim_sink > 0.0 and Game.cutscene and not talking and _walk_target == null:
		v = Vector3.ZERO
	velocity.x = v.x * spd
	velocity.z = v.z * spd
	if swim_sink > 0.0:
		velocity.y = 0.0
	elif is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= 20.0 * delta

	if v != Vector3.ZERO or swim_sink > 0.0 or not is_on_floor():
		move_and_slide()
		_watch_stall(delta, v)
	var moving: = v.length() > 0.1
	if moving:
		row = row_for(v)
		_anim += delta * 6.0
	else:
		_anim = 0.0
	var col: int = WALK_CYCLE[int(_anim) % 4] if moving else 0
	sprite.frame = display_row() * walk_columns + col
	if bob_height > 0.0:
		sprite.position.y = _sprite_y + sin(Time.get_ticks_msec() * 0.001 * bob_speed) * bob_height




func _watch_stall(delta: float, v: Vector3) -> void :
	if _walk_target == null or v == Vector3.ZERO:
		_forget_stall()
		return
	if _stall_from == null:
		_stall_from = global_position
	if global_position.distance_to(_stall_from) > 0.02:
		_stall_from = global_position
		_stall_for = 0.0
		return
	_stall_for += delta
	if _stall_for < STALL_LIMIT:
		return
	_stall_for = 0.0
	for i in get_slide_collision_count():
		var hit: = get_slide_collision(i)
		if hit.get_normal().y > 0.5:
			continue
		var body: = hit.get_collider() as PhysicsBody3D
		if body == null or _passed_through.has(body):
			continue
		_passed_through.append(body)
		add_collision_exception_with(body)



func _forget_stall() -> void :
	_stall_for = 0.0
	_stall_from = null
	for body in _passed_through:
		if is_instance_valid(body) and is_inside_tree():
			remove_collision_exception_with(body)
	_passed_through.clear()


func face(dir: Vector3) -> void :
	dir.y = 0.0
	if dir.length() > 0.01:
		row = row_for(dir)
		sprite.frame = display_row() * 3



func _camera_yaw() -> float:
	if not is_instance_valid(_rig):
		_rig = get_tree().get_first_node_in_group("camera_rig") as Node3D
	return float(_rig._yaw_off) if _rig != null else 0.0






static func camera_row(world_row: int, yaw: float) -> int:
	if yaw == 0.0:
		return world_row
	var v: Vector3 = ROW_VEC[world_row]
	var d: = Vector2(v.x, v.z).rotated(deg_to_rad(yaw))
	return row_for(Vector3(d.x, 0.0, d.y))


func display_row() -> int:
	return camera_row(row, _camera_yaw())


static func row_for(v: Vector3) -> int:
	if absf(v.x) > absf(v.z):
		return 1 if v.x < 0.0 else 2
	return 0 if v.z > 0.0 else 3



func walk_to(pos: Vector3, timeout: = 8.0, through_player: = true) -> void :
	scripted = true
	_walk_target = Vector3(pos.x, global_position.y, pos.z)

	var pl: = get_tree().get_first_node_in_group("player") as PhysicsBody3D
	if through_player and pl:
		add_collision_exception_with(pl)
	var t: = 0.0
	while is_inside_tree() and _walk_target != null:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if t > timeout:
			walk_timed_out.emit(self, pos)
			global_position = Vector3(pos.x, global_position.y, pos.z)
			reset_physics_interpolation()
			_walk_target = null
	if through_player and is_instance_valid(pl) and is_inside_tree():
		remove_collision_exception_with(pl)



func walk_path(points: Array, timeout_each: = 8.0, through_player: = true) -> void :
	for pos in points:
		await walk_to(pos, timeout_each, through_player)



func talk_to(player: Node3D) -> PackedStringArray:
	talking = true
	face(player.global_position - global_position)
	if done_flag != "" and Game.flags.get(done_flag, false) and not done_lines.is_empty():
		return done_lines
	if action == Action.GIFT and gift != "" and gift_ready() and not gift_ready_lines.is_empty():
		return gift_ready_lines
	var story: = get_node_or_null("/root/Story")
	if story:
		var l: PackedStringArray = story.lines_for(npc_name)
		if not l.is_empty():
			return l
	return lines


func gift_ready() -> bool:
	for flag in gift_requires_flags:
		if not Game.flags.get(flag, false):
			return false
	return true



func finish_talk() -> void :
	talking = false
	match action:
		Action.HEAL:
			if Game.party.is_empty():
				return
			Game.remember_heal_point(npc_name == "Mom")
			var machine = get_parent().get_node_or_null("HealingMachine")
			if machine != null:
				await machine.play()
			else:
				await Game.heal_with_fade()
			if npc_name != "Mom":
				Analytics.track("healed_at_center", {"zone": SaveGame.location_name()})
			if not after_heal_lines.is_empty():
				var hud: = Game.get_hud()
				if hud:
					hud.open_dialog(npc_name, after_heal_lines)
					await hud.dialog_closed
		Action.SHOP:


			if shop_id == "" and not Game.flags.get("has_pokedex", false):
				return
			var hud2: = Game.get_hud()
			if hud2 and hud2.has_method("open_shop"):
				var sid: = shop_id if shop_id != "" else String(get_meta("shop", "viridian"))
				hud2.open_shop(sid)
		Action.TUTOR:

			var story: = get_node_or_null("/root/Story")
			if story:
				await story.old_man_lesson(npc_name)
		Action.GIFT:
			var gift_story: = get_node_or_null("/root/Story")
			if gift_story == null:
				return
			if gift != "":


				var key: = done_flag if done_flag != "" else "gift_" + npc_name.to_lower().replace(" ", "_")
				if gift_ready() and not Game.flags.get(key, false):
					Game.flags[key] = true
					await gift_story.receive_item(gift, gift_count, gift_label if gift_label != "" else gift.capitalize())
			elif aide_gift == "town_map":
				await gift_story.daisy_town_map()
			elif aide_gift == "everstone":
				await gift_story.aide_everstone(self)
			else:

				await gift_story.aide_reward()
		Action.CLUB:

			var hud3: = Game.get_hud()
			if hud3 and hud3.has_method("open_cable_club"):
				await hud3.open_cable_club()
		Action.TRADE:
			if done_flag != "" and Game.flags.get(done_flag, false):
				return

			var trade_story: = get_node_or_null("/root/Story")
			if trade_story:
				await trade_story.trade_with_npc(self)
		Action.DAYCARE:


			var care_story: = get_node_or_null("/root/Story")
			if care_story:
				await care_story.daycare_lady(npc_name)
		Action.SALESMAN:

			var sale_story: = get_node_or_null("/root/Story")
			if sale_story:
				await sale_story.magikarp_sale()
	if story_event != "":
		var event_story: = get_node_or_null("/root/Story")
		if event_story:
			if story_event in ["mega_punch_tutor", "mega_kick_tutor", "substitute_tutor", "rock_slide_tutor", 
					"dream_eater_tutor", "seismic_toss_tutor", "counter_tutor", "mimic_tutor", "metronome_tutor", 
					"soft_boiled_tutor", "thunder_wave_tutor", "lab_fossil", "coin_case", "coin_clerk", "coin_gift_fisher", "coin_gift_scientist", "coin_gift_gentleman", "prize_mons", "prize_clerk_other"]:

				await event_story.trigger(story_event, self)
			else:
				event_story.trigger(story_event, self)
