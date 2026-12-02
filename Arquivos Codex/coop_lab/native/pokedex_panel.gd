extends Control




















const Dex: = preload("res://scripts/dex.gd")
const PokemonSprites: = preload("res://scripts/pokemon_sprites.gd")
const UI: = preload("res://scripts/ui/ui_draw.gd")

const ENCOUNTER_DIR: = "res://data/encounters"


const FRAME: = Rect2(64, 36, 1152, 648)
const HEADER_BOTTOM: = 94.0
const FILTER_H: = 33.0
const MAIN_TOP: = 127.0
const FOOTER_TOP: = 646.0
const FOOTER_H: = 38.0
const LEFT: = Rect2(80, 141, 460, 491)
const RIGHT: = Rect2(552, 141, 648, 491)
const LIST_CLIP: = Rect2(90, 181, 440, 419)
const ROW_H: = 52.0
const ROW_GAP: = 6.0
const ROW_W: = 431.0
const DETAIL_HEAD: = Rect2(564, 153, 623, 61)
const ART: = Rect2(569, 282, 247, 152)
const ART_COL_X: = 565.0
const ART_COL_W: = 255.0
const BIO: = Rect2(830, 278, 357, 77)
const STATS: = Rect2(830, 374, 357, 123)
const EVO: = Rect2(564, 559, 623, 60)
const COUNTERS: = Rect2(400, 52, 198, 28)

const SEARCH: = Rect2(868, 52, 322, 26)

const STATUS_ORDER: = ["ALL", "CAUGHT", "SEEN", "UNSEEN"]

const TYPES: = ["ALL", "FIRE", "WATER", "GRASS", "ELECTRIC", "PSYCHIC", "GHOST", 
	"DRAGON", "POISON", "NORMAL", "FLYING", "FIGHTING", "GROUND", "ROCK", "BUG", 
	"STEEL", "ICE", "DARK"]
const TYPE_WINDOW: = 9
const STAT_KEYS: = ["hp", "atk", "def", "spa", "spd", "spe"]
const STAT_LABELS: = ["HP", "ATTACK", "DEFENSE", "SP. ATK", "SP. DEF", "SPEED"]
const STAT_MAX: = 250.0


var mode: = "list"
var selected: = -1
var entries: Array = []
var entry_species: = ""

var count_caught: = 0
var count_seen: = 0
var count_unseen: = 0


var _visible: Array[int] = []
var _status_filter: = "ALL"
var _type_filter: = "ALL"
var _search_query: = ""
var _scroll: = 0.0
var _armed_frame: = -1
var _entry_no: = 0

var _search: PkSearchField
var _status_label: Label
var _type_label: Label
var _status_pills: Array = []
var _type_pills: Array = []
var _type_win: = 0
var _dir_title: Label
var _count_badge: Label
var _list_clip: Control
var _rows: Array = []
var _empty: Label
var _no_badge: PkBadge
var _name: Label
var _category: Label
var _status: StatusBadge
var _cry: PkFilterPill
var _art: ArtFrame
var _art_clip: Control
var _types: HBoxContainer
var _htwt: HtWtStrip
var _bio_tag: Label
var _flavor: Label
var _area: Label
var _stats: StatsCard
var _evo: EvoBox
var _hints: PkHintBar
var _footer_ver: Label


static var _areas: = {}
static var _areas_loaded: = false

static var _parents: = {}
static var _parents_loaded: = false





class Ball:
	static func draw(ci: CanvasItem, c: Vector2, r: float) -> void :
		var accent: = UiKit.accent()
		ci.draw_circle(c, r, accent)
		ci.draw_rect(Rect2(c.x - r, c.y - r * 0.2, r * 2.0, r * 0.4), UiKit.WHITE)
		ci.draw_circle(c, r * 0.34, UiKit.SLATE_100)
		ci.draw_arc(c, r * 0.34, 0.0, TAU, 12, UiKit.SLATE_800, 1.0, true)
		ci.draw_arc(c, r, 0.0, TAU, 20, accent.darkened(0.3), 1.0, true)


class Row extends Control:
	const Dex: = preload("res://scripts/dex.gd")
	const PokemonSprites: = preload("res://scripts/pokemon_sprites.gd")
	const UI: = preload("res://scripts/ui/ui_draw.gd")
	const ROW_W: = 431.0
	const ROW_H: = 52.0
	var dex: Node
	var entry: Dictionary
	var focused: = false

	func _init(p: Node) -> void :
		dex = p
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		size = Vector2(ROW_W, ROW_H)

	func _draw() -> void :
		var off: = 4.0 if focused else 0.0
		var r: = Rect2(Vector2(off, 0), Vector2(size.x - 4.0, HEIGHT))
		var sb: = UiKit.pill(UiKit.accent_light() if focused else UiKit.WHITE, 
			UiKit.accent_border() if focused else UiKit.SLATE_200, 10)
		sb.set_border_width_all(3 if focused else 2)
		draw_style_box(sb, r)
		var x: = r.position.x + 8.0

		var num: = "#%03d" % int(entry.get("no", 0))
		var nw: = UiKit.header_font().get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		var bw: = nw + 10.0 + UiKit.skew_dx(18.0)
		UiKit.skew_rect(self, Rect2(x, 17, bw, 18), UiKit.SLATE_800, UiKit.SLATE_700)
		draw_string(UiKit.header_font(), Vector2(x + 5, 17 + 12), num, 
			HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiKit.SLATE_100)
		x += bw + 8.0

		var species: = String(entry.get("species", ""))
		var caught: = bool(entry.get("caught", false))
		var thumb: = Rect2(x, 10, 32, 32)
		if species != "":
			var tex: = PokemonSprites.icon_fitted(species, 32, 0.95)
			var tint: = PokemonSprites.tint(species) if caught else Color(0.4, 0.44, 0.5)
			draw_texture_rect(tex, thumb, false, tint)
		else:
			var sb2: = UiKit.pill(UiKit.SLATE_200, UiKit.SLATE_300, 7)
			draw_style_box(sb2, thumb)
			draw_string(UiKit.header_font(), Vector2(thumb.position.x, thumb.position.y + 21), 
				"?", HORIZONTAL_ALIGNMENT_CENTER, thumb.size.x, 14, UiKit.SLATE_500)
		x += 42.0

		var name: = species if species != "" else "--- ???"
		draw_string(UiKit.header_font(), Vector2(x, 24), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 
			UiKit.SLATE_900 if species != "" else UiKit.DIM)
		var tx: = x
		if caught:
			for t in Dex.species(species).get("types", []):
				tx += _tag(tx, 30, String(t), Dex.type_color(String(t))) + 4.0
		elif species == "":
			_tag(tx, 30, "???", UiKit.SLATE_300, UiKit.SLATE_500)

		var mx: = r.end.x - 34.0
		if caught:
			Ball.draw(self, Vector2(mx + 7, 26), 6.5)
		elif species != "":
			draw_circle(Vector2(mx + 7, 26), 6.5, UiKit.SLATE_300)
		else:
			_draw_lock(Vector2(mx + 2, 19))
		if focused:
			draw_string(UiKit.header_font(), Vector2(r.end.x - 14, 31), ">", 
				HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiKit.accent())

	func _tag(x: float, y: float, text: String, fill: Color, ink: = UiKit.WHITE) -> float:
		var tw: = UiKit.header_font().get_string_size(text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		var w: = tw + 10.0 + UiKit.skew_dx(17.0)
		UiKit.skew_rect(self, Rect2(x, y, w, 17), fill.darkened(0.1), fill.lightened(0.2))
		draw_string(UiKit.header_font(), Vector2(x + 5, y + 12.5), text.to_upper(), 
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ink)
		return w

	func _draw_lock(p: Vector2) -> void :
		var body: = Rect2(p + Vector2(0, 6), Vector2(12, 9))
		draw_style_box(UiKit.pill(UiKit.SLATE_300, UiKit.DIM, 2), body)
		draw_arc(p + Vector2(6, 6), 4, PI, TAU, 10, UiKit.DIM, 1.5, true)

	const HEIGHT: = 52.0

	func _gui_input(e: InputEvent) -> void :
		if (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed)\
		or (e is InputEventScreenTouch and e.pressed):
			dex._on_row_tap(entry)
			accept_event()



class ArtFrame extends Control:
	var tex: Texture2D
	var tint: = Color.WHITE
	const SPRITE_PX: = 140.0

	func _init() -> void :
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void :
		var r: = Rect2(Vector2.ZERO, size)

		UiKit.skew_rect(self, r, Color("eef1f6"), UiKit.SLATE_200)
		UiKit.skew_rect(self, r.grow(-4.0), Color(1, 1, 1, 0.45))
		if tex == null:
			return
		var s: = SPRITE_PX / maxf(tex.get_width(), tex.get_height())
		var d: = Vector2(tex.get_width(), tex.get_height()) * s
		var dst: = Rect2((size - d) * 0.5, d)
		draw_texture_rect(tex, dst, false, tint)



class StatusBadge extends Control:
	const UI: = preload("res://scripts/ui/ui_draw.gd")
	var kind: = "caught":
		set(v):
			kind = v
			_resize()
			queue_redraw()
	var label: = "":
		set(v):
			label = v
			_resize()
			queue_redraw()

	func _init() -> void :
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_resize()

	func _resize() -> void :
		var tw: = UiKit.header_font().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		custom_minimum_size = Vector2(tw + 32.0, 24)

	func _draw() -> void :
		var r: = Rect2(Vector2.ZERO, Vector2(custom_minimum_size.x, 24))
		var bg: = UiKit.SLATE_100
		var border: = UiKit.SLATE_300
		var ink: = UiKit.SLATE_800
		var dot: = UI_ACCENT
		if kind == "seen":
			bg = Color("fffbeb")
			border = Color("fcd34d")
			ink = Color("92400e")
			dot = UiKit.SLATE_300
		elif kind == "unseen":
			bg = Color("fff1f2")
			border = Color("fda4af")
			ink = Color("9f1239")
			dot = UiKit.accent_dark()
		draw_style_box(UiKit.pill(bg, border, 12), r)
		var c: = Vector2(14, 12)
		if kind == "caught":
			Ball.draw(self, c, 7.0)
		elif kind == "seen":
			draw_circle(c, 5, dot)
		else:
			draw_style_box(UiKit.pill(dot, dot, 2), Rect2(c - Vector2(5, 1), Vector2(10, 7)))
			draw_arc(c + Vector2(0, -1), 3.5, PI, TAU, 10, dot, 1.5, true)
		draw_string(UiKit.header_font(), Vector2(25, 16), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ink)

	const UI_ACCENT: = Color("dc2626")



class HtWtStrip extends Control:
	var ht: = ""
	var wt: = ""

	func _init() -> void :
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void :
		draw_style_box(UiKit.pill(Color("f8fafc"), UiKit.SLATE_200, 10), Rect2(Vector2.ZERO, size))
		var f: = UiKit.header_font()
		var half: = size.x * 0.5
		draw_string(f, Vector2(0, size.y * 0.5 + 4), "HT:  " + ht, 
			HORIZONTAL_ALIGNMENT_CENTER, half - 6, 10, UiKit.SLATE_700)
		draw_line(Vector2(half, 7), Vector2(half, size.y - 7), UiKit.SLATE_200, 1)
		draw_string(f, Vector2(half + 6, size.y * 0.5 + 4), "WT:  " + wt, 
			HORIZONTAL_ALIGNMENT_CENTER, half - 6, 10, UiKit.SLATE_700)



class StatsCard extends Control:
	const STAT_KEYS: = ["hp", "atk", "def", "spa", "spd", "spe"]
	const STAT_LABELS: = ["HP", "ATTACK", "DEFENSE", "SP. ATK", "SP. DEF", "SPEED"]
	const STAT_MAX: = 250.0
	var _labels: Array[Label] = []
	var _values: Array[Label] = []
	var _bars: Array[PkStatBar] = []
	var _revealed: = false
	var _base: = {}

	func _init() -> void :
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i in 6:
			var l: = Label.new()
			l.add_theme_font_override("font", UiKit.header_font())
			l.add_theme_font_size_override("font_size", 11)
			l.add_theme_color_override("font_color", UiKit.SLATE_500)
			l.text = STAT_LABELS[i]
			add_child(l)
			_labels.append(l)
			var v: = Label.new()
			v.add_theme_font_override("font", UiKit.header_font())
			v.add_theme_font_size_override("font_size", 12)
			v.add_theme_color_override("font_color", UiKit.WHITE)
			v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			add_child(v)
			_values.append(v)
			var b: = PkStatBar.new()
			b.dark = true
			add_child(b)
			_bars.append(b)
		resized.connect(_layout)

	func set_data(base: Dictionary, revealed: bool) -> void :
		_base = base
		_revealed = revealed
		for i in 6:
			var val: = int(base.get(STAT_KEYS[i], 0)) if revealed else 0
			_values[i].text = str(val) if revealed else "???"
			_bars[i].set_value(float(val), STAT_MAX)
		_layout()
		queue_redraw()

	func _layout() -> void :
		if size.x <= 0.0:
			return
		var pad: = 10.0
		var gap: = 14.0
		var col_w: = (size.x - pad * 2.0 - gap) * 0.5
		for i in 6:
			var c: = i % 2
			var r: = i / 2
			var x: = pad + c * (col_w + gap)
			var y: = 30.0 + r * 27.0
			_labels[i].position = Vector2(x, y)
			_labels[i].size = Vector2(col_w, 14)
			_values[i].position = Vector2(x, y)
			_values[i].size = Vector2(col_w, 14)
			_bars[i].position = Vector2(x, y + 15)
			_bars[i].size = Vector2(col_w, 4)

	func _draw() -> void :
		draw_style_box(UiKit.pill(UiKit.SLATE_900, UiKit.SLATE_700, 12), 
			Rect2(Vector2.ZERO, size))
		draw_string(UiKit.header_font(), Vector2(10, 17), "BASE STATS SPECS", 
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_300)
		draw_string(UiKit.header_font(), Vector2(0, 17), "MAX 250", HORIZONTAL_ALIGNMENT_RIGHT, 
			size.x - 10, 11, UiKit.SLATE_500)
		draw_line(Vector2(10, 24), Vector2(size.x - 10, 24), UiKit.SLATE_800, 1)



class EvoBox extends Control:
	var dex: Node
	var chain: Array = []
	var current: = ""
	var _rects: Array = []

	func _init(p: Node) -> void :
		dex = p
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _draw() -> void :
		draw_style_box(UiKit.pill(Color("f8fafc"), UiKit.SLATE_200, 12), Rect2(Vector2.ZERO, size))
		draw_string(UiKit.header_font(), Vector2(10, 12), "EVOLUTIONARY TREE", 
			HORIZONTAL_ALIGNMENT_LEFT, -1, 9, UiKit.SLATE_500)
		var names: Array = chain if not chain.is_empty() else [""]
		var widths: Array = []
		var total: = 0.0
		for n in names:
			var sp: = String(n)
			var label: String = dex.evo_label(sp)
			var tw: = UiKit.header_font().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			var w: = tw + 18.0 + UiKit.skew_dx(24.0)
			widths.append(w)
			total += w
		var arrows: = maxi(0, names.size() - 1)
		total += arrows * 22.0
		var x: = (size.x - total) * 0.5
		var y: = 27.0
		var h: = 24.0
		_rects.clear()
		for i in names.size():
			var sp: = String(names[i])
			var label: String = dex.evo_label(sp)
			var seen: bool = sp != "" and dex._is_seen(sp)
			var w: float = widths[i]
			var fill: = UiKit.WHITE
			var border: = UiKit.SLATE_300
			var ink: = UiKit.SLATE_700
			if not seen:
				fill = UiKit.SLATE_200
				border = UiKit.SLATE_300
				ink = UiKit.DIM
			if sp != "" and sp == current:
				fill = UiKit.SLATE_900
				border = UiKit.SLATE_800
				ink = UiKit.AMBER
			UiKit.skew_rect(self, Rect2(x, y, w, h), fill, border)
			draw_string(UiKit.header_font(), Vector2(x, y + h * 0.5 + 5), label, 
				HORIZONTAL_ALIGNMENT_CENTER, w - UiKit.skew_dx(h) * 0.5, 13, ink)
			_rects.append({"rect": Rect2(x, y, w, h), "species": sp, "seen": seen})
			x += w
			if i < names.size() - 1:
				var cx: = x + 7.0
				var cy: = y + h * 0.5
				draw_polyline(PackedVector2Array([Vector2(cx, cy - 5), Vector2(cx + 5, cy), 
					Vector2(cx, cy + 5)]), UiKit.DIM, 1.5, true)
				x += 22.0

	func _gui_input(e: InputEvent) -> void :
		var pressed: bool = (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed)\
		or (e is InputEventScreenTouch and e.pressed)
		if not pressed:
			return
		for n in _rects:
			if (n["rect"] as Rect2).has_point(get_local_mouse_position()) and bool(n["seen"]):
				dex._jump_to(String(n["species"]))
				accept_event()
				return




func _ready() -> void :
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_cull()
	_build()
	UiKit.connect_version(_on_version)
	UiKit.set_version(Game.state.player_gender)
	refresh_list()



func _cull() -> void :
	if _search != null:
		return


func _on_version() -> void :
	queue_redraw()
	for p in _status_pills:
		p.queue_redraw()
	for p in _type_pills:
		p.queue_redraw()
	_update_detail()




func _build() -> void :
	if _search != null:
		return
	theme = UiKit.theme()


	_status_label = _lbl("STATUS:", UiKit.header_font(), 11, UiKit.DIM)
	_status_label.position = Vector2(78, 100)
	_status_label.size = Vector2(60, 16)
	add_child(_status_label)
	for s in STATUS_ORDER:
		var p: = PkFilterPill.new()
		p.text = s
		p.fs = 11
		p.pressed.connect( func() -> void : set_status_filter(s))
		add_child(p)
		_status_pills.append(p)
	_type_label = _lbl("TYPE:", UiKit.header_font(), 11, UiKit.DIM)
	_type_label.size = Vector2(44, 16)
	add_child(_type_label)
	for t in TYPES:
		var p: = PkFilterPill.new()
		p.text = t
		p.fs = 11
		if t != "ALL":
			p.color = Dex.type_color(t.to_lower())
		p.pressed.connect( func() -> void : set_type_filter(t))
		add_child(p)
		_type_pills.append(p)
	_layout_filters()

	_search = PkSearchField.new()
	_search.position = SEARCH.position
	_search.size = SEARCH.size
	_search.changed.connect(_on_search_changed)
	_search.submitted.connect( func(_t: String) -> void : _search.release())
	add_child(_search)


	_dir_title = _lbl("CODEX DIRECTORY", UiKit.header_font(), 12, UiKit.SLATE_500)
	_dir_title.position = Vector2(91, 152)
	_dir_title.size = Vector2(300, 16)
	add_child(_dir_title)
	_count_badge = _lbl("", UiKit.header_font(), 11, UiKit.SLATE_700)
	_count_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var cb: = UiKit.pill(UiKit.SLATE_100, UiKit.SLATE_200, 8)
	cb.content_margin_left = 8
	cb.content_margin_right = 8
	_count_badge.add_theme_stylebox_override("normal", cb)
	_count_badge.position = Vector2(466, 148)
	_count_badge.size = Vector2(54, 22)
	add_child(_count_badge)
	_list_clip = Control.new()
	_list_clip.position = LIST_CLIP.position
	_list_clip.size = LIST_CLIP.size
	_list_clip.clip_contents = true
	_list_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_list_clip)
	_empty = _lbl("NO ENTRIES MATCH FILTER", UiKit.header_font(), 11, UiKit.DIM)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.position = Vector2(0, 170)
	_empty.size = Vector2(LIST_CLIP.size.x, 20)
	_empty.visible = false
	_list_clip.add_child(_empty)


	_no_badge = PkBadge.new()
	_no_badge.kind = &"dex"
	_no_badge.compact = true
	_no_badge.position = Vector2(564, 166)
	add_child(_no_badge)
	_name = _lbl("", UiKit.header_font(), 25, UiKit.SLATE_900)
	_name.position = Vector2(626, 151)
	_name.size = Vector2(300, 30)
	add_child(_name)
	_category = _lbl("", UiKit.header_font(), 11, UiKit.SLATE_500)
	_category.position = Vector2(627, 183)
	_category.size = Vector2(300, 16)
	add_child(_category)
	_status = StatusBadge.new()
	_status.position = Vector2(936, 168)
	add_child(_status)
	_cry = PkFilterPill.new()
	_cry.text = "PLAY CRY [Z]"
	_cry.fs = 13
	_cry.active = true
	_cry.pressed.connect(_play_cry)
	add_child(_cry)
	_cry.position = Vector2(1060, 168)




	_art_clip = Control.new()
	_art_clip.position = Vector2(ART.position.x - 4.0, ART.position.y)
	_art_clip.size = Vector2(ART_COL_W - 4.0, ART.size.y)
	_art_clip.clip_contents = true
	_art_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art_clip)
	_art = ArtFrame.new()
	_art.position = Vector2(4, 0)
	_art.size = ART.size
	_art_clip.add_child(_art)
	_types = HBoxContainer.new()
	_types.alignment = BoxContainer.ALIGNMENT_CENTER
	_types.add_theme_constant_override("separation", 6)
	_types.position = Vector2(ART_COL_X, 446)
	_types.size = Vector2(ART_COL_W, 22)
	_types.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_types)
	_htwt = HtWtStrip.new()
	_htwt.position = Vector2(ART_COL_X, 469)
	_htwt.size = Vector2(ART_COL_W, 28)
	add_child(_htwt)


	_bio_tag = _lbl("", UiKit.header_font(), 11, UiKit.DIM)
	_bio_tag.position = Vector2(840, 284)
	_bio_tag.size = Vector2(337, 14)
	add_child(_bio_tag)
	_flavor = _lbl("", UiKit.small_font(), 12, UiKit.SLATE_700)
	_flavor.position = Vector2(840, 298)
	_flavor.size = Vector2(337, 42)
	_flavor.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_flavor.max_lines_visible = 3
	_flavor.add_theme_constant_override("line_spacing", 0)
	add_child(_flavor)
	_area = _lbl("", UiKit.header_font(), 11, UiKit.SLATE_500)
	_area.position = Vector2(840, 341)
	_area.size = Vector2(337, 13)
	_area.clip_text = true
	_area.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(_area)
	_stats = StatsCard.new()
	_stats.position = STATS.position
	_stats.size = STATS.size
	add_child(_stats)
	_evo = EvoBox.new(self)
	_evo.position = EVO.position
	_evo.size = EVO.size
	add_child(_evo)


	_hints = PkHintBar.new()
	_hints.show_background = false
	_hints.position = Vector2(78, 651)
	_hints.size = Vector2(900, 28)
	add_child(_hints)
	_footer_ver = _lbl("KANTO REGION CODEX", UiKit.header_font(), 9, UiKit.SLATE_500)
	_footer_ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_footer_ver.position = Vector2(980, 657)
	_footer_ver.size = Vector2(213, 14)
	add_child(_footer_ver)

	_update_hints()


func _lbl(text: String, font: Font, fs: int, col: Color) -> Label:
	var l: = Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _layout_filters() -> void :
	var x: = 140.0
	for p in _status_pills:
		p.position = Vector2(x, 99)
		p.size = Vector2(p.custom_minimum_size.x, 22)
		x += p.size.x + 6.0
	var ty: = maxf(x + 14.0, 398.0)
	_type_label.position = Vector2(ty, 100)
	x = ty + 44.0

	for i in _type_pills.size():
		var p: PkFilterPill = _type_pills[i]
		var shown: = i >= _type_win and i < _type_win + TYPE_WINDOW
		p.visible = shown
		if not shown:
			continue
		p.position = Vector2(x, 99)
		p.size = Vector2(p.custom_minimum_size.x, 22)
		x += p.size.x + 5.0



func _ensure_type_window() -> void :
	var i: = TYPES.find(_type_filter)
	if i < 0:
		i = 0
	if i < _type_win:
		_type_win = i
	elif i >= _type_win + TYPE_WINDOW:
		_type_win = i - TYPE_WINDOW + 1
	_type_win = clampi(_type_win, 0, maxi(0, TYPES.size() - TYPE_WINDOW))




func open() -> void :
	visible = true
	mode = "list"
	entry_species = ""
	selected = -1
	_scroll = 0.0
	_status_filter = "ALL"
	_type_filter = "ALL"
	_search_query = ""
	if _search != null:
		_search.set_text("")
		_search.release()
	Game.menu_open = true
	var p: = Game.get_player()
	if p:
		p.controls_enabled = false
	refresh_list()
	UiKit.sfx("menu_open")
	UiKit.pop_in(self)
	_armed_frame = Engine.get_process_frames()


func close() -> void :
	if not visible:
		return
	visible = false
	mode = "list"
	entry_species = ""
	Game.menu_open = false
	var p: = Game.get_player()
	if p and not Game.cutscene:
		p.controls_enabled = true
	UiKit.sfx("menu_close")




func back() -> bool:
	if mode == "entry":
		mode = "list"
		Audio.ui("sfx/ui/cancel")
		_update_detail()
		_update_hints()
		return true
	if _search_query != "":
		_clear_search()
		return true
	close()
	return false


func _input(e: InputEvent) -> void :
	if not visible or not is_visible_in_tree() or _search == null:
		return
	if not _search.is_editing():
		return

	if e.is_action_pressed("pk_back"):
		_search.release()
		_clear_search()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("pk_down"):
		_search.release()
		if mode == "entry":
			step_entry(1)
		else:
			step(1)
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("pk_up"):
		_search.release()
		if mode == "entry":
			step_entry(-1)
		else:
			step(-1)
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("pk_ok"):
		_search.release()
		confirm()
		get_viewport().set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void :
	if not visible or not is_visible_in_tree() or Engine.get_process_frames() == _armed_frame:
		return
	var handled: = true
	if mode == "entry":
		if e.is_action_pressed("pk_back"):
			back()
		elif e.is_action_pressed("pk_up"):
			step_entry(-1)
		elif e.is_action_pressed("pk_down"):
			step_entry(1)
		elif e.is_action_pressed("pk_alt") or e.is_action_pressed("pk_ok"):
			_play_cry()
		else:
			handled = false
	else:
		if e.is_action_pressed("pk_up"):
			step(-1)
		elif e.is_action_pressed("pk_down"):
			step(1)
		elif e.is_action_pressed("pk_ok"):
			confirm()
		elif e.is_action_pressed("pk_back"):
			back()
		elif e.is_action_pressed("pk_prev"):
			_cycle_status(-1)
		elif e.is_action_pressed("pk_next"):
			_cycle_status(1)
		elif e.is_action_pressed("pk_left"):
			_cycle_type(-1)
		elif e.is_action_pressed("pk_right"):
			_cycle_type(1)
		elif e.is_action_pressed("pk_alt"):
			_play_cry()
		else:
			handled = false
	if handled:
		get_viewport().set_input_as_handled()





func refresh_list() -> void :
	_rebuild_entries()
	_apply_filter()
	_rebuild_rows()
	_fix_selection()
	_update_counts()
	_update_filter_states()
	_ensure_visible()
	queue_redraw()
	_update_detail()
	_update_hints()


func _rebuild_entries() -> void :
	var names: = {}
	for k in Game.state.dex_seen:
		names[k] = true
	for k in Game.state.dex_caught:
		names[k] = true
	var by_no: = {}
	var highest: = 0
	for k in names:
		var sp: = Dex.species(String(k))
		if sp.is_empty():
			continue
		var n: = int(sp.get("dex_no", 0))
		if n <= 0:
			continue
		by_no[n] = String(k)
		highest = maxi(highest, n)
	entries = []
	for n in range(1, highest + 1):
		var species: = String(by_no.get(n, ""))
		var caught: = species != "" and Game.state.dex_caught.has(species)
		entries.append({"no": n, "species": species, "caught": caught, "seen": species != ""})


func _apply_filter() -> void :
	_visible.clear()
	var q: = _search_query.to_lower()
	var typed: = _type_filter != "ALL"
	for i in entries.size():
		var e: Dictionary = entries[i]
		var species: = String(e.species)
		var caught: = bool(e.caught)
		var seen: = species != ""
		if _status_filter != "ALL":
			var st: = "CAUGHT" if caught else ("SEEN" if seen else "UNSEEN")
			if st != _status_filter:
				continue
		if q != "":
			var num: = "%03d" % int(e.no)
			if seen:
				if not species.to_lower().contains(q) and not num.contains(q):
					continue
			elif not num.contains(q):
				continue
		if typed:

			if not caught or not (Dex.species(species).get("types", []) as Array).has(_type_filter.to_lower()):
				continue
		_visible.append(i)


func _rebuild_rows() -> void :
	if _list_clip == null:
		return
	for r in _rows:
		r.queue_free()
	_rows.clear()
	for vi in _visible.size():
		var row: = Row.new(self)
		row.entry = {"index": _visible[vi], "no": int(entries[_visible[vi]].no), 
			"species": String(entries[_visible[vi]].species), 
			"caught": bool(entries[_visible[vi]].caught)}
		_list_clip.add_child(row)
		_rows.append(row)
	_empty.visible = _visible.is_empty()
	_layout_rows()
	_update_focus()


func _layout_rows() -> void :
	for i in _rows.size():
		_rows[i].position = Vector2(0, 4.0 + i * (ROW_H + ROW_GAP) - _scroll)



func _fix_selection() -> void :
	if entries.is_empty():
		selected = -1
		return
	if selected >= 0 and selected < entries.size() and String(entries[selected].species) != ""\
	and _visible.has(selected):
		return
	for i in _visible:
		if String(entries[i].species) != "":
			selected = i
			return

	if selected >= 0 and selected < entries.size() and String(entries[selected].species) != "":
		return
	selected = -1
	for i in entries.size():
		if String(entries[i].species) != "":
			selected = i
			return


func _ensure_visible() -> void :
	var pos: = _visible.find(selected)
	if pos < 0:
		return
	var top: = 4.0 + pos * (ROW_H + ROW_GAP)
	var bottom: = top + ROW_H
	var view: = LIST_CLIP.size.y
	if top < _scroll + 4.0:
		_scroll = maxf(0.0, top - 4.0)
	elif bottom > _scroll + view - 4.0:
		_scroll = bottom - view + 4.0
	_layout_rows()


func _update_focus() -> void :
	var pos: = _visible.find(selected)
	for i in _rows.size():
		_rows[i].focused = i == pos
		_rows[i].queue_redraw()


func _update_counts() -> void :
	count_caught = 0
	count_seen = 0
	count_unseen = 0
	for e in entries:
		if String(e.species) == "":
			count_unseen += 1
		elif bool(e.caught):
			count_caught += 1
		else:
			count_seen += 1


func _update_filter_states() -> void :
	for i in _status_pills.size():
		_status_pills[i].active = STATUS_ORDER[i] == _status_filter
	_ensure_type_window()
	for i in _type_pills.size():
		_type_pills[i].active = TYPES[i] == _type_filter
	_layout_filters()


func set_status_filter(name: String) -> void :
	if not STATUS_ORDER.has(name):
		return
	_status_filter = name
	_update_filter_states()
	Audio.ui("sfx/ui/cursor")
	refresh_list()


func set_type_filter(name: String) -> void :
	if not TYPES.has(name):
		return
	_type_filter = name
	_update_filter_states()
	Audio.ui("sfx/ui/cursor")
	refresh_list()


func _cycle_status(d: int) -> void :
	var i: = STATUS_ORDER.find(_status_filter)
	set_status_filter(STATUS_ORDER[wrapi(i + d, 0, STATUS_ORDER.size())])


func _cycle_type(d: int) -> void :
	var i: = TYPES.find(_type_filter)
	set_type_filter(TYPES[wrapi(i + d, 0, TYPES.size())])


func _on_search_changed(t: String) -> void :
	_search_query = t.strip_edges()
	refresh_list()


func _clear_search() -> void :
	if _search == null:
		return
	_search.set_text("")
	_search.release()
	_search_query = ""
	Audio.ui("sfx/ui/cancel")
	refresh_list()



func step(d: int) -> void :
	if _visible.is_empty() or selected < 0:
		return
	var pos: = _visible.find(selected)
	if pos < 0:
		return
	for _n in _visible.size():
		pos = wrapi(pos + d, 0, _visible.size())
		var i: = _visible[pos]
		if String(entries[i].species) == "":
			continue
		selected = i
		_sync_entry()
		Audio.ui("sfx/ui/cursor")
		_ensure_visible()
		_update_focus()
		_update_detail()
		return



func step_entry(d: int) -> void :
	if _visible.is_empty():
		return
	step(d)


func _sync_entry() -> void :
	entry_species = String(entries[selected].species) if selected >= 0 and selected < entries.size() else ""


func confirm() -> void :
	if selected < 0 or selected >= entries.size():
		return
	var row: Dictionary = entries[selected]
	if String(row.species) == "":
		Audio.ui("sfx/ui/error")
		return
	show_entry(String(row.species))


func _index_of(species: String) -> int:
	for i in entries.size():
		if String(entries[i].species) == species:
			return i
	return -1


func _is_visible(i: int) -> bool:
	return _visible.has(i)


func _on_row_tap(entry: Dictionary) -> void :
	var idx: = int(entry.get("index", -1))
	if idx < 0 or idx >= entries.size():
		return
	if String(entries[idx].species) == "":
		Audio.ui("sfx/ui/error")
		return
	if idx == selected:
		confirm()
		return
	selected = idx
	_sync_entry()
	Audio.ui("sfx/ui/cursor")
	_update_focus()
	_update_detail()


func _jump_to(species: String) -> void :
	var i: = _index_of(species)
	if i < 0:
		return
	if not _is_visible(i):
		_status_filter = "ALL"
		_type_filter = "ALL"
		_update_filter_states()
		_apply_filter()
		_rebuild_rows()
	selected = i
	_sync_entry()
	mode = "entry"
	Audio.ui("sfx/ui/confirm")
	ensure_visible_now()
	_update_focus()
	_update_detail()
	_update_hints()



func ensure_visible_now() -> void :
	_ensure_visible()




func show_entry(species: String) -> void :
	var i: = _index_of(species)
	if i < 0:
		return
	if not _is_visible(i):
		_status_filter = "ALL"
		_type_filter = "ALL"
		_update_filter_states()
		_apply_filter()
		_rebuild_rows()
	selected = i
	mode = "entry"
	entry_species = species
	Audio.ui("sfx/ui/confirm")
	ensure_visible_now()
	_update_focus()
	_update_detail()
	_update_hints()


func _current_entry() -> Dictionary:
	if selected < 0 or selected >= entries.size():
		return {}
	return entries[selected]


func _is_seen(species: String) -> bool:
	return Game.state.dex_seen.has(species) or Game.state.dex_caught.has(species)


func evo_label(species: String) -> String:
	if species == "" or _is_seen(species):
		return species if species != "" else "???"
	return "???"


func _update_detail() -> void :
	if _name == null:
		return
	var e: = _current_entry()
	_entry_no = int(e.get("no", 0))
	var species: = String(e.get("species", ""))
	entry_species = species
	var seen: = species != ""
	var caught: = bool(e.get("caught", false))
	var sp: = Dex.species(species) if seen else {}

	_no_badge.text = "#%03d" % _entry_no
	_name.text = species.to_upper() if seen else "???"
	_category.text = String(sp.get("category", "")).to_upper() if seen else "UNREGISTERED"
	_status.kind = "caught" if caught else ("seen" if seen else "unseen")
	_status.label = "CAUGHT" if caught else ("SEEN ONLY" if seen else "UNSEEN")
	_status.size = _status.custom_minimum_size
	_status.position = Vector2(minf(936.0, 1030.0 - _status.size.x - 8.0), 168)


	_art.tex = PokemonSprites.front(species) if seen else null
	_art.tint = PokemonSprites.tint(species) if caught else Color(0.42, 0.46, 0.52)
	_art.queue_redraw()


	for c in _types.get_children():
		_types.remove_child(c)
		c.queue_free()
	if caught:
		for t in sp.get("types", []):
			var b: = PkBadge.new()
			b.kind = &"type"
			b.compact = true
			b.text = String(t).to_upper()
			b.color = Dex.type_color(String(t))
			_types.add_child(b)
	elif not seen:
		var b2: = PkBadge.new()
		b2.kind = &"type"
		b2.compact = true
		b2.text = "???"
		b2.color = UiKit.SLATE_300
		_types.add_child(b2)

	_htwt.ht = "%.1f m" % float(sp.get("height_m", 0.0)) if seen else "---"
	_htwt.wt = "%.1f kg" % float(sp.get("weight_kg", 0.0)) if seen else "---"
	_htwt.queue_redraw()


	if caught:
		_bio_tag.text = "CODEX BIOLOGY ENTRY"
		_bio_tag.add_theme_color_override("font_color", UiKit.SLATE_500)
		_flavor.text = String(sp.get("flavor", ""))
		_flavor.add_theme_color_override("font_color", UiKit.SLATE_700)
	elif seen:
		_bio_tag.text = "MISSING BIOLOGY DATA"
		_bio_tag.add_theme_color_override("font_color", UiKit.AMBER)
		_flavor.text = "DATA UNKNOWN — catch this creature in battle to log its complete biology and flavour entry."
		_flavor.add_theme_color_override("font_color", Color("92400e"))
	else:
		_bio_tag.text = "UNREGISTERED INDEX ENTRY"
		_bio_tag.add_theme_color_override("font_color", Color("9f1239"))
		_flavor.text = "NO REGISTRY DATA — this creature has not been encountered in the wild yet. Explore new habitats to expand the index."
		_flavor.add_theme_color_override("font_color", UiKit.SLATE_500)
	var areas: = area_names(species) if seen else []
	_area.text = "AREA:  " + ("  ·  ".join(areas) if not areas.is_empty() else "Unknown")

	_stats.set_data(sp.get("base", {}) if seen else {}, caught)

	if seen:
		_evo.chain = evolution_chain(species)
		_evo.current = species
	else:
		_evo.chain = []
		_evo.current = ""
	_evo.queue_redraw()


	var slot: = cry_slot(species) if seen else ""
	_cry.visible = slot != ""
	_cry.enabled = caught
	_cry.active = caught
	_cry.text = "PLAY CRY [Z]" if caught else "STATIC CRY [Z]"
	_cry.size = Vector2(157, 26)
	_cry.position = Vector2(1030, 168)

	var label: = "%d / %d" % [_visible.size(), entries.size()]
	if _count_badge.text != label:
		_count_badge.text = label
	_update_hints()





static func area_names(species: String) -> Array:
	if not _areas_loaded:
		_load_areas()
	return _areas.get(species, [])


static func _load_areas() -> void :
	_areas_loaded = true
	var dir: = DirAccess.open(ENCOUNTER_DIR)
	if dir == null:
		return
	for f in dir.get_files():
		if not f.ends_with(".json"):
			continue
		var data = JSON.parse_string(FileAccess.get_file_as_string(ENCOUNTER_DIR + "/" + f))
		if not (data is Dictionary):
			continue
		var area: = String(data.get("area", f.get_basename()))
		for e in data.get("entries", []):
			var s: = String(e.get("species", ""))
			if s == "":
				continue
			if not _areas.has(s):
				_areas[s] = []
			if not _areas[s].has(area):
				_areas[s].append(area)



static func cry_slot(species: String) -> String:
	var base: = "res://assets/audio/cries/" + species.to_lower()
	for ext in ["ogg", "mp3", "wav"]:
		var p: = "%s.%s" % [base, ext]
		if ResourceLoader.exists(p) or FileAccess.file_exists(p):
			return "cries/" + species.to_lower()
	return ""



static func evolution_chain(species: String) -> Array:
	if not _parents_loaded:
		_load_parents()
	var chain: Array = [species]
	var cur: = species
	var guard: = 0
	while _parents.has(cur) and guard < 8:
		cur = String(_parents[cur])
		chain.push_front(cur)
		guard += 1
	cur = species
	guard = 0
	while guard < 8:
		var branches: = Dex.evolutions(cur)
		if branches.size() != 1:
			break
		cur = String(branches[0].get("into", ""))
		chain.append(cur)
		guard += 1
	return chain


static func _load_parents() -> void :
	_parents_loaded = true
	for name in Dex.all_species():
		for evo in Dex.evolutions(String(name)):
			if evo.has("into"):
				_parents[String(evo["into"])] = String(name)


func _play_cry() -> void :
	var species: = String(_current_entry().get("species", ""))
	if species == "" or not bool(_current_entry().get("caught", false)):
		return
	if cry_slot(species) == "":
		return
	Audio.cry(species)




func _update_hints() -> void :
	if _hints == null:
		return
	if mode == "entry":
		var h: Array = [[["pk_up", "pk_down"], "Browse"]]
		var species: = String(_current_entry().get("species", ""))
		if species != "" and bool(_current_entry().get("caught", false)) and cry_slot(species) != "":
			h.append(["pk_alt", "Cry"])
		h.append(["pk_back", "Back"])
		_hints.set_hints(h)
	else:
		_hints.set_hints([[["pk_up", "pk_down"], "Move"], ["pk_ok", "Open"], 
			[["pk_prev", "pk_next"], "Status"], [["pk_left", "pk_right"], "Type"], 
			["pk_back", "Close"]])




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
	draw_string(f, Vector2(126.0, base), "CREATURE CODEX", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 
		UiKit.SLATE_100)

	UiKit.skew_rect(self, COUNTERS, UiKit.SLATE_800, UiKit.SLATE_700)
	var cx: = COUNTERS.position.x + 4.0
	cx = _counter(cx, "CAUGHT %d" % count_caught, Color("34d399"), true)
	cx = _counter(cx, "SEEN %d" % count_seen, Color("fbbf24"), false)
	_counter(cx, "UNSEEN %d" % count_unseen, Color("fb7185"), false)


	draw_rect(Rect2(66, HEADER_BOTTOM, 1148, FILTER_H), UiKit.SLATE_900)
	draw_rect(Rect2(66, HEADER_BOTTOM + FILTER_H - 1, 1148, 1), UiKit.SLATE_800)


	draw_rect(Rect2(66, FOOTER_TOP, 1148, FOOTER_H), UiKit.SLATE_900)
	draw_rect(Rect2(66, FOOTER_TOP, 1148, 2), UiKit.SLATE_700)


	_card(LEFT)
	_card(RIGHT)
	draw_line(Vector2(90, 180), Vector2(530, 180), UiKit.SLATE_200, 1)
	draw_line(Vector2(90, 600), Vector2(530, 600), UiKit.SLATE_200, 1)
	draw_line(Vector2(DETAIL_HEAD.position.x, 214), Vector2(DETAIL_HEAD.end.x, 214), 
		UiKit.SLATE_200, 1)

	_card(BIO, Color("f8fafc"), UiKit.SLATE_300, 12)


	var rim: = UiKit.pill(Color.TRANSPARENT, UiKit.SLATE_700, 16)
	rim.set_border_width_all(2)
	draw_style_box(rim, FRAME)


func _counter(x: float, text: String, col: Color, first: bool) -> float:
	if not first:
		draw_string(UiKit.header_font(), Vector2(x, 72), "|", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 
			UiKit.SLATE_500)
		x += 6.0
	draw_string(UiKit.header_font(), Vector2(x, 72), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, col)
	return x + UiKit.header_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 7.0


func _card(r: Rect2, fill: = Color.WHITE, border: = UiKit.SLATE_300, radius: = 12) -> void :
	var sb: = UiKit.pill(fill, border, radius)
	draw_style_box(sb, r)
