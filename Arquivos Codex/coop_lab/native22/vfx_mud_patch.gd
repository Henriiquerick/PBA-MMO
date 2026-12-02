extends Node3D



const Arena: = preload("res://scripts/battle_arena.gd")
const TEX: = 96
const GROW: = 0.8
const FADE: = 1.0

var radius: = 6.0
var life: = 10.0
var _age: = 0.0
var _node: Node
var _mat: StandardMaterial3D
var _decal: Decal


static func texture() -> ImageTexture:
	var img: = Image.create(TEX, TEX, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var noise: = FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.07
	for y in TEX:
		for x in TEX:
			var u: = (x + 0.5) / TEX * 2.0 - 1.0
			var v: = (y + 0.5) / TEX * 2.0 - 1.0
			var d: = sqrt(u * u + v * v)
			var n: = noise.get_noise_2d(x, y) * 0.28
			var edge: = 0.92 - d + n
			if edge <= 0.0:
				continue
			var col: = Color("5a3d22")
			if edge < 0.09:
				col = Color("3d2916")
			elif noise.get_noise_2d(x * 2.3 + 40.0, y * 2.3) > 0.32:
				col = Color("7a5a36")
			elif noise.get_noise_2d(x * 3.1, y * 3.1 + 90.0) > 0.38:
				col = Color("8d6a40")
			img.set_pixel(x, y, Color(col.r, col.g, col.b, 0.94))
	return ImageTexture.create_from_image(img)


func _ready() -> void :
	var tex: = texture()
	if Arena.uses_quad():
		var pm: = PlaneMesh.new()
		pm.size = Vector2.ONE * radius * 2.0
		var mi: = MeshInstance3D.new()
		mi.mesh = pm
		mi.position = Vector3(0, 0.04, 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mat = StandardMaterial3D.new()
		_mat.albedo_texture = tex
		_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.roughness = 0.35
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat.render_priority = -1
		mi.material_override = _mat
		add_child(mi)
	else:
		_decal = Decal.new()
		_decal.texture_albedo = tex
		_decal.size = Vector3(radius * 2.0, 3.0, radius * 2.0)
		_decal.albedo_mix = 1.0
		_decal.normal_fade = 0.5
		_decal.upper_fade = 0.2
		_decal.lower_fade = 0.2
		add_child(_decal)
	_apply(0.0)


func _process(delta: float) -> void :
	_age += delta
	if _age >= life:
		queue_free()
		return
	_apply(minf(1.0, _age / GROW) * minf(1.0, (life - _age) / FADE))


func _apply(k: float) -> void :
	scale = Vector3(maxf(k, 0.05), 1.0, maxf(k, 0.05))
	if _decal:
		_decal.modulate = Color(1, 1, 1, k)
	elif _mat:
		_mat.albedo_color = Color(1, 1, 1, k)
