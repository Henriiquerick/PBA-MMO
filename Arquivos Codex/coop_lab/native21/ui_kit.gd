class_name UiKit
extends RefCounted













const SLATE_950: = Color("090d16")
const SLATE_900: = Color("0f172a")
const SLATE_800: = Color("1e293b")
const SLATE_700: = Color("334155")
const SLATE_500: = Color("64748b")
const SLATE_300: = Color("cbd5e1")
const SLATE_200: = Color("e2e8f0")
const SLATE_100: = Color("f1f5f9")


const PAPER: = SLATE_100
const INK: = SLATE_900
const RIM: = SLATE_300
const SHADOW_TXT: = SLATE_300


const RED: = Color("dc2626")
const RED_SOFT: = Color("fef2f2")
const GREEN: = Color("059669")
const BLUE: = Color("3870c8")
const AMBER: = Color("f59e0b")
const PP_BLUE: = Color("58a0e8")
const DIM: = Color("94a3b8")
const WHITE: = Color("ffffff")

const SIZE_TITLE: = 64
const SIZE_HEADER: = 28
const SIZE_BODY: = 24
const SIZE_SMALL: = 18

const SIZE_PIXEL: = 16

const HEADER_FONT_PATH: = "res://assets/fonts/ChakraPetch-Bold.ttf"
const BODY_FONT_PATH: = "res://assets/fonts/ChakraPetch-Medium.ttf"
const PIXEL_FONT_PATH: = "res://assets/fonts/PressStart2P-Regular.ttf"
const SMALL_FONT_PATH: = "res://assets/fonts/Inter.ttf"

const TITLE_FONT_PATH: = HEADER_FONT_PATH


const SKEW_DEG: = -12.0


static func setup_input() -> void :
	Controls.setup_menus()

static var _theme: Theme
static var _fonts: = {}
static var _version: = "red"


static var _listeners: Array[Dictionary] = []
static var _palettes: = {}




static func _p() -> Dictionary:
	if _palettes.is_empty():
		_palettes = {
			"red": {
				"primary": Color("dc2626"), 
				"dark": Color("991b1b"), 
				"light": Color("fef2f2"), 
				"border": Color("ef4444"), 
				"glow": Color(239 / 255.0, 68 / 255.0, 68 / 255.0, 0.4), 
				"highlight": Color("fff5f5"), 
				"header_end": Color("450a0a"), 
			}, 
			"green": {
				"primary": Color("059669"), 
				"dark": Color("064e3b"), 
				"light": Color("ecfdf5"), 
				"border": Color("10b981"), 
				"glow": Color(16 / 255.0, 185 / 255.0, 129 / 255.0, 0.4), 
				"highlight": Color("f0fdf4"), 
				"header_end": Color("064e3b"), 
			}, 
		}
	return _palettes[_version]


static func version() -> String:
	return _version



static func set_version(v: String) -> void :
	var n: = "green" if v == "green" else "red"
	if n == _version:
		return
	_version = n
	for e in _listeners.duplicate():
		var o: = instance_from_id(int(e["id"]))
		if o != null:
			o.call(StringName(e["method"]))




static func connect_version(c: Callable) -> void :
	var o: = c.get_object()
	if o == null:
		push_warning("[ui] connect_version needs an object method")
		return
	var e: = {"id": o.get_instance_id(), "method": String(c.get_method())}
	if not _listeners.has(e):
		_listeners.append(e)


static func disconnect_version(c: Callable) -> void :
	var o: = c.get_object()
	if o == null:
		return
	_listeners.erase({"id": o.get_instance_id(), "method": String(c.get_method())})


static func accent() -> Color:
	return _p()["primary"]


static func accent_dark() -> Color:
	return _p()["dark"]


static func accent_light() -> Color:
	return _p()["light"]


static func accent_border() -> Color:
	return _p()["border"]


static func accent_glow() -> Color:
	return _p()["glow"]


static func card_highlight() -> Color:
	return _p()["highlight"]


static func header_end() -> Color:
	return _p()["header_end"]



static func header_font() -> Font:
	return _font(HEADER_FONT_PATH, 700)


static func title_font() -> Font:
	return header_font()


static func body_font() -> Font:
	return _font(BODY_FONT_PATH, 500)



static func pixel_font() -> Font:
	return _font(PIXEL_FONT_PATH, 400)



static func small_font() -> Font:
	return _font(SMALL_FONT_PATH, 500)


static func _font(p: String, weight: int) -> Font:
	var key: = "%s:%d" % [p, weight]
	if _fonts.has(key):
		return _fonts[key]
	var f: Font = ThemeDB.fallback_font
	var base: = load(p) as FontFile if ResourceLoader.exists(p) else null
	if base:
		var fv: = FontVariation.new()
		fv.base_font = base
		fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		f = fv
	else:
		push_warning("[ui] font missing: %s (using the fallback font)" % p)
	_fonts[key] = f
	return f






static func skew_polygon(r: Rect2, deg: = SKEW_DEG) -> PackedVector2Array:
	var s: = tan(deg_to_rad(deg))
	var h: = r.size.y
	var dx: = h * s
	var p: = r.position
	return PackedVector2Array([
		p, 
		p + Vector2(r.size.x, 0), 
		p + Vector2(r.size.x + dx, h), 
		p + Vector2(dx, h), 
	])



static func skew_rect(ci: CanvasItem, r: Rect2, fill: Color, border: = Color.TRANSPARENT, deg: = SKEW_DEG) -> void :
	var poly: = skew_polygon(r, deg)
	ci.draw_colored_polygon(poly, fill)
	if border.a > 0.0:
		var loop: = poly.duplicate()
		loop.append(poly[0])
		ci.draw_polyline(loop, border, 2.0, true)



static func skew_dx(h: float, deg: = SKEW_DEG) -> float:
	return absf(h * tan(deg_to_rad(deg)))



static func unskew_origin(centre: Vector2, deg: = SKEW_DEG) -> Vector2:


	return centre




static func window_box() -> StyleBoxFlat:
	var sb: = StyleBoxFlat.new()
	sb.bg_color = PAPER
	sb.border_color = RIM
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(16)
	sb.shadow_color = Color(0, 0, 0, 0.28)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 4)
	sb.set_content_margin_all(14)
	sb.anti_aliasing = true
	return sb



static func header_box() -> StyleBoxFlat:
	var sb: = StyleBoxFlat.new()
	sb.bg_color = SLATE_900
	sb.border_color = SLATE_700
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(0)
	sb.anti_aliasing = true
	return sb



static func glass(alpha: = 0.35, radius: = 14) -> StyleBoxFlat:
	var sb: = StyleBoxFlat.new()
	sb.bg_color = Color(SLATE_900, alpha)
	sb.border_color = Color(SLATE_100, 0.08)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.anti_aliasing = true
	return sb



static func hp_color(ratio: float) -> Color:
	if ratio > 0.5:
		return GREEN
	if ratio > 0.2:
		return AMBER
	return RED



static func draw_ring(ci: CanvasItem, center: Vector2, r: float, width: float, ratio: float, col: Color, bg: Color) -> void :
	ci.draw_arc(center, r, 0.0, TAU, 64, bg, width, true)
	var f: = clampf(ratio, 0.0, 1.0)
	if f <= 0.0:
		return
	var a0: = - PI * 0.5
	var a1: = a0 + TAU * f
	ci.draw_arc(center, r, a0, a1, maxi(8, int(64 * f)), col, width, true)

	ci.draw_circle(center + Vector2(cos(a0), sin(a0)) * r, width * 0.5, col)
	ci.draw_circle(center + Vector2(cos(a1), sin(a1)) * r, width * 0.5, col)



static func pill(bg: Color, border: Color, radius: float) -> StyleBoxFlat:
	var sb: = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1 if border.a > 0.0 else 0)
	sb.set_corner_radius_all(int(radius))
	sb.anti_aliasing = true
	return sb



static func button_box(bg: Color, border: Color) -> StyleBoxFlat:
	var sb: = pill(bg, border, 12)
	sb.set_content_margin_all(10)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	return sb


static func theme() -> Theme:
	if _theme:
		return _theme
	var t: = Theme.new()
	t.default_font = body_font()
	t.default_font_size = SIZE_BODY
	t.set_color("font_color", "Label", INK)
	t.set_color("font_shadow_color", "Label", Color.TRANSPARENT)
	t.set_constant("shadow_offset_x", "Label", 0)
	t.set_constant("shadow_offset_y", "Label", 0)
	t.set_stylebox("panel", "PanelContainer", window_box())


	t.set_stylebox("normal", "Button", button_box(PAPER, RIM))
	t.set_stylebox("hover", "Button", button_box(SLATE_200, RIM))
	t.set_stylebox("pressed", "Button", button_box(accent_dark(), accent_border()))
	t.set_stylebox("focus", "Button", button_box(accent(), accent_border()))
	t.set_stylebox("disabled", "Button", button_box(SLATE_200, Color.TRANSPARENT))
	for st in ["font_color", "font_hover_color", "font_focus_color"]:
		t.set_color(st, "Button", INK)
	t.set_color("font_pressed_color", "Button", WHITE)
	t.set_color("font_disabled_color", "Button", DIM)
	t.set_font("font", "Button", header_font())
	t.set_font_size("font_size", "Button", SIZE_BODY - 2)

	t.set_type_variation("HeaderLabel", "Label")
	t.set_font("font", "HeaderLabel", header_font())
	t.set_font_size("font_size", "HeaderLabel", SIZE_HEADER)
	t.set_type_variation("TitleLabel", "Label")
	t.set_font("font", "TitleLabel", header_font())
	t.set_font_size("font_size", "TitleLabel", SIZE_TITLE)
	t.set_color("font_color", "TitleLabel", PAPER)
	t.set_color("font_outline_color", "TitleLabel", INK)
	t.set_constant("outline_size", "TitleLabel", 8)
	t.set_color("font_shadow_color", "TitleLabel", Color(0, 0, 0, 0.35))
	t.set_type_variation("SmallLabel", "Label")
	t.set_font("font", "SmallLabel", small_font())
	t.set_font_size("font_size", "SmallLabel", SIZE_SMALL)
	t.set_color("font_shadow_color", "SmallLabel", Color.TRANSPARENT)
	t.set_type_variation("PixelLabel", "Label")
	t.set_font("font", "PixelLabel", pixel_font())
	t.set_font_size("font_size", "PixelLabel", SIZE_PIXEL)
	t.set_color("font_color", "PixelLabel", WHITE)
	_theme = t
	return t



static func pop_in(c: Control, secs: = 0.12) -> void :
	c.visible = true
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2(0.96, 0.96)
	c.modulate.a = 0.0
	var tw: = c.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2.ONE, secs)
	tw.tween_property(c, "modulate:a", 1.0, secs)



static func pop_out(c: Control, secs: = 0.1) -> void :
	c.pivot_offset = c.size * 0.5
	var tw: = c.create_tween().set_parallel()
	tw.tween_property(c, "scale", Vector2(0.96, 0.96), secs)
	tw.tween_property(c, "modulate:a", 0.0, secs)
	await tw.finished
	c.visible = false
	c.scale = Vector2.ONE
	c.modulate.a = 1.0



static func sfx(name: String) -> void :
	Audio.ui("sfx/ui/" + name)
