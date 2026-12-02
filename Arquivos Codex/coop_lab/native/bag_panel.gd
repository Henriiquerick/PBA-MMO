extends Control





















signal give_done(result: Dictionary)

const Items: = preload("res://scripts/items.gd")
const Shop: = preload("res://scripts/state/shop.gd")
const UI: = preload("res://scripts/ui/ui_draw.gd")

const Controls: = preload("res://scripts/controls.gd")


const FRAME: = Rect2(64, 36, 1152, 648)
const HEADER_BOTTOM: = 94.0
const NAV_H: = 52.0
const MAIN_TOP: = 146.0
const FOOTER_TOP: = 646.0
const FOOTER_H: = 38.0
const LEFT: = Rect2(80, 161, 459, 470)
const RIGHT: = Rect2(552, 161, 647, 470)
const LIST_CLIP: = Rect2(90, 205, 440, 398)
const DETAIL_SPLIT: = 234.0
const ART: = Rect2(565, 333, 255, 142)
const SPEC: = Rect2(829, 327, 358, 76)
const EFFECT: = Rect2(829, 413, 358, 61)
const ACTIONS: = Rect2(567, 570, 616, 42)
const QUICK_Y: = 486.0
const SEARCH: = Rect2(868, 52, 322, 26)
const TOSS_SIZE: = Vector2(260, 116)

const POCKET_ICONS: = {"medicine": "potion", "berries": "oran_berry", "balls": "poke_ball", 
	"battle": "x_defense", "tm": "tm09", "valuable": "big_mushroom", "key": "pokedex"}



class Arrows extends Control:
	func _init() -> void :
		custom_minimum_size = Vector2(20, 48)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void :
		var cx: = size.x * 0.5
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 7, 15), Vector2(cx + 7, 15), Vector2(cx, 5)]), UiKit.INK)
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 7, size.y - 15), Vector2(cx + 7, size.y - 15), Vector2(cx, size.y - 5)]), UiKit.INK)



class QuickSlot extends Control:
	const Items: = preload("res://scripts/items.gd")
	const Controls: = preload("res://scripts/controls.gd")
	var index: = 0

	func _init() -> void :
		custom_minimum_size = Vector2(48, 48)
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _draw() -> void :
		var box: = Rect2(Vector2.ZERO, Vector2(size.x, size.x))
		draw_style_box(UiKit.pill(UiKit.SLATE_800, UiKit.SLATE_700, 10), box)
		var key: = Controls.context_key_label("move_%d" % (index + 1), "battle")
		draw_style_box(UiKit.pill(UiKit.INK, UiKit.SLATE_700, 5), Rect2(3, 3, 16, 15))
		draw_string(UiKit.header_font(), Vector2(3, 14.5), key, HORIZONTAL_ALIGNMENT_CENTER, 18, 11, 
			UiKit.SLATE_100)
		var id: String = Game.quick_slots[index] if index < Game.quick_slots.size() else ""
		if id == "":
			return
		UI.item_icon(self, id, Rect2(8, 8, box.size.x - 16, box.size.x - 16), 
			Game.item_count(id) <= 0)
		draw_string(UiKit.header_font(), Vector2(0, box.size.y - 5), "×%d" % Game.item_count(id), 
			HORIZONTAL_ALIGNMENT_RIGHT, box.size.x - 4, 12, UiKit.WHITE)



class ActionButton extends Control:
	signal pressed
	const H: = 34.0
	var text: = "":
		set(v):
			text = v
			queue_redraw()
	var fill: = Color.WHITE
	var border: = Color.TRANSPARENT
	var ink: = Color.WHITE

	var use_accent: = false
	var enabled: = true:
		set(v):
			enabled = v
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if v else Control.CURSOR_ARROW
			queue_redraw()
	var _hover: = false

	func _init(t: String, f: Color, b: Color, i: Color) -> void :
		text = t
		fill = f
		border = b
		ink = i
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect( func() -> void : _hover = true;queue_redraw())
		mouse_exited.connect( func() -> void : _hover = false;queue_redraw())

	func _draw() -> void :
		var base: = UiKit.accent() if use_accent else fill
		var rim: = UiKit.accent_border() if use_accent else border
		var f: = base.lightened(0.08) if _hover and enabled else base
		var b: = rim if enabled else UiKit.SLATE_300
		UiKit.skew_rect(self, Rect2(Vector2.ZERO, Vector2(size.x, H)), f if enabled else UiKit.SLATE_200, b)
		draw_string(UiKit.header_font(), Vector2(0, H * 0.5 + 4.5), text, 
			HORIZONTAL_ALIGNMENT_CENTER, size.x - UiKit.skew_dx(H) * 0.5, 12, 
			ink if enabled else UiKit.DIM)

	func _gui_input(e: InputEvent) -> void :
		if not enabled:
			return
		if (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed)\
		or (e is InputEventScreenTouch and e.pressed):
			pressed.emit()
			accept_event()



class BagList extends Control:
	signal chosen(id: String)
	const Items: = preload("res://scripts/items.gd")
	const UI: = preload("res://scripts/ui/ui_draw.gd")
	const Controls: = preload("res://scripts/controls.gd")
	const ROW_H: = 50.0
	const GAP: = 8.0
	const W: = 440.0

	var items: Array = []
	var index: = 0
	var active: = true
	var _scroll: = 0.0

	func _init() -> void :
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func set_items(list: Array) -> void :
		items = list.duplicate(true)
		index = clampi(index, 0, maxi(items.size() - 1, 0))
		_ensure_visible()
		queue_redraw()

	func selected_id() -> String:
		return "" if items.is_empty() else String(items[index].get("id", ""))

	func move(d: int) -> void :
		if items.is_empty():
			return
		index = wrapi(index + d, 0, items.size())
		_ensure_visible()
		queue_redraw()

	func confirm() -> void :
		if items.is_empty():
			return
		chosen.emit(selected_id())

	func set_index(i: int) -> void :
		index = clampi(i, 0, maxi(items.size() - 1, 0))
		_ensure_visible()

	func _fit(text: String, fs: int, maxw: float) -> String:
		var f: = UiKit.header_font()
		if f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= maxw:
			return text
		var t: = text
		while t.length() > 1 and f.get_string_size(t + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > maxw:
			t = t.substr(0, t.length() - 1)
		return t + "…"

	func _row_rect(i: int) -> Rect2:
		return Rect2(0, i * (ROW_H + GAP) - _scroll, W, ROW_H)

	func _ensure_visible() -> void :
		if items.is_empty():
			_scroll = 0.0
			return
		var top: = index * (ROW_H + GAP)
		var bottom: = top + ROW_H
		if top < _scroll:
			_scroll = top
		elif bottom > _scroll + size.y:
			_scroll = bottom - size.y
		_scroll = clampf(_scroll, 0.0, maxf(0.0, items.size() * (ROW_H + GAP) - GAP - size.y))

	func _draw() -> void :
		if items.is_empty():
			return
		for i in items.size():
			var r: = _row_rect(i)
			if r.end.y < 0.0 or r.position.y > size.y:
				continue
			var on: = i == index and active
			var off: = 4.0 if on else 0.0
			var rr: = Rect2(r.position + Vector2(off, 0), Vector2(r.size.x - 4.0, ROW_H))
			var sb: = UiKit.pill(UiKit.accent_light() if on else UiKit.WHITE, 
				UiKit.accent_border() if on else UiKit.SLATE_200, 10)
			sb.set_border_width_all(3 if on else 2)
			draw_style_box(sb, rr)
			var x: = rr.position.x + 10.0
			UI.item_icon(self, String(items[i].get("icon", "")), Rect2(x, rr.position.y + 9, 32, 32))
			x += 42.0
			var qty: = "×%d" % int(items[i].get("qty", 0))
			var qw: = UiKit.header_font().get_string_size(qty, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 16.0
			var maxw: = rr.size.x - (x - rr.position.x) - qw - 34.0
			draw_string(UiKit.header_font(), Vector2(x, rr.position.y + 22), 
				_fit(String(items[i].get("name", "")), 16, maxw), 
				HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UiKit.SLATE_900)
			draw_string(UiKit.header_font(), Vector2(x, rr.position.y + 39), 
				_fit(String(items[i].get("kind", "")), 11, maxw), 
				HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_500)
			var slot: = int(items[i].get("slot", -1))
			if slot >= 0:
				var key: = Controls.key_label("move_%d" % (slot + 1))
				if key != "":
					var nw: = UiKit.header_font().get_string_size(
						_fit(String(items[i].get("name", "")), 16, maxw), 
						HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
					draw_string(UiKit.header_font(), Vector2(x + nw + 7.0, rr.position.y + 22), 
						"[%s]" % key, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.accent())

			var qr: = Rect2(rr.end.x - qw - 26.0, rr.position.y + 15, qw, 22)
			draw_style_box(UiKit.pill(UiKit.SLATE_100, UiKit.SLATE_200, 6), qr)
			draw_string(UiKit.header_font(), Vector2(qr.position.x, qr.position.y + 16), 
				qty, HORIZONTAL_ALIGNMENT_CENTER, qr.size.x, 12, UiKit.SLATE_800)
			if on:
				var c: = Vector2(rr.end.x - 12.0, rr.get_center().y)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-5, -7), c + Vector2(6, 0), 
					c + Vector2(-5, 7)]), UiKit.accent())

	func _gui_input(e: InputEvent) -> void :
		if e is InputEventMouseButton and e.pressed:
			if e.button_index == MOUSE_BUTTON_WHEEL_UP:
				_scroll = maxf(0.0, _scroll - 48.0)
				queue_redraw()
				return
			if e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_scroll = minf(maxf(0.0, items.size() * (ROW_H + GAP) - GAP - size.y), _scroll + 48.0)
				queue_redraw()
				return
		var p: Vector2
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
			p = e.position
		elif e is InputEventScreenTouch and e.pressed:
			p = e.position
		else:
			return
		for i in items.size():
			if _row_rect(i).has_point(p):
				if i == index:
					chosen.emit(String(items[i].get("id", "")))
				else:
					index = i
					UiKit.sfx("cursor")
					queue_redraw()
				accept_event()
				return


var _give_to: = -1
var pocket: = 0
var sel: = 0
var mode: = "items"
var toss_qty: = 1
var _note: = ""
var _search_query: = ""
var _tabs: PkTabStrip
var _money: Label
var _quick: Array = []
var _list: BagList
var _empty: Label
var _desc_box: PanelContainer
var _desc: Label
var _note_label: Label
var _name: Label
var _type_tag: Label
var _qty: Label
var _usability: Label
var _effect: Label

const BATTLE_STAT_NAMES: = {"atk": "ATTACK", "def": "DEFENSE", "spa": "SP. ATK", "spd": "SP. DEF", 
	"spe": "SPEED", "acc": "ACCURACY", "eva": "EVASIVENESS"}
var _cat_badge: PkBadge
var _toss_win: PkWindow
var _toss_icon
var _toss_qty: Label
var _hints: PkHintBar
var _hint_key: = ""
var _item_actions: PkPopover
var _action_backdrop: ColorRect
var _action_id: = ""
var _actions_closed_frame: = -1
var _dialog: PkDialogBox
var _search: PkSearchField
var _use_btn: ActionButton
var _toss_btn: ActionButton
var _art: ArtFrame



class ArtFrame extends Control:
	const UI: = preload("res://scripts/ui/ui_draw.gd")
	var id: = "":
		set(v):
			id = v
			queue_redraw()

	func _init() -> void :
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void :
		var poly: = UiKit.skew_polygon(Rect2(Vector2(4, 6), size - Vector2(8, 12)))
		var top: = Color("eef2f7")
		var bot: = Color("dde5ee")
		draw_polygon(poly, PackedColorArray([top, top, bot, bot]))
		var loop: = poly.duplicate()
		loop.append(poly[0])
		draw_polyline(loop, UiKit.SLATE_200, 2.0, true)
		if id != "":
			var s: = minf(size.y - 20.0, 128.0)
			UI.item_icon(self, id, Rect2((size - Vector2(s, s)) * 0.5, Vector2(s, s)))




func _ready() -> void :
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	UiKit.setup_input()
	visible = false
	_build()
	UiKit.connect_version(_on_version)
	UiKit.set_version(Game.state.player_gender)


func _build() -> void :
	if _list != null:
		return

	_tabs = PkTabStrip.new()
	_tabs.position = Vector2(72, 104)
	_tabs.size = Vector2(1136, 32)
	_tabs.stepped.connect(step_pocket)
	_tabs.pressed.connect( func(i: int) -> void : set_pocket(i))
	add_child(_tabs)


	var ml: = _lbl("MONEY", UiKit.header_font(), 9, UiKit.SLATE_500)
	ml.position = Vector2(602, 58)
	ml.size = Vector2(48, 14)
	add_child(ml)
	_money = _lbl("", UiKit.header_font(), 18, UiKit.AMBER)
	_money.position = Vector2(602, 67)
	_money.size = Vector2(150, 24)
	add_child(_money)


	_search = PkSearchField.new()
	_search.position = SEARCH.position
	_search.size = SEARCH.size
	_search._edit.placeholder_text = "Search bag..."
	_search.changed.connect(_on_search_changed)
	_search.submitted.connect( func(_t: String) -> void : _search.release())
	add_child(_search)


	var ptitle: = _lbl("", UiKit.header_font(), 13, UiKit.SLATE_500)
	ptitle.name = "PocketTitle"
	ptitle.position = Vector2(110, 171)
	ptitle.size = Vector2(300, 16)
	add_child(ptitle)
	var cb: = _lbl("", UiKit.header_font(), 12, UiKit.SLATE_700)
	cb.name = "ItemCount"
	cb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var cbs: = UiKit.pill(UiKit.SLATE_100, UiKit.SLATE_200, 8)
	cbs.content_margin_left = 8
	cbs.content_margin_right = 8
	cb.add_theme_stylebox_override("normal", cbs)
	cb.position = Vector2(466, 166)
	cb.size = Vector2(58, 22)
	add_child(cb)


	var clip: = Control.new()
	clip.position = LIST_CLIP.position
	clip.size = LIST_CLIP.size
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(clip)
	_list = BagList.new()
	_list.position = Vector2.ZERO
	_list.size = LIST_CLIP.size
	_list.chosen.connect(_on_chosen)
	clip.add_child(_list)
	_empty = _lbl("POCKET IS EMPTY", UiKit.header_font(), 11, UiKit.DIM)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.position = Vector2(0, 150)
	_empty.size = Vector2(LIST_CLIP.size.x, 20)
	_empty.visible = false
	clip.add_child(_empty)


	_cat_badge = PkBadge.new()
	_cat_badge.kind = &"tag"
	_cat_badge.compact = true
	_cat_badge.position = Vector2(564, 186)
	add_child(_cat_badge)
	_name = _lbl("", UiKit.header_font(), 26, UiKit.SLATE_900)
	_name.position = Vector2(658, 166)
	_name.size = Vector2(380, 32)
	add_child(_name)
	_type_tag = _lbl("", UiKit.header_font(), 11, UiKit.SLATE_500)
	_type_tag.position = Vector2(660, 200)
	_type_tag.size = Vector2(320, 16)
	add_child(_type_tag)
	_qty = _lbl("", UiKit.header_font(), 14, UiKit.SLATE_800)
	_qty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_qty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var qs: = UiKit.pill(UiKit.SLATE_100, UiKit.SLATE_300, 12)
	_qty.add_theme_stylebox_override("normal", qs)
	_qty.position = Vector2(1082, 183)
	_qty.size = Vector2(105, 34)
	add_child(_qty)


	_art = ArtFrame.new()
	_art.position = ART.position
	_art.size = ART.size
	add_child(_art)


	_desc_box = PanelContainer.new()
	var sb: = UiKit.pill(Color("f8fafc"), UiKit.SLATE_300, 12)
	sb.set_border_width_all(1)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	_desc_box.add_theme_stylebox_override("panel", sb)
	_desc_box.position = SPEC.position
	_desc_box.size = SPEC.size
	add_child(_desc_box)
	var dv: = VBoxContainer.new()
	dv.add_theme_constant_override("separation", 2)
	_desc_box.add_child(dv)
	dv.add_child(_lbl("ITEM SPECIFICATION", UiKit.header_font(), 11, UiKit.SLATE_500))
	_desc = _lbl("", UiKit.small_font(), 13, UiKit.SLATE_700)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.max_lines_visible = 2
	_desc.clip_text = true
	_desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_child(_desc)


	_usability = _lbl("", UiKit.header_font(), 10, Color("34d399"))
	_usability.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_usability.position = Vector2(1000, 419)
	_usability.size = Vector2(177, 16)
	add_child(_usability)
	_effect = _lbl("", UiKit.header_font(), 13, UiKit.SLATE_300)
	_effect.position = Vector2(843, 441)
	_effect.size = Vector2(330, 28)
	add_child(_effect)


	_note_label = _lbl("", UiKit.small_font(), 12, UiKit.AMBER)
	_note_label.position = Vector2(567, 548)
	_note_label.size = Vector2(616, 16)
	_note_label.visible = false
	add_child(_note_label)


	var ql: = _lbl("BATTLE SLOTS", UiKit.header_font(), 11, UiKit.SLATE_500)
	ql.position = Vector2(575, QUICK_Y + 17)
	ql.size = Vector2(130, 16)
	add_child(ql)
	for k in 4:
		var s: = QuickSlot.new()
		s.index = k
		s.position = Vector2(712 + k * 58, QUICK_Y)
		s.size = Vector2(48, 48)
		s.gui_input.connect( func(e: InputEvent) -> void :
			if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
				assign_slot(k)
			elif e is InputEventScreenTouch and e.pressed:
				assign_slot(k))
		add_child(s)
		_quick.append(s)


	_use_btn = ActionButton.new("USE ITEM [Z]", UiKit.accent(), UiKit.accent_border(), UiKit.WHITE)
	_use_btn.use_accent = true
	_use_btn.position = Vector2(567, 576)
	_use_btn.size = Vector2(304, ActionButton.H)
	_use_btn.pressed.connect(confirm)
	add_child(_use_btn)
	_toss_btn = ActionButton.new("TOSS ITEM [T]", Color("4c0519"), Color("881337"), Color("fecdd3"))
	_toss_btn.position = Vector2(879, 576)
	_toss_btn.size = Vector2(304, ActionButton.H)
	_toss_btn.pressed.connect(toss)
	add_child(_toss_btn)


	_hints = PkHintBar.new()
	_hints.show_background = false
	_hints.position = Vector2(78, 651)
	_hints.size = Vector2(920, 28)
	add_child(_hints)


	_toss_win = PkWindow.new()
	_toss_win.title = "TOSS"
	_toss_win.custom_minimum_size = TOSS_SIZE
	_toss_win.position = Vector2(760, 300)
	_toss_win.size = TOSS_SIZE
	_toss_win.visible = false
	add_child(_toss_win)
	var tv: = VBoxContainer.new()
	tv.add_theme_constant_override("separation", 4)
	_toss_win.add_child(tv)
	var q: = _lbl("Toss how many?", UiKit.header_font(), 13, UiKit.SLATE_700)
	tv.add_child(q)
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	tv.add_child(row)
	row.add_child(Arrows.new())
	var ti = load("res://scripts/ui/kit/pk_menu_list.gd").RowIcon.new()
	ti.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ti)
	_toss_icon = ti
	_toss_qty = _lbl("", UiKit.header_font(), 26, UiKit.INK)
	_toss_qty.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_toss_qty)

	_action_backdrop = ColorRect.new()
	_action_backdrop.color = Color(0, 0, 0, 0.3)
	_action_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_action_backdrop.visible = false
	add_child(_action_backdrop)
	_item_actions = PkPopover.new()
	_item_actions.visible = false
	_item_actions.panel_w = 340.0
	_item_actions.chosen.connect(_on_item_action)
	_item_actions.cancelled.connect(_close_item_actions)
	add_child(_item_actions)

	_dialog = PkDialogBox.new()
	_dialog.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_dialog.offset_left = 120
	_dialog.offset_right = -120
	_dialog.offset_top = -190
	_dialog.offset_bottom = -30
	add_child(_dialog)
	Controls.on_device_changed(_on_device_changed)
	_update_action_labels()


func _lbl(text: String, font: Font, fs: int, col: Color) -> Label:
	var l: = Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _exit_tree() -> void :
	Controls.off_device_changed(_on_device_changed)


func _on_device_changed(_device: String) -> void :
	_update_action_labels()
	if _tabs:
		_tabs.queue_redraw()
	queue_redraw()



func _action_for(label: String) -> String:
	for h in _hints_for("items"):
		if String(h[1]) == label:
			var c = h[0]
			return String(c[0]) if c is Array else String(c)
	return ""



func _button_text(verb: String, hint_label: String) -> String:
	var k: = Controls.key_label(_action_for(hint_label))
	return "%s [%s]" % [verb, k] if k != "" else verb


func _update_action_labels() -> void :
	if _use_btn:
		var id: = _selected()
		if _give_to < 0 and mode == "items" and Items.registrable(id):

			_use_btn.text = "%s [%s]" % ["UNREGISTER" if String(Game.registered_item) == id else "REGISTER", 
				Controls.key_label("registered")]
		else:
			_use_btn.text = _button_text("GIVE ITEM" if _give_to >= 0 else "USE ITEM", "Give" if _give_to >= 0 else "Use")
	if _toss_btn:
		_toss_btn.text = _button_text("TOSS ITEM", "Toss")


func _on_version() -> void :
	queue_redraw()
	if _tabs:
		_tabs.queue_redraw()
	if _use_btn:
		_use_btn.queue_redraw()
	refresh()


func _on_search_changed(t: String) -> void :
	_search_query = t.strip_edges().to_lower()
	sel = 0
	refresh()




func open() -> void :
	_give_to = -1
	visible = true
	mode = "items"
	_note = ""
	sel = 0
	_search_query = ""
	if _search:
		_search.set_text("", false)
		_search.release()

	if _ids().is_empty():
		for i in Items.POCKETS.size():
			pocket = i
			if not _ids().is_empty():
				break
	refresh()
	UiKit.pop_in(self)




func open_give(i: int) -> void :
	open()
	_give_to = i
	pocket = Items.POCKETS.find(["berries", "Berries"])
	var m = Game.party[i]
	_note = "Give an item to %s." % m.display_name
	if m.held != "":
		_note += " Holding: %s (returned to the Bag when replaced)." % Items.item_name(m.held)
	refresh()


func _finish_give(result: Dictionary) -> void :
	_give_to = -1
	visible = false
	give_done.emit(result)



func demo(toss_mode: = false) -> void :
	Game.state.money = 3000
	var b: Dictionary = Game.state.bag
	for pair in [["potion", 5], ["super_potion", 2], ["antidote", 1], ["oran_berry", 3], 
			["poke_ball", 5], ["great_ball", 1], ["x_defense", 1], ["tm09", 1], 
			["oaks_parcel", 1], ["pokedex", 1]]:
		b[pair[0]] = maxi(int(b.get(pair[0], 0)), int(pair[1]))
	visible = true
	mode = "items"
	pocket = 0
	sel = 0
	_note = ""
	_search_query = ""
	_list.active = true
	refresh()
	if toss_mode:
		toss()



func modal() -> bool:
	return (_dialog != null and _dialog.visible) or (_item_actions != null and _item_actions.visible) or Engine.get_process_frames() == _actions_closed_frame








func _ids() -> Array:
	var giving: = _give_to >= 0
	var pk: String = Items.POCKETS[pocket][0]
	var out: Array = []
	for id in Items.all_ids():
		if (giving or Items.pocket_of(id) == pk) and Game.item_count(id) > 0:
			out.append(id)
	for id in Game.bag.keys():
		if not out.has(id) and (giving or Items.pocket_of(id) == pk) and Game.item_count(id) > 0:
			out.append(id)
	if giving:
		out = out.filter( func(id): return Items.held_assignable(id))
	if _search_query != "":
		out = out.filter( func(id: String) -> bool:
			return Items.item_name(id).to_lower().contains(_search_query))
	return out


func _selected() -> String:
	var ids: Array = _ids()
	return ids[sel] if sel < ids.size() else ""


func set_pocket(i: int) -> void :
	if mode != "items" or i < 0 or i >= Items.POCKETS.size():
		return
	if i == pocket:
		return
	pocket = i
	sel = 0
	Audio.ui("sfx/ui/cursor")
	refresh()




func step_pocket(d: int) -> void :
	if mode != "items":
		return
	var np: = posmod(pocket + d, Items.POCKETS.size())
	if np == pocket:
		return
	pocket = np
	sel = 0
	Audio.ui("sfx/ui/cursor")
	refresh()


func step_item(d: int) -> void :
	if mode == "toss":
		toss_step(d)
		return
	_list.move(d)
	if _list.index != sel:
		sel = _list.index
		refresh()



func confirm() -> void :
	if mode == "toss":
		_ask_toss()
		return
	if _selected() != "":
		_list.confirm()


func _on_chosen(id: String) -> void :
	if modal():
		return
	if _give_to >= 0:
		var result: Dictionary = Game.give_held(_give_to, id)
		if result.ok:
			await _assignment_prompt(result)
			_finish_give(result)
		else:
			_fail(String(result.text))
		return

	if Items.registrable(id):
		_action_id = id
		var on: = String(Game.registered_item) == id
		_item_actions.set_header(Items.item_name(id).to_upper())
		_item_actions.set_actions([
			{"id": "register", "label": "Unregister from SELECT" if on else "Register to SELECT"}, 
			{"id": "cancel", "label": "Cancel"}, 
		])
		_item_actions.size = _item_actions.get_combined_minimum_size()
		_item_actions.position = ((size - _item_actions.size) * 0.5).round()
		_item_actions.visible = true
		_action_backdrop.visible = true
		return
	if Items.held_assignable(id):
		_action_id = id
		_item_actions.set_header(Items.item_name(id).to_upper())
		_item_actions.set_actions([
			{"id": "use", "label": "Use"}, 
			{"id": "give", "label": "Give to Pokémon"}, 
			{"id": "toss", "label": "Toss"}, 
			{"id": "cancel", "label": "Cancel"}, 
		])
		_item_actions.size = _item_actions.get_combined_minimum_size()
		_item_actions.position = ((size - _item_actions.size) * 0.5).round()
		_item_actions.visible = true
		_action_backdrop.visible = true
		return
	_use_selected(id)


func _close_item_actions() -> void :
	_actions_closed_frame = Engine.get_process_frames()
	_item_actions.visible = false
	_action_backdrop.visible = false
	_action_id = ""


func _on_item_action(action: String) -> void :
	var id: = _action_id
	_close_item_actions()
	match action:
		"use":
			_use_selected(id)
		"give":
			if not Game.get_hud().open_party_pick(id, true):
				_fail("You don't have any POKéMON.")
		"toss":
			toss()
		"register":
			_register(id)


func _use_selected(id: String) -> void :
	if id == "":
		return
	if Items.pocket_of(id) == "balls":
		Game.selected_ball = id
		var k: = 2
		for j in Game.quick_slots.size():
			if Game.quick_slots[j] != "" and Items.pocket_of(Game.quick_slots[j]) == "balls":
				k = j
				break
		assign_slot(k)
		return
	if Game.item_targets_party(id):
		if Game.party.is_empty():
			_fail("You don't have any POKéMON.")
		elif not Game.get_hud().open_party_pick(id):
			_fail("You don't have any POKéMON.")
		return

	if Items.item(id).get("effect", {}).has("flee"):
		var rf: Dictionary = Progression.use_item(id, -1)
		_note = String(rf.get("text", ""))
		Audio.ui("sfx/ui/confirm" if rf.get("ok", false) else "sfx/ui/error")
		if rf.get("ok", false):
			visible = false
			Game.menu_open = false
			var pl = Game.get_player()
			if pl:
				pl.controls_enabled = true
			return
		refresh()
		return
	var effect: Dictionary = Items.item(id).get("effect", {})
	if effect.has("repel"):
		Game.state.repel_steps = int(effect.get("repel", 100))
		Game.remove_item(id)
		_note = "Repel used! Wild Pokémon won't appear for a while."
		Audio.ui("sfx/ui/confirm")
		refresh()
		return
	if effect.has("escape"):
		Game.remove_item(id)
		_note = "Used an Escape Rope!"
		Audio.ui("sfx/ui/confirm")
		Game.use_escape_rope()
		refresh()
		return
	_fail("You can't use that here.")


func _fail(msg: String) -> void :
	_note = msg
	Audio.ui("sfx/ui/error")
	refresh()



func _register(id: String) -> void :
	if id == "":
		return
	var on: = String(Game.registered_item) != id
	Game.set_registered_item(id if on else "")
	Audio.ui("sfx/ui/quick_slot" if on else "sfx/ui/cancel")
	_note = ("%s → %s" % [Items.item_name(id), Controls.key_label("registered")]) if on\
	else "%s unregistered." % Items.item_name(id)
	refresh()



func assign_slot(k: int) -> void :
	var id: String = _selected()
	if _give_to >= 0 or id == "" or mode != "items":
		return
	if not Game.item_battle_usable(id):
		_note = "%s can't be used in battle." % Items.item_name(id)
	else:
		Game.set_quick_slot(k, id)
		Audio.ui("sfx/ui/quick_slot")
		_note = "%s → quick slot %s" % [Items.item_name(id), Controls.context_key_label("move_%d" % (k + 1), "battle")]
	refresh()



func on_use_result(r: Dictionary) -> void :
	mode = "items"
	_note = String(r.get("text", ""))
	visible = true
	refresh()
	if r.get("ok", false) and r.has("assigned"):
		await _assignment_prompt(r)



func _assignment_prompt(result: Dictionary) -> void :
	_list.active = false
	_action_backdrop.visible = true
	await _dialog.say("HELD ITEM", ["%s has been assigned." % Items.item_name(String(result.assigned))])
	_action_backdrop.visible = false
	_list.active = true
	_actions_closed_frame = Engine.get_process_frames()



func back() -> bool:
	if mode == "toss":
		mode = "items"
		_note = ""
		Audio.ui("sfx/ui/cancel")
		refresh()
		return true
	if _search_query != "":
		_search_query = ""
		if _search:
			_search.set_text("", false)
			_search.release()
		Audio.ui("sfx/ui/cancel")
		refresh()
		return true
	if _give_to >= 0:
		_finish_give({"ok": false, "text": "", "cancelled": true})
		return true
	return false





func toss() -> bool:
	if _give_to >= 0 or mode != "items":
		return false
	var id: String = _selected()
	if id == "":
		return false
	if Items.pocket_of(id) in ["key", "tm"]:
		_note = "That's too important to toss!"
		Audio.ui("sfx/ui/error")
		refresh()
		return false
	toss_qty = 1
	mode = "toss"
	_note = ""
	Audio.ui("sfx/ui/cursor")
	refresh()
	return true



func toss_step(d: int) -> void :
	if mode != "toss":
		return
	var id: String = _selected()
	var top: = maxi(Game.item_count(id), 1)
	var nq: = clampi(toss_qty + d, 1, top)
	if nq != toss_qty:
		toss_qty = nq
		Audio.ui("sfx/ui/cursor")
		refresh()



func confirm_toss() -> void :
	if mode != "toss":
		return
	var id: String = _selected()
	if id == "":
		return
	_do_toss(id, mini(toss_qty, Game.item_count(id)))


func _ask_toss() -> void :
	var id: String = _selected()
	if id == "":
		return
	var n: = mini(toss_qty, Game.item_count(id))
	if n <= 0:
		return
	var yes: bool = await _dialog.ask_yes_no("BAG", "Toss %d %s?" % [n, Items.item_name(id)])
	if yes:
		_do_toss(id, n)
	else:
		mode = "items"
		refresh()


func _do_toss(id: String, n: int) -> void :
	Game.remove_item(id, n)
	_note = "Tossed %d %s." % [n, Items.item_name(id)]
	mode = "items"
	Audio.ui("sfx/ui/confirm")
	refresh()




func _kind(id: String) -> String:
	var e: Dictionary = Items.item(id).get("effect", {})
	if Items.pocket_of(id) == "balls":
		return "CAPTURE"
	if e.has("teach"):
		return "TECHNICAL MACHINE"
	if e.has("pp"):
		return "PP RECOVERY"
	if e.has("hp"):
		return "RECOVERY"
	if e.has("cure"):
		return "STATUS CURE"
	if e.has("revive"):
		return "REVIVAL"
	if e.has("level"):
		return "LEVEL UP"
	if e.has("ev"):
		return "VITAMIN"
	if e.has("stat") or e.has("guard"):
		return "BATTLE ITEM"
	if e.has("flee"):
		return "ESCAPE"
	if e.has("repel"):
		return "REPEL"
	if e.has("escape"):
		return "ESCAPE"
	if e.has("evolve"):
		return "EVOLUTION"
	match Items.pocket_of(id):
		"berries": return "BERRY"
		"key": return "KEY ITEM"
		"battle": return "BATTLE ITEM"
		"tm": return "TECHNICAL MACHINE"
	return "ITEM"


func _usability_tag(id: String) -> String:
	var e: Dictionary = Items.item(id).get("effect", {})
	if e.has("evolve"):
		return "IN-PARTY USABLE"
	if Items.pocket_of(id) == "key":
		return "KEY ITEM"
	if e.has("escape") or e.has("repel"):
		return "FIELD USABLE"
	if Game.item_targets_party(id):
		return "IN-PARTY USABLE"
	if Game.item_battle_usable(id):
		return "BATTLE ONLY"
	return "NO FIELD USE"


func _effect_text(id: String) -> String:
	var it: = Items.item(id)
	var e: Dictionary = it.get("effect", {})

	if Items.registrable(id):
		var key: = Controls.key_label("registered")
		if String(Game.registered_item) == id:
			return "Registered: press %s in the world to use it." % key
		return "REGISTER binds it to %s, the SELECT button." % key
	if Items.pocket_of(id) == "balls":
		var mult: = float(it.get("catch_mult", 1.0))
		return "Standard catch rate." if mult <= 1.0 else "Catch rate ×%.1f." % mult
	if e.has("pp"):
		return "Restores %d shared PP." % int(e.pp)
	if e.has("hp"):
		return "Fully restores HP." if str(e.hp) == "full" else "Restores +%d HP to one creature." % int(e.hp)
	if e.has("cure"):
		var c: = String(e.cure)
		return "Cures all status problems." if c == "all" else "Cures %s." % c
	if e.has("revive"):
		return "Revives a fainted creature with all HP." if str(e.revive) == "full"\
		else "Revives a fainted creature with half HP."
	if e.has("level"):
		return "Raises a creature's level by 1."
	if e.has("ev"):
		return "Raises base %s (+%d, up to %d)." % [String(e.ev.stat).to_upper(), int(e.ev.amount), int(e.ev.cap)]
	if e.has("teach"):
		return "Teaches %s." % String(e.teach).capitalize().replace("_", " ")
	if e.has("stat"):
		var stat: String = String(e.stat)
		if stat == "crit":
			return "Raises the critical-hit ratio in battle."
		return "Raises %s by %d stage in battle." % [BATTLE_STAT_NAMES.get(stat, stat.to_upper()), int(e.stages)]
	if e.has("guard"):
		return "No stat can be lowered in this battle."
	if e.has("flee"):
		return "Ends a battle with a wild creature."
	if e.has("repel"):
		return "Repels weak wild Pokémon for %d steps." % int(e.repel)
	if e.has("escape"):
		return "Warps to the last heal point."
	if e.has("evolve"):
		return "Evolves certain species."
	if Items.pocket_of(id) == "berries" and e.is_empty():
		return "No effect when held in battle."
	if Items.pocket_of(id) == "key":
		return "Key item: no field effect."

	var pays: int = Shop.sell_price(id)
	if pays > 0:
		return "Sells for ₽%s." % GameState.format_money(pays).trim_prefix("₽")
	return "No field effect."


func _pocket_name() -> String:
	return String(Items.POCKETS[pocket][1]).to_upper()


func _pocket_tabs() -> Array:
	var out: Array = []
	for i in Items.POCKETS.size():
		var pk: = String(Items.POCKETS[i][0])
		var n: = 0
		for id in Items.all_ids():
			if Items.pocket_of(id) == pk and Game.item_count(id) > 0:
				n += 1
		out.append({"id": pk, "label": String(Items.POCKETS[i][1]).to_upper(), "count": n, 
			"icon": POCKET_ICONS.get(pk, "")})
	return out




func _hints_for(m: String) -> Array:
	if _give_to >= 0:
		return [[["pk_up", "pk_down"], "Item"], ["pk_ok", "Give"], ["pk_back", "Cancel"]]
	if m == "toss":
		return [[["pk_up", "pk_down"], "Amount"], ["pk_ok", "Toss"], ["pk_back", "Cancel"]]
	return [[["pk_left", "pk_right"], "Pocket"], 
		[["pk_up", "pk_down"], "Item"], 
		["pk_ok", "Use"], 
		["pk_alt", "Toss"], 
		[["move_1", "move_2", "move_3", "move_4"], "Quick"], 
		["pk_back", "Back"]]


func refresh() -> void :
	if _list == null:
		return
	_money.text = GameState.format_money(Game.state.money)
	for s in _quick:
		var qid: String = Game.quick_slots[s.index] if s.index < Game.quick_slots.size() else ""
		s.tooltip_text = Items.item_name(qid) if qid != "" else "Empty battle slot"
		s.queue_redraw()
	_tabs.visible = _give_to < 0
	_tabs.set_tabs(_pocket_tabs(), pocket)
	var pt: = get_node_or_null("PocketTitle") as Label
	if pt:
		pt.text = "HELD ITEMS" if _give_to >= 0 else "%s POCKET" % _pocket_name()
	var cb: = get_node_or_null("ItemCount") as Label
	if cb:
		cb.text = "%d ITEMS" % _ids().size()
	_update_action_labels()
	var hint_key: = mode + ("_give" if _give_to >= 0 else "")
	if _hint_key != hint_key:
		_hint_key = hint_key
		_hints.set_hints(_hints_for(mode))
	var ids: Array = _ids()
	sel = clampi(sel, 0, maxi(ids.size() - 1, 0))
	var rows: Array = []
	for id in ids:
		var slot: = Game.quick_slots.find(id)
		rows.append({"id": id, "icon": id, 
			"name": Items.item_name(id), 
			"kind": _kind(id), 
			"qty": Game.item_count(id), 
			"slot": slot, 
			"label": "%s   ×%d" % [Items.item_name(id).to_upper(), Game.item_count(id)]})
	_list.set_items(rows)
	_list.set_index(sel)
	_list.queue_redraw()
	_list.visible = not ids.is_empty()
	_empty.visible = ids.is_empty()
	_empty.text = "NO ITEMS MATCH" if _search_query != "" else "POCKET IS EMPTY"
	var tossing: = mode == "toss" and not ids.is_empty()
	if ids.is_empty():
		_desc.text = ""
		_name.text = ""
		_type_tag.text = ""
		_qty.text = ""
		_qty.visible = false
		_effect.text = ""
		_usability.text = ""
		_cat_badge.text = ""
		_cat_badge.visible = false
		_art.id = ""
		_use_btn.enabled = false
		_toss_btn.enabled = false
	else:
		var id: String = ids[sel]
		_cat_badge.visible = true
		_cat_badge.text = _pocket_name()
		_name.text = Items.item_name(id)
		_type_tag.text = _kind(id)
		_qty.text = "IN BAG: ×%d" % Game.item_count(id)
		_qty.visible = true
		_desc.text = "Toss %s?" % Items.item_name(id) if tossing else\
		String(Items.item(id).get("description", ""))
		_effect.text = _effect_text(id)
		_usability.text = _usability_tag(id)
		_art.id = id
		_use_btn.enabled = true
		_toss_btn.enabled = _give_to < 0 and Items.pocket_of(id) not in ["key", "tm"]
	_note_label.text = _note
	_note_label.visible = _note != ""
	_toss_win.visible = tossing
	if tossing:
		_toss_icon.id = ids[sel]
		_toss_qty.text = "× %d" % toss_qty
	queue_redraw()


func _draw() -> void :

	draw_rect(Rect2(Vector2.ZERO, size), UiKit.SLATE_950)
	var main: = Rect2(66, MAIN_TOP, 1148, FOOTER_TOP - MAIN_TOP)
	var tint: = Color("f8fafc").lerp(UiKit.accent_light(), 0.55)
	draw_rect(main, tint)
	var band: = 90.0
	var i: = - int(main.size.y / band) - 1
	while i * band < main.size.x + main.size.y:
		var x: = main.position.x + i * band
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, main.position.y), Vector2(x + 26, main.position.y), 
			Vector2(x + 26 - main.size.y, main.end.y), Vector2(x - main.size.y, main.end.y), 
		]), Color(UiKit.accent(), 0.025))
		i += 3


	var hx: = 66.0
	var hy: = 38.0
	var hw: = 1148.0
	var hh: = 54.0
	for s in 32:
		var t: = float(s) / 31.0
		draw_rect(Rect2(hx + hw * s / 32.0, hy, hw / 32.0 + 1.0, hh), 
			UiKit.SLATE_900.lerp(UiKit.header_end(), t))
	UiKit.skew_rect(self, Rect2(FRAME.position.x + 380, hy, 760, hh), Color(UiKit.accent(), 0.2))
	draw_rect(Rect2(66, 92, 1148, 2), UiKit.SLATE_700)

	var em: = Rect2(88, 46, 30, 30)
	UiKit.skew_rect(self, em, UiKit.accent(), UiKit.accent_border())
	var c: = em.get_center() - Vector2(UiKit.skew_dx(30) * 0.5, 0)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(7, 0), 
		c + Vector2(0, 7), c + Vector2(-7, 0)]), UiKit.WHITE)

	var f: = UiKit.header_font()
	var base: = 65.0
	draw_string(f, Vector2(126.0, base), "CREATURE INVENTORY", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 
		UiKit.SLATE_100)

	UiKit.skew_rect(self, Rect2(438, 60, 154, 26), UiKit.SLATE_800, UiKit.SLATE_700)
	draw_string(f, Vector2(448, 78), "POCKET:", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_500)
	draw_string(f, Vector2(500, 78), _pocket_name(), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.AMBER)


	draw_rect(Rect2(66, HEADER_BOTTOM, 1148, NAV_H), UiKit.SLATE_900)
	draw_rect(Rect2(66, HEADER_BOTTOM + NAV_H - 1, 1148, 1), UiKit.SLATE_800)


	_card(LEFT)
	_card(RIGHT)

	var pk: = String(Items.POCKETS[pocket][0])
	UI.item_icon(self, String(POCKET_ICONS.get(pk, "")), Rect2(91, 169, 16, 16))
	draw_line(Vector2(90, 197), Vector2(529, 197), UiKit.SLATE_200, 1)
	draw_line(Vector2(90, 608), Vector2(529, 608), UiKit.SLATE_200, 1)
	draw_line(Vector2(564, DETAIL_SPLIT), Vector2(1187, DETAIL_SPLIT), UiKit.SLATE_200, 1)

	var up_k: = Controls.key_label("pk_up")
	var down_k: = Controls.key_label("pk_down")
	var nav_txt: = "%s/%s" % [up_k, down_k] if up_k != "" and down_k != "" else (
		"D-PAD" if Controls.is_pad() else "TAP")
	var sel_k: = Controls.key_label("pk_ok")
	var sel_txt: = "SELECT: %s" % (sel_k if sel_k != "" else "TAP")
	draw_string(f, Vector2(91, 624), "NAV: " + nav_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_500)
	var sw: = f.get_string_size(sel_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	draw_string(f, Vector2(529 - sw, 624), sel_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_500)

	draw_style_box(UiKit.pill(Color("f8fafc"), UiKit.SLATE_300, 12), SPEC)
	draw_style_box(UiKit.pill(UiKit.SLATE_900, UiKit.SLATE_800, 12), EFFECT)
	draw_string(UiKit.header_font(), Vector2(843, 429), "MECHANICAL EFFECT", 
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_300)

	draw_style_box(UiKit.pill(Color("f8fafc"), UiKit.SLATE_200, 12), ACTIONS)


	draw_rect(Rect2(66, FOOTER_TOP, 1148, FOOTER_H), UiKit.SLATE_900)
	draw_rect(Rect2(66, FOOTER_TOP, 1148, 2), UiKit.SLATE_700)
	draw_string(UiKit.pixel_font(), Vector2(1010, 668), "INVENTORY ENGINE v3.5", 
		HORIZONTAL_ALIGNMENT_LEFT, -1, 8, UiKit.SLATE_500)


	var rim: = UiKit.pill(Color.TRANSPARENT, UiKit.SLATE_700, 16)
	rim.set_border_width_all(2)
	draw_style_box(rim, FRAME)


func _card(r: Rect2, fill: = Color.WHITE, border: = UiKit.SLATE_300, radius: = 12) -> void :
	var sb: = UiKit.pill(fill, border, radius)
	draw_style_box(sb, r)
