extends PkWindow













const StatCalc: = preload("res://scripts/stats/stat_calc.gd")
const MonScript: = preload("res://scripts/stats/mon.gd")
const TrainerLevel: = preload("res://scripts/stats/trainer_level.gd")
const EvRespec: = preload("res://scripts/ui/ev_respec.gd")
const Dex: = preload("res://scripts/dex.gd")
const PokemonSprites: = preload("res://scripts/pokemon_sprites.gd")
const PpWarning: = preload("res://scripts/ui/pp_warning.gd")
const Cooking: = preload("res://scripts/world/cooking.gd")
const Items: = preload("res://scripts/items.gd")
const UI: = preload("res://scripts/ui/ui_draw.gd")




const STATUS_NAMES: = {"burn": "BURNED", "poison": "POISONED", "paralysis": "PARALYZED", 
	"sleep": "ASLEEP", "freeze": "FROZEN"}

const MAX_MOVES: = 4
const HEADER_H: = 34.0
const FOOTER_H: = 40.0

const PAD: = 16.0
const LEFT_W: = 511.0
const RIGHT_W: = 721.0
const COL_GAP: = 16.0
const BANNER_H: = 48.0
const MOVES_GAP: = 10.0
const ART_W: = 469.0
const ART_H: = 112.0


const SPRITE_PX: = 196
const MOVE_CARD_H: = 72.0
const MOVE_GRID_H: = MOVE_CARD_H * 2.0 + 12.0

var index: = 0

var mon_override: RefCounted
var footer: = ""

var read_only: = false

var move_index: int:
	get: return cursor_slot() if move_level == PICK_MOVE else 0
var move_held: int:
	get: return -1 if move_grab.is_empty() else int(move_grab.get("slot", 0))

var stat_view: = 0
var show_iv_ev: bool:
	get: return stat_view != 0
	set(v): stat_view = 1 if v else 0
const STAT_VIEWS: = ["STATS", "IV", "EV"]
var _respec: Control
var _respec_layer: Control

var _bg: StyleBoxFlat
var _header: PkHeaderBar
var _footer_panel: PanelContainer
var _footer_text: Label
var _main: Control
var _left_card: PanelContainer
var _left_inner: VBoxContainer
var _right: VBoxContainer
var _banner: PanelContainer
var _team_value: Label

var _prev_btn: Button
var _next_btn: Button
var _moves_card: PanelContainer
var _moves_root: Control
var _moves_title: Label
var _moves_sub: Label
var _moves_rule: ColorRect
var _moves_grid: GridContainer
var _move_cards: Array = []


var _moves_grid2: GridContainer
var _move_cards2: Array = []
var _move_slots: Array = []
var _move_slots2: Array = []
var _move_head1: Label
var _move_head2: Label
var _move_cursor: Control

var _move_hold: PanelContainer
var _move_hold_label: Label

var _move_lockbox: PanelContainer
var _move_locklabel: Label


var _card_w: = 0.0
var _card_h: = 0.0


var _block_rects: Array = []
const MOVE_GAP: = 10.0
const MOVE_VGAP: = 12.0
var _art_area: Control
var _name_row: Control
var _art_frame: ArtFrame
var _memo: VBoxContainer
var _stats_card: PanelContainer
var _stats_grid: GridContainer
var _stats_meta: Label
var _stats_respec: Button
var _vitals_card: PanelContainer
var _hints: PkHintBar



class ArtFrame extends Control:
	const PokemonSprites: = preload("res://scripts/pokemon_sprites.gd")
	var tex: Texture2D
	var species: = ""
	var shiny: = false
	var tint: = Color.WHITE
	var sprite_px: = 196

	func _init() -> void :
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		set_process(true)


	func _process(_delta: float) -> void :
		if is_visible_in_tree():
			queue_redraw()


	func sprite_rect() -> Rect2:
		var r: = Rect2(Vector2(8, 6), size - Vector2(16, 12))
		return Rect2(Vector2(r.get_center().x - sprite_px * 0.5, r.end.y - sprite_px), 
			Vector2(sprite_px, sprite_px))

	func _draw() -> void :
		var r: = Rect2(Vector2(8, 6), size - Vector2(16, 12))
		UiKit.skew_rect(self, r, Color("eef1f6"), Color("dbe1ea"))
		var inner: = r.grow(-5.0)
		UiKit.skew_rect(self, inner, Color(1, 1, 1, 0.55), Color.TRANSPARENT)
		if tex == null and species == "":
			return
		var dst: = sprite_rect()

		draw_set_transform(Vector2(dst.get_center().x, dst.end.y + 2.0), 0.0, Vector2(1.0, 0.24))
		draw_circle(Vector2.ZERO, sprite_px * 0.22, Color(0, 0, 0, 0.15))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


		if species != "" and PokemonSprites.draw_pmd(self, species, dst, 
				Time.get_ticks_msec() / 1000.0, tint, false, shiny):
			return
		if tex != null:
			draw_texture_rect(tex, dst, false, tint)


func _init() -> void :
	super ()
	title = ""
	z_index = 40
	_bg = StyleBoxFlat.new()
	add_theme_stylebox_override("panel", _bg)
	var shell: = Control.new()
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shell)

	_header = PkHeaderBar.new()
	_header.screen_title = "SUMMARY"
	_header.custom_minimum_size = Vector2(0, HEADER_H)
	_header.anchor_right = 1.0
	_header.offset_bottom = HEADER_H
	shell.add_child(_header)

	_main = Control.new()
	_main.anchor_right = 1.0
	_main.anchor_bottom = 1.0
	_main.offset_left = PAD
	_main.offset_right = - PAD
	_main.offset_top = HEADER_H + PAD
	_main.offset_bottom = - (FOOTER_H + PAD)
	shell.add_child(_main)
	var cols: = HBoxContainer.new()
	cols.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cols.add_theme_constant_override("separation", int(COL_GAP))
	_main.add_child(cols)
	_left_card = _panel(Color("ffffff"), UiKit.SLATE_200, 16, 12, 14)
	_left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left_card.size_flags_stretch_ratio = LEFT_W
	cols.add_child(_left_card)
	_right = VBoxContainer.new()
	_right.add_theme_constant_override("separation", int(MOVES_GAP))
	_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right.size_flags_stretch_ratio = RIGHT_W
	cols.add_child(_right)


	_banner = _panel(Color("ffffff"), UiKit.SLATE_200, 16, 8, 4)
	_banner.custom_minimum_size = Vector2(0, BANNER_H)
	_right.add_child(_banner)
	var bh: = HBoxContainer.new()
	bh.add_theme_constant_override("separation", 10)
	_banner.add_child(bh)
	var prev: = _nav_button("◄  PREV")
	_prev_btn = prev
	prev.pressed.connect( func() -> void : step(-1))
	bh.add_child(prev)
	var center: = HBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation", 6)
	bh.add_child(center)
	center.add_child(_small("TEAM MEMBER", UiKit.SLATE_500, 13))
	_team_value = _small("[ 1 OF 6 ]", UiKit.INK, 18)
	_team_value.add_theme_font_override("font", UiKit.header_font())
	center.add_child(_team_value)
	var next: = _nav_button("NEXT  ►")
	_next_btn = next
	next.pressed.connect( func() -> void : step(1))
	bh.add_child(next)


	_moves_card = _panel(Color("ffffff"), UiKit.SLATE_200, 16, 0, 0)
	_moves_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right.add_child(_moves_card)
	_moves_root = Control.new()
	_moves_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_moves_card.add_child(_moves_root)
	_moves_title = _small("KNOWN MOVES (4)", UiKit.INK, 18)
	_moves_title.add_theme_font_override("font", UiKit.header_font())
	_moves_root.add_child(_moves_title)
	_moves_sub = _small("PP & POWER SPECS", UiKit.SLATE_500, 12)
	_moves_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_moves_root.add_child(_moves_sub)
	_moves_rule = ColorRect.new()
	_moves_rule.color = UiKit.SLATE_200
	_moves_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_moves_root.add_child(_moves_rule)

	_moves_grid = _move_grid()
	_moves_grid2 = _move_grid()
	_move_head1 = _small("", UiKit.SLATE_500, 12)
	_move_head1.add_theme_font_override("font", UiKit.header_font())
	_move_head2 = _small("", UiKit.SLATE_500, 12)
	_move_head2.add_theme_font_override("font", UiKit.header_font())
	for c in [_move_head1, _moves_grid, _move_head2, _moves_grid2]:
		_moves_root.add_child(c)
	_move_lockbox = _panel(Color(1, 1, 1, 0.72), UiKit.SLATE_200, 12, 6, 1)
	_move_locklabel = _small("", UiKit.SLATE_500, 13)
	_move_locklabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_move_locklabel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_move_locklabel.add_theme_font_override("font", UiKit.header_font())
	_move_lockbox.add_child(_move_locklabel)
	_move_lockbox.visible = false
	_moves_root.add_child(_move_lockbox)
	_move_hold = PanelContainer.new()
	_move_hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hbox: = StyleBoxFlat.new()
	hbox.bg_color = Color(0.96, 0.62, 0.04, 0.16)
	hbox.set_border_width_all(2)
	hbox.border_color = Color("f59e0b")
	hbox.set_corner_radius_all(11)
	_move_hold.add_theme_stylebox_override("panel", hbox)
	_move_hold_label = _small("", Color("92400e"), 12)
	_move_hold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_move_hold_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_move_hold_label.add_theme_font_override("font", UiKit.header_font())
	_move_hold.add_child(_move_hold_label)
	_move_hold.visible = false
	_moves_root.add_child(_move_hold)
	_move_cursor = Panel.new()
	_move_cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cbox: = StyleBoxFlat.new()
	cbox.bg_color = Color(1, 1, 1, 0)
	cbox.set_border_width_all(2)
	cbox.border_color = UiKit.accent()
	cbox.set_corner_radius_all(11)
	_move_cursor.add_theme_stylebox_override("panel", cbox)
	_move_cursor.visible = false
	_moves_root.add_child(_move_cursor)
	_moves_root.resized.connect(_layout_moves)


	_footer_panel = PanelContainer.new()
	_footer_panel.add_theme_stylebox_override("panel", UiKit.header_box())
	_footer_panel.anchor_right = 1.0
	_footer_panel.anchor_top = 1.0
	_footer_panel.anchor_bottom = 1.0
	_footer_panel.offset_top = - FOOTER_H
	_footer_panel.offset_bottom = 0.0
	_footer_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_footer_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	shell.add_child(_footer_panel)
	var fm: = MarginContainer.new()
	fm.add_theme_constant_override("margin_left", 14)
	fm.add_theme_constant_override("margin_right", 14)
	fm.add_theme_constant_override("margin_top", 4)
	fm.add_theme_constant_override("margin_bottom", 4)
	_footer_panel.add_child(fm)
	var fh: = HBoxContainer.new()
	fh.add_theme_constant_override("separation", 12)
	fm.add_child(fh)
	_hints = PkHintBar.new()
	_hints.show_background = false
	fh.add_child(_hints)
	var fgap: = Control.new()
	fgap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fh.add_child(fgap)
	_footer_text = _small("", UiKit.SLATE_300, 13)
	_footer_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fh.add_child(_footer_text)

	UiKit.connect_version(_on_version)
	visible = false



func _move_grid() -> GridContainer:
	var g: = GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 12)
	return g


func _ready() -> void :

	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	Controls.on_device_changed(_on_device_changed)
	_refresh_nav_caps()
	_update_hints()


func _exit_tree() -> void :
	Controls.off_device_changed(_on_device_changed)


func _on_device_changed(_device: String) -> void :
	_refresh_nav_caps()




func _refresh_nav_caps() -> void :
	var left: = Controls.key_label("pk_prev")
	var right: = Controls.key_label("pk_next")
	if _prev_btn != null:
		_prev_btn.text = ("◄  PREV [%s]" % left) if left != "" else "◄  PREV"
	if _next_btn != null:
		_next_btn.text = ("NEXT [%s]  ►" % right) if right != "" else "NEXT  ►"


func _process(_delta: float) -> void :
	if not is_visible_in_tree() or respec_open():
		return


	if Input.is_action_just_pressed("pk_pause") and can_respec():
		_open_respec(_mon())
		return

	var up: = Input.is_action_just_pressed("pk_up")
	var down: = Input.is_action_just_pressed("pk_down")

	if moves_editable():
		if up:
			move_selected(-1)
		elif down:
			move_selected(1)
		elif Input.is_action_just_pressed("pk_left"):
			move_selected_h(-1)
		elif Input.is_action_just_pressed("pk_right"):
			move_selected_h(1)
		elif Input.is_action_just_pressed("pk_ok"):
			confirm_move()
		elif Input.is_action_just_pressed("pk_alt"):
			move_alt()
		elif Input.is_action_just_pressed("pk_stats"):
			toggle_iv_ev()
	elif Input.is_action_just_pressed("pk_alt"):
		toggle_iv_ev()



func can_respec() -> bool:
	var m = _mon()
	return m != null and not read_only and not Battle.in_battle\
	and TrainerLevel.respec_unlocked(Game.state.trainer_level())\
	and not m.ev_respec_used and m.ev_total() > 0


func respec_open() -> bool:
	return _respec != null and _respec.is_open()


func _open_respec(m: RefCounted) -> void :
	if _respec == null:
		_respec_layer = Control.new()
		_respec_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_respec_layer)
		_respec = EvRespec.new()
		_respec_layer.add_child(_respec)
		_respec.closed.connect(_on_respec_closed)
	_respec.open(m)
	_hints.visible = false
	_respec.set_anchors_and_offsets_preset.call_deferred(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	UiKit.sfx("confirm")


func _on_respec_closed(applied: bool) -> void :
	_hints.visible = true
	if applied:
		Audio.ui("sfx/ui/menu_open")
	refresh()


func _on_version() -> void :
	_apply_bg()
	queue_redraw()


func _apply_bg() -> void :
	_bg.bg_color = Color("f8fafc").lerp(UiKit.accent_light().darkened(0.06), 0.62)



func _draw() -> void :
	var band: = 90.0
	var i: = - int(size.y / band) - 1
	while i * band < size.x + size.y:
		var x: = i * band
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, 0), Vector2(x + 26, 0), 
			Vector2(x + 26 - size.y, size.y), Vector2(x - size.y, size.y), 
		]), Color(UiKit.accent(), 0.03))
		i += 3






func open(i: = 0, ro: = false, _start_page: = -1) -> void :
	index = i
	mon_override = null
	footer = ""
	read_only = ro
	_reset_move_cursor()
	visible = true
	_apply_bg()
	refresh()



func show_mon(m: RefCounted, footer_text: = "", _start_page: = -1) -> void :
	mon_override = m
	footer = footer_text
	read_only = true
	_reset_move_cursor()
	visible = true
	_apply_bg()
	refresh()



func step(d: int) -> void :
	var n: int = Game.party.size()
	if n <= 0:
		return
	var i: = posmod(index + d, n)
	for _k in n:
		if not Game.party[i].egg:
			break
		i = posmod(i + d, n)
	if i != index and not Game.party[i].egg:
		index = i
		_reset_move_cursor()
		Audio.ui("sfx/ui/cursor")
	refresh()


func toggle_iv_ev() -> void :
	stat_view = (stat_view + 1) % STAT_VIEWS.size()
	refresh()












enum {PICK_LOADOUT, PICK_MOVE}

var move_level: = PICK_LOADOUT
var move_loadout: = 0
var move_slot: = 0

var move_grab: Dictionary = {}


func _reset_move_cursor() -> void :
	move_level = PICK_LOADOUT
	move_loadout = 0
	move_slot = 0
	move_grab = {}



func loadout2_unlocked() -> bool:
	return TrainerLevel.second_loadout_unlocked(Game.state.trainer_level())



func moves_editable() -> bool:
	return not read_only and _mon() != null



func cursor_slot() -> int:
	return clampi(move_slot, 0, MAX_MOVES - 1)



func move_selected(d: int) -> void :
	if not moves_editable():
		return
	if move_level == PICK_LOADOUT:
		var to: = clampi(move_loadout + d, 0, 1 if loadout2_unlocked() else 0)
		if to == move_loadout:
			return
		move_loadout = to
		move_slot = 0
		Audio.ui("sfx/ui/cursor")
		refresh()
		return
	var row: = cursor_slot() / 2
	if d < 0 and row == 0:
		move_level = PICK_LOADOUT
		move_grab = {}
		Audio.ui("sfx/ui/cursor")
		refresh()
		return
	var to_row: = row + d
	if to_row < 0 or to_row > 1:
		return
	move_slot = to_row * 2 + cursor_slot() % 2
	Audio.ui("sfx/ui/cursor")
	refresh()



func move_selected_h(d: int) -> void :
	if not moves_editable() or move_level != PICK_MOVE:
		return
	var to: = cursor_slot() + d
	if to < 0 or to >= MAX_MOVES:
		return
	if to / 2 != cursor_slot() / 2:
		return
	move_slot = to
	Audio.ui("sfx/ui/cursor")
	refresh()



func confirm_move() -> void :
	if not moves_editable():
		return
	if move_level == PICK_LOADOUT:
		move_level = PICK_MOVE
		move_slot = 0
		UiKit.sfx("confirm")
		refresh()
		return
	if not move_grab.is_empty():
		_put_grabbed(move_loadout, cursor_slot())
		move_grab = {}
		UiKit.sfx("confirm")
		refresh()
		return
	if _slot_move(move_loadout, cursor_slot()) == "":
		Audio.ui("sfx/ui/error")
		return
	move_grab = {"loadout": move_loadout, "slot": cursor_slot()}
	UiKit.sfx("confirm")
	refresh()




func move_alt() -> void :
	if not moves_editable():
		return
	if move_level == PICK_LOADOUT:
		_make_active(move_loadout)
		return
	var other: = 1 - move_loadout
	if other == 1 and not loadout2_unlocked():
		return


	move_loadout = other
	move_slot = mini(cursor_slot(), MAX_MOVES - 1)
	Audio.ui("sfx/ui/cursor")
	refresh()



func _make_active(lo: int) -> void :
	var m = _mon()
	if lo == 1 and not loadout2_unlocked():
		return
	if m.loadout(lo).is_empty():
		return
	if int(m.active_loadout) == lo:
		return
	m.active_loadout = lo
	Game.party_changed.emit()
	UiKit.sfx("confirm")
	refresh()



func _grabbed_slot() -> int:
	return int(move_grab.get("slot", 0))



func _slot_move(lo: int, slot: int) -> String:
	var arr: Array = _mon().loadout(lo)
	return String(arr[slot]) if slot >= 0 and slot < arr.size() else ""




func _put_grabbed(lo: int, slot: int) -> bool:
	var m = _mon()
	var from_lo: int = int(move_grab.get("loadout", 0))
	var from_slot: int = int(move_grab.get("slot", 0))
	if lo == 1 and not loadout2_unlocked():
		return false
	var src: Array = m.loadout(from_lo)
	var dst: Array = m.loadout(lo)
	if from_slot >= src.size():
		move_grab = {}
		return false
	if from_lo == lo and from_slot == slot:
		return true
	var id: = String(src[from_slot])
	if slot < dst.size():
		var replaced: = String(dst[slot])
		dst[slot] = id
		if from_lo == lo:
			src[from_slot] = replaced
		elif from_slot < src.size():
			src[from_slot] = replaced
		else:
			src.append(replaced)
	else:
		src.remove_at(from_slot)
		dst.insert(mini(slot, dst.size()), id)
	Game.party_changed.emit()
	return true



func back() -> bool:
	if not moves_editable() or move_level == PICK_LOADOUT:
		return false
	move_level = PICK_LOADOUT
	move_grab = {}
	Audio.ui("sfx/ui/menu_close")
	refresh()
	return true


func refresh() -> void :
	var m = _mon()
	if m == null:
		return
	var sp: = Dex.species(m.species)
	_team_value.text = "[ %d OF %d ]" % [index + 1, maxi(Game.party.size(), 1)]
	_footer_text.text = footer
	_footer_text.visible = footer != ""
	_build_left(m, sp)
	_build_moves(m)
	_paint_cursor.call_deferred()
	_update_hints()




func _build_left(m, sp: Dictionary) -> void :
	if _left_inner != null:
		_left_card.remove_child(_left_inner)
		_left_inner.queue_free()
	_left_inner = VBoxContainer.new()
	_left_inner.add_theme_constant_override("separation", 8)
	_left_card.add_child(_left_inner)


	var head: = HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.custom_minimum_size = Vector2(0, 31)
	_name_row = head
	_left_inner.add_child(head)
	var dex: = PkBadge.new()
	dex.kind = &"dex"
	dex.text = "#%03d" % int(sp.get("dex_no", 0))
	dex.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(dex)
	var name_l: = _small(String(m.display_name).to_upper(), UiKit.INK, 26)
	name_l.add_theme_font_override("font", UiKit.header_font())
	name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(name_l)
	var hgap: = Control.new()
	hgap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hgap)
	var lv: = PkBadge.new()
	lv.kind = &"level"
	lv.text = "Lv. %d" % int(m.level)
	lv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(lv)
	if m.gender == "male" or m.gender == "female":
		var male: bool = m.gender == "male"
		var gl: = _small("♂" if male else "♀", UiKit.BLUE if male else UiKit.RED, 22)
		gl.add_theme_font_override("font", UiKit.header_font())
		gl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(gl)

	var rule: = ColorRect.new()
	rule.color = UiKit.SLATE_200
	rule.custom_minimum_size = Vector2(0, 1)
	_left_inner.add_child(rule)


	_art_area = Control.new()
	_art_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_art_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_art_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_inner.add_child(_art_area)
	_art_frame = ArtFrame.new()
	_art_frame.sprite_px = SPRITE_PX

	_art_frame.tex = PokemonSprites.icon_fitted(m.art_species, SPRITE_PX, 0.99, m.shiny)
	_art_frame.species = String(m.species)
	_art_frame.shiny = m.shiny
	_art_frame.tint = PokemonSprites.tint(m.species, m.shiny)
	_art_area.add_child(_art_frame)
	_memo = VBoxContainer.new()
	_memo.add_theme_constant_override("separation", 1)
	_memo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art_area.add_child(_memo)
	var memo1: = _small("OT %s   ·   ID No. %s   ·   MET %s" % [_ot(m), _trainer_id(), _met_text(m)], 
		UiKit.SLATE_500, 11)
	memo1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_memo.add_child(memo1)

	var obey_cap: int = TrainerLevel.effective_cap(Game.state.trainer_level(), int(m.friend))
	var obey_txt: = "IGNORES YOU above Lv%d" % obey_cap if int(m.level) > obey_cap else "OBEYS up to Lv%d" % obey_cap
	var memo2: = _small("MOOD %s   ·   %s   ·   EVs %d / %d" % [
		MonScript.mood(int(m.friend)), obey_txt, m.ev_total(), StatCalc.EV_MAX_TOTAL], 
		UiKit.accent_dark() if int(m.level) > obey_cap else UiKit.SLATE_500, 11)
	memo2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_memo.add_child(memo2)
	_art_area.resized.connect(_layout_art)
	_layout_art.call_deferred()


	var types_row: = HBoxContainer.new()
	types_row.add_theme_constant_override("separation", 6)
	types_row.custom_minimum_size = Vector2(0, 20)
	_left_inner.add_child(types_row)
	for t in sp.get("types", []):
		var b: = _type_badge(String(t))
		b.custom_minimum_size = Vector2(b.custom_minimum_size.x, 18)
		types_row.add_child(b)
	var tgap: = Control.new()
	tgap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	types_row.add_child(tgap)



	var st_key: = String(m.status)
	if STATUS_NAMES.has(st_key):
		var sb: = PkBadge.new()
		sb.kind = &"tag"
		sb.compact = true
		sb.text = STATUS_NAMES[st_key]
		sb.color = UI.STATUS_TAGS[st_key][1]
		types_row.add_child(sb)
	types_row.add_child(_item_marker(m))
	if Cooking.active(m.meal_buff, Clock.minutes):
		var meal: = _small("MEAL · %s · %s" % [Cooking.description(m.meal_buff), Cooking.time_left(m.meal_buff, Clock.minutes)], UiKit.GREEN, 11)
		meal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_left_inner.add_child(meal)


	var nat: = _panel(Color("f9fafb"), UiKit.SLATE_200, 12, 8, 10)
	nat.custom_minimum_size = Vector2(0, 66)
	_left_inner.add_child(nat)
	var nv: = VBoxContainer.new()
	nv.add_theme_constant_override("separation", 1)
	nat.add_child(nv)
	nv.add_child(_kv_line("NATURE:", StatCalc.nature_label(m.nature)))
	nv.add_child(_kv_line("ABILITY:", m.ability_name if m.ability_name != "" else "—"))
	var desc: = _small(m.ability_desc, UiKit.SLATE_500, 11)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nv.add_child(desc)


	_stats_card = _panel(UiKit.SLATE_900, UiKit.SLATE_700, 14, 7, 8)
	_stats_card.custom_minimum_size = Vector2(0, 119)
	_left_inner.add_child(_stats_card)
	var sv: = VBoxContainer.new()
	sv.add_theme_constant_override("separation", 2)
	_stats_card.add_child(sv)
	var sh: = HBoxContainer.new()
	sv.add_child(sh)
	var st: = _small("BASE STATS", UiKit.SLATE_200, 15)
	st.add_theme_font_override("font", UiKit.header_font())
	sh.add_child(st)
	var sg: = Control.new()
	sg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh.add_child(sg)
	sh.add_theme_constant_override("separation", 6)
	_stats_meta = _small(["MAX 250", "IV · MAX 31", "EV · MAX 252"][stat_view], UiKit.SLATE_500, 11)
	_stats_meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sh.add_child(_stats_meta)
	if can_respec():
		_stats_respec = _nav_button("REDISTRIBUTE EVs")
		_stats_respec.add_theme_font_size_override("font_size", 11)
		_stats_respec.custom_minimum_size = Vector2(0, 24)
		_stats_respec.add_theme_color_override("font_color", UiKit.AMBER)
		_stats_respec.pressed.connect( func() -> void : _open_respec(_mon()))
		sh.add_child(_stats_respec)
		var pad: = Control.new()
		pad.custom_minimum_size = Vector2(2, 0)
		sh.add_child(pad)
	_stats_grid = GridContainer.new()
	_stats_grid.columns = 2
	_stats_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stats_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stats_grid.add_theme_constant_override("h_separation", 14)
	_stats_grid.add_theme_constant_override("v_separation", 2)
	sv.add_child(_stats_grid)
	var marks: = stat_marks(m.nature)
	for s in StatCalc.STATS:
		var cell: = VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_stats_grid.add_child(cell)
		var ch: = HBoxContainer.new()
		ch.add_theme_constant_override("separation", 4)
		cell.add_child(ch)
		var nl: = RichTextLabel.new()
		nl.bbcode_enabled = true
		nl.fit_content = true
		nl.scroll_active = false
		nl.custom_minimum_size = Vector2(96, 0)
		nl.add_theme_color_override("default_color", UiKit.SLATE_300)
		nl.add_theme_font_override("normal_font", UiKit.header_font())
		nl.add_theme_font_size_override("normal_font_size", 11)
		var mark: = ""
		if marks.get(s, "") == "up":
			mark = "  [color=#f87171]↑[/color]"
		elif marks.get(s, "") == "down":
			mark = "  [color=#60a5fa]↓[/color]"
		nl.text = StatCalc.STAT_NAMES[s].to_upper() + mark
		ch.add_child(nl)
		var cg: = Control.new()
		cg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ch.add_child(cg)

		var val_txt: = str(int(m.stats.get(s, 0)))
		var val: = float(m.stats.get(s, 0))
		var vmax: = 250.0
		var bar_col: = Color.TRANSPARENT
		if stat_view == 1:
			val = float(m.ivs.get(s, 0))
			val_txt = str(int(val))
			vmax = 31.0
		elif stat_view == 2:
			var readable: bool = read_only or Game.state.ev_known().has(s)
			val = float(m.evs.get(s, 0)) if readable else 0.0
			val_txt = str(int(val)) if readable else "?"
			vmax = float(StatCalc.EV_MAX_STAT)
		var vl: = _small(val_txt, UiKit.WHITE, 14)
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		ch.add_child(vl)
		var bar: = PkStatBar.new()
		bar.dark = true
		bar.custom_minimum_size = Vector2(0, 4)
		bar.set_value(val, vmax, bar_col)
		cell.add_child(bar)


func _layout_art() -> void :
	if _art_area == null or _art_frame == null:
		return
	var w: = _art_area.size.x
	var x: = 9.0
	_art_frame.position = Vector2(x, roundf((_art_area.size.y - ART_H) * 0.5) - 3.0)
	_art_frame.size = Vector2(w - x * 2.0, ART_H)
	if _memo != null:
		_memo.position = Vector2(0, _art_area.size.y - 38.0)
		_memo.size = Vector2(w, 36.0)




func _build_moves(m) -> void :
	var unlocked: bool = loadout2_unlocked()
	_move_cards.clear()
	_move_cards2.clear()
	_move_slots.clear()
	_move_slots2.clear()
	var two: int = m.loadout(1).size() if unlocked else 0
	_moves_title.text = "KNOWN MOVES (%d)" % (mini(m.loadout(0).size(), MAX_MOVES) + mini(two, MAX_MOVES))

	_move_head1.text = _head_text(m, 0)
	_fill_grid(_moves_grid, _move_slots, _move_cards, m, 0)

	_move_head2.text = _head_text(m, 1)
	if unlocked:
		_fill_grid(_moves_grid2, _move_slots2, _move_cards2, m, 1)
	else:
		for c in _moves_grid2.get_children():
			_moves_grid2.remove_child(c)
			c.queue_free()
		for i in 4:
			var ph: = _locked_slot(i == 0)
			_moves_grid2.add_child(ph)
			_move_slots2.append(ph)
		_move_locklabel.text = "UNLOCKS AT TRAINER LV %d" % TrainerLevel.loadout2_level()
	_move_head2.modulate = Color(1, 1, 1) if unlocked else Color(1, 1, 1, 0.7)
	_move_lockbox.visible = not unlocked
	if _vitals_card != null:
		_moves_root.remove_child(_vitals_card)
		_vitals_card.queue_free()
	_vitals_card = _vitals(m)
	_moves_root.add_child(_vitals_card)
	_layout_moves.call_deferred()
	if move_level == PICK_LOADOUT and move_loadout == 1 and not unlocked:
		move_loadout = 0
	_paint_cursor()





func _paint_cursor() -> void :
	if _move_cursor == null:
		return
	if not moves_editable():
		_move_cursor.visible = false
		_move_hold.visible = false
		return
	var slots: Array = _move_slots if move_loadout == 0 else _move_slots2
	for a in [_move_slots, _move_slots2]:
		for c in a:
			c.modulate = Color(1, 1, 1)
	var held: = not move_grab.is_empty()
	var from_lo: int = int(move_grab.get("loadout", -1))
	var from_slot: int = int(move_grab.get("slot", -1))
	var from: = _control_at(from_lo, from_slot)
	if held and from != null:
		from.modulate = Color(1, 1, 1, 0.4)
	_move_hold.visible = held and move_level == PICK_MOVE
	if _move_hold.visible:
		_move_hold_label.text = _move_name(_slot_move(from_lo, from_slot)).to_upper()
		var hr: = _card_rect(move_loadout, cursor_slot())
		_move_hold.position = hr.position
		_move_hold.size = hr.size
		_move_cursor.visible = false
		return
	var r: = _card_rect(move_loadout, cursor_slot())
	if move_level == PICK_LOADOUT:
		if move_loadout >= _block_rects.size():
			_move_cursor.visible = false
			return
		r = _block_rects[move_loadout]
	if r.size.x <= 0.0:
		_move_cursor.visible = false
		return
	_move_cursor.position = r.position
	_move_cursor.size = r.size
	_move_cursor.visible = true



func _control_at(lo: int, slot: int) -> Control:
	var a: Array = _move_slots if lo == 0 else _move_slots2
	if slot < 0 or slot >= a.size():
		return null
	return a[slot]



func _move_name(id: String) -> String:
	if id == "":
		return ""
	return String(Dex.move_for(id, String(_mon().species)).get("name", id))



func _card_rect(lo: int, slot: int) -> Rect2:
	if _card_w <= 0.0 or lo >= _block_rects.size():
		return Rect2()
	var grid: GridContainer = _moves_grid if lo == 0 else _moves_grid2
	var sx: int = slot % 2
	var sy: int = slot / 2
	var cell: = Vector2((_card_w + MOVE_GAP) * float(sx), (_card_h + MOVE_VGAP) * float(sy))
	return Rect2(grid.position + cell - Vector2(2, 2), Vector2(_card_w, _card_h) + Vector2(4, 4))



func _head_text(m, lo: int) -> String:
	if lo == 1 and not loadout2_unlocked():
		return "LOADOUT 2"
	var t: = "LOADOUT %d  ·  %d/4" % [lo + 1, m.loadout(lo).size()]
	if int(m.active_loadout) == lo:
		t += "  ·  ACTIVE"
	return t



func _fill_grid(grid: GridContainer, slots: Array, cards: Array, m, lo: int) -> void :
	for c in grid.get_children():
		grid.remove_child(c)
		c.queue_free()
	var arr: Array = m.loadout(lo)
	for i in MAX_MOVES:
		var c: Control
		if i < arr.size():
			c = _move_card(m, lo, i)
			cards.append(c)
		else:
			c = _empty_slot()
		grid.add_child(c)
		slots.append(c)



func _empty_slot() -> Control:
	var card: = _panel(Color("f8fafc"), UiKit.SLATE_200, 10, 6, 1)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var l: = _small("EMPTY", UiKit.SLATE_300, 12)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	card.add_child(l)
	return card



func _locked_slot(_first: bool) -> Control:
	var card: = _panel(Color("f8fafc"), UiKit.SLATE_200, 10, 6, 1)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.modulate = Color(1, 1, 1, 0.5)
	return card


func _layout_moves() -> void :
	if _moves_root == null or _moves_root.size.x <= 0.0:
		return
	var w: = _moves_root.size.x
	var h: = _moves_root.size.y
	_moves_title.position = Vector2(12, 10)
	_moves_title.size = Vector2(w - 24, 22)
	_moves_sub.position = Vector2(12, 12)
	_moves_sub.size = Vector2(w - 24, 18)
	_moves_rule.position = Vector2(12, 38)
	_moves_rule.size = Vector2(w - 24, 1)


	var head_h: = 22.0
	var gap: = 10.0
	var top: = 46.0
	var bottom: float = h - 12.0 - 58.0 - 8.0
	var avail: float = bottom - top
	var block: float = avail / 2.0
	var card_h: float = clampf((block - head_h - gap - 12.0) * 0.5, 34.0, MOVE_CARD_H)
	var grid_h: float = card_h * 2.0 + 12.0
	var y: float = top + roundf((avail - (head_h + gap + grid_h) * 2.0) * 0.5)
	var cw: = floorf((w - 24 - MOVE_GAP) * 0.5)
	_card_w = cw
	_card_h = card_h
	for c in _move_slots + _move_slots2:
		c.custom_minimum_size = Vector2(cw, card_h)
	var grid2: = Rect2()
	_block_rects.clear()
	for pair in [[_move_head1, _moves_grid], [_move_head2, _moves_grid2]]:
		pair[0].position = Vector2(12, y)
		pair[0].size = Vector2(w - 24, head_h)
		pair[1].position = Vector2(12, y + head_h + gap * 0.5)
		pair[1].size = Vector2(w - 24, grid_h)
		_block_rects.append(Rect2(12, y - 2, w - 24, head_h + gap * 0.5 + grid_h + 2))
		if pair[1] == _moves_grid2:
			grid2 = Rect2(pair[1].position, pair[1].size)
		y += head_h + grid_h + gap

	if _move_lockbox != null and grid2.size.y > 0.0:
		_move_lockbox.position = grid2.position
		_move_lockbox.size = grid2.size
	if _vitals_card != null:
		_vitals_card.position = Vector2(12, h - 12 - 58)
		_vitals_card.size = Vector2(w - 24, 58)
	_paint_cursor()



func _move_card(m, lo: int, i: int) -> Control:
	var id: = String(m.loadout(lo)[i])
	var mv: = Dex.move_for(id, String(m.species))
	var card: = _panel(Color("f9fafb"), UiKit.SLATE_200, 10, 6, 1)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.tooltip_text = String(mv.get("desc", ""))
	var col: = VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	card.add_child(col)
	var h: = HBoxContainer.new()
	col.add_child(h)
	var nm: = _small(String(mv.get("name", id)), UiKit.INK, 14)
	nm.add_theme_font_override("font", UiKit.header_font())
	h.add_child(nm)
	var gap: = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(gap)
	var cost: = int(round(Dex.pp_cost(mv)))
	h.add_child(_small("PP COST %d" % cost, 
		_pp_color(m, cost), 14))
	var h2: = HBoxContainer.new()
	h2.add_theme_constant_override("separation", 5)
	col.add_child(h2)
	var tb: = _type_badge(String(mv.get("type", "normal")))
	tb.custom_minimum_size = Vector2(tb.custom_minimum_size.x, 20)
	h2.add_child(tb)
	var cat: = String(mv.get("category", "status"))
	var cb: = _type_badge(cat)
	cb.text = {"physical": "PHYSICAL", "special": "SPECIAL"}.get(cat, "STATUS") as String
	cb.color = {"physical": Color("e8702a"), "special": Color("4a6fe0")}.get(cat, Color("8b93a5")) as Color
	cb.custom_minimum_size = Vector2(cb.custom_minimum_size.x, 20)
	h2.add_child(cb)
	var gap2: = Control.new()
	gap2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h2.add_child(gap2)
	var power: = int(mv.get("power", 0))
	var acc: = int(mv.get("accuracy", 0))
	h2.add_child(_small("%s · ACC %d%%" % ["—" if power <= 0 else "PWR %d" % power, acc], 
		UiKit.SLATE_500, 12))
	var h3: = HBoxContainer.new()
	h3.add_theme_constant_override("separation", 6)
	col.add_child(h3)
	var desc: = _small(String(mv.get("desc", "")), UiKit.SLATE_500, 11)
	desc.clip_text = true
	desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h3.add_child(desc)
	h3.add_child(_small("CD %.1fs · HIT %d" % [Dex.cooldown(mv), Dex.hit_count(mv)], UiKit.SLATE_500, 11))
	return card



func _vitals(m) -> Control:
	var card: = _panel(Color("f9fafb"), UiKit.SLATE_200, 10, 6, 8)
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	var hp_ratio: = clampf(float(m.hp) / maxf(float(m.max_hp), 1.0), 0.0, 1.0)
	var pp_state: = PpWarning.state(float(m.pp), float(m.pp_base), _move_costs(m))
	var pp_col: = UiKit.PP_BLUE
	if pp_state == PpWarning.LOW:
		pp_col = UiKit.AMBER
	elif pp_state == PpWarning.REST:
		pp_col = UiKit.RED
	row.add_child(_vital("HP", "%d / %d" % [maxi(m.hp, 0), m.max_hp], hp_ratio, 
		UiKit.hp_color(hp_ratio)))
	row.add_child(_vital("PP", "%d / %d" % [int(round(m.pp)), int(round(m.pp_base))], 
		PpWarning.pp_ratio(float(m.pp), float(m.pp_base)), pp_col))
	var sta: = _stamina()
	if sta < 0.0:
		row.add_child(_vital("STAMINA", "rests in ball", 0.0, UiKit.DIM))
	else:
		row.add_child(_vital("STAMINA", "%d / %d" % [int(round(sta)), int(round(m.pp_base))], 
			sta / maxf(float(m.pp_base), 1.0), UiKit.PP_BLUE))
	var span: = maxi(m.exp_next_level - m.exp_this_level, 1)
	var cur: = clampi(m.xp - m.exp_this_level, 0, span)
	var to_next: = maxi(m.exp_next_level - m.xp, 0)
	row.add_child(_vital("EXP", "%d · %d to Lv %d" % [m.xp, to_next, m.level + 1], 
		float(cur) / float(span), UiKit.PP_BLUE, 11))
	return card


func _vital(label: String, value: String, ratio: float, col: Color, fs: = 12) -> Control:
	var b: = VBoxContainer.new()
	b.add_theme_constant_override("separation", 2)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h: = HBoxContainer.new()
	b.add_child(h)
	var l: = _small(label, UiKit.accent_dark(), 11)
	l.add_theme_font_override("font", UiKit.header_font())
	h.add_child(l)
	var gap: = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(gap)
	var v: = _small(value, UiKit.INK, fs)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(v)
	var bar: = PkStatBar.new()
	bar.custom_minimum_size = Vector2(0, 5)
	bar.set_value(ratio * 100.0, 100.0, col)
	b.add_child(bar)
	return b




func _mon() -> RefCounted:
	if mon_override != null:
		return mon_override
	if Game.party.is_empty():
		return null
	index = clampi(index, 0, Game.party.size() - 1)
	return Game.party[index]


func _stamina() -> float:
	if mon_override != null or index >= Game.party.size() or not Game.is_out(index):
		return -1.0
	var c = Game.companions.get(index)
	if c == null or not is_instance_valid(c):
		return -1.0
	return float(c.stamina)


func _pp_color(m, cost: int) -> Color:
	match PpWarning.state(float(m.pp), float(m.pp_base), [float(cost)]):
		PpWarning.LOW:
			return UiKit.AMBER
		PpWarning.REST:
			return UiKit.RED
		_:
			return UiKit.PP_BLUE


func _move_costs(m) -> Array:
	var costs: Array = []
	for id in m.moves:
		costs.append(Dex.pp_cost(Dex.move(String(id))))
	return costs


func _held_item_id(m) -> String:
	var v = m.get("held")
	if v == null:
		v = m.get("item")
	return "" if v == null else String(v)


func _item_marker(m) -> Control:
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var l: = _small("ITEM", UiKit.SLATE_500, 11)
	l.add_theme_font_override("font", UiKit.header_font())
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	var id: = _held_item_id(m)
	if id == "":
		row.add_child(_small("—", UiKit.DIM, 12))
	else:
		var pill: = _panel(Color("f9fafb"), UiKit.accent_border(), 9, 3, 6)
		pill.add_child(_small(Items.item_name(id), UiKit.INK, 12))
		row.add_child(pill)
	return row


func _type_badge(t: String) -> PkBadge:
	var b: = PkBadge.new()
	b.kind = &"type"
	b.compact = true
	b.text = t.to_upper()
	b.color = Dex.type_color(t)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


func _nav_button(text: String) -> Button:
	var b: = Button.new()
	b.text = text
	b.add_theme_font_override("font", UiKit.header_font())
	b.add_theme_font_size_override("font_size", 13)
	b.custom_minimum_size = Vector2(0, 28)

	var sb: = UiKit.pill(UiKit.PAPER, UiKit.SLATE_300, 9)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, sb)
	return b


func _panel(bg: Color, border: Color, radius: int, margin_x: int, margin_y: int) -> PanelContainer:
	var p: = PanelContainer.new()
	var sb: StyleBoxFlat = UiKit.pill(bg, border, radius)
	sb.set_border_width_all(1)
	sb.content_margin_left = margin_x
	sb.content_margin_right = margin_x
	sb.content_margin_top = margin_y
	sb.content_margin_bottom = margin_y
	sb.anti_aliasing = true
	p.add_theme_stylebox_override("panel", sb)
	return p


func _small(text: String, col: = UiKit.INK, fs: = UiKit.SIZE_SMALL) -> Label:
	var l: = Label.new()
	l.add_theme_font_override("font", UiKit.small_font())
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.text = text
	return l


func _kv_line(key: String, value: String) -> Control:
	var row: = HBoxContainer.new()
	var k: = _small(key, UiKit.SLATE_500, 12)
	k.add_theme_font_override("font", UiKit.header_font())
	row.add_child(k)
	var gap: = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	var v: = _small(value, UiKit.INK, 13)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(v)
	return row


func _ot(m) -> String:
	if m.owner != "" and m.owner != "player":
		return m.owner
	return Game.state.player_name


func _trainer_id() -> String:
	var id = Game.state.get("trainer_id")
	if id != null:
		return "%05d" % int(id)
	return "%05d" % (absi(Game.state.player_name.hash()) % 100000)


func _met_text(m) -> String:
	if m.met_zone == "":
		return "—"
	if m.met_level <= 0:
		return "In %s" % m.met_zone
	return "Lv %d in %s" % [m.met_level, m.met_zone]



func stat_marks(nature: String) -> Dictionary:
	var out: = {}
	var n: Array = StatCalc.NATURES.get(nature, [])
	if not n.is_empty():
		out[n[0]] = "up"
		out[n[1]] = "down"
	return out


func _update_hints() -> void :
	if _hints == null:
		return
	var hints: = [["pk_alt", "IV/EV"], [["pk_prev", "pk_next"], "Cycle Team"], ["pk_back", "Close"]]
	if moves_editable() and move_level == PICK_LOADOUT:
		var m = _mon()
		var on_active: bool = m != null and int(m.active_loadout) == move_loadout
		hints = [["pk_ok", "Moves"], ["pk_alt", "Active" if on_active else "Set Active"], 
			[["pk_up", "pk_down"], "Loadout"], ["pk_stats", "IV/EV"], ["pk_back", "Close"]]
	elif moves_editable():
		hints = [["pk_ok", "Put" if not move_grab.is_empty() else "Pick Up"], 
			["pk_alt", "Other Loadout"], 
			[["pk_up", "pk_down", "pk_left", "pk_right"], "Move"], ["pk_back", "Close"]]
	if can_respec():
		hints.insert(1, ["pk_pause", "Redistribute EVs"])
	_hints.set_hints(hints)
