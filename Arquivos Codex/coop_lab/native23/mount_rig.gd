extends Node3D







const PokemonSprites: = preload("res://scripts/pokemon_sprites.gd")
const SpriteLook: = preload("res://scripts/sprite_look.gd")
const DATA: = "res://data/mounts.json"
const Water: = preload("res://scripts/world/water.gd")
const DexData: = preload("res://scripts/dex.gd")


static var _data: = {}



static func data() -> Dictionary:
	if _data.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		_data = parsed if parsed is Dictionary else {}
	return _data



static func can_ride(sp: String) -> bool:
	var d: = data()
	return d.has(sp) and d[sp] is Dictionary and d[sp].get("seat") != null\
	and FileAccess.file_exists("res://assets/pokemon/" + PokemonSprites.slug(sp) + "/pmd/anims.json")


var species: = ""

var shiny: = false
var speed: = 0.0

var weight: = 40.0


var air: = false

var mode: = "land"

var surfing: = false
var _px: = 0.05
var _foreground: Sprite3D
var _cuts: Array = []

var _foreground_frames: = {}
var _sprite: Sprite3D

var sprite: Sprite3D:
	get:
		return _sprite
var _idle: = {}
var _walk: = {}
var _air: = {}
var _look: = {}
var _anim: = {}
var _t: = 0.0
var _row: = 0
var _moving: = false
var _seat: Array = []
var _front: Array = []

var _bob: Array = []
var _row_bob: = [false, false, false, false, false, false, false, false]
var _seat_now: = Vector3.ZERO



func setup(sp: String, shiny_look: = false) -> bool:
	var parsed: = data()
	if not can_ride(sp):
		return false
	var d: Dictionary = parsed[sp]
	if d.get("seat") == null:
		return false
	species = sp
	shiny = shiny_look
	speed = float(d.get("speed", 0.0))
	air = bool(d.get("air", false))
	mode = String(d.get("mode", "land"))
	weight = float(DexData.species(sp).get("weight_kg", 40.0))
	_seat = d["seat"]
	_front = d["front"]
	_cuts = d.get("foreground", [])
	_foreground_frames = d.get("foreground_frames", {})
	var look: = PokemonSprites.spec(sp, shiny)
	_look = look
	var pmd: Dictionary = look.get("pmd", {})
	_idle = pmd.get("Idle", {})
	_walk = pmd.get("Walk", _idle)


	_air = pmd.get("Fly", pmd.get("Hover", {}))
	_anim = _air if air and not _air.is_empty() else _walk
	_px = float(look.get("pixel_size", 0.05))
	_sprite = Sprite3D.new()
	_sprite.name = "MountBody"
	_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.pixel_size = _px
	_sprite.hframes = int(_anim.get("frames", 1))
	_sprite.vframes = int(_anim.get("dirs", 8))
	_sprite.texture = _anim.texture
	add_child(_sprite)
	SpriteLook.setup(_sprite)
	_foreground = _sprite.duplicate() as Sprite3D
	_foreground.name = "MountForeground"
	_foreground.hframes = 1
	_foreground.vframes = 1
	_foreground.region_enabled = true
	_foreground.position.z = 0.12
	_foreground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_foreground)
	_build_bob()
	return true




func _build_bob() -> void :
	var frames: = int(_anim.get("frames", 1))
	_bob = []
	_row_bob = [false, false, false, false, false, false, false, false]
	var best: = -1
	var best_range: = 0.0
	for i in 8:
		var lo: = 9999.0
		var hi: = -9999.0
		for f in frames:
			var y: = _anchor(_anim, i, f).y
			lo = minf(lo, y)
			hi = maxf(hi, y)
		if hi - lo > 0.5:
			_row_bob[i] = true
		if hi - lo > best_range:
			best_range = hi - lo
			best = i
	for f in frames:
		var v: = 0.0
		if best >= 0:
			var base: = 9999.0
			for g in frames:
				base = minf(base, _anchor(_anim, best, g).y)
			v = _anchor(_anim, best, f).y - base
		_bob.append(v)


func _anchor(a: Dictionary, row: int, f: int) -> Vector2:
	var rows: Array = a.get("anchor", [])
	if rows.is_empty():
		return Vector2(float(a.get("w", 32)) / 2.0, float(a.get("h", 32)))
	var pts: Array = rows[clampi(row, 0, rows.size() - 1)]
	var p: Array = pts[clampi(f, 0, pts.size() - 1)]
	return Vector2(float(p[0]), float(p[1]))


func _frame_at(a: Dictionary, t: float) -> int:
	var durs: Array = a.get("durations", [1.0])
	var total: = 0.0
	for d in durs:
		total += float(d)
	if total <= 0.0:
		return 0
	var x: = fposmod(t, total)
	var acc: = 0.0
	for i in durs.size():
		acc += float(durs[i])
		if x < acc:
			return i
	return durs.size() - 1



func tick(delta: float, dir: Vector3, moving: bool) -> void :
	if species == "" or _sprite == null:
		return
	var want: Dictionary = _walk if moving and not surfing else _idle
	if air and not _air.is_empty():
		want = _air
	if want.get("texture") != _anim.get("texture"):
		_anim = want
		_sprite.texture = _anim.texture
		_sprite.hframes = int(_anim.get("frames", 1))
		_sprite.vframes = int(_anim.get("dirs", 8))
		_build_bob()
	if (moving or air) and not surfing:
		_t += delta
	else:
		_t = 0.0
	_moving = moving
	var d2: = Vector2(dir.x, dir.z)
	if d2.length() > 0.1:
		_row = posmod(int(round(atan2(d2.x, d2.y) / (PI / 4.0))), 8) % int(_anim.get("dirs", 8))
	var f: = _frame_at(_anim, _t)
	var w: = int(_anim.get("w", 32))
	var h: = int(_anim.get("h", 32))
	_sprite.frame = _row * int(_anim.get("frames", 1)) + f
	var a: = _anchor(_anim, _row, f)
	_sprite.offset = Vector2(w / 2.0 - a.x, a.y - h / 2.0)
	if surfing:


		_sprite.offset.y -= sink() / _px

	_update_foreground(a, w, h, f)

	var off: Array = _seat[_row]


	var base_a: = _anchor(_anim, _row, 0)
	var bob: = 0.0
	if air and not _air.is_empty():

		bob = a.y - _anchor(_air, _row, 0).y
	elif moving and not surfing:
		bob = (a.y - base_a.y) if _row_bob[_row] else float(_bob[clampi(f, 0, _bob.size() - 1)])
	var z: = 0.06 if bool(_front[_row]) else -0.06
	_seat_now = Vector3(float(off[0]) * _px, (float(off[1]) + bob) * _px, z)



func sink() -> float:


	if not surfing:
		return 0.0


	var frac: = Water.SWIM_SINK
	var per: = float(DexData.species(species).get("swim_sink", -1.0))
	if per >= 0.0:
		frac = per
	return frac * float(_look.get("visible_m", 1.0))



func seat() -> Vector3:
	return _seat_now



func facing_row() -> int:
	return _row



func look_height() -> float:
	return float(_look.get("visible_m", 1.0))


func water_contact() -> bool:
	return surfing and not air





func _update_foreground(anchor: Vector2, w: int, h: int, frame_index: int) -> void :
	_foreground.visible = not _cuts.is_empty() and _cuts[_row] != null
	if not _foreground.visible:
		return
	var cut: = clampi(int(round(anchor.y - float(_cuts[_row]))), 0, h - 1)
	var region: = Rect2(0, cut, w, h - cut)

	var rows: Array = _foreground_frames.get(String(_anim.texture.resource_path.get_file()), [])
	if not rows.is_empty() and rows[_row] != null:
		var r: Array = rows[_row][frame_index]
		region = Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
	_foreground.texture = _sprite.texture
	_foreground.region_rect = Rect2(Vector2(frame_index * w, _row * h) + region.position, region.size)
	var center: = region.get_center()
	_foreground.offset = _sprite.offset + Vector2(center.x - w / 2.0, h / 2.0 - center.y)
	_foreground.modulate = _sprite.modulate
