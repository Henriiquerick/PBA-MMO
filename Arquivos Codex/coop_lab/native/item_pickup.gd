extends Node3D








const CaptureFX: = preload("res://scripts/capture_fx.gd")
const Items: = preload("res://scripts/items.gd")

@export var uid: = ""
@export var item_id: = "potion"
@export var count: = 1


@export var visual: = ""

@export var hidden: = false






@export var ephemeral: = false
@export var ball_visible: = true

@export var requires_flag: = ""

var npc_name: String:
	get:
		return ""


const FLOAT_Y: = 0.4

var _ball: Node3D
var _sprite: Sprite3D
var _taken: = false
var _t: = 0.0


func _ready() -> void :
	if not ephemeral and Game.flags.get("item_" + uid, false):
		queue_free()
		return
	if requires_flag == "" or Game.flags.get(requires_flag, false):
		add_to_group("npc")
	if hidden or not ball_visible:
		return
	if visual != "":
		_sprite = _make_sprite()
		add_child(_sprite)
		return
	_ball = CaptureFX.make_ball("poke_ball")
	_ball.position = Vector3(0, CaptureFX.R, 0)
	_ball.rotation.y = randf() * TAU
	add_child(_ball)


func _process(delta: float) -> void :
	if requires_flag != "" and not is_in_group("npc") and Game.flags.get(requires_flag, false):
		add_to_group("npc")
	if _taken or (_ball == null and _sprite == null):
		return

	_t += delta
	var e: = maxf(0.0, sin(_t * 2.2) - 0.85) * 12.0
	if _sprite != null:

		_sprite.position.y = FLOAT_Y + sin(_t * 2.0) * 0.04
		_sprite.modulate = Color(1.0 + e * 0.05, 0.98 + e * 0.05, 0.8 + e * 0.04)
	else:
		CaptureFX.glow(_ball, Color(1, 1, 0.85), e)




func _make_sprite() -> Sprite3D:
	var s: = Sprite3D.new()
	s.texture = load(visual)
	s.pixel_size = 0.3 / 16.0
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.shaded = false
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.position = Vector3(0, FLOAT_Y, 0)
	return s


func prompt_verb() -> String:
	return "Pick up"



func prompt_hidden() -> bool:
	return hidden or _taken



func prompt_anchor() -> Vector3:
	return global_position + Vector3(0, 0.9, 0)


func talk_to(_player: Node3D) -> PackedStringArray:
	if item_id == "coins":
		return PackedStringArray(["Found %d COINS!" % count] if Game.item_count("coin_case") > 0 else ["It looks like COINS...", "But you have nowhere to keep them."])
	var n: = Items.item_name(item_id)
	var what: = ("%d× %s" % [count, n]) if count > 1 else n
	return PackedStringArray(["You found %s!" % what, "You put the %s in the %s pocket." % [n, _pocket_name()]])


func _pocket_name() -> String:
	var pk: = Items.pocket_of(item_id)
	for p in Items.POCKETS:
		if p[0] == pk:
			return p[1]
	return "Items"


func finish_talk() -> void :
	if _taken or (item_id == "coins" and Game.item_count("coin_case") == 0):
		return
	_taken = true
	remove_from_group("npc")
	if item_id == "coins":
		Game.state.add_coins(count)
	else:
		Game.add_item(item_id, count)
	Audio.play("sfx/world/item_pickup")
	Audio.jingle("music/key_item" if Items.pocket_of(item_id) == "key" else "music/item_get")
	if not ephemeral:
		Game.flags["item_" + uid] = true
	var node: Node3D = _sprite if _sprite != null else _ball
	if node == null:
		queue_free()
		return
	var tw: = create_tween()
	tw.tween_property(node, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(queue_free)
