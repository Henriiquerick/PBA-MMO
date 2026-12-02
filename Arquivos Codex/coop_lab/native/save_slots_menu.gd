extends Control










signal picked(id: String, slot: int)

const SLOTS: = 3
const SIDE_ITEMS: = [
	{"id": "options", "label": "OPTIONS"}, 
	{"id": "credits", "label": "CREDITS"}, 
	{"id": "gift", "label": "MYSTERY GIFT"}, 
	{"id": "discord", "label": "DISCORD"}, 
	{"id": "patreon", "label": "PATREON"}, 
	{"id": "quit", "label": "QUIT"}, 
]

var slots: PkMenuList
var side: PkMenuList
var pane: = 0
var _win: PkWindow
var _side_win: PkWindow
var _saves: Array = []


func _init() -> void :
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_win = PkWindow.new()
	_win.position = Vector2(80, 268)
	_win.custom_minimum_size = Vector2(600, 0)
	_win.title = "SAVE FILES"
	add_child(_win)
	slots = PkMenuList.new()
	slots.cancellable = false
	slots.chosen.connect(_on_slot_chosen)
	slots.moved.connect(_on_slot_moved)
	_win.add_child(slots)

	_side_win = PkWindow.new()
	_side_win.position = Vector2(720, 268)
	_side_win.custom_minimum_size = Vector2(250, 0)
	add_child(_side_win)
	side = PkMenuList.new()
	side.cancellable = false
	side.set_items(SIDE_ITEMS)
	side.chosen.connect( func(id: String) -> void : picked.emit(id, -1))
	_side_win.add_child(side)
	visible = false



func open(peeks: Array) -> void :
	_saves = peeks.duplicate()
	var rows: Array = []
	for i in SLOTS:
		rows.append({"id": str(i), "label": _row_label(i, peeks[i] if i < peeks.size() else {})})
	rows.append({"id": "cancel", "label": "CLOSE"})
	slots.set_items(rows)
	slots.index = 0
	side.index = 0
	visible = true
	_set_pane(0)


func close() -> void :
	visible = false
	slots.active = false
	side.active = false



static func _row_label(i: int, d: Dictionary) -> String:
	var num: = "%d" % (i + 1)
	if d.is_empty():
		return "%s  — EMPTY —      NEW GAME STARTS HERE" % num
	var st: Dictionary = d.get("state", {})
	var who: = str(st.get("player_name", GameState.DEFAULT_PLAYER_NAME)).to_upper().substr(0, 9)
	var time: = GameState.format_time(float(st.get("play_time", 0.0)))
	var place: = str(d.get("location", "?")).to_upper().substr(0, 14)
	return "%s  %-9s   %s · %s · %s" % [num, who, time, place, _badge_dots(st.get("badges", []))]



static func _badge_dots(badges) -> String:
	var n: int = badges.size() if badges is Array else 0
	var out: = ""
	for k in 8:
		out += "●" if k < n else "○"
	return out


func _set_pane(p: int) -> void :
	pane = p
	slots.active = p == 0
	side.active = p == 1


func _on_slot_moved(_i: int) -> void :
	UiKit.sfx("cursor")


func _on_slot_chosen(id: String) -> void :
	if id == "cancel":
		return
	var i: = int(id)
	var full: bool = i < _saves.size() and not (_saves[i] as Dictionary).is_empty()
	picked.emit("continue" if full else "new_game", i)


func _unhandled_input(e: InputEvent) -> void :
	if not visible:
		return
	if e.is_action_pressed("pk_left"):
		_set_pane(0)
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("pk_right"):
		_set_pane(1)
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("pk_alt") and pane == 0:

		var i: int = slots.index
		if i < SLOTS:
			picked.emit("new_game", i)
			get_viewport().set_input_as_handled()
