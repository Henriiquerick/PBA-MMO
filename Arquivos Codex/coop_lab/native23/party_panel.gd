extends Control














const Items: = preload("res://scripts/items.gd")
const PartyRow: = preload("res://scripts/ui/party_row.gd")



signal pick_done(result: Dictionary)

const COLS: = 2
const ROWS: = 3
const SLOTS: = COLS * ROWS
const HEADER_H: = PkHeaderBar.HEIGHT
const FOOTER_H: = 52.0
const POPOVER_HINT: = 0.18

var sel: = 0
var mode: = "slots"
var switch_from: = -1
var _pick_id: = ""
var _pick_held: = false
var _open: = false
var _armed: = -1
var _item_ids: Array = []
var _rows: Array = []
var _header: PkHeaderBar
var _grid: HBoxContainer
var _col_l: VBoxContainer
var _col_r: VBoxContainer
var _note: Label
var _hints: PkHintBar
var _footer: PanelContainer
var _popover: PkPopover
var _backdrop: ColorRect


func _ready() -> void :
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	UiKit.setup_input()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_header = PkHeaderBar.new()
	_header.screen_title = "PARTY LIST"
	_header.anchor_left = 0.0
	_header.anchor_right = 1.0
	_header.anchor_top = 0.0
	_header.anchor_bottom = 0.0
	_header.offset_right = 0.0
	_header.offset_bottom = HEADER_H
	add_child(_header)

	_grid = HBoxContainer.new()
	_grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_grid.offset_left = 28.0
	_grid.offset_right = -28.0
	_grid.offset_top = HEADER_H + 16.0
	_grid.offset_bottom = - (FOOTER_H + 22.0)
	_grid.add_theme_constant_override("separation", 14)
	add_child(_grid)
	_col_l = _make_column()
	_col_r = _make_column()
	_grid.add_child(_col_l)
	_grid.add_child(_col_r)

	_note = Label.new()
	_note.theme_type_variation = "SmallLabel"
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.add_theme_color_override("font_color", UiKit.SLATE_700)
	_note.anchor_left = 0.0
	_note.anchor_right = 1.0
	_note.anchor_top = 1.0
	_note.anchor_bottom = 1.0
	_note.offset_top = - (FOOTER_H + 22.0)
	_note.offset_bottom = - (FOOTER_H + 6.0)
	add_child(_note)


	_footer = PanelContainer.new()
	_footer.add_theme_stylebox_override("panel", UiKit.header_box())
	_footer.anchor_left = 0.0
	_footer.anchor_right = 1.0
	_footer.anchor_top = 1.0
	_footer.anchor_bottom = 1.0
	_footer.offset_top = - FOOTER_H
	_footer.offset_bottom = 0.0
	_footer.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_footer.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_footer)
	var fm: = MarginContainer.new()
	fm.add_theme_constant_override("margin_left", 20)
	fm.add_theme_constant_override("margin_right", 20)
	fm.add_theme_constant_override("margin_top", 10)
	fm.add_theme_constant_override("margin_bottom", 10)
	_footer.add_child(fm)
	_hints = PkHintBar.new()
	fm.add_child(_hints)



	_backdrop = ColorRect.new()
	_backdrop.color = Color(UiKit.SLATE_950, 0.45)
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.visible = false
	_backdrop.gui_input.connect(_on_backdrop_input)
	add_child(_backdrop)
	_popover = PkPopover.new()
	_popover.active = false
	_popover.chosen.connect(_on_chosen)
	_popover.visible = false
	add_child(_popover)

	_update_hints()
	visible = false


func _make_column() -> VBoxContainer:
	var col: = VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return col



func _draw() -> void :
	draw_rect(Rect2(Vector2.ZERO, size), Color("f8fafc"))
	var band: = 90.0
	var i: = - int(size.y / band) - 1
	while i * band < size.x + size.y:
		var x: = i * band
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, 0), Vector2(x + 26, 0), Vector2(x + 26 - size.y, size.y), Vector2(x - size.y, size.y), 
		]), Color(UiKit.accent(), 0.035))
		i += 3





func open() -> void :
	_open = true
	visible = true
	_armed = Engine.get_process_frames()
	sel = clampi(sel, 0, maxi(Game.party.size() - 1, 0))
	switch_from = -1
	_rebuild()
	_show_slots()
	Game.menu_open = true
	var p: = Game.get_player()
	if p:
		p.controls_enabled = false
	UiKit.sfx("menu_open")




func open_pick(item_id: String, held: = false) -> bool:
	if Game.party.is_empty():
		return false
	_pick_id = item_id
	_pick_held = held
	open()
	mode = "pick"
	_note.text = ("Give %s to which POKéMON?" if held else "Use %s on which POKéMON?") % Items.item_name(item_id)
	_sync_rows()
	return true


func close() -> void :
	if not _open:
		return
	_open = false
	visible = false
	mode = "slots"
	_pick_id = ""
	_pick_held = false
	_hide_popover()
	Game.menu_open = false
	var p: = Game.get_player()
	if p and not Game.cutscene:
		p.controls_enabled = true
	UiKit.sfx("menu_close")



func demo() -> void :
	_open = true
	visible = true
	_armed = Engine.get_process_frames()
	sel = 0
	_rebuild()
	_show_actions()




func _show_slots() -> void :
	mode = "slots"
	switch_from = -1
	_note.text = "Choose a POKéMON."
	_hide_popover()
	_sync_rows()
	_update_hints()


func _show_actions() -> void :
	_popover.set_note("")
	mode = "actions"
	switch_from = -1
	_popover.panel_w = PkPopover.W
	var held: = String(Game.party[sel].held)
	_note.text = "Holding: %s" % Items.item_name(held) if held != "" else ""
	_popover.set_header(String(Game.party[sel].display_name).to_upper())
	var actions: Array = [
		{"id": "summary", "label": "View Summary", "key": ""}, 
		{"id": "remember", "label": "Remember Move", "key": ""}, 
		{"id": "switch", "label": "Switch Position", "key": ""}, 
		{"id": "item", "label": "Use Item", "key": ""}, 
		{"id": "held", "label": "Give Item", "key": ""}, 
		{"id": "default_wild", "label": "Default Wild — %s" % ("ON" if Game.party[sel].default_wild else "OFF"), "key": ""}, 
		{"id": "default_assist", "label": "Default Assistant — %s" % ("ON" if Game.party[sel].default_assist else "OFF"), "key": ""}, 
		{"id": "role", "label": "Battle Role: %s" % _role_of(Game.party[sel]).capitalize(), "key": ""}, 
		{"id": "cancel", "label": "Cancel", "key": ""}, 
	]
	if held != "":
		actions.insert(5, {"id": "remove_held", "label": "Remove Held Item"})
	if Game.party[sel].egg:
		actions = [{"id": "switch", "label": "Switch Position", "key": ""}, 
			{"id": "cancel", "label": "Cancel", "key": ""}]
	_popover.set_actions(actions)
	_show_popover()
	_sync_rows()



func _role_of(mon) -> String:
	return AiMatchup.resolve_role(String(mon.battle_role), AiMatchup.roles_for(mon.species, mon.moves))



func _cycle_role() -> void :
	var mon = Game.party[sel]
	var avail: Array = AiMatchup.roles_for(mon.species, mon.moves)
	mon.battle_role = avail[(avail.find(_role_of(mon)) + 1) % avail.size()]
	UiKit.sfx("confirm")
	_show_actions()


func _show_switch() -> void :
	mode = "switch"
	switch_from = sel
	_note.text = "Move %s where? Slot 1 is the lead." % Game.party[sel].display_name
	_hide_popover()
	_sync_rows()
	_update_hints()


func _show_items(note: = "") -> void :
	_item_ids = []
	for id in Items.all_ids():
		if Game.item_count(id) > 0 and Game.item_targets_party(id):
			_item_ids.append(id)
	for id in Game.bag.keys():
		if not _item_ids.has(id) and Game.item_count(id) > 0 and Game.item_targets_party(id):
			_item_ids.append(id)
	if _item_ids.is_empty():
		_show_actions()
		_note.text = note if note != "" else "No items you can use on a Pokémon."
		return
	mode = "item"
	_popover.set_header("USE ON %s" % String(Game.party[sel].display_name).to_upper())
	var rows: Array = []
	for id in _item_ids:
		rows.append({"id": id, "label": "%s  ×%d" % [Items.item_name(id), Game.item_count(id)], "key": ""})
	rows.append({"id": "", "label": "Cancel", "key": ""})
	_popover.set_actions(rows)
	_note.text = note
	_show_popover()
	_sync_rows()


func _show_remember() -> void :
	var entries: Array = Game.party[sel].forgotten_moves()
	if entries.is_empty():
		_show_actions()
		_note.text = "No forgotten moves."
		return
	mode = "remember"
	_popover.panel_w = 360.0
	_popover.set_header("REMEMBER MOVE")
	var rows: Array = []
	for entry in entries:
		rows.append({"id": entry[1], "label": "%s  Lv %d" % [Progression._move_name(entry[1]).to_upper(), int(entry[0])]})
	rows.append({"id": "", "label": "Cancel"})
	_popover.set_actions(rows)
	if Game.item_count("tiny_mushroom") >= 2:
		_popover.set_note("Cost: 2 TINY MUSHROOM.")
	elif Game.item_count("big_mushroom") >= 1:
		_popover.set_note("Cost: 1 BIG MUSHROOM.")
	else:
		_popover.set_note("Not enough mushrooms.")
	_note.text = ""
	_show_popover()


func _remember_move(id: String) -> void :
	var mon = Game.party[sel]
	if not mon.forgotten_moves().any( func(entry): return entry[1] == id):
		_show_remember()
		return

	var tiny: = Game.item_count("tiny_mushroom") >= 2
	if not tiny and Game.item_count("big_mushroom") < 1:
		_show_actions()
		_note.text = "You need 2 TINY MUSHROOM or 1 BIG MUSHROOM."
		return
	close()

	Game.menu_open = true
	var p: = Game.get_player()
	if p:
		p.controls_enabled = false
	var learned: bool = await Progression.teach_move(mon, id)
	if learned:
		Game.remove_item("tiny_mushroom" if tiny else "big_mushroom", 2 if tiny else 1)
	open()
	_show_actions()
	if learned:
		var receipt: = "Used 2 TINY MUSHROOM." if tiny else "Used 1 BIG MUSHROOM."
		_note.text = receipt
		var hud: = Game.get_hud()
		if hud:
			hud.show_toast(receipt, 3.0)


func _show_popover() -> void :
	_popover.size = _popover.get_combined_minimum_size()
	_popover.position = Vector2((size - _popover.size) * 0.5).round()
	_popover.visible = true
	_backdrop.visible = true
	_update_hints()


func _hide_popover() -> void :
	if _popover != null:
		_popover.visible = false
	if _backdrop != null:
		_backdrop.visible = false


func _update_hints() -> void :
	if _hints == null:
		return
	if mode == "switch":
		_hints.set_hints([[["pk_up", "pk_down"], "Choose"], ["pk_ok", "Swap"], ["pk_back", "Cancel"]])
	else:
		_hints.set_hints([[["pk_up", "pk_down"], "Choose"], ["pk_ok", "Select"], ["pk_back", "Back"]])




func _rebuild() -> void :
	for r in _rows:
		if is_instance_valid(r):
			r.get_parent().remove_child(r)
			r.queue_free()
	_rows.clear()
	for i in SLOTS:
		var mon = Game.party[i] if i < Game.party.size() else null
		var row: = PartyRow.new(mon)
		row.card = true
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		(_col_l if i < ROWS else _col_r).add_child(row)
		_rows.append(row)
	_sync_rows()


func _sync_rows() -> void :
	for i in _rows.size():
		_rows[i].selected = i == sel
		_rows[i].source = mode == "switch" and i == switch_from
		_rows[i].out = i < Game.party.size() and Game.is_out(i)
		_rows[i].status = _status_key(i)
		_rows[i].stamina = _stamina(i)



func _stamina(i: int) -> float:
	if i >= Game.party.size() or not Game.is_out(i):
		return -1.0
	var c = Game.companions.get(i)
	if c == null or not is_instance_valid(c):
		return -1.0
	var s = c.get("stamina")
	return -1.0 if s == null else float(s)



func _status_key(i: int) -> String:
	if i >= Game.party.size():
		return ""
	if Game.party[i].hp <= 0 and not Game.party[i].egg:
		return "faint"
	if not Game.is_out(i):
		return ""
	var c = Game.companions[i]
	if c == null or not is_instance_valid(c):
		return ""
	return String(c.status)



func index_at(gp: Vector2) -> int:
	for i in _rows.size():
		if _rows[i].get_global_rect().has_point(gp):
			return i
	return -1


func _gui_input(e: InputEvent) -> void :
	if not _open or _popover.visible:
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var i: = index_at(get_global_transform() * e.position)
		if i < 0:
			return
		if i >= Game.party.size():
			UiKit.sfx("error")
		elif i == sel:
			_ok()
		else:
			sel = i
			UiKit.sfx("cursor")
			_sync_rows()
		get_viewport().set_input_as_handled()


func _on_backdrop_input(e: InputEvent) -> void :
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_back()
		get_viewport().set_input_as_handled()



func _step(d: int) -> void :
	var n: = Game.party.size()
	if n == 0:
		return
	var col: = int(sel / ROWS)
	var row: = sel % ROWS
	for _k in ROWS:
		row = posmod(row + d, ROWS)
		var i: = col * ROWS + row
		if i < n:
			sel = i
			UiKit.sfx("cursor")
			_sync_rows()
			return



func _step_col(d: int) -> void :
	var n: = Game.party.size()
	if n == 0:
		return
	var col: = 1 - int(sel / ROWS) if d != 0 else int(sel / ROWS)
	var row: = sel % ROWS
	var i: = col * ROWS + row
	if i >= n:
		i = mini(col * ROWS + ROWS - 1, n - 1)
	if i < 0 or i == sel:
		return
	sel = i
	UiKit.sfx("cursor")
	_sync_rows()



func swap_to(j: int) -> bool:
	var ok: bool = Game.state.swap_party(switch_from, j)
	if ok:
		Game.party_changed.emit()
		sel = clampi(switch_from, 0, maxi(Game.party.size() - 1, 0))
		UiKit.sfx("confirm")
	_rebuild()
	_show_slots()
	return ok


func _ok() -> void :
	if mode == "slots":
		_show_actions()
	elif mode == "switch":
		if sel == switch_from:
			UiKit.sfx("error")
			return
		swap_to(sel)
	elif mode == "pick":
		_use_pick()





func _use_pick() -> void :
	var id: = _pick_id
	var held: = _pick_held
	_pick_id = ""
	close()
	var r: Dictionary = Game.give_held(sel, id) if held else await _use_on(id)
	UiKit.sfx("confirm" if r.get("ok", false) else "error")
	pick_done.emit(r)



func _use_on(id: String) -> Dictionary:
	if Items.item(id).get("effect", {}).has("teach"):
		return await Progression.teach_tm(id, sel)
	return Progression.use_item(id, sel)


func _on_chosen(id: String) -> void :
	if mode == "actions":
		match id:
			"summary":
				Analytics.track("menu_opened", {"menu": "summary"})
				close()
				Game.get_hud().open_summary(sel)
			"remember":
				_show_remember()
			"switch":
				_show_switch()
			"item":
				_show_items()
			"held":
				close()
				if not Game.get_hud().open_bag_give(sel):
					open()
					_show_actions()
			"remove_held":
				var r: Dictionary = Game.take_held(sel)
				_rebuild()
				_show_actions()
				_note.text = String(r.text)
			"default_wild", "default_assist":
				Game.state.toggle_default(sel, id == "default_assist")
				UiKit.sfx("confirm")
				_show_actions()
			"role":
				_cycle_role()
			"cancel":
				_show_slots()
	elif mode == "remember":
		if id == "":
			_show_actions()
		else:
			await _remember_move(id)
	elif mode == "item":
		if id == "":
			_show_actions()
			return
		var r: Dictionary = await _use_on(id)
		UiKit.sfx("confirm" if r.get("ok", false) else "error")
		if bool(r.get("close_menu", false)):
			close()
			return
		_rebuild()
		_show_items(String(r.get("text", "")))


func _back() -> void :
	match mode:
		"pick":
			_pick_id = ""
			close()
			pick_done.emit({"ok": false, "text": "", "cancelled": true})
		"item", "switch", "remember":
			_show_actions()
		"actions":
			_show_slots()
		_:
			close()


func _process(_delta: float) -> void :
	if not _open or Engine.get_process_frames() == _armed:
		return
	if Input.is_action_just_pressed("pk_back"):
		_back()
		return
	var up: = Input.is_action_just_pressed("pk_up")
	var down: = Input.is_action_just_pressed("pk_down")
	var ok: = Input.is_action_just_pressed("pk_ok")
	if mode in ["actions", "item", "remember"]:
		if up:
			_popover.move(-1)
		elif down:
			_popover.move(1)
		elif ok:
			_popover.confirm()
	else:
		if up:
			_step(-1)
		elif down:
			_step(1)
		elif Input.is_action_just_pressed("pk_left"):
			_step_col(-1)
		elif Input.is_action_just_pressed("pk_right"):
			_step_col(1)
		elif ok:
			_ok()
