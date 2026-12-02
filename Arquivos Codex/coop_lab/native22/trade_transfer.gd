class_name TradeTransfer
extends Control








var speed: = 1.0
var peer_name: = "your friend"

var gave
var got

var _cable
var _a_out: TextureRect
var _a_in: TextureRect
var _b_out: Control
var _b_in: Control
var _flash: ColorRect
var _cap: ClubUi.Caption
var _hint: PkHintBar
var _confirmed: = false
var _confirmed2: = false
var _result: = false
var _armed: = -1

const ClockW: = 1536.0


func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ClubUi.tapped(self, func() -> void : _confirmed = true)
	add_child(_bgfx())
	_cable = _CableLine.new()
	_cable.position = Vector2(-128, 354)
	_cable.size = Vector2(ClockW, 12)
	_cable.modulate.a = 0.0
	add_child(_cable)
	_a_out = _mon_sprite(gave)
	add_child(_a_out)
	_a_in = _mon_sprite(got)
	_a_in.modulate.a = 0.0
	add_child(_a_in)
	_b_out = _ball()
	add_child(_b_out)
	_b_in = _ball()
	add_child(_b_in)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 1)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.modulate.a = 0.0
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	_cap = ClubUi.Caption.new()
	add_child(_cap)
	_hint = ClubUi.hint_bar([["pk_ok", "Continue"]])
	_hint.visible = false
	add_child(_hint)
	_armed = Engine.get_process_frames()



func confirm_now() -> void :
	if _result:
		_confirmed2 = true
	else:
		_confirmed = true


func _unhandled_input(e: InputEvent) -> void :
	if not visible or Engine.get_process_frames() == _armed:
		return
	if e.is_action_pressed("pk_ok") or e.is_action_pressed("pk_back"):
		confirm_now()
		get_viewport().set_input_as_handled()



func play() -> void :
	var out_name: String = String(gave.display_name)
	var in_name: String = String(got.display_name)

	_cap.set_lines([[{"t": "Farewell, "}, {"t": out_name, "b": true}, {"t": "!"}]])
	_cap.modulate.a = 1.0
	_a_out.scale = Vector2(0.8, 0.8)
	_a_out.modulate.a = 0.0
	var tw: = create_tween().set_parallel()
	tw.tween_property(_a_out, "modulate:a", 1.0, _t(0.4))
	tw.tween_property(_a_out, "scale", Vector2.ONE, _t(0.4))
	await _wait(1.3)

	Audio.play("sfx/capture/absorb")
	_fade(_cap, 0.0, 0.3)
	var ab: = create_tween()
	ab.tween_property(_a_out, "modulate", Color(1.0, 0.3, 0.2, 1.0), _t(0.28))
	ab.parallel().tween_property(_a_out, "scale", Vector2(0.9, 0.9), _t(0.28))
	ab.tween_property(_a_out, "modulate:a", 0.0, _t(0.42))
	ab.parallel().tween_property(_a_out, "scale", Vector2(0.1, 0.1), _t(0.42))
	ab.parallel().tween_property(_a_out, "position:y", _a_out.position.y + 60.0, _t(0.42))
	_b_out.scale = Vector2(0.4, 0.4)
	var bt: = create_tween()
	bt.tween_interval(_t(0.45))
	bt.tween_property(_b_out, "modulate:a", 1.0, _t(0.3))
	bt.parallel().tween_property(_b_out, "scale", Vector2.ONE, _t(0.3))
	await _wait(1.0)

	Audio.play("sfx/evolution/evo_charge")
	_cable.go(_t(1.4))
	var fly: = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fly.tween_property(_b_out, "position", _b_out.position + Vector2(-760, 0), _t(0.9))
	fly.parallel().tween_property(_b_out, "rotation", -720.0 * PI / 180.0, _t(0.9))
	await _wait(1.1)

	_b_in.position = _b_in.position + Vector2(760, 0)
	_b_in.rotation = 720.0 * PI / 180.0
	_b_in.modulate.a = 1.0
	var back: = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	back.tween_property(_b_in, "position", _b_in.position - Vector2(760, 0), _t(0.9))
	back.parallel().tween_property(_b_in, "rotation", 0.0, _t(0.9))
	await _wait(1.0)

	Audio.play("sfx/capture/ball_land")
	_wobble()
	await _wait(0.7)

	Audio.play("sfx/evolution/evo_flash")
	_flash_in()
	_pop_in()
	_sparkles()
	await _wait(0.6)

	Audio.jingle("music/evolution_done")
	_cap.set_lines([
		[{"t": "%s sent over " % peer_name}, {"t": in_name, "b": true}, {"t": "!"}], 
		[{"t": "Take good care of %s!" % in_name}]])
	_cap.modulate.a = 1.0
	_hint.visible = true
	var deadline: = Time.get_ticks_msec() + int(2500.0 / maxf(speed, 0.01))
	while not _confirmed and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame

	_result = true
	_hint.visible = true
	_cap.visible = false
	var rc: = _ResultCard.new(got, peer_name)
	rc.z_index = 1
	add_child(rc)
	var done_at: = Time.get_ticks_msec() + int(2500.0 / maxf(speed, 0.01))
	while not _confirmed2 and Time.get_ticks_msec() < done_at:
		await get_tree().process_frame




func _wobble() -> void :
	var tw: = create_tween()
	tw.tween_property(_b_in, "position", _b_in.position + Vector2(0, -10), _t(0.15))
	tw.parallel().tween_property(_b_in, "rotation", -12.0 * PI / 180.0, _t(0.15))
	tw.tween_property(_b_in, "position", _b_in.position, _t(0.15))
	tw.parallel().tween_property(_b_in, "rotation", 0.0, _t(0.15))
	tw.tween_property(_b_in, "position", _b_in.position + Vector2(0, -6), _t(0.15))
	tw.parallel().tween_property(_b_in, "rotation", 10.0 * PI / 180.0, _t(0.15))
	tw.tween_property(_b_in, "position", _b_in.position, _t(0.15))
	tw.parallel().tween_property(_b_in, "rotation", 0.0, _t(0.15))


func _flash_in() -> void :
	var tw: = create_tween()
	tw.tween_property(_flash, "modulate:a", 0.9, _t(0.2))
	tw.tween_property(_flash, "modulate:a", 0.0, _t(0.3))
	var f: = create_tween()
	f.tween_property(_b_in, "modulate:a", 0.0, _t(0.15))


func _pop_in() -> void :
	_a_in.pivot_offset = Vector2(120, 120)
	_a_in.scale = Vector2(0.2, 0.2)
	_a_in.modulate.a = 0.0
	var tw: = create_tween()
	tw.tween_interval(_t(0.12))
	tw.tween_property(_a_in, "modulate:a", 1.0, _t(0.2))
	tw.parallel().tween_property(_a_in, "scale", Vector2(1.1, 1.1), _t(0.28)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_a_in, "scale", Vector2.ONE, _t(0.22))


func _sparkles() -> void :
	var box: = Control.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	move_child(box, _flash.get_index())
	for i in 18:
		var sp: = ClubUi.Spark.new()
		var a: = randf() * TAU
		var d: = 120.0 + randf() * 120.0
		var at: = Vector2(640, 330) - Vector2(5, 5)
		sp.position = at
		sp.ang = a
		sp.modulate.a = 1.0
		box.add_child(sp)
		var dur: = (0.9 + randf() * 0.5) * (1.0 / maxf(speed, 0.01))
		var tw: = sp.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(sp, "position", at + Vector2(cos(a), sin(a)) * d, dur)
		tw.tween_property(sp, "ang", a + PI, dur)
		var fade: = sp.create_tween()
		fade.tween_interval(randf() * 0.2 * (1.0 / maxf(speed, 0.01)))
		fade.tween_property(sp, "modulate:a", 0.0, dur)











const BG_DARK: = 0.9


func _bgfx() -> Control:
	var c: = Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dark: = ColorRect.new()
	dark.color = Color(20.0 / 255.0, 24.0 / 255.0, 34.0 / 255.0, BG_DARK)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(dark)
	var g: = Gradient.new()
	g.set_color(0, Color(56.0 / 255.0, 112.0 / 255.0, 200.0 / 255.0, 0.35))
	g.set_color(1, Color(56.0 / 255.0, 112.0 / 255.0, 200.0 / 255.0, 0.0))
	g.set_offset(1, 0.7)
	var gt: = GradientTexture2D.new()
	gt.gradient = g
	gt.width = 1200
	gt.height = 600
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var glow: = TextureRect.new()
	glow.texture = gt
	glow.position = Vector2(40, 210)
	glow.size = Vector2(1200, 600)
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(glow)
	return c


func _mon_sprite(mon) -> TextureRect:
	var tr: = ClubUi.AnimSprite.new()
	tr.position = Vector2(520, 210)
	tr.size = Vector2(240, 240)
	tr.pivot_offset = Vector2(120, 120)
	tr.set_species(String(mon.species), bool(mon.shiny))
	tr.modulate.a = 0.0
	return tr


func _ball() -> Control:
	var b: = _Ball.new()
	b.position = Vector2(616, 336)
	b.size = Vector2(48, 48)
	b.pivot_offset = Vector2(24, 24)
	b.modulate.a = 0.0
	return b


func _wait(secs: float) -> void :
	await get_tree().create_timer(_t(secs)).timeout


func _t(secs: float) -> float:
	return secs / maxf(speed, 0.01)


func _fade(node: CanvasItem, to: float, secs: float) -> void :
	create_tween().tween_property(node, "modulate:a", to, _t(secs))



class _Ball extends Control:
	func _draw() -> void :
		var r: = size.x * 0.5
		var c: = Vector2(r, r)
		draw_circle(c, r, UiKit.PAPER)
		var y0: = size.y * 0.45 - c.y
		var a: = asin(clampf(y0 / r, -1.0, 1.0))
		var pts: = PackedVector2Array()
		var n: = 28
		for i in n + 1:
			var th: float = (PI - a) + (PI + 2.0 * a) * float(i) / float(n)
			pts.append(c + Vector2(cos(th), sin(th)) * r)
		draw_colored_polygon(pts, UiKit.RED)
		draw_rect(Rect2(c.x - r, size.y * 0.45, size.x, size.y * 0.1), UiKit.INK)
		draw_circle(c, 10.0, UiKit.INK)
		draw_circle(c, 7.0, UiKit.PAPER)
		draw_arc(c, r - 1.5, 0.0, TAU, 48, UiKit.INK, 3.0, true)




class _CableLine extends Control:
	const PERIOD: = 40.0
	const DASH: = 22.0

	var phase: = 0.0
	var running: = false

	func go(secs: float) -> void :
		running = true
		modulate.a = 0.0
		var tw: = create_tween()
		tw.tween_property(self, "modulate:a", 1.0, secs * 0.15)
		tw.tween_interval(secs * 0.65)
		tw.tween_property(self, "modulate:a", 0.0, secs * 0.2)
		tw.tween_callback( func() -> void : running = false)

	func _process(delta: float) -> void :
		if not running:
			return
		phase = fposmod(phase + delta * 800.0 / 1.4, PERIOD)
		queue_redraw()

	func _draw() -> void :
		var x: = fposmod(phase, PERIOD)
		while x < size.x:
			draw_rect(Rect2(x + 18.0, 0.0, DASH, 12.0), Color(UiKit.PP_BLUE, 0.35))
			draw_rect(Rect2(x + 18.0, 3.0, DASH, 6.0), Color(UiKit.PAPER, 0.9))
			x += PERIOD




class _ResultCard extends Control:
	var _mon
	var _peer: = "your friend"

	func _init(mon, peer_name: String) -> void :
		_mon = mon
		_peer = peer_name
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void :
		var r: = ClubUi.RESULT
		draw_style_box(ClubUi.card_box(), r)
		draw_style_box(ClubUi.box(UiKit.accent(), Color.TRANSPARENT, 0, 16), 
			Rect2(r.position, Vector2(r.size.x, 56)))
		draw_string(UiKit.header_font(), Vector2(r.position.x, r.position.y + 38), "TRADE COMPLETED!", 
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 28, Color.WHITE)
		var got_name: = String(_mon.display_name)
		var tex: = ClubUi.PokemonSprites.front(String(_mon.species), bool(_mon.shiny))
		var spr: = Rect2(r.get_center().x - 110.0, r.position.y + 78.0, 220.0, 220.0)
		if tex != null:
			draw_texture_rect(tex, spr, false)
		draw_string(UiKit.header_font(), Vector2(r.position.x, r.position.y + 336), got_name, 
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 40, UiKit.SLATE_900)
		draw_string(UiKit.header_font(), Vector2(r.position.x, r.position.y + 380), 
			"%s sent over %s!" % [_peer, got_name], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 20, 
			UiKit.SLATE_900)
		draw_string(UiKit.body_font(), Vector2(r.position.x, r.position.y + 404), 
			"Take good care of %s!" % got_name, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, 
			UiKit.SLATE_500)
		var b: = ClubUi.CONTINUE_BTN
		draw_style_box(ClubUi.box(UiKit.accent(), UiKit.accent_border(), 2, 10), b)
		draw_string(UiKit.header_font(), Vector2(b.position.x, b.position.y + 28), "CONTINUE", 
			HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 15, Color.WHITE)
