class_name TradeScreen
extends Control










signal finished(result: String)

const MonScript: = preload("res://scripts/stats/mon.gd")

var net
var session: TradeSession
var peer_name: = "your friend"
var transfer_speed: = 1.0

var step: = "t1"
var cursor: = 0
var picked: = -1
var asking_leave: = false

var _header: PkHeaderBar
var _chip: PkRoomChip
var _hints: PkHintBar
var _layer: ClubUi.Layer
var _sheet
var _cards: Array = []
var _rail: ClubUi.PartyRail
var _chips: Array = []
var _want_confirm: = false
var _checking: = false
var transfer: TradeTransfer
var _fired: = false
var _armed: = -1


func _init() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	UiKit.setup_input()


func _ready() -> void :
	_header = PkHeaderBar.new()
	_header.screen_title = "ONLINE TRADING"
	_header.position = ClubUi.HEADER.position
	_header.size = ClubUi.HEADER.size
	add_child(_header)
	_chip = PkRoomChip.new()
	_chip.position = Vector2(ClubUi.HEADER.end.x - 130, ClubUi.HEADER.position.y + 15)
	if net != null and String(net.room_id) != "":
		_chip.set_room(String(net.room_id), String(net.pin))
		_chip.position.x = ClubUi.HEADER.end.x - 14.0 - _chip.size.x
	add_child(_chip)
	_layer = ClubUi.Layer.new(_draw_screen)
	add_child(_layer)
	_hints = ClubUi.hint_bar([])
	add_child(_hints)
	_armed = Engine.get_process_frames()
	_fit_hints()
	rebuild()




func handle(msg: Dictionary) -> void :
	if session == null:
		return
	session.handle(msg)
	flush()
	rebuild()


func flush() -> void :
	if session == null or net == null:
		return
	var msgs: Array = session.outbox.duplicate()
	session.outbox.clear()
	for m in msgs:
		net.send(m)




func press(id: String) -> void :
	match id:
		"confirm":
			if session.offer(picked, TradeApply.offer_dict(picked)):
				Audio.ui("sfx/ui/confirm")
				flush()
				picked = -1
				rebuild()
		"cancel":
			_cancel()
		"change":
			if session.withdraw():
				flush()
				picked = -1
				rebuild()
		"trade":
			if not TradeApply.valid_offer(session.their_mon) or (session.mirror and not TradeApply.can_receive()):
				Audio.ui("sfx/ui/error")
				return
			_want_confirm = session.accept()
			flush()
			rebuild()
		"summary":
			show_summary()
		"leave":
			asking_leave = true
			rebuild()
		"leave_no":
			asking_leave = false
			rebuild()
		"leave_yes":
			_fire("left")
		_:
			if id.begins_with("card:"):
				_pick(int(id.substr(5)))


func _pick(i: int) -> void :
	if session == null or i < 0 or i >= Game.party.size() or Game.party[i].hp <= 0:
		return
	picked = i
	cursor = i
	Audio.ui("sfx/ui/cursor")
	rebuild()



func question() -> String:
	if _sheet == null or _sheet.q_box.get_child_count() == 0:
		return ""
	var out: = ""
	for c in _sheet.q_box.get_child(0).get_children():
		out += String(c.text)
	return out



func disabled(id: String) -> bool:
	if _sheet == null:
		return false
	var b = _sheet.button(id)
	return b == null or b.disabled


func _cancel() -> void :
	if not session.my_mon.is_empty() and not session.my_accept:
		session.cancel()
		flush()
		rebuild()
		return
	Audio.ui("sfx/ui/cancel")
	picked = -1
	rebuild()


func _unhandled_input(e: InputEvent) -> void :
	if not visible or session == null or Engine.get_process_frames() == _armed:
		return
	var used: = true
	if step == "t1" or step == "t2":
		if e.is_action_pressed("pk_left"):
			_move(-1, 0)
		elif e.is_action_pressed("pk_right"):
			_move(1, 0)
		elif e.is_action_pressed("pk_up"):
			_move(0, -1)
		elif e.is_action_pressed("pk_down"):
			_move(0, 1)
		elif e.is_action_pressed("pk_ok"):
			if asking_leave:
				press("leave_yes")
			elif step == "t2":
				press("confirm")
			else:
				press("card:%d" % cursor)
		elif e.is_action_pressed("pk_back"):
			if asking_leave:
				press("leave_no")
			elif step == "t2":
				press("cancel")
			else:
				press("leave")
		else:
			used = false
	elif step == "t0":
		if asking_leave and e.is_action_pressed("pk_ok"):
			press("leave_yes")
		elif e.is_action_pressed("pk_back"):
			press("leave_no" if asking_leave else "leave")
		else:
			used = false
	elif step == "t4":
		if e.is_action_pressed("pk_ok"):
			press("trade")
		elif e.is_action_pressed("pk_start"):
			press("summary")
		elif e.is_action_pressed("pk_back"):
			press("cancel")
		else:
			used = false
	elif step == "t3":
		if e.is_action_pressed("pk_back"):
			press("change")
		else:
			used = false
	else:
		used = false
	if used:
		get_viewport().set_input_as_handled()


func _move(dx: int, dy: int) -> void :
	var n: = Game.party.size()
	if n == 0:
		return
	var col: = cursor % 3
	var row: = cursor / 3
	if dx != 0:
		col = wrapi(col + dx, 0, 3)
		row = mini(row, (n - 1) / 3)
	elif dy != 0:
		var rows: = (n + 2) / 3
		row = wrapi(row + dy, 0, rows)
	var i: = mini(row * 3 + col, n - 1)
	if i != cursor:
		cursor = i
		Audio.ui("sfx/ui/cursor")
		rebuild()




func rebuild() -> void :
	if session == null or _fired:
		return
	if session.state == TradeSession.State.DONE:
		step = "t6"
		_sheet = null
		_clear()
		_header.visible = false
		_chip.visible = false
		_hints.visible = false
		_fire("done")
		return
	if session.state == TradeSession.State.CANCELLED:
		step = "cancelled"
		_fire("cancelled")
		return
	if not session.my_accept:
		_want_confirm = false
	elif _want_confirm and session.state == TradeSession.State.CONFIRMING:
		_want_confirm = false
		session.confirm()
		flush()
	_clear()
	if session.my_mon.is_empty() and session.mirror:
		step = "t0"
		_build_transfer_wait()
	elif session.my_mon.is_empty():
		step = "t2" if picked >= 0 else "t1"
		_build_choose()
	else:
		step = "t5" if session.my_accept else ("t3" if session.their_mon.is_empty() else "t4")
		_build_table()
	_header.visible = true
	_hints.visible = true
	_set_hints()
	_layer.queue_redraw()


func _peer_text() -> String:
	match step:
		"t4":
			return "%s offered %s" % [peer_name, _name(session.their_mon)]
		"t5":
			return "Waiting for %s to confirm…" % peer_name
		_:
			return "%s is ready" % peer_name if not session.their_mon.is_empty()\
			else "%s is choosing…" % peer_name


func _hints_for() -> Array:
	match step:
		"t0":
			if asking_leave:
				return [["pk_ok", "Leave"], ["pk_back", "Cancel"]]
			return [["pk_back", "Leave"]]
		"t1":
			if asking_leave:
				return [["pk_ok", "Leave"], ["pk_back", "Cancel"]]
			return [[["pk_up", "pk_down", "pk_left", "pk_right"], "Move"], ["pk_ok", "Select"], 
				["pk_back", "Leave"]]
		"t2":
			return [["pk_ok", "Confirm offer"], ["pk_back", "Pick another"]]
		"t3":
			return [["pk_back", "Change offer"]]
		"t4":
			return [["pk_ok", "Trade"], ["pk_start", "Summary"], ["pk_back", "Cancel"]]
		"t5":
			return [["", "Waiting for %s" % peer_name]]
	return []


func _set_hints() -> void :
	_hints.set_hints(_hints_for())
	_fit_hints()


func _fit_hints() -> void :
	_hints.custom_minimum_size = _hints.get_combined_minimum_size()
	_hints.size = _hints.custom_minimum_size
	_hints.position = Vector2(ClubUi.CONTENT.position.x, ClubUi.FOOTER.position.y + 4)


func _clear() -> void :
	for c in _layer.get_children():
		_layer.remove_child(c)
		c.queue_free()
	_cards.clear()
	_chips.clear()
	_rail = null
	_sheet = null



func _build_choose() -> void :
	for i in Game.party.size():
		var card: = ClubUi.MonCard.new()
		card.setup(Game.party[i], i)
		card.base_pos = ClubUi.grid_pos(i)
		card.set_cursor(i == cursor and step == "t1")
		card.set_selected(i == picked)
		card.set_off(Game.party[i].hp <= 0)
		card.set_dimmed(step == "t2")
		card.apply()
		card.tapped.connect(_pick)
		_layer.add_child(card)
		_cards.append(card)
	var head: = PkPeerStatus.new()
	head.set_peer(peer_name, "is choosing…", "wait")
	head.position = Vector2(1063, 148)
	_layer.add_child(head)
	_chips.append(head)
	var foot: = PkPeerStatus.new()
	foot.set_peer(peer_name, "is still choosing a POKéMON…", "wait")
	foot.position = Vector2(534, 594)
	_layer.add_child(foot)
	_chips.append(foot)
	if step == "t2":
		var pop: = ClubUi.ConfirmPopover.new()
		pop.setup(Game.party[picked], peer_name)
		pop.pressed.connect(press)
		_layer.add_child(pop)
		_sheet = pop
		return
	_sheet = ClubUi.Sheet.new()
	_sheet.pressed.connect(press)
	if asking_leave:
		_sheet.set_content([{"t": "Leave ONLINE?"}], [
			{"id": "leave_no", "label": "CANCEL", "action": "pk_back"}, 
			{"id": "leave_yes", "label": "LEAVE", "action": "pk_ok", "primary": true}])
	else:
		_sheet.set_content([{"t": "Offer "}, {"t": _name_mon(Game.party[cursor]) if cursor < Game.party.size() else "", "b": true}, 
			{"t": " to %s?" % peer_name}], [
			{"id": "cancel", "label": "CANCEL", "action": "pk_back"}, 
			{"id": "confirm", "label": "CONFIRM OFFER", "action": "pk_ok", "primary": true}])
	_sheet.slide(step == "t2" or asking_leave)
	_layer.add_child(_sheet)



func _build_transfer_wait() -> void :
	var head: = PkPeerStatus.new()
	head.set_peer(peer_name, "is choosing…", "wait")
	head.position = Vector2(1063, 148)
	_layer.add_child(head)
	_chips.append(head)
	_sheet = ClubUi.Sheet.new()
	_sheet.pressed.connect(press)
	if asking_leave:
		_sheet.set_content([{"t": "Leave ONLINE?"}], [
			{"id": "leave_no", "label": "CANCEL", "action": "pk_back"}, 
			{"id": "leave_yes", "label": "LEAVE", "action": "pk_ok", "primary": true}])
	else:
		_sheet.set_content([{"t": "Waiting for "}, {"t": peer_name, "b": true}, 
			{"t": " to pick a POKéMON to send you…"}], [
			{"id": "leave", "label": "LEAVE", "action": "pk_back"}])
	_sheet.slide(true)
	_layer.add_child(_sheet)



func _build_table() -> void :
	_rail = ClubUi.PartyRail.new()
	_rail.position = ClubUi.RAIL.position
	_rail.set_party(Game.party)
	_rail.selected = session.my_slot
	_rail.offered = session.my_slot
	_layer.add_child(_rail)

	var mine = MonScript.from_dict(session.my_mon) if not session.my_mon.is_empty() else null
	var my: = ClubUi.OfferCard.new()
	my.position = ClubUi.MY_OFFER.position
	if mine != null:
		my.set_offer(mine, "YOUR OFFER", step == "t5")
		my.peers = peer_name
	if session.mirror:
		my.free()
	else:
		_layer.add_child(my)
	var valid: bool = TradeApply.valid_offer(session.their_mon)
	var their: = ClubUi.OfferCard.new()
	their.position = ClubUi.THEIR_OFFER.position
	if step == "t3" or not valid:
		their.set_empty(peer_name)
		_layer.add_child(their)
	else:
		their.set_offer(MonScript.from_dict(session.their_mon), "%s'S OFFER" % peer_name.to_upper())
		their.peers = peer_name
		their.foot = "READY TO TRADE"
		_layer.add_child(their)
		if step == "t4":
			their.reveal()
	var chip: = PkPeerStatus.new()
	chip.set_peer(peer_name, "confirming…" if step == "t5" else ("choosing…" if step == "t3" else "offer received"), 
		"wait" if step == "t5" or step == "t3" else "ok")
	chip.position = Vector2(985, 101)
	_layer.add_child(chip)
	_chips.append(chip)

	_sheet = ClubUi.Sheet.new()
	_sheet.pressed.connect(press)
	match step:
		"t3":
			_sheet.set_content([{"t": "You offered "}, {"t": _name(session.my_mon), "b": true}, 
				{"t": "."}], [{"id": "change", "label": "CHANGE", "action": "pk_back"}])
		"t4":
			if valid and session.mirror:
				var room: = TradeApply.can_receive()
				_sheet.set_content([
					{"t": "Receive "}, {"t": _name(session.their_mon), "b": true}, 
					{"t": " from %s's older game?" % peer_name} if room else {"t": " — no room in your party or PC box."}], [
					{"id": "cancel", "label": "CANCEL", "action": "pk_back"}, 
					{"id": "trade", "label": "RECEIVE", "action": "pk_ok", "primary": true, "disabled": not room}])
			elif valid:
				_sheet.set_content([
					{"t": "Trade "}, {"t": _name(session.my_mon), "b": true}, 
					{"t": " for %s's " % peer_name}, {"t": _name(session.their_mon), "b": true}, 
					{"t": "?"}], [
					{"id": "cancel", "label": "CANCEL", "action": "pk_back"}, 
					{"id": "trade", "label": "TRADE", "action": "pk_ok", "primary": true}])
			else:
				_sheet.set_content([{"t": "That POKéMON can't be traded."}], [
					{"id": "cancel", "label": "CANCEL", "action": "pk_back"}, 
					{"id": "trade", "label": "TRADE", "action": "pk_ok", "primary": true, "disabled": true}])
				var sub: = ClubUi.label("Choose another POKéMON from your party.", 11, UiKit.SLATE_500)
				sub.position = Vector2(20, 60)
				sub.size = Vector2(400, 18)
				_sheet.add_child(sub)
		"t5":
			var lead: = "You confirmed. Waiting for " if session.state != TradeSession.State.OFFERING\
			else "You accepted. Waiting for "
			_sheet.set_content([{"t": lead}, {"t": peer_name, "b": true}, {"t": "…"}], [], true)
	_layer.add_child(_sheet)
	_sheet.slide(true)




func _draw() -> void :
	ClubUi.draw_frame(self)
	ClubUi.draw_footer(self, "LINK TRADE · %s" % peer_name if step == "t0" or step == "t1" or step == "t2"\
	else "TRADE OFFERS · %s" % peer_name)


func _draw_screen(ci: CanvasItem) -> void :
	if step == "t0":
		_kicker(ci, Vector2(80, 130), "CONNECTED TO %s" % peer_name.to_upper(), UiKit.accent())
		ci.draw_string(UiKit.header_font(), Vector2(80, 166), "TRANSFER FROM AN OLDER VERSION", 
			HORIZONTAL_ALIGNMENT_LEFT, 900, 26, UiKit.SLATE_900)
		ci.draw_string(UiKit.body_font(), Vector2(80, 180), 
			"%s's older game can only send you a POKéMON. Nothing leaves your party." % peer_name, 
			HORIZONTAL_ALIGNMENT_LEFT, 900, 12, UiKit.SLATE_500)
	if step == "t1" or step == "t2":
		_draw_choose(ci)
	if step == "t3" or step == "t4" or step == "t5":
		_draw_table(ci)


func _draw_choose(ci: CanvasItem) -> void :
	_kicker(ci, Vector2(80, 130), "CONNECTED TO %s" % peer_name.to_upper(), UiKit.accent())
	ci.draw_string(UiKit.header_font(), Vector2(80, 166), "CHOOSE A POKéMON TO TRADE", 
		HORIZONTAL_ALIGNMENT_LEFT, 800, 26, UiKit.SLATE_900)
	ci.draw_string(UiKit.body_font(), Vector2(80, 180), "Your friend won't see it until you confirm.", 
		HORIZONTAL_ALIGNMENT_LEFT, 700, 12, UiKit.SLATE_500)


func _draw_table(ci: CanvasItem) -> void :
	_kicker(ci, Vector2(428, 122), "TRADE OFFERS")


	var r: = Rect2(ClubUi.SWAP.position.x + 5.5, ClubUi.SWAP.position.y, 42, 44)
	ci.draw_style_box(ClubUi.box(UiKit.SLATE_800, UiKit.accent_border(), 2, 10), r)
	ci.draw_string(UiKit.pixel_font(), Vector2(r.position.x, r.position.y + 27), "⇄", 
		HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, Color.WHITE)


func _kicker(ci: CanvasItem, at: Vector2, text: String, col: = UiKit.SLATE_500) -> void :
	ci.draw_string(UiKit.pixel_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)




func show_summary() -> void :
	if session == null or not TradeApply.valid_offer(session.their_mon):
		return
	var hud: = Game.get_hud()
	if hud == null:
		return
	_checking = true
	hud.summary_panel().show_mon(MonScript.from_dict(session.their_mon), 
		"OFFERED BY %s" % peer_name.to_upper())
	Game.menu_open = true
	var p: = Game.get_player()
	if p:
		p.controls_enabled = false
	Audio.ui("sfx/ui/menu_open")


func _process(_delta: float) -> void :
	if not _checking:
		return
	var hud: = Game.get_hud()
	if hud != null and hud.summary_visible():
		return
	_checking = false
	Game.menu_open = true
	var p: = Game.get_player()
	if p:
		p.controls_enabled = false
	rebuild()




func play_transfer(got) -> void :
	var tr: = TradeTransfer.new()
	transfer = tr
	tr.speed = transfer_speed
	tr.peer_name = peer_name
	tr.gave = MonScript.from_dict(session.my_mon)
	tr.got = got
	add_child(tr)
	move_child(tr, get_child_count() - 1)
	await tr.play()
	transfer = null
	tr.queue_free()


func _fire(result: String) -> void :
	if _fired:
		return
	_fired = true
	finished.emit(result)


func _name(d: Dictionary) -> String:
	return ClubUi.name_of(d)


func _name_mon(m) -> String:
	return String(m.display_name)



func rects() -> Dictionary:
	match step:
		"t1":
			return {"head": ClubUi.CHOOSE_HEAD, "grid": ClubUi.PARTY_GRID, 
				"card0": Rect2(ClubUi.grid_pos(0), Vector2(ClubUi.CARD_W, ClubUi.CARD_H)), 
				"chip_head": Rect2(1063, 148, 137, 34), "chip_foot": Rect2(534, 594, 213, 34)}
		"t2":
			return {"popover": ClubUi.POPOVER, "head": Rect2(418, 239, 444, 59), 
				"body": Rect2(418, 298, 444, 154), 
				"cancel": Rect2(539, 464, 129, 44), "confirm": Rect2(676, 464, 186, 44)}
		"t3", "t4", "t5":
			var qw: = 716.0
			var qh: = 26.0
			if step == "t3":
				qw = 584.0
			elif step == "t4" and not TradeApply.valid_offer(session.their_mon):
				qw = 458.0
				qh = 42.0
			var r: = {"rail": ClubUi.RAIL, "rail_row0": ClubUi.RAIL_ROW, 
				"my": ClubUi.MY_OFFER, "their": ClubUi.THEIR_OFFER, 
				"swap": ClubUi.SWAP, "sheet": ClubUi.SHEET, 
				"question": Rect2(448, 566, qw, qh)}
			var cb = _sheet.button("cancel") if _sheet != null else null
			var tb = _sheet.button("trade") if _sheet != null else null
			if cb != null:
				r["cancel"] = cb.get_global_rect()
			if tb != null:
				r["trade"] = tb.get_global_rect()
			return r
	return {}
