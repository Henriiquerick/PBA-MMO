extends Node



const FxPopups: = preload("res://scripts/ui/fx_popups.gd")
const Props: = preload("res://scripts/world/props.gd")
const AsyncAssets: = preload("res://scripts/async_assets.gd")
const WindupDust: = preload("res://scripts/vfx_windup_dust.gd")
const LegendaryAuraFx: = preload("res://scripts/world/legendary_aura.gd")
const Flipbook: = preload("res://scripts/vfx_flipbook.gd")
const SpriteOutlines: = preload("res://scripts/sprite_outlines.gd")
const PmdFx: = preload("res://scripts/vfx_pmd.gd")
const VfxBeam: = preload("res://scripts/vfx_beam.gd")
const DragonRage: = preload("res://scripts/vfx_dragon_rage.gd")
const FireBlast: = preload("res://scripts/vfx_fire_blast.gd")
const Twister: = preload("res://scripts/vfx_twister.gd")
const DragonBreath: = preload("res://scripts/vfx_dragon_breath.gd")
const HeatWave: = preload("res://scripts/vfx_heat_wave.gd")
const StreamSweep: = preload("res://scripts/vfx_stream_sweep.gd")
const LeerRays: = preload("res://scripts/vfx_leer.gd")
const DefenseBuffFx: = preload("res://scripts/vfx_defense_buff.gd")
const VfxEvade: = preload("res://scripts/vfx_evade.gd")
const StatDownArrows: = preload("res://scripts/vfx_stat_down.gd")
const StatusFx: = preload("res://scripts/vfx_status.gd")
const DisableFx: = preload("res://scripts/vfx_disable.gd")
const LightFx: = preload("res://scripts/vfx_light.gd")
const Dex: = preload("res://scripts/dex.gd")
const MovesData: = preload("res://scripts/moves.gd")
var _fx: CanvasLayer
var _light_fx: Node
var _warm_root: Node3D
var _warm_index: = 0
static var _warm_textures: = {}
static var _warm_resources: = {}





func light_fx() -> Node:
	if not is_instance_valid(_light_fx):
		_light_fx = LightFx.new()
		add_child(_light_fx)
	return _light_fx



func cast_light(at, opts: = {}) -> int:
	return light_fx().cast_light(at, opts)


func move_light(h: int, at) -> void :
	light_fx().move_light(h, at)


func set_light_energy(h: int, e: float) -> void :
	light_fx().set_light_energy(h, e)


func release_light(h: int, fade: = 0.1) -> void :
	light_fx().release_light(h, fade)


func line_light(a: Vector3, b: Vector3, count: int, opts: = {}) -> Array:
	return light_fx().line_light(a, b, count, opts)


func root() -> Node:


	if is_instance_valid(_warm_root):
		return _warm_root
	var cs: = get_tree().current_scene
	return cs if cs != null else get_tree().root







func popup(pos: Vector3, text: String, col: = Color.WHITE, scale: = 1.0, style: = "", n: = 1, 
		owner: = "", ball: = "") -> void :
	if style == "":
		style = _guess_style(text)
	if not is_instance_valid(_fx):
		_fx = FxPopups.new()
		add_child(_fx)
	_fx.spawn(pos, text, col, scale, style, n, owner, ball)


func _guess_style(text: String) -> String:
	if text.begins_with("+") and text.substr(1).is_valid_int():
		return "heal"
	if text.is_valid_int():
		return "damage"
	if text.begins_with("Miss"):
		return "miss"
	return "info"


func shake(amount: float, secs: = 0.0) -> void :
	var cam: = get_tree().get_first_node_in_group("camera_rig")
	if cam and cam.has_method("shake"):
		cam.shake(amount, secs)






func flash_white(body, hold: = 0.1) -> void :
	_wash(body, Color.WHITE, hold, _flash_tweens)


static var _flash_tweens: = {}
static var _red_tweens: = {}


func _wash(body, col: Color, hold: float, tweens: Dictionary) -> void :
	if not is_instance_valid(body) or body.sprite == null or not body.has_method("set_fx_tint"):
		return
	var spr: Sprite3D = body.sprite
	var key: = spr.get_instance_id()
	if tweens.has(key) and is_instance_valid(tweens[key]):
		tweens[key].kill()
	body.set_fx_tint(col)
	var tw: = spr.create_tween()
	tweens[key] = tw
	tw.tween_interval(maxf(hold, 0.001))
	tw.tween_callback( func():
		if is_instance_valid(body):
			body.set_fx_tint(Color(1, 1, 1, 0))
		tweens.erase(key))



func cancel_silhouette(spr: Sprite3D) -> void :
	var key: = spr.get_instance_id()
	if _red_tweens.has(key) and is_instance_valid(_red_tweens[key]):
		_red_tweens[key].kill()
	_red_tweens.erase(key)
	var owner: = spr.get_parent()
	if owner != null and owner.has_method("set_fx_tint"):
		owner.set_fx_tint(Color(1, 1, 1, 0))



func red_silhouette(body, hold: = 0.15, col: = Color(1.0, 0.04, 0.04)) -> void :
	_wash(body, col, hold, _red_tweens)


const SILHOUETTE_CANVAS: = preload("res://shaders/silhouette_canvas.gdshader")
const SPRITE_OVERLAY: = preload("res://shaders/sprite_water_foam.gdshader")
static var _silhouette_canvas_mat: ShaderMaterial




func silhouette_canvas_material() -> ShaderMaterial:
	if _silhouette_canvas_mat == null:
		_silhouette_canvas_mat = ShaderMaterial.new()
		_silhouette_canvas_mat.shader = SILHOUETTE_CANVAS
	return _silhouette_canvas_mat





func silhouette_sprite_material(tex: Texture2D, col: Color, billboard: = 0) -> ShaderMaterial:
	var m: = ShaderMaterial.new()
	m.shader = SPRITE_OVERLAY
	m.set_shader_parameter("source_tex", tex)
	m.set_shader_parameter("billboard_mode", billboard)
	m.set_shader_parameter("foam_amount", 0.0)
	m.set_shader_parameter("tint_color", col)
	return m


static var _radial_tex_ref: ImageTexture


func _radial_tex() -> ImageTexture:
	if _radial_tex_ref == null:
		_radial_tex_ref = ImageTexture.create_from_image(_radial_image())
	return _radial_tex_ref


static func _radial_image() -> Image:
	var n: = 64
	var img: = Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c: = float(n) * 0.5
	for y in n:
		for x in n:
			var d: = Vector2(x - c + 0.5, y - c + 0.5).length() / c
			var a: = clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return img




func ball_open_flash(pos: Vector3, size: = 0.55) -> void :
	var tex: = _radial_tex()
	if tex == null:
		return
	var spr: = Sprite3D.new()
	spr.texture = tex
	spr.shaded = false
	spr.no_depth_test = true
	spr.pixel_size = 0.001
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(1, 1, 0.96)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spr.material_override = m
	spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root().add_child(spr)
	spr.global_position = pos
	spr.scale = Vector3.ONE * 0.25
	var tw: = create_tween().set_parallel(true)
	tw.tween_property(spr, "scale", Vector3.ONE * size, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(spr.queue_free)





func send_out_reveal(body, spawn_scale: = 0.36) -> Tween:
	if not is_instance_valid(body) or body.sprite == null:
		return null
	var spr: Sprite3D = body.sprite
	var wash: bool = body.has_method("set_fx_tint")
	var base: Color = body.base_tint() if body.has_method("base_tint") else Color.WHITE
	var gy: float = body.ground_y() if body.has_method("ground_y") else body.global_position.y
	var gpos: = Vector3(body.global_position.x, gy, body.global_position.z)
	if wash:
		body.set_fx_tint(Color.WHITE)
	spr.scale = Vector3.ONE * spawn_scale
	var tw: = create_tween()
	tw.tween_property(spr, "scale", Vector3.ONE * 1.12, 0.235).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(spr, "scale", Vector3.ONE, 0.09).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	var drain: = create_tween()
	drain.tween_interval(0.14)
	drain.tween_callback( func():
		if not is_instance_valid(spr):
			return
		if wash and is_instance_valid(body):
			body.set_fx_tint(Color(1, 1, 1, 0))
		spr.modulate = Color(2.0, 2.0, 2.0))
	drain.tween_property(spr, "modulate", base, 0.22)
	shockwave(gpos, 0.62, Color(1.0, 0.99, 0.9), 0.05)
	burst(gpos + Vector3(0, 0.14, 0), Color(1, 1, 0.94), 8, 0.3, 2.2, 0.07, 90.0, 
		Vector3.UP, Vector3(0, -2, 0), 0.12)
	return tw



func _glow_add(col: Color) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = col
	m.no_depth_test = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	return m






static var _fx_ready: = false



func glow_disc(col: Color) -> MeshInstance3D:
	_ensure_fx()
	var mi: = MeshInstance3D.new()
	mi.mesh = _mesh_core
	var m: StandardMaterial3D = _mat_glow.duplicate()
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = col
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
static var _mesh_core: QuadMesh
static var _mesh_ray: CylinderMesh
static var _mat_core: StandardMaterial3D
static var _mat_ray: StandardMaterial3D
static var _mat_glow: StandardMaterial3D


func _ensure_fx() -> void :
	if _fx_ready:
		return
	_fx_ready = true
	var q: = QuadMesh.new()
	q.size = Vector2.ONE
	_mesh_core = q
	var cyl: = CylinderMesh.new()
	cyl.top_radius = 0.0
	cyl.bottom_radius = 0.5
	cyl.height = 1.0
	cyl.radial_segments = 5
	_mesh_ray = cyl
	_mat_core = _glow_add(Color(1, 1, 1, 1.0))
	_mat_core.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_mat_core.albedo_texture = _radial_tex()
	_mat_ray = _glow_add(Color(1, 1, 1, 1.0))
	_mat_glow = _glow_add(Color(1, 1, 1, 0.28))
	_mat_glow.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	_mat_glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_mat_glow.albedo_texture = _radial_tex()





func warm_impact() -> void :
	_ensure_fx()
	var at: = Vector3(0, 0.5, 0)
	for n in get_tree().get_nodes_in_group("combatant"):
		var spr: Sprite3D = n.get("sprite")
		if is_instance_valid(n) and spr != null and spr.texture != null:
			at = n.global_position + Vector3(0, 0.5, 0)
	for m: StandardMaterial3D in [_mat_core, _mat_ray, _mat_glow]:
		var dm: StandardMaterial3D = m.duplicate()
		dm.albedo_color.a = 0.0
		var mi: = MeshInstance3D.new()
		mi.mesh = _mesh_ray if m == _mat_ray else _mesh_core
		mi.material_override = dm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root().add_child(mi)
		mi.global_position = at
		get_tree().create_timer(0.1).timeout.connect(mi.queue_free)
	var off: = at + Vector3(0, -9999, 0)
	burst(off, Color.WHITE, 2, 0.05, 1.0, 0.05)
	pmd_fx("hit_neutral", off, Vector3.FORWARD)
	popup(off, "0", Color.WHITE, 1.0, "damage")


	impact_star(at, Color.WHITE, 0.5, 0.001)

	style_a_dust(at + Vector3(0, -9999, 0), 0.5)
	_crack_texture()





func impact_star(pos: Vector3, type_col: Color, world_h: = 1.0, scale_mult: = 1.0) -> void :
	_ensure_fx()
	var h: = maxf(world_h, 0.5) * scale_mult



	var glow: = MeshInstance3D.new()
	glow.mesh = _mesh_core
	glow.material_override = _mat_glow
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.scale = Vector3(h * 2.4, h * 2.4, 1.0)
	root().add_child(glow)
	glow.global_position = pos
	_mat_glow.albedo_color = Color(type_col.r, type_col.g, type_col.b, 0.28)
	var gtw: = glow.create_tween()
	gtw.tween_property(_mat_glow, "albedo_color:a", 0.0, 0.18)
	gtw.tween_callback(glow.queue_free)

	var core: = MeshInstance3D.new()
	core.mesh = _mesh_core
	core.material_override = _mat_core
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root().add_child(core)
	core.global_position = pos
	_mat_core.albedo_color = Color(1, 1, 1, 1)
	core.scale = Vector3(h * 0.4, h * 0.4, 1.0)
	var tw: = core.create_tween()
	tw.tween_property(core, "scale", Vector3(h * 1.2, h * 1.2, 1.0), 0.03)
	tw.tween_property(core, "scale", Vector3(h * 1.0, h * 1.0, 1.0), 0.03)
	tw.tween_property(_mat_core, "albedo_color:a", 0.0, 0.15)
	tw.tween_callback(core.queue_free)


	var cam: = get_viewport().get_camera_3d()
	var right: = Vector3.RIGHT
	var up: = Vector3.UP
	if cam != null:
		right = cam.global_transform.basis.x
		up = cam.global_transform.basis.y
	var rays: = MeshInstance3D.new()
	rays.mesh = _ray_mesh(right, up, h)
	rays.material_override = _mat_ray
	rays.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root().add_child(rays)
	rays.global_position = pos
	_mat_ray.albedo_color = Color(1, 1, 1, 1)
	rays.scale = Vector3(0.3, 0.3, 0.3)
	var twr: = rays.create_tween()
	twr.tween_property(rays, "scale", Vector3.ONE, 0.05)
	twr.tween_property(_mat_ray, "albedo_color:a", 0.0, 0.15)
	twr.tween_callback(rays.queue_free)
	burst(pos, Color.WHITE, 6, 0.25, 6.0, 0.09, 140.0, Vector3.UP, Vector3(0, -6, 0), h * 0.2)



func _ray_mesh(right: Vector3, up: Vector3, h: float) -> ArrayMesh:
	var inner: = h * 0.3
	var length: = h * 1.4
	var w: = maxf(h * 0.18, 0.06)
	var verts: = PackedVector3Array()
	for i in 12:
		var a: = TAU * float(i) / 12.0 + randf_range(-0.1, 0.1)
		var dir: = (right * cos(a) + up * sin(a)).normalized()
		var perp: = (right * - sin(a) + up * cos(a)).normalized()
		verts.append(dir * inner + perp * (w * 0.5))
		verts.append(dir * inner - perp * (w * 0.5))
		verts.append(dir * (inner + length))
	var arr: = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	var m: = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m






static var _dash_ready: = false
static var _mesh_puff: QuadMesh
static var _tex_dust: ImageTexture
static var _mat_dusts: Array = []
static var _mat_splashes: Array = []
static var _puff_n: = 0


func _puff_mat(col: Color) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _radial_tex()
	m.albedo_color = col
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.disable_receive_shadows = true
	return m




func _dust_tex() -> ImageTexture:
	if _tex_dust == null:
		_tex_dust = ImageTexture.create_from_image(_dust_image())
	return _tex_dust


static func _dust_image() -> Image:
	var n: = 48
	var img: = Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c: = (n - 1) * 0.5
	for y in n:
		for x in n:
			var d: float = Vector2(x - c, y - c).length() / c
			var a: float = 1.0 if d <= 0.6 else clampf((0.82 - d) / 0.22, 0.0, 1.0)
			var v: float = lerpf(1.0, 0.55, smoothstep(0.0, 0.85, d))
			img.set_pixel(x, y, Color(v, v, v, a))
	return img


func _dust_mat(col: Color) -> StandardMaterial3D:
	var m: = _puff_mat(col)
	m.albedo_texture = _dust_tex()
	return m


func _ensure_dash() -> void :
	if _dash_ready:
		return
	_dash_ready = true
	var q: = QuadMesh.new()
	q.size = Vector2.ONE
	_mesh_puff = q
	for i in 6:
		_mat_dusts.append(_dust_mat(Color(0.62, 0.5, 0.36, 0.0)))
		_mat_splashes.append(_puff_mat(Color(0.92, 0.96, 1.0, 0.0)))




func warm_dash() -> void :
	_ensure_dash()
	var at: = Vector3.ZERO
	var n: = get_tree().get_first_node_in_group("combatant")
	if is_instance_valid(n):
		at = n.global_position
	var off: = at + Vector3(0, -9999, 0)
	dash_dust(off)
	dash_dust(off, true)




func dash_dust(pos: Vector3, water: = false) -> void :
	_ensure_dash()
	var pool: Array = _mat_splashes if water else _mat_dusts
	var n: = 3
	var base: = Color(0.92, 0.96, 1.0) if water else Color(0.62, 0.5, 0.36)
	var life: = 0.35
	for i in n:
		var m: StandardMaterial3D = pool[_puff_n % pool.size()]
		_puff_n += 1
		m.albedo_color = Color(base.r, base.g, base.b, 0.8 if water else 0.9)
		var mi: = MeshInstance3D.new()
		mi.mesh = _mesh_puff
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root().add_child(mi)
		mi.global_position = pos + Vector3(randf_range(-0.18, 0.18), 0.06 + randf() * 0.05, randf_range(-0.18, 0.18))
		var s: = (0.34 if water else 0.4) * randf_range(0.85, 1.15)
		mi.scale = Vector3(s * 0.6, s * 0.6, s * 0.6)
		var tw: = mi.create_tween()
		tw.set_parallel(true)
		tw.tween_property(mi, "global_position", mi.global_position + Vector3(0, 0.15, 0), life)
		tw.tween_property(mi, "scale", Vector3(s * 1.2, s * 1.2, s * 1.2), life)
		tw.tween_property(m, "albedo_color:a", 0.0, life)
		tw.set_parallel(false)
		tw.tween_callback(mi.queue_free)







func style_a_dig(digger: RefCounted, body: Node3D, foe: Node3D, h: float) -> Control:
	if get_tree().current_scene == null:
		return null
	_ensure_style_a_layer()
	var fx: = StyleADig.new()
	fx.combat = digger
	fx.body = body
	fx.foe = foe
	fx.h = maxf(h, 0.1)
	_sa_root.add_child(fx)
	return fx



func clear_dig_marks() -> void :
	for n in get_tree().get_nodes_in_group("style_a_dig"):
		n.queue_free()





static var _recall_ready: = false
static var _mesh_beam: ArrayMesh
static var _mesh_beam_red: ArrayMesh
static var _mesh_splat: QuadMesh
static var _mat_beam: StandardMaterial3D
static var _mat_splat: StandardMaterial3D
static var _mat_aura: StandardMaterial3D
static var _mat_recall_glow: StandardMaterial3D
const RECALL_RED: = Color(0.95, 0.04, 0.04)




func _beam_mesh(quads: Array = [[0.5, Color(1, 1, 1, 1), 0.0], [0.16, Color(1, 0.08, 0.08, 1), 0.0015]]) -> ArrayMesh:
	var verts: = PackedVector3Array()
	var cols: = PackedColorArray()

	for q in quads:
		var hw: float = q[0]
		var col: Color = q[1]
		var z: float = q[2]
		verts.append(Vector3(0, - hw, z));cols.append(col)
		verts.append(Vector3(1, - hw, z));cols.append(col)
		verts.append(Vector3(1, hw, z));cols.append(col)
		verts.append(Vector3(0, - hw, z));cols.append(col)
		verts.append(Vector3(1, hw, z));cols.append(col)
		verts.append(Vector3(0, hw, z));cols.append(col)
	var arr: = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = cols
	var m: = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _ensure_recall() -> void :
	if _recall_ready:
		return
	_recall_ready = true
	_mesh_beam = _beam_mesh()

	_mesh_beam_red = _beam_mesh([[0.5, Color(0.98, 0.1, 0.07, 1), 0.0], [0.06, Color(1, 0.62, 0.55, 1), 0.0015]])
	var q: = QuadMesh.new()
	q.size = Vector2.ONE
	_mesh_splat = q
	_mat_beam = _glow_add(Color(1, 1, 1, 1))
	_mat_beam.vertex_color_use_as_albedo = true
	_mat_beam.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	_mat_beam.albedo_color = Color(1, 1, 1, 0.95)
	_mat_splat = _glow_add(RECALL_RED)
	_mat_splat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	_mat_splat.albedo_texture = _radial_tex()

	_mat_aura = _glow_add(Color(1, 0.09, 0.07, 0.5))
	_mat_aura.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	_mat_aura.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_mat_aura.albedo_texture = _radial_tex()
	_mat_recall_glow = _glow_add(Color(1, 0.18, 0.12, 1.0))
	_mat_recall_glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_mat_recall_glow.albedo_texture = _radial_tex()




func warm_recall() -> void :
	_ensure_recall()
	var at: = Vector3(0, 0.5, 0)
	for n in get_tree().get_nodes_in_group("combatant"):
		var spr: Sprite3D = n.get("sprite")
		if is_instance_valid(n) and spr != null and spr.texture != null:
			at = n.global_position + Vector3(0, 0.5, 0)
	var off: = at + Vector3(0, -9999, 0)
	var bn: = beam(off, off + Vector3(1, 0, 0))
	bn.transparency = 1.0
	get_tree().create_timer(0.1).timeout.connect(bn.queue_free)
	recall_glow(off, off + Vector3(0, 1, 0), 0.3)
	splat(off, 0.5)








static var _warmed_fx: = {}




func warm_combatants(combatants: Array) -> void :
	if DisplayServer.get_name() == "headless":
		warm_impact()
		warm_dash()
		warm_recall()
		warm_moves(combatants)
		return
	for c in combatants:
		if is_instance_valid(c):
			await preload("res://scripts/pokemon_sprites.gd").prepare_icon(String(c.species), 72, 0.85, true)
			await preload("res://scripts/pokemon_sprites.gd").prepare_icon(String(c.species), 40, 0.92)
	await prepare_shared()
	var vp: = SubViewport.new()
	vp.size = Vector2i(256, 256)
	vp.msaa_3d = get_viewport().msaa_3d
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	vp.find_world_3d().environment = get_viewport().find_world_3d().environment
	var cam: = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 24.0
	cam.position = Vector3(0, 0, 10)
	vp.add_child(cam)
	var light: = DirectionalLight3D.new()
	light.shadow_enabled = true
	vp.add_child(light)
	var samples: = Node3D.new()
	vp.add_child(samples)
	samples.process_mode = Node.PROCESS_MODE_DISABLED
	_warm_index = 0
	var needs_outlines: = false

	for c in combatants:
		if not is_instance_valid(c):
			continue
		for id in c.moves:
			var mv: = Dex.move(String(id))
			var style: Dictionary = mv.get("style_a", {})
			needs_outlines = needs_outlines or bool(style.get("live_wire", false)) or not style.get("dash_wire", {}).is_empty()
			await _preload_move_textures(mv)
			await _prepare_move_frames(mv)
			_warm_root = samples
			warm_move(mv)
			_warm_root = null
			await get_tree().process_frame
	for c in combatants:
		if not is_instance_valid(c):
			continue
		var spr: Sprite3D = c.get("sprite")
		if spr == null:
			continue
		var sheets: Dictionary = c.call("_pmd")
		var textures: Array = [spr.texture]
		for a in sheets.values():
			if a is Dictionary and a.get("texture") != null:
				textures.append(a.texture)
		if needs_outlines:

			var outline_budget: = Time.get_ticks_usec()
			for a in sheets.values():
				if a is Dictionary and a.get("texture") != null:
					SpriteOutlines.prepare_sheet(a.texture, int(a.frames), int(a.dirs))
				if Time.get_ticks_usec() - outline_budget > 4000:
					await get_tree().process_frame
					outline_budget = Time.get_ticks_usec()
			for a in sheets.values():
				if a is Dictionary and a.get("texture") != null:
					await SpriteOutlines.prepare_sheet(a.texture, int(a.frames), int(a.dirs))
			if is_instance_valid(spr):
				await SpriteOutlines.prepare_sheet(spr.texture, spr.hframes, spr.vframes)
		var budget: = Time.get_ticks_usec()
		for tex: Texture2D in textures:
			if tex == null:
				continue
			if not is_instance_valid(spr):
				break
			_warm_root = samples
			for variant in 3:
				var sample: = spr.duplicate() as Sprite3D
				sample.texture = tex
				sample.frame = 0
				sample.hframes = 1
				sample.vframes = 1
				sample.pixel_size = 0.5 / maxf(tex.get_height(), 1)
				sample.offset = Vector2.ZERO
				sample.visible = true
				sample.shaded = variant != 2
				sample.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD if variant == 0 else SpriteBase3D.ALPHA_CUT_DISABLED
				sample.modulate = Color(1, 1, 1, 1.0 if variant == 0 else 0.62)
				_warm_root.add_child(sample)
				sample.position = _warm_at()
			_warm_root = null
			if Time.get_ticks_usec() - budget > 4000:
				await get_tree().process_frame
				budget = Time.get_ticks_usec()
	_ensure_fx()
	_ensure_dash()
	_ensure_recall()
	_ensure_style_a()
	_warm_root = samples

	for mat in [_mat_core, _mat_ray, _mat_glow, _mat_beam, _mat_splat, 
			_mat_aura, _mat_recall_glow, _sa_puff_mat] + _mat_dusts + _mat_splashes:
		if mat == null:
			continue
		var mesh: = MeshInstance3D.new()
		var quad: = QuadMesh.new()
		quad.size = Vector2(0.5, 0.5)
		mesh.mesh = quad
		mesh.material_override = mat
		_warm_root.add_child(mesh)
		mesh.position = _warm_at()

	_warm_root = null
	warm_impact()
	warm_dash()
	warm_recall()
	for kind in ["puffs", "flecks", "ring", "tell"]:
		var mark: = VfxEvade.new()
		mark.kind = kind
		mark.life = 10.0
		mark.body_h = 5.0
		vp.add_child(mark)
	_warm_root = null
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	vp.queue_free()


func prepare_shared() -> void :
	if _radial_tex_ref == null:
		var image: Image = await AsyncAssets.cpu(_radial_image)
		_radial_tex_ref = ImageTexture.create_from_image(image)
	if _tex_dust == null:
		var image: Image = await AsyncAssets.cpu(_dust_image)
		_tex_dust = ImageTexture.create_from_image(image)
	if _sa_disc == null:
		var image: Image = await AsyncAssets.cpu(_disc_image)
		_sa_disc = ImageTexture.create_from_image(image)


func _prepare_move_frames(mv: Dictionary) -> void :
	var roles: = MovesData.fx_roles(mv)
	if roles.is_empty() or bool(roles.get("legacy", false)):
		await Flipbook.prepare(String(mv.get("anim", "")))
	for name in ["user", "travel", "hit", "tip", "stream"]:
		var role: = _role(roles, name)
		if name == "travel" and not role.is_empty():
			role = role.duplicate()
			role["loop"] = bool(role.get("loop", true))
		if not role.is_empty():
			await PmdFx.prepare(String(role.get("fx", "")), role)
	var stream: = _role(roles, "stream")
	if String(stream.get("smoke", "")) != "":
		await PmdFx.prepare(String(stream.smoke), {})
	if bool(mv.get("slam", false)):
		for id in ["earthquake_ranger", "rock_pieces"]:
			await PmdFx.prepare(id, {})
		if _crack_tex == null:
			var image: Image = await AsyncAssets.cpu(_crack_image)
			_crack_tex = ImageTexture.create_from_image(image)
	if String(mv.get("id", "")) in ["fire_fang", "crunch"]:
		await StyleAFireFang.prepare()


func warm_moves(combatants: Array) -> void :
	for c in combatants:
		if not is_instance_valid(c):
			continue
		for id in c.moves:
			var mv: = Dex.move(String(id))
			if not mv.is_empty():
				warm_move(mv)


func warm_move(mv: Dictionary) -> void :
	_warm_custom_sheets(mv)
	Audio.warm_move(mv)
	var roles: = MovesData.fx_roles(mv)
	if roles.is_empty() or bool(roles.get("legacy", false)):

		var anim: = String(mv.get("anim", ""))
		if anim != "":
			_warm_flip(anim, String(mv.get("type", "normal")))
		return
	var beam: = String(roles.get("beam", ""))
	if beam != "":
		VfxBeam.warm(beam, _warm_root)
	for name in ["user", "travel", "hit", "tip", "stream"]:
		var role: = _role(roles, name)
		if name == "travel" and not role.is_empty():
			role = role.duplicate()
			role["loop"] = bool(role.get("loop", true))
		if not role.is_empty():
			_warm_pmd(String(role.get("fx", "")), role)

	var stream: = _role(roles, "stream")
	var smoke: = String(stream.get("smoke", ""))
	if smoke != "":
		_warm_pmd(smoke, {"fx": smoke})

	if String(stream.get("style", "")) == "jet":
		VfxBeam.warm_jet(_warm_root)

	if bool(mv.get("slam", false)):
		for fx_id in ["earthquake_ranger", "rock_pieces"]:
			_warm_pmd(fx_id, {})



func _custom_sheet_ids(mv: Dictionary) -> Array:
	var ids: = _sheet_ids(mv.get("style_a", {}))
	var id: = String(mv.get("id", ""))
	if DefenseBuffFx.CONFIG.has(id):
		ids.append(String(DefenseBuffFx.CONFIG[id].fx))
	var extra: = {
		"follow_me": ["follow_me_hand"], "metronome": ["metronome_finger"], 
		"confusion": ["puff_purple", "wave_circle_white"], 
		"stun_spore": ["spores_rse_yellow"], "poison_powder": ["spores_rse_purple"], 
		"sleep_powder": ["spores_rse_green"], "wing_attack": ["feather"], 
		"thunder_shock": ["spark"], "thunderbolt": ["spark"], 
		"rock_throw": ["brown_boulder"], "swift": ["swift_star"], "magical_leaf": [], 
		"water_pulse": ["weather_ball_water"], 
		"icicle_spear": ["ice_shard_hit", "ice_shard_pieces"], 
	}
	for sheet in extra.get(id, []):
		ids.append(sheet)
	if id in ["hydro_pump", "aurora_beam", "bubble_beam"]:
		for sheet in ["water_spout_drop", "aqua_tail_splash", "bubble_pop_blue", "ice_shard_hit", "ice_shard_pieces"]:
			ids.append(sheet)

	return ids


func _warm_custom_sheets(mv: Dictionary) -> void :
	for id in _custom_sheet_ids(mv):
		_warm_sheet(id)


func _sheet_ids(value: Variant) -> Array:
	var ids: Array = []
	if value is Dictionary:
		for v in value.values():
			ids.append_array(_sheet_ids(v))
	elif value is Array:
		for v in value:
			ids.append_array(_sheet_ids(v))
	elif value is String and not PmdFx.entry(value).is_empty():
		ids.append(value)
	return ids


func _preload_move_textures(mv: Dictionary) -> void :
	var roles: = MovesData.fx_roles(mv)
	var paths: Array = ["res://assets/vfx/pmd/hit_neutral.png"]
	for id in _custom_sheet_ids(mv) + _sheet_ids(roles):
		paths.append("res://assets/vfx/pmd/%s.png" % id)
	var beam: = String(roles.get("beam", ""))
	if beam != "":
		for part in ["head", "body", "tail"]:
			paths.append("res://assets/vfx/pmd/beams/%s/%s.png" % [beam, part])
	var anim: = String(mv.get("anim", ""))
	if anim != "":
		paths.append(Flipbook.DIR + anim + ".png")
	if bool(mv.get("slam", false)):
		for id in ["earthquake_ranger", "rock_pieces"]:
			paths.append("res://assets/vfx/pmd/%s.png" % id)
	var cues: = Audio.get_node_or_null("AudioCues")
	if cues != null:
		for slot in cues.move_slots(mv) + ["sfx/battle/dodge"]:
			for ext in Audio.EXTS:
				var path: String = Audio.ROOT + slot + "." + ext
				if ResourceLoader.exists(path):
					paths.append(path)
					break
	for path: String in paths:
		if _warm_resources.has(path) or not ResourceLoader.exists(path):
			continue
		if ResourceLoader.load_threaded_request(path) != OK:
			continue
		while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
			_warm_resources[path] = ResourceLoader.load_threaded_get(path)



func _warm_sheet(id: String) -> void :
	if not _warm_textures.has(id):
		var path: = "res://assets/vfx/pmd/%s.png" % id
		if ResourceLoader.exists(path):
			_warm_textures[id] = load(path)
	if is_instance_valid(_warm_root) and _warm_textures.has(id):
		var sample: = Sprite2D.new()
		sample.texture = _warm_textures[id]
		sample.position = Vector2(128, 128)
		sample.scale = Vector2.ONE * 0.01
		_warm_root.get_parent().add_child(sample)



func _role(roles: Dictionary, name: String) -> Dictionary:
	var v = roles.get(name)
	if v is String:
		return {"fx": v}
	return v if v is Dictionary else {}



func _warm_at() -> Vector3:
	if is_instance_valid(_warm_root):
		var i: = _warm_index
		_warm_index += 1
		return Vector3((i % 32 - 15.5) * 0.65, (15.5 - (i / 32) % 32) * 0.65, 0)
	var n: = get_tree().get_first_node_in_group("combatant")
	return n.global_position if is_instance_valid(n) else Vector3.ZERO



func _warm_pmd(fx_id: String, role: Dictionary) -> void :
	if fx_id == "":
		return
	var e: = PmdFx.entry(fx_id)
	if e.is_empty():
		return
	var n: = int(e.get("frames", 0))
	var rng: Array = role.get("range", [0, n - 1]) if role.get("range") is Array else [0, n - 1]
	var lo: = clampi(int(rng[0]), 0, maxi(n - 1, 0))
	var hi: = clampi(int(rng[1]), lo, maxi(n - 1, 0))
	var tint: Color = role.get("tint", Color.WHITE) if role.get("tint") is Color else Color.WHITE
	for row in int(e.get("dirs", 1)):
		PmdFx.frames(fx_id, row, lo, hi, bool(role.get("loop", false)), tint)
	if _warmed_fx.has("pmd:" + fx_id) and not is_instance_valid(_warm_root):
		return
	_warmed_fx["pmd:" + fx_id] = true
	var h: Node3D = PmdFx.spawn(root(), fx_id, _warm_at(), Vector3.UP, role)
	if h != null:
		h.scale = Vector3.ONE * (0.1 if is_instance_valid(_warm_root) else 0.001)
		if not is_instance_valid(_warm_root):
			get_tree().create_timer(0.15).timeout.connect(h.queue_free)


func _warm_flip(anim: String, type_id: String) -> void :
	if not Flipbook.exists(anim) or (_warmed_fx.has("flip:" + anim) and not is_instance_valid(_warm_root)):
		return
	_warmed_fx["flip:" + anim] = true
	var h: Node3D = Flipbook.spawn(root(), anim, _warm_at(), 1.0, type_id)
	if h != null:
		h.scale = Vector3.ONE * (0.1 if is_instance_valid(_warm_root) else 0.001)
		if not is_instance_valid(_warm_root):
			get_tree().create_timer(0.15).timeout.connect(h.queue_free)




func beam(a: Vector3, b: Vector3, red: = false) -> MeshInstance3D:
	_ensure_recall()
	var d: = b - a
	var cam: = get_viewport().get_camera_3d()
	var fwd: = Vector3.FORWARD
	var right: = Vector3.RIGHT
	if cam != null:
		fwd = - cam.global_transform.basis.z
		right = cam.global_transform.basis.x
	var pd: = d - fwd * d.dot(fwd)
	if pd.length() < 0.01:
		pd = right
	pd = pd.normalized()
	var up: = fwd.cross(pd)
	if up.length() < 0.01:
		up = Vector3.UP
	up = up.normalized()
	var mi: = MeshInstance3D.new()
	mi.name = "RecallBeam"
	mi.set_meta("d86", "beam")
	mi.mesh = _mesh_beam_red if red else _mesh_beam
	mi.material_override = _mat_beam
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root().add_child(mi)
	mi.global_transform = Transform3D(Basis(pd, up, fwd), a)
	var w: = 0.045 if red else 0.14
	mi.scale = Vector3(0.001, w, 1.0)


	var full: = maxf(d.dot(pd), 0.001)
	if cam != null:
		var sa: = cam.unproject_position(a)
		var sb: = cam.unproject_position(b)
		var k: = sa.distance_to(cam.unproject_position(a + pd))
		if k > 0.0001:
			full = sa.distance_to(sb) / k
	var tw: = mi.create_tween()
	tw.tween_property(mi, "scale:x", full, 0.09).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	var fl: = mi.create_tween().set_loops()
	fl.tween_property(mi, "scale:y", w * 1.25, 0.05)
	fl.tween_property(mi, "scale:y", w * 0.8, 0.05)
	return mi



func recall_glow(from: Vector3, to: Vector3, size: = 0.45) -> void :
	_ensure_recall()
	var mi: = MeshInstance3D.new()
	mi.set_meta("d86", "glow")
	mi.mesh = _mesh_splat
	mi.material_override = _mat_recall_glow
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root().add_child(mi)
	mi.global_position = from
	mi.scale = Vector3(size, size, 1.0)
	var tw: = mi.create_tween()
	tw.tween_property(mi, "global_position", to, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(mi, "transparency", 1.0, 0.12)
	tw.tween_callback(mi.queue_free)




func recall_aura(pos: Vector3, size: = 1.0) -> MeshInstance3D:
	_ensure_recall()
	var mi: = MeshInstance3D.new()
	mi.name = "RecallAura"
	mi.mesh = _mesh_splat
	mi.material_override = _mat_aura
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root().add_child(mi)
	mi.global_position = pos
	mi.scale = Vector3(size, size, 1.0)
	var tw: = mi.create_tween().set_loops()
	tw.tween_property(mi, "scale", Vector3(size * 1.12, size * 1.12, 1.0), 0.09)
	tw.tween_property(mi, "scale", Vector3(size, size, 1.0), 0.09)
	return mi



func splat(pos: Vector3, size: = 0.9) -> void :
	_ensure_recall()
	var n: = 5
	for i in n:
		var mi: = MeshInstance3D.new()
		mi.set_meta("d86", "splat")
		mi.mesh = _mesh_splat
		mi.material_override = _mat_splat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root().add_child(mi)
		var ang: = TAU * float(i) / float(n - 1)
		var r: = 0.0 if i == 0 else 0.26
		mi.global_position = pos + Vector3(cos(ang) * r, 0.015 + 0.004 * float(i), sin(ang) * r)
		mi.rotation.x = - PI / 2.0
		var s: float = size if i == 0 else size * 0.22 * randf_range(0.7, 1.3)
		mi.scale = Vector3(s * 0.15, s * 0.15, 1.0)
		mi.transparency = 1.0
		var tw: = mi.create_tween()
		tw.set_parallel(true)
		tw.tween_property(mi, "scale", Vector3(s, s * 0.75, 1.0), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(mi, "transparency", 0.0, 0.05)
		var fw: = mi.create_tween()
		fw.tween_interval(0.25)
		fw.tween_property(mi, "transparency", 1.0, 0.3)
		fw.tween_callback(mi.queue_free)


func _quad_mat() -> StandardMaterial3D:

	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _process_mat(col: Color, dir: Vector3, spread: float, vel: float, gravity: Vector3, sphere_r: float) -> ParticleProcessMaterial:
	var pm: = ParticleProcessMaterial.new()
	pm.direction = dir
	pm.spread = spread
	pm.initial_velocity_min = vel * 0.5
	pm.initial_velocity_max = vel
	pm.gravity = gravity
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	pm.color = col
	var g: = Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var gt: = GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	if sphere_r > 0.0:
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = sphere_r
	return pm



func burst(pos: Vector3, col: Color, amount: = 12, life: = 0.45, speed: = 3.0, size: = 0.12, 
		spread: = 180.0, dir: = Vector3.UP, gravity: = Vector3(0, -4, 0), sphere_r: = 0.0) -> void :
	var p: = GPUParticles3D.new()
	p.one_shot = true
	p.amount = amount
	p.lifetime = life
	p.explosiveness = 0.95
	p.process_material = _process_mat(col, dir, spread, speed, gravity, sphere_r)
	var q: = QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = _quad_mat()
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


	p.speed_scale = Battle.fight_speed()
	root().add_child(p)
	p.global_position = pos
	p.emitting = true
	Battle.fight_timer(life + 0.4).timeout.connect(p.queue_free)



func emitter(col: Color, amount: int, life: float, speed: float, size: float, spread: float, 
		dir: Vector3, gravity: Vector3, sphere_r: = 0.0) -> GPUParticles3D:
	var p: = GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	p.process_material = _process_mat(col, dir, spread, speed, gravity, sphere_r)
	var q: = QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = _quad_mat()
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.speed_scale = Battle.fight_speed()
	return p



func make_trail(col: Color) -> GPUParticles3D:
	var p: = emitter(col, 24, 0.3, 0.3, 0.1, 180.0, Vector3.UP, Vector3.ZERO)
	p.local_coords = false
	p.emitting = true
	return p


func glow_mat(col: Color) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	return m


func flat_box(size: Vector3, col: Color) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	var bm: = BoxMesh.new()
	bm.size = size
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	bm.material = m
	mi.mesh = bm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi



func disc(radius: float, col: Color) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	var cm: = CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 0.02
	cm.radial_segments = 32
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	cm.material = m
	mi.mesh = cm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func shockwave(center: Vector3, radius: float, col: Color, height: = 0.3) -> void :
	var mi: = MeshInstance3D.new()
	var tm: = TorusMesh.new()
	tm.inner_radius = 0.85
	tm.outer_radius = 1.0
	tm.rings = 32
	tm.ring_segments = 6
	var m: = glow_mat(col.lightened(0.3))
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.material = m
	mi.mesh = tm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root().add_child(mi)
	mi.global_position = center + Vector3(0, height, 0)
	mi.scale = Vector3(0.2, 1, 0.2)
	var tw: = Battle.fight_tween(mi).set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(radius, 1, radius), 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.35)
	tw.chain().tween_callback(mi.queue_free)





func quake_slam(center: Vector3, radius: float, col: Color, power: = 1.0) -> void :
	for i in 3:
		var r: = radius * (1.0 - 0.12 * float(i))
		Battle.fight_timer(0.09 * float(i)).timeout.connect( func(): shockwave(center, r, col))
	pmd_fx("earthquake_ranger", center, Vector3.FORWARD, {"scale": 0.8 + 0.25 * power})

	impact_star(center + Vector3(0, 0.2, 0), Color(1.0, 0.92, 0.78), 1.8, 1.1 * power)
	burst(center + Vector3(0, 0.1, 0), Color(0.52, 0.43, 0.32), int(45.0 * power), 0.8, 7.0, 0.18, 120.0, 
		Vector3.UP, Vector3(0, -7, 0), radius * 0.5)

	crack_decal(center, radius)

	for i in 5:
		var a: = TAU * float(i) / 5.0 + randf() * 0.5
		burst(center + Vector3(cos(a), 0.1, sin(a)) * radius * randf_range(0.35, 0.9), 
			Color(0.5, 0.42, 0.32), int(16.0 * power), 0.7, 5.0, 0.16, 100.0, Vector3.UP, Vector3(0, -6, 0), radius * 0.3)

	for i in 6:
		var a: = TAU * float(i) / 6.0 + randf() * 0.6
		var d: = Vector3(cos(a), 0.0, sin(a))
		pmd_fx("rock_pieces", center + d * radius * randf_range(0.15, 0.7) + Vector3(0, 0.25, 0), d, {"scale": 1.3})





func quake_tell(center: Vector3, radius: float, col: Color) -> Node3D:
	var holder: = Node3D.new()
	holder.name = "QuakeTell"
	root().add_child(holder)
	holder.global_position = center + Vector3(0, 0.03, 0)
	var fill: = disc(radius, Color(col.r, col.g, col.b, 0.22))
	holder.add_child(fill)
	var ring: = MeshInstance3D.new()
	var tm: = TorusMesh.new()
	tm.inner_radius = 0.94
	tm.outer_radius = 1.0
	tm.rings = 48
	tm.ring_segments = 6
	var m: = glow_mat(col.lightened(0.4))
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = 0.9
	tm.material = m
	ring.mesh = tm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(ring)
	ring.scale = Vector3(radius, 1, radius)
	var tw: = Battle.fight_tween(fill).set_loops()
	tw.tween_property(fill, "scale", Vector3(1.04, 1, 1.04), 0.35)
	tw.tween_property(fill, "scale", Vector3.ONE, 0.35)
	return holder


static var _crack_tex: ImageTexture



func _crack_texture() -> ImageTexture:
	if _crack_tex == null:
		_crack_tex = ImageTexture.create_from_image(_crack_image())
	return _crack_tex


static func _crack_image() -> Image:
	var n: = 256
	var img: = Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c: = Vector2(n * 0.5, n * 0.5)
	var rng: = RandomNumberGenerator.new()
	rng.seed = 53512
	for k in 12:
		var dir: = Vector2.RIGHT.rotated(TAU * float(k) / 12.0 + rng.randf_range(-0.25, 0.25))
		var pos: = c
		var steps: = int(rng.randf_range(0.3, 0.48) * float(n) / 4.0)
		for i in steps:
			dir = dir.rotated(rng.randf_range(-0.3, 0.3)).normalized()
			pos += dir * 4.0
			var f: = 1.0 - float(i) / float(steps)
			_stamp_crack(img, pos, 1.0 + 3.0 * f, 0.2 + 0.7 * f)
	return img


static func _stamp_crack(img: Image, at: Vector2, r: float, a: float) -> void :
	var n: = img.get_width()
	var x0: = maxi(int(at.x - r - 1.0), 0)
	var x1: = mini(int(at.x + r + 1.0), n - 1)
	var y0: = maxi(int(at.y - r - 1.0), 0)
	var y1: = mini(int(at.y + r + 1.0), n - 1)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var d: = Vector2(x, y).distance_to(at)
			if d > r:
				continue
			var f: = 1.0 - d / r
			var old: = img.get_pixel(x, y)
			img.set_pixel(x, y, Color(0.1, 0.075, 0.06, maxf(old.a, clampf(a * f * 1.6, 0.0, 1.0))))



func crack_decal(center: Vector3, radius: float) -> void :
	var mi: = MeshInstance3D.new()
	var q: = PlaneMesh.new()
	q.size = Vector2(radius * 1.7, radius * 1.7)
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _crack_texture()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	q.material = m
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root().add_child(mi)
	mi.global_position = center + Vector3(0, 0.04, 0)
	mi.rotation_degrees = Vector3(-90, 0, 0)
	var tw: = Battle.fight_tween(mi)
	tw.tween_interval(0.7)
	tw.tween_property(mi, "transparency", 1.0, 1.5)
	tw.tween_callback(mi.queue_free)


func bolt(p: Vector3, col: Color) -> void :
	var mi: = MeshInstance3D.new()
	var cm: = CylinderMesh.new()
	cm.top_radius = 0.25
	cm.bottom_radius = 0.12
	cm.height = 14.0
	cm.material = glow_mat(col.lightened(0.6))
	mi.mesh = cm
	root().add_child(mi)
	mi.global_position = p + Vector3(0, 7, 0)
	var light: = OmniLight3D.new()
	light.light_color = col
	light.light_energy = 8.0
	light.omni_range = 8.0
	root().add_child(light)
	light.global_position = p + Vector3(0, 1.5, 0)
	var tw: = Battle.fight_tween(mi).set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(0.05, 1, 0.05), 0.25).set_delay(0.08)
	tw.tween_property(light, "light_energy", 0.0, 0.3)
	tw.chain().tween_callback( func():
		mi.queue_free()
		light.queue_free())
	burst(p + Vector3(0, 0.2, 0), col, 30, 0.5, 6.0, 0.14)


func slash(pos: Vector3, col: Color) -> void :
	for i in 3:
		var mi: = MeshInstance3D.new()
		var bm: = BoxMesh.new()
		bm.size = Vector3(0.07, 0.8, 0.07)
		bm.material = glow_mat(Color.WHITE.lerp(col, 0.3))
		mi.mesh = bm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root().add_child(mi)
		mi.global_position = pos + Vector3((i - 1) * 0.22, 0, 0)
		mi.rotation.z = deg_to_rad(-35)
		var tw: = Battle.fight_tween(mi)
		tw.tween_property(mi, "scale", Vector3(1, 0.05, 1), 0.18).set_delay(0.05)
		tw.tween_callback(mi.queue_free)






func flipbook(anim: String, at: Vector3, world_h: float, type_id: = "normal") -> Node3D:
	return Flipbook.spawn(root(), anim, at, world_h, type_id)



func anim_ready(anim: String) -> bool:
	return Flipbook.exists(anim)



func flipbook_travel(parent: Node3D, anim: String, world_h: float, type_id: = "normal") -> Node3D:
	return Flipbook.attach(parent, anim, world_h, type_id)








func pmd_fx(fx_id: String, at: Vector3, aim: Vector3, role: = {}) -> Node3D:
	return PmdFx.spawn(root(), fx_id, at, aim, role)



func pmd_fx_travel(parent: Node3D, fx_id: String, aim: Vector3, role: = {}) -> Node3D:
	return PmdFx.attach(parent, fx_id, aim, role)




func status_move_fx(body: Node3D, fx_id: String) -> Node3D:
	var h: float = body.look_height()
	var e: = PmdFx.entry(fx_id)
	if e.is_empty():
		return null
	var size: = 1.3 if fx_id == "growl" else (0.65 if fx_id == "leer" else (1.65 if fx_id == "gust_wind" else (1.5 if fx_id == "mean_look" else 0.95)))
	var y: = 1.5 if fx_id in ["follow_me_hand", "metronome_finger"] else 0.56 if fx_id == "growl" else (0.1 if fx_id == "gust_wind" else (1.75 if fx_id == "mean_look" else 0.76))
	var ahead: = 0.7 if fx_id == "growl" else (0.29 if fx_id == "leer" else 0.0)
	var at: = _status_move_anchor(body, y, ahead)
	var role: = {"scale": h * size / (float(e.frame[1]) * PmdFx.FX_PIXEL_M), 
		"billboard": true, "no_depth_test": true, 
		"over": float(e.frames) / float(e.fps) / maxf(body.combat.battle_speed(), 0.001)}
	if fx_id == "mean_look":
		role["blend"] = "alpha"
	var fx: = pmd_fx(fx_id, at, body.aim_dir(), role)
	if fx != null:
		fx.reparent(body, true)


		var follow: = func(_t: float):
			if is_instance_valid(body):
				fx.global_position = _status_move_anchor(body, y, ahead)
		follow.call(0.0)
		fx.create_tween().tween_method(follow, 0.0, 1.0, float(role.over))
	return fx


func _status_move_anchor(body: Node3D, height: float, ahead: float) -> Vector3:
	var cam: = get_viewport().get_camera_3d()
	var feet: Vector3 = body.sprite.global_position
	if cam == null:
		return feet + Vector3.UP * body.look_height() * height
	var head: Vector3 = feet + Vector3.UP * body.look_height() * body.sprite.scale.y
	var origin: = feet.lerp(head, height)
	var p: = cam.unproject_position(origin)
	var h: = absf(cam.unproject_position(feet).y - cam.unproject_position(head).y)
	var aim: Vector3 = body.aim_dir()
	var dir: = Vector2(aim.dot(cam.global_basis.x), - aim.dot(cam.global_basis.y)).normalized()
	p += dir * h * ahead
	var depth: = (origin - cam.global_position).dot( - cam.global_basis.z)
	return cam.project_position(p, maxf(depth - PmdFx.FX_TOWARD_CAM_M, cam.near))


func stat_down_arrows(body: Node3D) -> void :
	_stat_arrows(body, false)


func stat_up_arrows(body: Node3D) -> void :
	_stat_arrows(body, true)


func pet_hearts(body: Node3D) -> void :
	var hearts: = preload("res://scripts/vfx_pet_hearts.gd").new()
	hearts.body = body
	body.add_child(hearts)


func _stat_arrows(body: Node3D, up: bool) -> void :
	var old: = body.get_node_or_null("StatDownArrows")
	if old == null:
		old = body.get_node_or_null("StatUpArrows")
	if old == null:
		old = body.get_node_or_null("WetAura")
	var name: = "StatUpArrows" if up else "StatDownArrows"
	if old != null:
		old.age = 0.0
		old.up = up
		old.name = name
		old.remove_from_group("stat_down_arrows" if up else "stat_up_arrows")
		old.add_to_group("stat_up_arrows" if up else "stat_down_arrows")
		return
	var fx: = StatDownArrows.new()
	fx.name = name
	fx.body = body
	fx.up = up
	body.add_child(fx)


func defense_buff_fx(body: Node3D, id: String) -> void :
	if id == "agility":
		var ghosts: Node = load("res://scripts/vfx_agility_ghosts.gd").new()
		ghosts.body = body
		body.add_child(ghosts)
	_ensure_style_a_layer()
	var fx: = DefenseBuffFx.new()
	fx.body = body
	fx.move_id = id
	_sa_root.add_child(fx)






func status_fx(body: Node3D) -> Node:
	if body == null or not is_instance_valid(body):
		return null
	var fx: Node = body.get_node_or_null("StatusFx")
	if fx == null:
		fx = StatusFx.new()
		fx.name = "StatusFx"
		fx.body = body
		body.add_child(fx)
	return fx



func status_tick(body: Node3D, kind: String) -> void :
	var fx = status_fx(body)
	if fx != null:
		fx.fire_tick(kind)



func status_action_blocked(body: Node3D) -> void :
	var fx = status_fx(body)
	if fx != null:
		fx.fire_action_blocked()



func status_cure_attempt(body: Node3D, which: String, ok: bool) -> void :
	var fx = status_fx(body)
	if fx != null:
		fx.fire_cure(which, ok)



func status_self_hit(body: Node3D) -> void :
	var fx = status_fx(body)
	if fx != null:
		fx.fire_self_hit()



func stream_sweep(user: Node3D, target: Node3D, aim: Vector3, id: String, reach: float, travel: float) -> void :
	_ensure_style_a_layer()
	var fx: = StreamSweep.new()
	fx.user = user
	fx.target = target
	fx.aim = aim
	fx.move_id = id
	fx.reach = reach
	fx.travel = travel
	_sa_root.add_child(fx)



func leer_rays(user: Node3D, target: Node3D) -> void :
	_ensure_style_a_layer()
	var fx: = LeerRays.new()
	fx.user = user
	fx.target = target
	_sa_root.add_child(fx)





const ROCK_PALETTE: = {"dirt": Color(0.62, 0.63, 0.66), "grass": Color(0.45, 0.46, 0.5)}


func _rock_id() -> String:
	return "rock_tall" + "ABCDEFGHIJ"[randi() % 10]





func rock_piece(parent: Node3D, target: float, grounded: bool, by_height: = true) -> Dictionary:
	var inst: Node3D = Props.place(parent, "nature/" + _rock_id(), Vector3.ZERO, {"shadow": false, "palette": ROCK_PALETTE})
	var bb: = Props.bounds(inst)
	var dim: = bb.size.y if by_height else maxf(bb.size.x, maxf(bb.size.y, bb.size.z))
	inst.scale = Vector3.ONE * (target / maxf(dim, 0.001))
	inst.position = Vector3.ZERO
	bb = Props.bounds(inst)
	inst.position = Vector3(0, - bb.position.y, 0) if grounded else - bb.get_center()
	return {"inst": inst, "w": maxf(bb.size.x, bb.size.z), "h": bb.size.y}







func tomb_rocks(center: Vector3, hh: float, avoid: Array, trap_secs: float) -> void :
	var tex: Texture2D = load("res://assets/vfx/pmd/brown_boulder.png")
	var width: = 1.8 * hh
	var body_r: = 0.35
	var best: = 1000000000.0
	for f in avoid:
		var d: float = (Vector3(f.pos.x, 0, f.pos.z) - Vector3(center.x, 0, center.z)).length()
		if d < best:
			best = d
			body_r = float(f.r)
	var ring: = maxf(1.35 * hh, body_r + width * 0.42 + 0.03)
	var hold: = 1.2 + trap_secs
	for i in 6:
		var ang: = TAU * float(i) / 6.0
		var pos: = center + Vector3(cos(ang), 0.0, sin(ang)) * ring
		var blocked: = false
		for f in avoid:
			var fp: = Vector3(f.pos.x, 0, f.pos.z)
			if fp.distance_to(Vector3(center.x, 0, center.z)) < 0.15:
				continue
			if fp.distance_to(Vector3(pos.x, 0, pos.z)) < float(f.r) + width * 0.42 + 0.05:
				blocked = true
				break
		if blocked:
			continue
		_tomb_boulder(tex, pos, width, 1.7 * hh, 0.1 * i, 0.35, hold - 0.1 * i - 0.35, i, true, hh)

	var cap_pos: = center
	var cam: = get_viewport().get_camera_3d()
	if cam != null:
		var toward: = cam.global_position - center
		toward.y = 0.0
		if toward.length() > 0.01:
			cap_pos += toward.normalized() * 0.5 * hh
	_tomb_boulder(tex, cap_pos, 2.65 * hh, 2.8 * hh, 0.75, 0.45, hold - 1.2, 2, false, hh)


func _tomb_boulder(tex: Texture2D, pos: Vector3, width: float, lift: float, delay: float, fall: float, 
		stay: float, variant: int, solid: bool, hh: float) -> void :
	var holder: = Node3D.new()
	root().add_child(holder)
	holder.global_position = pos
	var spr: = Sprite3D.new()
	spr.texture = tex
	spr.hframes = 2
	spr.frame = variant % 2
	spr.pixel_size = width / 32.0
	spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	spr.shaded = false
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	var b: = 0.93 + float(variant % 4) * 0.025
	spr.modulate = Color(b, b, b, 1.0 if solid else 0.72)
	spr.position.y = (0.45 if solid else 0.65) * hh + lift
	spr.visible = false
	holder.add_child(spr)
	var cs: CollisionShape3D = null
	if solid:
		var body: = StaticBody3D.new()
		cs = CollisionShape3D.new()
		var cyl: = CylinderShape3D.new()
		cyl.radius = width * 0.42
		cyl.height = hh
		cs.shape = cyl
		cs.position.y = hh * 0.5
		cs.disabled = true
		body.add_child(cs)
		holder.add_child(body)
	var rest: = (0.45 if solid else 0.65) * hh
	var tw: = Battle.fight_tween(holder)
	tw.tween_interval(maxf(delay, 0.001))
	tw.tween_callback( func():
		if is_instance_valid(spr):
			spr.visible = true)
	tw.tween_property(spr, "position:y", rest, fall).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback( func():
		if not is_instance_valid(holder):
			return
		if is_instance_valid(cs):
			cs.set_deferred("disabled", false)
		Audio.play_at("sfx/moves/rumble", holder.global_position, 0.0, 1.6)

		rising_dust(holder.global_position, hh * (1.0 if solid else 1.65), 0.9 if solid else 1.3)
		shake(0.12 if solid else 0.3))
	tw.tween_interval(maxf(stay - 0.25, 0.001))
	tw.tween_callback( func():
		if is_instance_valid(cs):
			cs.set_deferred("disabled", true))
	tw.tween_property(spr, "modulate:a", 0.0, 0.25)
	tw.tween_callback(holder.queue_free)





func tomb_cracks(at: Vector3, hh: float) -> void :
	if get_tree().current_scene == null:
		return
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w: = maxf(0.035 * hh, 0.02)
	for i in 9:
		var ang: = TAU * float(i) / 9.0
		var rnd: = fmod(absf(sin((i + 93.0) * 127.1 + 311.7) * 43758.5453), 1.0)
		var r: = hh * (1.0 + rnd * 0.65)
		var pts: Array = [
			Vector3(cos(ang) * hh * 0.4, 0, sin(ang) * hh * 0.4), 
			Vector3(cos(ang + 0.08) * r * 0.65, 0, sin(ang + 0.08) * r * 0.65), 
			Vector3(cos(ang) * r, 0, sin(ang) * r)]
		for k in 2:
			var d: Vector3 = (pts[k + 1] - pts[k]).normalized()
			var nrm: = Vector3( - d.z, 0, d.x) * w
			var q0: Vector3 = pts[k]
			var q1: Vector3 = pts[k + 1]
			for v in [q0 - nrm, q0 + nrm, q1 - nrm, q0 + nrm, q1 + nrm, q1 - nrm]:
				st.add_vertex(v)
	var mi: = MeshInstance3D.new()
	mi.mesh = st.commit()
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.094, 0.173, 0.141, 0.8)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root().add_child(mi)
	mi.global_position = at + Vector3(0, 0.05, 0)
	mi.scale = Vector3(0.05, 1, 0.05)
	var tw: = Battle.fight_tween(mi)
	tw.tween_property(mi, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.16)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.55)
	tw.tween_callback(mi.queue_free)






func prepare_ring(center: Vector3, col: Color, prepare: float, radius: = 0.7) -> MeshInstance3D:
	var mi: = disc(radius, Color(col.r, col.g, col.b, 0.32))
	root().add_child(mi)
	mi.global_position = center + Vector3(0, 0.03, 0)
	mi.scale = Vector3(0.05, 1, 0.05)
	var tw: = Battle.fight_tween(mi)
	tw.tween_property(mi, "scale", Vector3.ONE, maxf(prepare, 0.05))
	tw.tween_callback(mi.queue_free)
	return mi





func steel_claw(pos: Vector3, dir: Vector3) -> void :
	var side: = Vector3( - dir.z, 0.0, dir.x)
	for i in 3:
		var mi: = MeshInstance3D.new()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root().add_child(mi)
		mi.global_position = pos + side * ((i - 1) * 0.22)
		mi.rotation.y = atan2(dir.x, dir.z)
		mi.rotation.z = deg_to_rad(-35)
		mi.visible = false
		var edge: = MeshInstance3D.new()
		var em: = BoxMesh.new()
		em.size = Vector3(0.1, 1.08, 0.02)
		em.material = glow_mat(Color(0.56, 0.7, 0.85))
		edge.mesh = em
		edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(edge)
		var core: = MeshInstance3D.new()
		var cm: = BoxMesh.new()
		cm.size = Vector3(0.045, 1.0, 0.045)
		cm.material = glow_mat(Color(1, 1, 1))
		core.mesh = cm
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(core)
		var tw: = Battle.fight_tween(mi)
		tw.tween_interval(0.04 * i)
		tw.tween_callback( func(): mi.visible = true)
		tw.tween_property(mi, "scale", Vector3.ONE, 0.04)
		tw.tween_property(mi, "scale", Vector3(1, 0.04, 1), 0.12)
		tw.tween_callback(mi.queue_free)



func steel_glint(pos: Vector3) -> void :
	var light: = OmniLight3D.new()
	light.light_color = Color(0.9, 0.96, 1.0)
	light.light_energy = 7.0
	light.omni_range = 4.0
	light.shadow_enabled = false
	root().add_child(light)
	light.global_position = pos
	var lt: = Battle.fight_tween(light)
	lt.tween_property(light, "light_energy", 0.0, 0.12)
	lt.tween_callback(light.queue_free)
	for i in 2:
		var mi: = MeshInstance3D.new()
		var bm: = BoxMesh.new()
		bm.size = Vector3(0.12, 1.1, 0.12)
		bm.material = glow_mat(Color(1, 1, 1))
		mi.mesh = bm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root().add_child(mi)
		mi.global_position = pos
		mi.rotation = Vector3(0, 0, PI / 2.0 * float(i))
		mi.scale = Vector3(0.01, 0.01, 0.01)
		var tw: = Battle.fight_tween(mi)
		tw.tween_property(mi, "scale", Vector3.ONE, 0.05)
		tw.tween_property(mi, "scale", Vector3(0.01, 0.01, 0.01), 0.18)
		tw.tween_callback(mi.queue_free)
	burst(pos, Color(1.0, 0.95, 0.8), 10, 0.3, 6.0, 0.05, 120.0, Vector3.UP, Vector3(0, -12, 0))



func steel_flash(body: Creature) -> void :
	if not is_instance_valid(body) or body.sprite == null:
		return
	var spr: Sprite3D = body.sprite
	var base: Color = body.base_tint()
	spr.modulate = Color(0.85, 0.92, 1.0)
	var tw: = Battle.fight_tween(spr)
	tw.tween_property(spr, "modulate", base, 0.15)



func silk_wrap(target: Node3D) -> void :
	if not is_instance_valid(target):
		return
	for h in [0.2, 0.45, 0.7]:
		var mi: = MeshInstance3D.new()
		var tm: = TorusMesh.new()
		tm.inner_radius = 0.4
		tm.outer_radius = 0.45
		tm.rings = 24
		tm.ring_segments = 6
		var m: = glow_mat(Color(0.96, 0.95, 0.9))
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tm.material = m
		mi.mesh = tm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root().add_child(mi)
		mi.global_position = target.global_position + Vector3(0, h, 0)
		var tw: = Battle.fight_tween(mi).set_parallel(true)
		tw.tween_property(mi, "scale", Vector3(1.1, 1.1, 1.1), 0.8).set_ease(Tween.EASE_OUT)
		tw.tween_property(m, "albedo_color:a", 0.0, 0.8)
		tw.chain().tween_callback(mi.queue_free)







const CHATTER_LINE: = Color(1.0, 0.93, 0.28)
const CHATTER_LINE_RIM: = Color(0.1, 0.07, 0.02, 0.9)
const CHATTER_LINE_W: = [0.22, 0.15, 0.19]
const CHATTER_LINE_POP: = 0.13
const CHATTER_LINE_LOOPS: = 3




func chatter_lines(at: Vector3) -> void :
	var r: = root()
	if r == null:
		return
	var holder: = Node3D.new()
	holder.name = "ChatterLines"
	r.add_child(holder)
	holder.global_position = at
	var strokes: Array = []
	for i in 3:
		var s: = Node3D.new()
		s.position = Vector3(-0.03 * float(i), 0.1 - 0.07 * float(i), 0.0)
		s.scale = Vector3.ZERO
		holder.add_child(s)
		s.add_child(_chatter_quad(Vector2(CHATTER_LINE_W[i] + 0.03, 0.05), CHATTER_LINE_RIM, 0))
		s.add_child(_chatter_quad(Vector2(CHATTER_LINE_W[i], 0.03), CHATTER_LINE, 1))
		strokes.append(s)
	var tw: = create_tween().set_loops(CHATTER_LINE_LOOPS)
	for i in 3:
		var s: Node3D = strokes[i]
		tw.tween_callback( func(): s.scale = Vector3.ONE)
		tw.tween_interval(CHATTER_LINE_POP)
	tw.tween_callback( func():
		for s in strokes:
			s.scale = Vector3.ZERO)
	tw.tween_interval(0.04)
	tw.finished.connect(holder.queue_free)



func _chatter_quad(size: Vector2, col: Color, pri: int) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	var q: = QuadMesh.new()
	q.size = size
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = pri
	q.material = m
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi






const EMOTE_TEX: = {
	"bang": "res://assets/vfx/emote/bang.png", 
	"question": "res://assets/vfx/emote/question.png", 
	"anger": "res://assets/vfx/emote/anger.png", 
}
const EMOTE_PIXEL_M: = 0.02
const EMOTE_POP: = 0.12
const EMOTE_FADE: = 0.25






func emote(kind: String, at: Vector3, scale: = 1.0, hold: = 1.2) -> Node3D:
	var r: = root()
	if r == null:
		return null
	var path: String = EMOTE_TEX.get(kind, "")
	if path == "":
		return null
	var tex: Texture2D = load(path)


	var holder: = Node3D.new()
	holder.name = "Emote"
	r.add_child(holder)
	holder.global_position = at
	holder.scale = Vector3.ZERO
	var s: = Sprite3D.new()
	s.texture = tex
	s.pixel_size = EMOTE_PIXEL_M
	s.position = Vector3(0, float(tex.get_height()) * EMOTE_PIXEL_M * 0.5, 0)
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.shaded = false
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.no_depth_test = true
	s.render_priority = 2
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(s)
	var tw: = holder.create_tween()
	tw.tween_property(holder, "scale", Vector3.ONE * scale, EMOTE_POP)\
	.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(hold)
	tw.tween_property(s, "modulate:a", 0.0, EMOTE_FADE)
	tw.tween_callback(holder.queue_free)
	return holder








const SA_DUST: = Color(0.87, 0.8, 0.63)
const StyleASpark: = preload("res://scripts/vfx_style_a.gd")
const StyleAProjectile: = preload("res://scripts/vfx_projectile.gd")
const StyleAClash: = preload("res://scripts/vfx_clash.gd")
const StyleAChevron: = preload("res://scripts/vfx_chevron.gd")
const StyleALiveWire: = preload("res://scripts/vfx_live_wire.gd")
const StyleAChainBolt: = preload("res://scripts/vfx_chain_bolt.gd")
const StyleAFeathers: = preload("res://scripts/vfx_feathers.gd")
const StyleAGlint: = preload("res://scripts/vfx_glint.gd")

const ShinySparkle: = preload("res://scripts/vfx_shiny_sparkle.gd")
const StyleAHeadGlint: = preload("res://scripts/vfx_head_glint.gd")
const StyleACrescent: = preload("res://scripts/vfx_crescent.gd")
const StyleAAerialAce: = preload("res://scripts/vfx_aerial_ace.gd")
const StyleASlash: = preload("res://scripts/vfx_slash.gd")
const StyleACrushClaw: = preload("res://scripts/vfx_crush_claw.gd")
const StyleADragonClaw: = preload("res://scripts/vfx_dragon_claw.gd")
const StyleAFireFang: = preload("res://scripts/vfx_fire_fang.gd")
const StyleACrunch: = preload("res://scripts/vfx_crunch.gd")
const StyleASuperFang: = preload("res://scripts/vfx_super_fang.gd")
const StyleAViceGrip: = preload("res://scripts/vfx_vice_grip.gd")
const StyleAAquaJet: = preload("res://scripts/vfx_aqua_jet.gd")
const StyleAVoltTackle: = preload("res://scripts/vfx_volt_tackle.gd")
const StyleADrillRun: = preload("res://scripts/vfx_drill_run.gd")
const StyleAAquaWave: = preload("res://scripts/vfx_aqua_wave.gd")
const StyleAAquaSplash: = preload("res://scripts/vfx_aqua_splash.gd")
const StyleACrossChop: = preload("res://scripts/vfx_cross_chop.gd")
const StyleAPoisonStinger: = preload("res://scripts/vfx_poison_stinger.gd")
const StyleAFlail: = preload("res://scripts/vfx_flail.gd")
const StyleAPoisonJab: = preload("res://scripts/vfx_poison_jab.gd")
const StyleAShockRing: = preload("res://scripts/vfx_shock_ring.gd")
const StyleAMegaFist: = preload("res://scripts/vfx_mega_fist.gd")
const StyleAPin: = preload("res://scripts/vfx_pin.gd")
const StyleADig: = preload("res://scripts/vfx_dig.gd")

static var _sa_ready: = false
static var _sa_quad: QuadMesh
static var _sa_disc: ImageTexture
static var _sa_puff_mat: StandardMaterial3D
static var _sa_layer: CanvasLayer
static var _sa_root: Control
static var _sa_dust_n: = 0


func _ensure_style_a() -> void :
	if _sa_ready:
		return
	_sa_ready = true
	_sa_quad = QuadMesh.new()
	_sa_quad.size = Vector2.ONE
	_sa_puff_mat = _sa_flat_mat()
	_sa_puff_mat.albedo_texture = _sa_disc_tex()
	_sa_puff_mat.albedo_color = Color(SA_DUST.r, SA_DUST.g, SA_DUST.b, 0.85)
	_sa_puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_sa_puff_mat.render_priority = 8



func _sa_flat_mat() -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = true
	m.disable_receive_shadows = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	return m



func _sa_disc_tex() -> ImageTexture:
	if _sa_disc == null:
		_sa_disc = ImageTexture.create_from_image(_disc_image())
	return _sa_disc


static func _disc_image() -> Image:
	var n: = 64
	var img: = Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c: = (n - 1) * 0.5
	for y in n:
		for x in n:
			var d: float = Vector2(x - c, y - c).length() / c
			img.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - d) * c, 0.0, 1.0)))
	return img












func style_a_impact(pos: Vector3, h: float, dir: = Vector3.ZERO, k: = 1.0, debris: = 10, 
		tint: = Color(0, 0, 0, 0), ring: = true, light: = Color(0, 0, 0, 0), spark: = true, ring_scale: = -1.0, 
		back: = -1.0) -> void :
	h = maxf(h, 0.1)
	var to_foe: = Vector3(dir.x, 0.0, dir.z)
	if to_foe.length_squared() > 0.0001:
		pos -= to_foe.normalized() * (0.5 * h if back < 0.0 else back)
	pos.y += 0.5 * h
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = StyleASpark.new()
	fx.anchor = pos
	fx.body_h = h
	fx.k = k
	fx.ring_scale = ring_scale
	fx.debris_n = debris
	fx.ring_on = ring
	fx.spark_on = spark
	if tint.a > 0.0:
		fx.accent = tint
		fx.spark_col = light if light.a > 0.0 else tint.lerp(Color.WHITE, 0.62)
	_sa_root.add_child(fx)




func style_a_type_burst(feet: Vector3, h: float, dir: Vector3, kind: String, k: = 1.0) -> void :
	var at: = feet + Vector3(0.0, h * 0.5, 0.0)
	var away: = Vector3(dir.x, 0.0, dir.z)
	if away.length_squared() < 0.0001:
		away = Vector3.UP
	away = away.normalized()
	if kind == "water":
		burst(at, Color(0.78, 0.93, 1.0), int(26 * k), 0.34, 5.0, 0.035, 70.0, away, Vector3(0, -6, 0))
		burst(at, Color(0.34, 0.7, 1.0), int(14 * k), 0.3, 3.2, 0.045, 110.0, Vector3.UP, Vector3(0, -4, 0))
	else:
		burst(at, Color(1.0, 0.86, 0.45), int(20 * k), 0.4, 4.2, 0.03, 90.0, away, Vector3(0, -4, 0))
		burst(at, Color(1.0, 0.55, 0.18), int(12 * k), 0.42, 2.6, 0.035, 140.0, Vector3.UP, Vector3(0, 1.6, 0))
		burst(at + Vector3(0, 0.08, 0), Color(0.55, 0.53, 0.5), maxi(int(4 * k), 1), 0.6, 0.8, 0.1, 
			120.0, Vector3.UP, Vector3(0, 0.9, 0))





func style_a_chevron(owner: Node3D, chev: Dictionary, windup: float) -> void :
	if chev.is_empty() or get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = StyleAChevron.new()
	fx.body = owner
	fx.chev = chev
	fx.windup = windup
	_sa_root.add_child(fx)




func style_a_feathers(owner: Node3D, fp: Dictionary, windup: float) -> void :
	if fp.is_empty() or get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = StyleAFeathers.new()
	fx.body = owner
	fx.fp = fp
	fx.windup = windup
	_sa_root.add_child(fx)





func shiny_sparkle(body: Node3D) -> void :
	if body == null or not is_instance_valid(body) or get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = ShinySparkle.new()
	fx.body = body
	fx.body_h = maxf(body.look_height() if body.has_method("look_height") else 1.0, 0.2)
	_sa_root.add_child(fx)
	Audio.play_at("sfx/pokemon/shiny", body.global_position)




func style_a_glint(owner: Node3D, at: Vector3, h: float, gp: Dictionary) -> void :
	if gp.is_empty() or get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = StyleAGlint.new()
	fx.user = owner
	fx.anchor = at
	fx.body_h = maxf(h, 0.1)
	fx.gp = gp
	_sa_root.add_child(fx)




func style_a_crescent(at: Vector3, h: float, dir: Vector3, cp: Dictionary) -> void :
	if cp.is_empty() or get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = StyleACrescent.new()
	fx.anchor = at
	fx.body_h = maxf(h, 0.1)
	fx.dir = dir
	fx.cp = cp
	_sa_root.add_child(fx)




func style_a_aerial_ace(at: Vector3, h: float, dir: Vector3, cp: Dictionary) -> void :
	if cp.is_empty() or get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = StyleAAerialAce.new()
	fx.anchor = at
	fx.body_h = maxf(h, 0.1)
	fx.dir = dir
	fx.cp = cp
	_sa_root.add_child(fx)




func style_a_slash(at: Vector3, h: float, dir: Vector3, rk: Dictionary, foe: Node3D = null) -> void :
	if rk.is_empty() or get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = StyleASlash.new()
	fx.anchor = at
	fx.body_h = maxf(h, 0.1)
	fx.dir = dir
	fx.rake = rk
	fx.foe = foe
	_sa_root.add_child(fx)




func style_a_crush_claw(at: Vector3, h: float, dir: Vector3, gp: Dictionary, foe: Node3D = null) -> void :
	if gp.is_empty() or get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = StyleACrushClaw.new()
	fx.anchor = at
	fx.body_h = maxf(h, 0.1)
	fx.dir = dir
	fx.gouges = gp
	fx.foe = foe
	_sa_root.add_child(fx)




func style_a_dragon_claw(at: Vector3, h: float, dir: Vector3, tl: Dictionary, foe: Node3D = null) -> void :
	if tl.is_empty() or get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = StyleADragonClaw.new()
	fx.anchor = at
	fx.body_h = maxf(h, 0.1)
	fx.dir = dir
	fx.talon = tl
	fx.foe = foe
	_sa_root.add_child(fx)





func style_a_aqua_wave(combat: RefCounted, body: Node3D, h: float) -> Control:
	if get_tree().current_scene == null:
		return null
	_ensure_style_a_layer()
	var fx: = StyleAAquaWave.new()
	fx.combat = combat
	fx.body = body
	fx.body_h = maxf(h, 0.1)
	_sa_root.add_child(fx)
	return fx




func style_a_aqua_splash(feet: Vector3, h: float, dir: Vector3) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = StyleAAquaSplash.new()
	var back: = Vector3(dir.x, 0.0, dir.z)
	back = back.normalized() * (0.1 * h) if back.length_squared() > 0.0001 else Vector3.ZERO
	fx.anchor = feet - back + Vector3(0.0, 0.5 * h, 0.0)
	fx.body_h = maxf(h, 0.1)
	_sa_root.add_child(fx)





func fire_aura(body: Node3D, secs: float) -> void :
	timed_aura(body, "Moltres", secs)




func timed_aura(body: Node3D, key: String, secs: float) -> void :
	if body.sprite == null:
		return
	LegendaryAuraFx.setup(body.sprite, key)
	var gen: = Time.get_ticks_msec()
	body.set_meta("fire_aura_gen", gen)
	get_node("/root/Battle").fight_timer(secs).timeout.connect( func():
		if is_instance_valid(body) and body.sprite != null and int(body.get_meta("fire_aura_gen", 0)) == gen:
			body.set_meta("fire_aura_gen", 0)
			aura_base(body))




func endeavor_aura(body: Node3D, secs: float, by_hp: = true, type: = "normal") -> void :
	timed_aura(body, "_endeavor" if by_hp else "_normal", secs)
	var aura: Node = body.sprite.get_node_or_null("LegendaryAura") if body.sprite != null else null
	if aura == null:
		return
	var low: = 1.0 - clampf(float(body.hp) / maxf(float(body.max_hp), 1.0), 0.0, 1.0)
	aura.power = 0.45 + 1.3 * low if by_hp else 1.0
	if not by_hp and type == "gold":
		(aura.aura_material as ShaderMaterial).set_shader_parameter("aura_color", Color(1.0, 0.8, 0.22, 0.95))
	elif not by_hp and type != "normal":
		var c: = Dex.type_color(type)
		(aura.aura_material as ShaderMaterial).set_shader_parameter("aura_color", Color(c.r, c.g, c.b, 0.9))



var _spirals: = {}

func spiral_frames(col: Color, px: int) -> Array:
	var key: = "%s_%d" % [col.to_html(), px]
	if _spirals.has(key):
		return _spirals[key]
	var out: Array = []
	for f in 8:
		var img: = Image.create(px, px, false, Image.FORMAT_RGBA8)
		var c: = Vector2(px, px) * 0.5
		var th: = 0.0
		while th < TAU * 2.2:
			var r: = th / (TAU * 2.2) * (px * 0.46)
			var p: = c + Vector2(cos(th + f * TAU / 8.0), sin(th + f * TAU / 8.0)) * r
			for o in [Vector2.ZERO, Vector2(1, 0), Vector2(0, 1)]:
				var q: Vector2 = p + o
				if q.x >= 0 and q.y >= 0 and q.x < px and q.y < px:
					img.set_pixel(int(q.x), int(q.y), col)
			th += 0.05
		out.append(ImageTexture.create_from_image(img))
	_spirals[key] = out
	return out



func spiral_sprite(col: Color, size: float, fps: = 14.0) -> Sprite3D:
	var frames: = spiral_frames(col, 24)
	var spr: = Sprite3D.new()
	spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spr.no_depth_test = true
	spr.render_priority = 4
	spr.shaded = false
	spr.pixel_size = size / 24.0
	spr.texture = frames[0]
	var tw: = spr.create_tween().set_loops()
	tw.tween_method( func(k: float): spr.texture = frames[int(k) % 8], 0.0, 8.0, 8.0 / fps)
	return spr




const HAZE_FOG: = 2.0

func haze_fog(user: Node3D, rect: Rect2) -> void :
	var r: = root()
	if r == null:
		return
	var tint: = Color(0.2, 0.19, 0.24)
	var h: float = user.look_height()
	for i in 3:
		var up: = PmdFx.spawn(r, "smoke_black", user.global_position + Vector3(0, h * 0.9, 0), Vector3.FORWARD, 
			{"tint": tint, "scale": 0.5 / (32.0 * PmdFx.FX_PIXEL_M), "billboard": true, "over": 0.5})
		if up != null:
			var tu: = up.create_tween()
			tu.tween_interval(i * 0.07)
			tu.tween_property(up, "position:y", up.position.y + 1.3, 0.4).set_ease(Tween.EASE_OUT)
	for i in 40:

		var at: = Vector3(rect.position.x + randf() * rect.size.x, 0.0, rect.position.y + randf() * rect.size.y)
		var near: Array = get_tree().get_nodes_in_group("combatant")
		if i % 2 == 0 and not near.is_empty():
			var n: Node3D = near[i / 2 % near.size()]
			at = n.global_position + Vector3(randf_range(-2.0, 2.0), 0.0, randf_range(-1.5, 1.5))
		at.y = 1.2 + randf() * 0.8
		var puff: = PmdFx.spawn(r, "smoke_black", at, Vector3.FORWARD, 
			{"tint": tint, "scale": randf_range(1.1, 1.7) / (32.0 * PmdFx.FX_PIXEL_M), "billboard": true, "over": HAZE_FOG + 0.4})
		if puff == null:
			continue
		var spr: = puff.get_node_or_null("Sprite") as AnimatedSprite3D
		if spr != null:
			spr.modulate.a = 0.0
			var fade: = spr.create_tween()
			fade.tween_interval(0.25 + randf() * 0.15)
			fade.tween_property(spr, "modulate:a", randf_range(0.45, 0.65), 0.45)
			fade.tween_interval(HAZE_FOG - 1.25)
			fade.tween_property(spr, "modulate:a", 0.0, 0.6)
		puff.create_tween().tween_property(puff, "position:y", at.y - 0.9, HAZE_FOG)




func torment_cloud(user: Node3D, target: Node3D) -> Node3D:
	var th: float = target.look_height()
	var cloud: = Node3D.new()
	cloud.name = "TormentCloud"
	target.add_child(cloud)
	cloud.position = Vector3(0, th * 1.3 + 0.15, 0)
	PmdFx.attach(cloud, "smoke_black", Vector3.FORWARD, 
		{"tint": Color(0.22, 0.16, 0.3), "scale": 0.55 / (32.0 * PmdFx.FX_PIXEL_M), "billboard": true, "no_depth_test": true})
	var spr: = spiral_sprite(Color(0.72, 0.45, 0.95), 0.32)
	spr.name = "Spiral"
	cloud.add_child(spr)
	cloud.scale = Vector3.ONE * 0.01
	var grow: = cloud.create_tween()
	grow.tween_interval(0.3)
	grow.tween_property(cloud, "scale", Vector3.ONE, 0.18).set_ease(Tween.EASE_OUT)
	var r: = root()
	if r != null and is_instance_valid(user):
		var curl: = PmdFx.spawn(r, "smoke_black", user.global_position + Vector3(0, user.look_height() * 0.9, 0), Vector3.FORWARD, 
			{"tint": Color(0.22, 0.16, 0.3), "scale": 0.35 / (32.0 * PmdFx.FX_PIXEL_M), "billboard": true, "over": 0.35})
		if curl != null:
			var a: Vector3 = curl.global_position
			var b: Vector3 = target.global_position + cloud.position
			curl.create_tween().tween_method( func(k: float):
				if is_instance_valid(curl):
					curl.global_position = a.lerp(b, k) + Vector3(0, sin(k * PI) * 0.8, 0), 0.0, 1.0, 0.3)
	return cloud



func torment_flash(target: Node3D) -> void :
	var cloud: = target.get_node_or_null("TormentCloud")
	if cloud == null:
		return
	var spr: = cloud.get_node_or_null("Spiral") as Sprite3D
	if spr != null:
		var tw: = spr.create_tween()
		tw.tween_property(spr, "modulate", Color(2.2, 1.6, 2.4), 0.05)
		tw.tween_property(spr, "modulate", Color.WHITE, 0.25)
	var pop: = cloud.create_tween()
	pop.tween_property(cloud, "scale", Vector3.ONE * 1.3, 0.06)
	pop.tween_property(cloud, "scale", Vector3.ONE, 0.2)



func snatch_vortex(user: Node3D) -> Node3D:
	var h: float = user.look_height()
	var v: = spiral_sprite(Color(0.62, 0.3, 0.9), 0.6 * maxf(h, 0.6), 18.0)
	v.name = "SnatchVortex"
	user.add_child(v)
	var aim: Vector3 = user.aim_dir() if user.has_method("aim_dir") else Vector3.FORWARD
	v.position = Vector3(aim.x, 0, aim.z).normalized() * 0.55 * maxf(h, 0.6) + Vector3(0, h * 0.55, 0)
	v.modulate.a = 0.0
	v.create_tween().tween_property(v, "modulate:a", 0.9, 0.15)
	return v



func snatch_orb(victim: Node3D, thief: Node3D, secs: float) -> void :
	var r: = root()
	if r == null:
		return
	var tex: = GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 32
	tex.height = 32
	var g: = Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1.0, 0.35, 0.2, 0.0))
	g.add_point(0.45, Color(1.0, 0.7, 0.4, 0.95))
	tex.gradient = g
	var orb: = Sprite3D.new()
	orb.texture = tex
	orb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	orb.no_depth_test = true
	orb.shaded = false
	orb.render_priority = 5
	orb.pixel_size = 0.4 / 32.0
	r.add_child(orb)
	var a: Vector3 = victim.global_position + Vector3(0, victim.look_height() * 0.9, 0)
	orb.global_position = a
	var tw: = orb.create_tween()
	tw.tween_method( func(k: float):
		if not is_instance_valid(orb) or not is_instance_valid(thief):
			return
		var vx: Node3D = thief.get_node_or_null("SnatchVortex")
		var b: Vector3 = vx.global_position if vx != null else thief.global_position + Vector3(0, thief.look_height() * 0.55, 0)
		var e: = 1.0 - pow(1.0 - k, 3.0)
		var side: = (b - a).cross(Vector3.UP).normalized()
		orb.global_position = a.lerp(b, e) + (side * cos(k * 14.0) + Vector3.UP * sin(k * 14.0) * 0.5) * (1.0 - e) * 0.6, 0.0, 1.0, secs)
	tw.tween_callback(orb.queue_free)



func style_a_drill_cone(owner: Node3D, windup: float) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_horn_drill.gd").new()
	fx.body = owner
	fx.windup = windup
	_sa_root.add_child(fx)



func flatter_spotlight(target: Node3D, hold: float) -> void :
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_spotlight.gd").new()
	fx.target = target
	fx.hold = hold
	_sa_root.add_child(fx)




func style_a_fist_drop(target: Node3D, h: float) -> void :
	var r: = root()
	if r == null:
		return
	var e: = PmdFx.entry("hammer_arm_fist")
	if e.is_empty():
		return
	var fist: = PmdFx.spawn(r, "hammer_arm_fist", target.global_position + Vector3.UP * h * 2.2, Vector3.FORWARD, 
		{"scale": h * 1.3 / (float(e.frame[1]) * PmdFx.FX_PIXEL_M), "billboard": true, "no_depth_test": true, "over": 0.55})
	if fist != null:
		fist.create_tween().tween_property(fist, "global_position", target.global_position + Vector3.UP * h * 0.75, 0.1)\
		.set_ease(Tween.EASE_IN)
	style_a_seismic_ground(target.global_position, h)




func aura_base(body: Node3D) -> void :
	if not is_instance_valid(body) or body.sprite == null:
		return
	var n: int = int(body.combat.stockpile) if body.get("combat") != null else 0
	LegendaryAuraFx.setup(body.sprite, "_stockpile" if n > 0 else String(body.species))
	var aura: Node = body.sprite.get_node_or_null("LegendaryAura")
	if n > 0 and aura != null:
		aura.power = STOCKPILE_GLOW[clampi(n, 1, 3) - 1]
		aura.pulse = 0.35



const STOCKPILE_GLOW: = [0.55, 0.85, 1.2]



func stockpile_glow(body: Node3D) -> void :
	if not is_instance_valid(body) or body.sprite == null:
		return
	var n: = int(body.combat.stockpile)
	if int(body.get_meta("fire_aura_gen", 0)) <= 0:
		aura_base(body)
	var tag: Label3D = body.get_node_or_null("StockpileCount")
	if n <= 0:
		if tag != null:
			body.remove_child(tag)
			tag.queue_free()
		return
	if tag == null:
		tag = Label3D.new()
		tag.name = "StockpileCount"
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = true
		tag.render_priority = 5
		tag.outline_render_priority = 4
		tag.font_size = 44
		tag.outline_size = 10
		tag.pixel_size = 0.004
		tag.modulate = Color(1.0, 0.9, 0.62)
		tag.outline_modulate = Color(0.16, 0.12, 0.08)
		body.add_child(tag)
	var h: float = body.look_height()
	tag.position = Vector3(0, h * 0.75, 0)
	tag.offset = Vector2(h / 0.004 * 0.5, 0)
	tag.text = "×%d" % n



func aura_restore(body: Node3D) -> void :
	if not is_instance_valid(body) or body.sprite == null:
		return
	body.set_meta("fire_aura_gen", 0)
	aura_base(body)





static func shot_height(h: float) -> float:
	return h if h <= 1.0 else pow(h, 0.4)


func style_a_psy_bubble(shot: Node3D, h: float, cfg: = {}) -> Node3D:
	var r: = root()
	if r == null:
		return null
	var fx: = preload("res://scripts/vfx_psy_bubble.gd").new()
	fx.shot = shot
	fx.h = maxf(shot_height(h), 0.3)
	fx.cfg = cfg
	r.add_child(fx)
	if bool(cfg.get("arcs", false)):
		_ensure_style_a_layer()
		var arcs: = preload("res://scripts/vfx_shadow_arcs.gd").new()
		arcs.ball = fx
		_sa_root.add_child(arcs)
	return fx


func style_a_focus_charge(body: Node3D) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_focus_charge.gd").new()
	fx.body = body
	fx.generation = body.combat.prepare_gen
	_sa_root.add_child(fx)


func style_a_revenge_tell(body: Node3D) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_revenge_tell.gd").new()
	fx.body = body
	fx.generation = body.combat.prepare_gen
	_sa_root.add_child(fx)



func style_a_grudge_fist(feet: Vector3, h: float, dir: Vector3) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_grudge_fist.gd").new()
	fx.anchor = feet - Vector3(dir.x, 0, dir.z).normalized() * (0.1 * h) + Vector3.UP * (0.5 * h)
	fx.body_h = h
	fx.dir = dir
	_sa_root.add_child(fx)



func style_a_palm_shatter(feet: Vector3, h: float, dir: Vector3) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_palm_shatter.gd").new()
	var back: = Vector3(dir.x, 0.0, dir.z).normalized() * (0.1 * h)
	fx.anchor = feet - back + Vector3(0, 0.5 * h, 0)
	fx.body_h = h
	fx.dir = dir
	_sa_root.add_child(fx)





func style_a_cross_chop(feet: Vector3, h: float, dir: Vector3) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = StyleACrossChop.new()
	var back: = Vector3(dir.x, 0.0, dir.z)
	back = back.normalized() * (0.1 * h) if back.length_squared() > 0.0001 else Vector3.ZERO
	fx.anchor = feet - back + Vector3(0.0, 0.5 * h, 0.0)
	fx.body_h = maxf(h, 0.1)
	fx.dir = dir
	_sa_root.add_child(fx)





func style_a_poison_stinger(combat: RefCounted, body: Node3D, h: float) -> Control:
	if get_tree().current_scene == null:
		return null
	_ensure_style_a_layer()
	var fx: = StyleAPoisonStinger.new()
	fx.combat = combat
	fx.body = body
	fx.body_h = maxf(h, 0.1)
	_sa_root.add_child(fx)
	return fx





func style_a_flail(combat: RefCounted, body: Node3D, h: float) -> Control:
	if get_tree().current_scene == null:
		return null
	_ensure_style_a_layer()
	var fx: = StyleAFlail.new()
	fx.combat = combat
	fx.body = body
	fx.body_h = maxf(h, 0.1)
	_sa_root.add_child(fx)
	return fx





func style_a_poison_jab(feet: Vector3, h: float, dir: Vector3) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = StyleAPoisonJab.new()
	var back: = Vector3(dir.x, 0.0, dir.z)
	back = back.normalized() * (0.1 * h) if back.length_squared() > 0.0001 else Vector3.ZERO
	fx.anchor = feet - back + Vector3(0.0, 0.5 * h, 0.0)
	fx.body_h = maxf(h, 0.1)
	_sa_root.add_child(fx)





func style_a_water_cloak(combat: RefCounted, body: Node3D, h: float, dir: Vector3, wc: Dictionary) -> Control:
	if wc.is_empty() or get_tree().current_scene == null:
		return null
	_ensure_style_a_layer()
	var fx: = StyleAAquaJet.new()
	fx.combat = combat
	fx.body = body
	fx.body_h = maxf(h, 0.1)
	fx.dir = dir
	fx.wc = wc
	_sa_root.add_child(fx)
	return fx





func style_a_bolt_trail(combat: RefCounted, body: Node3D, h: float, dir: Vector3, vp: Dictionary) -> Control:
	if vp.is_empty() or get_tree().current_scene == null:
		return null
	_ensure_style_a_layer()
	var fx: = StyleAVoltTackle.new()
	fx.combat = combat
	fx.body = body
	fx.body_h = maxf(h, 0.1)
	fx.dir = dir
	fx.vp = vp
	_sa_root.add_child(fx)
	return fx





func style_a_axis_drill(combat: RefCounted, body: Node3D, h: float, dir: Vector3, ad: Dictionary) -> Control:
	if ad.is_empty() or get_tree().current_scene == null:
		return null
	_ensure_style_a_layer()
	var fx: = StyleADrillRun.new()
	fx.combat = combat
	fx.body = body
	fx.body_h = maxf(h, 0.1)
	fx.dir = dir
	fx.ad = ad
	_sa_root.add_child(fx)
	return fx






func style_a_fire_fang(at: Vector3, h: float, jp: Dictionary) -> void :
	if jp.is_empty() or get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = StyleAFireFang.new()
	fx.anchor = at
	fx.body_h = maxf(h, 0.1)
	fx.jaws = jp
	_sa_root.add_child(fx)





func style_a_super_fang(at: Vector3, h: float, dir: Vector3, foe: Node3D, cfg: Dictionary) -> void :
	if cfg.is_empty() or get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = StyleASuperFang.new()
	fx.anchor = at
	fx.body_h = maxf(h, 0.1)
	fx.dir = dir
	fx.foe = foe
	fx.cfg = cfg
	_sa_root.add_child(fx)





func style_a_vice_grip(at: Vector3, h: float, dir: Vector3, pc: Dictionary) -> void :
	if pc.is_empty() or get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = StyleAViceGrip.new()
	fx.anchor = at
	fx.body_h = maxf(h, 0.1)
	fx.dir = dir
	fx.cfg = pc
	_sa_root.add_child(fx)






func style_a_crunch(at: Vector3, h: float, sj: Dictionary, jaw: int, final: bool) -> void :
	if sj.is_empty() or get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = StyleACrunch.new()
	fx.anchor = at
	fx.body_h = maxf(h, 0.1)
	fx.cfg = sj
	fx.jaw_index = jaw
	fx.final = final
	_sa_root.add_child(fx)





func style_a_contact_sheet(at: Vector3, h: float, dir: Vector3, vp: Dictionary) -> void :
	if vp.is_empty():
		return
	var sheet: = String(vp.get("sheet", "discharge_hit"))
	var e: Dictionary = PmdFx.entry(sheet)
	var w: = float(e.get("frame", [96, 96])[1]) * PmdFx.FX_PIXEL_M
	var size: = float(vp.get("size", vp.get("disc", 2.2)))
	pmd_fx(sheet, at, dir, {"scale": h * size / maxf(w, 0.001)})




func style_a_shock_ring(at: Vector3, h: float, dir: Vector3, rp: Dictionary) -> void :
	if rp.is_empty() or get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = StyleAShockRing.new()
	fx.anchor = at
	fx.body_h = maxf(h, 0.1)
	fx.dir = dir
	fx.cp = rp
	_sa_root.add_child(fx)




func style_a_pin(user: Node3D, at: Vector3, h: float, dir: Vector3, pp: Dictionary) -> void :
	if pp.is_empty() or get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = StyleAPin.new()
	fx.user = user
	fx.anchor = at
	fx.body_h = maxf(h, 0.1)
	fx.dir = dir
	fx.pp = pp
	_sa_root.add_child(fx)





func style_a_mega_fist(combat: RefCounted, target: Node3D, dir: Vector3, fp: Dictionary) -> Control:
	if fp.is_empty() or get_tree().current_scene == null:
		return null
	_ensure_style_a_layer()
	var fx: = StyleAMegaFist.new()
	fx.combat = combat
	fx.target = target
	fx.dir = dir
	fx.fp = fp
	_sa_root.add_child(fx)
	return fx




func style_a_head_glint(owner: Node3D, gp: Dictionary) -> void :
	if gp.is_empty() or get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = StyleAHeadGlint.new()
	fx.body = owner
	fx.gp = gp
	_sa_root.add_child(fx)



func style_a_rock_lift(owner: Node3D, prepare: float) -> void :
	var fx: = style_a_projectile(owner, "rock_lift", owner.look_height(), owner.aim_dir())
	if fx != null:
		fx.shot_range = maxf(prepare, 0.05)
		fx.ground_y = owner.ground_y()



func style_a_live_wire(owner: Node3D, windup: float, cfg: = {}) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = StyleALiveWire.new()
	fx.user = owner
	fx.windup = windup
	fx.cfg = cfg
	_sa_root.add_child(fx)


func style_a_live_wire_event(owner: Node3D, kind: String, target: Node3D) -> void :
	for fx in get_tree().get_nodes_in_group("style_a_live_wire"):
		if fx.user == owner:
			fx.event(kind, target)



func style_a_chain_bolt(owner: Node3D, windup: float, cfg: = {}) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = StyleAChainBolt.new()
	fx.user = owner
	fx.windup = windup
	fx.cfg = cfg
	_sa_root.add_child(fx)


func style_a_chain_bolt_event(owner: Node3D, kind: String, target: Node3D) -> void :
	for fx in get_tree().get_nodes_in_group("style_a_chain_bolt"):
		if fx.user == owner:
			fx.event(kind, target)



func style_a_feather_burst(owner: Node3D, at: Vector3) -> void :
	for fx in get_tree().get_nodes_in_group("style_a_feathers"):
		if fx.body == owner:
			fx.burst(at)



func style_a_projectile(anchor: Node3D, art: String, h: float, dir: Vector3, leaf_i: = 0) -> Control:
	if get_tree().current_scene == null:
		return null
	_ensure_style_a_layer()
	var fx: = StyleAProjectile.new()
	fx.anchor = anchor
	fx.art = art
	fx.caster_h = maxf(h, 0.1)
	fx.body_h = StyleA.ROCK_THROW_H if art in ["rock_throw", "rock_lift"] else fx.caster_h
	fx.dir = dir
	fx.leaf_i = leaf_i
	fx.start_world = anchor.global_position
	_sa_root.add_child(fx)
	return fx





const CLASH_CONTACT_SFX: = [["sfx/battle/stagger", 0.0, 1.0], ["sfx/moves/pack/shadow-punch-impact", 0.0, 0.9]]
const CLASH_BLOW_SFX: = [["sfx/battle/hit_crit", 3.0, 0.95], ["sfx/battle/hit_super", 0.0, 0.8], ["sfx/moves/rumble", 2.0, 0.7]]




func style_a_clash(at: Vector3, h: float, col_a: Color, col_b: Color, ground_y: float) -> Control:
	if get_tree().current_scene == null:
		return null
	_ensure_style_a_layer()
	var fx: = StyleAClash.new()
	fx.anchor = at
	fx.body_h = maxf(h, 0.1)
	fx.col_a = col_a
	fx.col_b = col_b
	fx.ground_y = ground_y
	_sa_root.add_child(fx)
	for l in CLASH_CONTACT_SFX:
		Audio.play_at(l[0], at, l[1], l[2], true)
	return fx



func style_a_cue(at: Vector3, cue_type: String, h: float, dir: = Vector3.LEFT) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = StyleAProjectile.new()
	fx.cue = cue_type
	fx.cue_pos = at
	fx.dir = dir
	fx.body_h = maxf(h, 0.1)
	fx.start_world = at
	_sa_root.add_child(fx)


func _ensure_style_a_layer() -> void :
	if not is_instance_valid(_sa_layer):
		_sa_layer = CanvasLayer.new()
		_sa_layer.layer = 4
		add_child(_sa_layer)
		_sa_root = preload("res://scripts/vfx_screen_gate.gd").new()
		_sa_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sa_layer.add_child(_sa_root)
		_sa_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)





func style_a_afterimage(spr: Sprite3D, at: Vector3, g: int, sa: = {}, roll: = 0.0, life: = 0.22) -> void :
	if spr == null or spr.texture == null:
		return
	var r: = root()
	if r == null:
		return
	var ghost: = spr.duplicate() as Sprite3D
	if ghost == null:
		return
	ghost.name = "StyleAGhost"


	ghost.visible = true
	ghost.add_to_group("style_a_ghost")
	ghost.shaded = false
	ghost.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	ghost.no_depth_test = true
	ghost.transparent = true
	ghost.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	var tint: Color = sa.get("ghost_tint", Color(0.667, 0.549, 1.0))
	var alpha: = float(sa.get("ghost_alpha", 0.55)) * (1.0 - float(g) / (float(sa.get("ghosts", 5)) + 1.0))
	ghost.modulate = Color(tint.r, tint.g, tint.b, alpha)
	r.add_child(ghost)
	ghost.global_transform = Transform3D(Basis(), at)
	ghost.scale = Vector3(1.2, 0.88, 1.0)
	var cam: = get_viewport().get_camera_3d()
	if not is_zero_approx(roll) and cam != null:

		var back: = cam.global_basis.z
		back.y = 0.0
		back = back.normalized()
		var right: = Vector3.UP.cross(back).normalized()
		ghost.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		ghost.global_basis = (Basis(right, Vector3.UP, back) * Basis(Vector3.BACK, roll)).scaled_local(Vector3(1.2, 0.88, 1.0))
	var tw: = ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, life)
	tw.tween_callback(ghost.queue_free)




func style_a_dust(pos: Vector3, h: float, back: = Vector3.ZERO, count: = 4, size_mult: = 1.0, 
		life: = 0.4, stagger: = 0.0) -> void :
	_ensure_style_a()
	var r: = root()
	if r == null:
		return
	h = maxf(h, 0.1)
	for i in count:
		var mi: = MeshInstance3D.new()
		mi.name = "StyleADust"
		mi.mesh = _sa_quad
		mi.material_override = _sa_puff_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.add_child(mi)
		var lateral: = Vector3(randf_range(-0.06, 0.06) * h, randf_range(0.0, 0.05) * h, 0.0)
		var p0: = pos + lateral + back * (0.4 + 0.25 * float(i))
		mi.global_position = p0
		mi.scale = Vector3.ONE * (2.0 * 0.07 * h * size_mult)
		var delay: = stagger * float(i)
		mi.transparency = 0.0 if delay <= 0.0 else 1.0
		var puff_fn: = func(p: float) -> void :
			var rad: = lerpf(0.07, 0.18, p) * h * size_mult
			mi.scale = Vector3.ONE * (2.0 * rad)
			mi.global_position = p0 + back * (0.16 * h * p) + Vector3(0, 0.1 * h * p, 0)
			mi.transparency = p
		var show_fn: = func() -> void : mi.transparency = 0.0
		var tw: = mi.create_tween()
		if delay > 0.0:
			tw.tween_interval(delay)
			tw.tween_callback(show_fn)
		tw.tween_method(puff_fn, 0.0, 1.0, life)
		tw.tween_callback(mi.queue_free)




func evade_fx(kind: String, at: Vector3, h: float, col: = Color.WHITE, secs: = 0.4, dir: = Vector3.ZERO) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = VfxEvade.new()
	fx.kind = kind
	fx.anchor = at
	fx.body_h = maxf(h, 0.1)
	fx.col = col
	fx.life = secs
	fx.dir = dir
	_sa_root.add_child(fx)





func evade_ghost(spr: Sprite3D, col: Color, alpha: = 0.5, hold: = 0.0, fade: = 0.09) -> void :
	var r: = root()
	if spr == null or spr.texture == null or r == null:
		return
	var g: = spr.duplicate() as Sprite3D
	g.name = "EvadeGhost"
	g.material_overlay = null
	var ghost_mat: = silhouette_sprite_material(spr.texture, Color(col.r, col.g, col.b, alpha), spr.billboard)
	g.material_override = ghost_mat
	g.shaded = false
	g.transparent = true
	g.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	r.add_child(g)
	g.global_transform = spr.global_transform
	g.scale = spr.scale * Vector3(1.1, 0.92, 1.0)
	var tw: = g.create_tween()
	if hold > 0.0:
		tw.tween_interval(hold)
	tw.tween_property(ghost_mat, "shader_parameter/tint_color:a", 0.0, fade)
	tw.tween_callback(g.queue_free)




func rising_dust(pos: Vector3, h: float, strength: = 1.0) -> void :
	_ensure_style_a()
	var r: = root()
	if r == null:
		return
	h = maxf(h, 0.1)
	for i in 9:
		var mi: = MeshInstance3D.new()
		mi.name = "RisingDust"
		mi.mesh = _sa_quad
		mi.material_override = _sa_puff_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.add_child(mi)
		var dx: = (float(i * 37 % 11) / 10.0 - 0.5) * h * 0.55
		var p0: = pos + Vector3(dx, 0.05 * h, 0.0)
		mi.global_position = p0
		mi.transparency = 1.0
		var puff_fn: = func(p: float) -> void :
			var rad: = lerpf(0.08, 0.3, p) * h
			mi.scale = Vector3.ONE * (2.0 * rad)
			mi.global_position = p0 + Vector3(dx * p * 0.8, 0.9 * h * p, 0)
			mi.transparency = 1.0 - (1.0 - p) * 0.48 * strength
		var tw: = mi.create_tween()
		tw.tween_interval(0.026 * i)
		tw.tween_method(puff_fn, 0.0, 1.0, 0.65)
		tw.tween_callback(mi.queue_free)



func camera_punch(zoom: = 0.09) -> void :
	var cam: = get_tree().get_first_node_in_group("camera_rig")
	if cam and cam.has_method("punch"):
		cam.punch(zoom)



func camera_hold(zoom: float) -> void :
	var cam: = get_tree().get_first_node_in_group("camera_rig")
	if cam and cam.has_method("hold_zoom"):
		cam.hold_zoom(zoom)




func wet_aura(body: Node3D, until: float, wet_only: = false) -> void :
	var fx: = body.get_node_or_null("StatDownArrows")
	if fx == null:
		fx = body.get_node_or_null("StatUpArrows")
	if fx == null:
		fx = body.get_node_or_null("WetAura")
	if fx == null:
		fx = StatDownArrows.new()
		fx.name = "WetAura"
		fx.body = body
		fx.age = fx.DURATION
		fx.wet_only = wet_only
		fx.wet_until = until
		body.add_child(fx)
	else:
		fx.wet_until = maxf(fx.wet_until, until)



func mud_aura(body: Node3D, until: float) -> void :
	var fx: = body.get_node_or_null("MudAura")
	if fx == null:
		fx = StatDownArrows.new()
		fx.name = "MudAura"
		fx.body = body
		fx.age = fx.DURATION
		fx.wet_only = true
		fx.mud = true
		fx.wet_until = until
		body.add_child(fx)
	else:
		fx.wet_until = maxf(fx.wet_until, until)


func clear_wet_aura(body: Node3D) -> void :
	for child in body.get_children():
		if child is StatDownArrows:
			child.wet_until = 0.0



func moon_fx(id: String, at: Vector3, h: float, target: Node3D = null) -> Control:
	return preload("res://scripts/vfx_moon.gd").spawn(root(), id, at, h, target)

func moon_drain(user: Node3D, target: Node3D, shares: Array[int]) -> Control:
	var fx: = moon_fx("drain", target.sprite.global_position, target.look_height(), user)
	fx.duration = 1.7
	fx.shares = shares
	fx.add_to_group("drain_return")
	fx.gains.resize(shares.size())
	fx.arrived.resize(shares.size())
	fx._sheet = load("res://assets/vfx/pmd/energy_ball.png")

	fx.mote_arrived.connect( func(_index: int, _amount: int):
		if is_instance_valid(user) and user.alive():
			user.heal_bounce()
			Audio.play_at("sfx/battle/drain_arrive", user.global_position, 0.0, 1.0, true))
	return fx


func moon_heal(body: Node3D) -> Control:
	var fx: = moon_fx("heal", body.sprite.global_position, body.look_height(), body)
	fx.duration = 0.3
	return fx


func moon_sound(from: Vector3, to: Vector3, h: float, speed: float) -> void :
	var fx: = moon_fx("supersonic", from, h)
	fx.destination = to
	fx.flight = from.distance_to(to) / speed
	fx.duration = fx.flight + 0.17



func style_a_rage(body: Node3D) -> Control:
	if get_tree().current_scene == null:
		return null
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_rage.gd").new()
	fx.body = body
	_sa_root.add_child(fx)
	return fx


func style_a_seismic_ground(feet: Vector3, h: float, scorch: = false) -> void :
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_seismic_ground.gd").new()
	fx.anchor = feet
	fx.body_h = h
	fx.scorch = scorch
	_sa_root.add_child(fx)



func style_a_burst(feet: Vector3, h: float, dir: Vector3, cfg: Dictionary, final: = true) -> void :
	if cfg.is_empty() or get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var flat: = Vector3(dir.x, 0.0, dir.z)
	var back: = flat.normalized() * (float(cfg.get("back", 0.1)) * h) if flat.length_squared() > 0.0001 else Vector3.ZERO
	var fx: = preload("res://scripts/vfx_burst.gd").new()
	fx.feet = feet
	fx.body_h = maxf(h, 0.1)
	fx.anchor = feet - back + Vector3.UP * h * 0.5
	fx.cfg = cfg
	fx.final = final
	_sa_root.add_child(fx)



func style_a_sun_gather(user: Node3D, windup: float) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_sun_gather.gd").new()
	fx.user = user
	fx.windup = maxf(windup, 0.05)
	_sa_root.add_child(fx)



func style_a_petal_storm(user: Node3D, radius: float, dur: float) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_petal_storm.gd").new()
	fx.user = user
	fx.radius = radius
	fx.dur = dur
	_sa_root.add_child(fx)



func style_a_stream_art_tell(user: Node3D, cfg: Dictionary, windup: float) -> Control:
	if get_tree().current_scene == null:
		return null
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_stream_art.gd").new()
	fx.user = user
	fx.cfg = cfg
	fx.windup = maxf(windup, 0.05)
	_sa_root.add_child(fx)
	return fx



func style_a_stream_art(user: Node3D, target: Node3D, aim: Vector3, cfg: Dictionary, reach: float, 
		travel: float, dur: float, tick: float) -> Control:
	var fx: Control = null
	for c in get_tree().get_nodes_in_group("style_a_stream_art"):
		if c.user == user and c._fl < 0.0:
			fx = c
	if fx == null:
		fx = style_a_stream_art_tell(user, cfg, 0.05)
	if fx == null:
		return null
	fx.launch(target, aim, reach, travel, dur, tick)
	return fx



func style_a_icicles(user: Node3D, windup: float, cfg: Dictionary) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_icicle.gd").new()
	fx.user = user
	fx.windup = maxf(windup, 0.05)
	fx.cfg = cfg
	_sa_root.add_child(fx)




func style_a_aoe_art(kind: String, user: Node3D, at: Vector3, h: float, windup: float, cfg: = {}) -> Control:
	if get_tree().current_scene == null:
		return null
	var paths: = {"fissure": "res://scripts/vfx_fissure.gd", "boulders": "res://scripts/vfx_boulders.gd", 
		"blades": "res://scripts/vfx_stone_blades.gd", "chasm": "res://scripts/vfx_chasm.gd", 
		"sheer_cold": "res://scripts/vfx_sheer_cold.gd"}
	if not paths.has(kind):
		return null
	_ensure_style_a_layer()
	var fx: Control = load(paths[kind]).new()
	fx.user = user
	fx.anchor = at
	fx.body_h = maxf(h, 0.1)
	fx.windup = maxf(windup, 0.05)
	if "cfg" in fx:
		fx.cfg = cfg
	_sa_root.add_child(fx)
	return fx



func coin_scatter(at: Vector3, h: float) -> void :
	var r: = root()
	if r == null:
		return
	var fx: = preload("res://scripts/vfx_coins.gd").new()
	r.add_child(fx)
	fx.setup(at, h)



func style_a_quake(at: Vector3, h: float, reach: float) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_quake.gd").new()
	fx.anchor = at
	fx.body_h = maxf(h, 0.1)
	fx.reach = maxf(reach, 1.0)
	_sa_root.add_child(fx)
	var ground: = preload("res://scripts/vfx_quake_ground.gd").new()
	root().add_child(ground)
	ground.setup(at, maxf(reach, 1.0))



func style_a_sand_pit(user: Node3D, at: Vector3, h: float, dur: float, tick: float, radius: float, state: = {}) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_sand_pit.gd").new()
	fx.user = user
	fx.anchor = at
	fx.body_h = maxf(h, 0.1)
	fx.dur = dur
	fx.tick = tick
	fx.radius = radius
	fx.state = state
	_sa_root.add_child(fx)



func style_a_thrash(user: Node3D, windup: float) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_thrash.gd").new()
	fx.user = user
	fx.windup = maxf(windup, 0.05)
	_sa_root.add_child(fx)


func style_a_thrash_event(user: Node3D, kind: String, foe: Node3D = null, k: = 0) -> void :
	for fx in get_tree().get_nodes_in_group("style_a_thrash"):
		if fx.user == user:
			if kind == "slash":
				fx.slash(foe, k)
			else:
				fx.finish()



func style_a_arena_fog(user: Node3D, mode: String) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_arena_fog.gd").new()
	fx.user = user
	fx.mode = mode
	_sa_root.add_child(fx)



func style_a_vine(user: Node3D, foe: Node3D, aim: Vector3, reach: float, cut_side: float) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_vine.gd").new()
	fx.user = user
	fx.foe = foe
	fx.aim = aim
	fx.reach = reach
	fx.cut_side = cut_side
	_sa_root.add_child(fx)





func style_a_vine_whip(user: Node3D, foe: Node3D, aim: Vector3, reach: float, k: int, cfg: Dictionary, delay: float, u_hit: float) -> void :

	for n in get_tree().get_nodes_in_group("vine_whip_pending"):
		if is_instance_valid(n) and n.user == user and n.idx == k and not n.launched:
			n.remove_from_group("vine_whip_pending")
			n.launch(foe, aim, reach, delay, u_hit)
			return
	var r: = root()
	if r == null:
		return
	var fx: = preload("res://scripts/vfx_vine_whip.gd").new()
	fx.user = user
	fx.foe = foe
	fx.aim = aim
	fx.reach = reach
	fx.idx = k
	fx.arc = preload("res://scripts/combat/whip_sweep.gd").arc(cfg, k)
	fx.cfg = cfg
	fx.delay = delay
	fx.u_hit = u_hit
	r.add_child(fx)



func style_a_vine_whip_drop_pending(user: Node3D) -> void :
	for n in get_tree().get_nodes_in_group("vine_whip_pending"):
		if is_instance_valid(n) and n.user == user and not n.launched:
			n.queue_free()




func style_a_vine_whip_tell(user: Node3D, vcfg: Dictionary, windup: float, tips: int) -> void :
	var r: = root()
	if r == null:
		return
	for n in get_tree().get_nodes_in_group("vine_whip_pending"):
		if is_instance_valid(n) and n.user == user:
			n.queue_free()
	var cfg: Dictionary = preload("res://scripts/combat/whip_sweep.gd").config(vcfg)
	for k in tips:
		var fx: = preload("res://scripts/vfx_vine_whip.gd").new()
		fx.user = user
		fx.aim = user.aim_dir()
		fx.idx = k
		fx.arc = preload("res://scripts/combat/whip_sweep.gd").arc(cfg, k)
		fx.cfg = cfg
		fx.windup = maxf(windup, 0.05)
		fx.launched = false
		fx.add_to_group("vine_whip_pending")
		r.add_child(fx)



func style_a_facade_tell(user: Node3D, status: String) -> void :
	var r: = root()
	if r == null:
		return
	var fx: = preload("res://scripts/vfx_facade.gd").new()
	fx.user = user
	fx.status = status
	r.add_child(fx)



func style_a_sunny(user: Node3D) -> void :
	var r: = root()
	if r == null:
		return
	var fx: = preload("res://scripts/vfx_sunny.gd").new()
	fx.user = user
	r.add_child(fx)




func style_a_solo_sun(user: Node3D) -> void :
	var fx: = preload("res://scripts/vfx_sunny.gd").new()
	fx.user = user
	fx.solo = true
	root().add_child(fx)


func style_a_moonlight(user: Node3D) -> void :
	var fx: = preload("res://scripts/vfx_sunny.gd").new()
	fx.user = user
	fx.moonlight = true
	root().add_child(fx)


func cosmic_power(user: Node3D) -> void :
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_cosmic_power.gd").new()
	fx.user = user
	_sa_root.add_child(fx)



func style_a_protect(user: Node3D, _secs: float, eye: = false) -> void :
	var r: = root()
	if r == null:
		return
	for n in get_tree().get_nodes_in_group("protect_fx"):
		if is_instance_valid(n) and n.user == user:
			n.queue_free()
	var fx: = preload("res://scripts/vfx_protect.gd").new()
	fx.user = user
	fx.eye = eye
	r.add_child(fx)



func style_a_protect_flash(target: Node3D) -> void :
	for n in get_tree().get_nodes_in_group("protect_fx"):
		if is_instance_valid(n) and n.user == target:
			n.flash()




func style_a_orbs_tell(user: Node3D, windup: float) -> void :
	var r: = root()
	if r == null:
		return
	for n in get_tree().get_nodes_in_group("orbs_pending"):
		if is_instance_valid(n) and n.user == user:
			n.queue_free()
	var fx: = preload("res://scripts/vfx_orbs.gd").new()
	fx.user = user
	fx.windup = maxf(windup, 0.05)
	fx.add_to_group("orbs_pending")
	r.add_child(fx)



func style_a_orbs_release(user: Node3D, pt: Vector3, flight: float, missed: bool) -> void :
	for n in get_tree().get_nodes_in_group("orbs_pending"):
		if is_instance_valid(n) and n.user == user and not n.released:
			n.remove_from_group("orbs_pending")
			n.release(pt, flight, missed)
			return
	var r: = root()
	if r == null:
		return
	var fx: = preload("res://scripts/vfx_orbs.gd").new()
	fx.user = user
	r.add_child(fx)
	fx.release(pt, flight, missed)




func style_a_groove(from: Vector3, to: Vector3, travel: float, cfg: = {}) -> void :
	var r: = root()
	if r == null:
		return
	var fx: = preload("res://scripts/vfx_groove.gd").new()
	r.add_child(fx)
	fx.setup(from, to, travel, cfg)



func style_a_fire_toss(user: Node3D, to: Vector3) -> void :
	var r: = root()
	if r == null:
		return
	var fx: = preload("res://scripts/vfx_fire_toss.gd").new()
	fx.from = Vector3(user.global_position.x, 0.0, user.global_position.z)
	fx.to = Vector3(to.x, 0.0, to.z)
	r.add_child(fx)



func style_a_fire_vortex(foe: Node3D, state: Dictionary, life: float) -> void :
	var r: = root()
	if r == null:
		return
	var fx: = preload("res://scripts/vfx_fire_vortex.gd").new()
	fx.follow = foe
	fx.state = state
	fx.life = life
	r.add_child(fx)



func style_a_seed_shot(user: Node3D, target: Node3D) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_seed_shot.gd").new()
	fx.user = user
	fx.target = target
	_sa_root.add_child(fx)



func style_a_needle(user: Node3D, target: Node3D, k: int, flight: float, size: = 1.0, art: = "needle") -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_needle.gd").new()
	fx.user = user
	fx.target = target
	fx.k = k
	fx.flight = flight
	fx.size_mul = size
	fx.art = art
	_sa_root.add_child(fx)



func style_a_boulder(user: Node3D, target: Node3D, k: int, flight: float) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_boulder_shot.gd").new()
	fx.user = user
	fx.target = target
	fx.k = k
	fx.flight = flight
	_sa_root.add_child(fx)



func style_a_egg_shot(user: Node3D, target: Node3D, k: int, flight: float) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_egg_shot.gd").new()
	fx.user = user
	fx.target = target
	fx.k = k
	fx.flight = flight
	_sa_root.add_child(fx)



func style_a_lockon(user: Node3D, target: Node3D) -> void :
	if get_tree().current_scene == null or not is_instance_valid(target):
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_lockon.gd").new()
	fx.user = user
	fx.target = target
	fx.body_h = maxf(target.look_height(), 0.1)
	_sa_root.add_child(fx)



func style_a_future_sight(user: Node3D, target: Node3D, strike_in: float) -> void :
	if get_tree().current_scene == null or not is_instance_valid(target):
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_future_sight.gd").new()
	fx.user = user
	fx.target = target
	fx.body_h = maxf(target.look_height(), 0.1)
	fx.strike_in = strike_in
	_sa_root.add_child(fx)



func style_a_mirror_coat(user: Node3D, guard: float) -> Control:
	_ensure_style_a_layer()
	var fx: Control = preload("res://scripts/vfx_mirror_coat.gd").new()
	fx.user = user
	fx.guard = guard
	_sa_root.add_child(fx)
	return fx



func style_a_night_shade(user: Node3D, target: Node3D, delay: float) -> void :
	_ensure_style_a_layer()
	var fx: Control = preload("res://scripts/vfx_night_shade.gd").new()
	fx.user = user
	fx.target = target
	fx.delay = delay
	_sa_root.add_child(fx)



func style_a_memento(user: Node3D, target: Node3D) -> void :
	_ensure_style_a_layer()
	var fx: Control = preload("res://scripts/vfx_memento.gd").new()
	fx.user = user
	fx.target = target
	_sa_root.add_child(fx)



func style_a_trick(user: Node3D, target: Node3D, user_item: bool, target_item: bool) -> void :
	if get_tree().current_scene == null or not is_instance_valid(target):
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_trick.gd").new()
	fx.user = user
	fx.target = target
	fx.user_item = user_item
	fx.target_item = target_item
	fx.body_h = maxf(user.look_height(), 0.1)
	_sa_root.add_child(fx)



func style_a_chain(user: Node3D, target: Node3D) -> Control:
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_chain.gd").new()
	fx.user = user
	fx.target = target
	fx.body_h = maxf(user.look_height(), 0.1)
	_sa_root.add_child(fx)
	return fx



func style_a_amnesia(user: Node3D) -> void :
	if get_tree().current_scene == null or not is_instance_valid(user):
		return
	_ensure_style_a_layer()
	var h: float = user.look_height()
	pmd_fx("puff_white", user.global_position + Vector3(0, h * 0.7, 0), user.aim_dir() if user.has_method("aim_dir") else Vector3.RIGHT, {"scale": 0.9})
	var fx: = preload("res://scripts/vfx_amnesia.gd").new()
	fx.user = user
	fx.body_h = maxf(h, 0.1)
	_sa_root.add_child(fx)



func style_a_dragon_dance(user: Node3D) -> void :
	if get_tree().current_scene == null or not is_instance_valid(user):
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_dragon_dance.gd").new()
	fx.user = user
	fx.body_h = maxf(user.look_height(), 0.1)
	_sa_root.add_child(fx)



func style_a_nightmare(target: Node3D) -> Control:
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_nightmare.gd").new()
	fx.target = target
	fx.body_h = maxf(target.look_height(), 0.1)
	_sa_root.add_child(fx)
	return fx



func style_a_role_play(user: Node3D, target: Node3D, ability_name: String) -> void :
	if get_tree().current_scene == null or not is_instance_valid(user) or not is_instance_valid(target):
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_role_play.gd").new()
	fx.user = user
	fx.target = target
	fx.ability_name = ability_name
	_sa_root.add_child(fx)



func style_a_kinesis(user: Node3D, target: Node3D) -> Control:
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_kinesis.gd").new()
	fx.user = user
	fx.target = target
	_sa_root.add_child(fx)
	return fx



func style_a_recover(user: Node3D, h: float) -> void :
	if get_tree().current_scene == null or not is_instance_valid(user):
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_recover.gd").new()
	fx.user = user
	fx.body_h = maxf(h, 0.1)
	_sa_root.add_child(fx)



func style_a_mist(bodies: Array) -> void :
	for b in bodies:
		if not is_instance_valid(b):
			continue
		for old in b.get_children():
			if old.is_in_group("style_a_mist"):
				old.queue_free()
		var fx: Node3D = preload("res://scripts/vfx_mist.gd").new()
		fx.body = b
		fx.add_to_group("style_a_mist")
		b.add_child(fx)



func style_a_perish(user: Node3D, bodies: Array) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_perish.gd").new()
	fx.user = user
	fx.bodies = bodies
	_sa_root.add_child(fx)



func style_a_recycle(user: Node3D) -> void :
	if get_tree().current_scene == null or not is_instance_valid(user):
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_recycle.gd").new()
	fx.user = user
	_sa_root.add_child(fx)



func style_a_tears(user: Node3D, target: Node3D) -> void :
	if get_tree().current_scene == null or not is_instance_valid(target):
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_tears.gd").new()
	fx.user = user
	fx.target = target
	_sa_root.add_child(fx)



func style_a_camouflage(user: Node3D, col: Color) -> void :
	if get_tree().current_scene == null or not is_instance_valid(user):
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_camouflage.gd").new()
	fx.user = user
	fx.col = col
	_sa_root.add_child(fx)



func style_a_refresh(user: Node3D, h: float) -> void :
	if get_tree().current_scene == null or not is_instance_valid(user):
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_refresh.gd").new()
	fx.user = user
	fx.body_h = maxf(h, 0.1)
	_sa_root.add_child(fx)



func style_a_drum(user: Node3D, h: float) -> void :
	if get_tree().current_scene == null or not is_instance_valid(user):
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_drum.gd").new()
	fx.user = user
	fx.body_h = maxf(h, 0.1)
	_sa_root.add_child(fx)



func style_a_soft_boiled(user: Node3D, h: float) -> void :
	if get_tree().current_scene == null or not is_instance_valid(user):
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_soft_boiled.gd").new()
	fx.user = user
	fx.body_h = maxf(h, 0.1)
	_sa_root.add_child(fx)



func style_a_blast(at: Vector3, h: float, radius_m: float) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_blast.gd").new()
	fx.at = at
	fx.body_h = maxf(h, 0.1)
	fx.radius_m = radius_m
	_sa_root.add_child(fx)


func style_a_egg_blast(foe: Node3D, h: float) -> void :
	if get_tree().current_scene == null or not is_instance_valid(foe):
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_egg_blast.gd").new()
	fx.foe = foe
	fx.body_h = maxf(h, 0.1)
	_sa_root.add_child(fx)



func style_a_waterfall(foe: Node3D, h: float) -> void :
	if get_tree().current_scene == null or not is_instance_valid(foe):
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_waterfall.gd").new()
	fx.foe = foe
	fx.body_h = maxf(h, 0.1)
	_sa_root.add_child(fx)


func style_a_guillotine(foe: Node3D, h: float) -> void :
	if get_tree().current_scene == null or not is_instance_valid(foe):
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_guillotine.gd").new()
	fx.foe = foe
	fx.body_h = maxf(h, 0.1)
	_sa_root.add_child(fx)


func style_a_hoof(foe: Node3D, h: float, cfg: = {}) -> void :
	if get_tree().current_scene == null or not is_instance_valid(foe):
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_hoof.gd").new()
	fx.foe = foe
	fx.body_h = maxf(h, 0.1)
	fx.cfg = cfg
	_sa_root.add_child(fx)



func style_a_ingrain(user: Node3D, h: float) -> Control:
	if get_tree().current_scene == null or not is_instance_valid(user):
		return null
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_ingrain.gd").new()
	fx.user = user
	fx.body_h = maxf(h, 0.1)
	_sa_root.add_child(fx)
	return fx



func style_a_tickle(user: Node3D, foe: Node3D) -> void :
	if get_tree().current_scene == null or not is_instance_valid(user) or not is_instance_valid(foe):
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_tickle.gd").new()
	fx.user = user
	fx.foe = foe
	fx.body_h = user.look_height()
	fx.foe_h = foe.look_height()
	_sa_root.add_child(fx)



func style_a_uproar(user: Node3D, h: float, i: = 0) -> void :
	if get_tree().current_scene == null or not is_instance_valid(user):
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_uproar.gd").new()
	fx.user = user
	fx.body_h = maxf(h, 0.1)
	fx.seed_i = i
	_sa_root.add_child(fx)



func style_a_wind_hit(at: Vector3, h: float, cfg: Dictionary, idx: = 0) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_wind_hit.gd").new()
	fx.kind = String(cfg.get("kind", "tri"))
	fx.anchor = at
	fx.body_h = maxf(h, 0.1)
	fx.idx = idx
	_sa_root.add_child(fx)



func style_a_teleport_tell(user: Node3D, windup: float) -> Control:
	if get_tree().current_scene == null:
		return null
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_teleport.gd").new()
	fx.user = user
	fx.windup = maxf(windup, 0.05)
	_sa_root.add_child(fx)
	return fx



func style_a_teleport(user: Node3D, step: Vector3) -> void :
	var fx: Control = null
	for c in get_tree().get_nodes_in_group("style_a_teleport"):
		if c.user == user and c._e < 0.0:
			fx = c
	if fx == null:
		fx = style_a_teleport_tell(user, 0.05)
	if fx != null:
		fx.launch(step)



func style_a_thunder(at: Vector3, h: float, windup: float, caster: Node3D = null) -> Control:
	if get_tree().current_scene == null:
		return null
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_thunder.gd").new()
	fx.anchor = at
	fx.body_h = maxf(h, 0.1)
	fx.windup = windup
	fx.caster = caster
	_sa_root.add_child(fx)
	return fx



func style_a_roundhouse(feet: Vector3, h: float, dir: Vector3) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_roundhouse.gd").new()
	fx.anchor = feet - Vector3(dir.x, 0, dir.z).normalized() * (0.1 * h) + Vector3.UP * (0.5 * h)
	fx.body_h = h
	fx.dir = dir
	_sa_root.add_child(fx)



func style_a_sole_print(feet: Vector3, h: float, dir: Vector3, species: String) -> void :
	if get_tree().current_scene == null:
		return
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_sole_print.gd").new()
	fx.anchor = feet - Vector3(dir.x, 0, dir.z).normalized() * (0.1 * h) + Vector3.UP * (0.5 * h)
	fx.body_h = h
	fx.capture_kick(species)
	_sa_root.add_child(fx)



func style_a_comet(body: Node3D) -> Control:
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_comet.gd").new()
	fx.body = body
	_sa_root.add_child(fx)
	return fx



func style_a_close_barrage(at: Vector3, h: float) -> void :
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_close_barrage.gd").new()
	fx.anchor = at
	fx.body_h = h
	_sa_root.add_child(fx)



func heat_wave(user: Node3D, target: Node3D = null, aim: = Vector3.FORWARD, tell: = false, reaction: = false, final: = false) -> Control:
	_ensure_style_a_layer()
	var fx: = HeatWave.new()
	fx.user = user
	fx.target = target
	fx.aim = aim
	fx.tell = tell
	fx.reaction = reaction
	fx.final = final
	_sa_root.add_child(fx)
	return fx



func fire_blast(user: Node3D, mode: = "tell", anchor: Node3D = null, target: Node3D = null, point: = Vector3.ZERO, h: = 1.0, direction: = Vector3.FORWARD) -> Control:
	_ensure_style_a_layer()
	var fx: = FireBlast.new()
	fx.user = user
	fx.mode = mode
	fx.anchor = anchor
	fx.target = target
	fx.point = point
	fx.body_h = h
	fx.direction = Vector3(direction.x, 0, direction.z).normalized() if mode == "impact" else direction
	_sa_root.add_child(fx)
	return fx



func dragon_rage(user: Node3D, mode: = "tell", anchor: Node3D = null, point: = Vector3.ZERO, h: = 1.0) -> Control:
	_ensure_style_a_layer()
	var fx: = DragonRage.new()
	fx.user = user
	fx.mode = mode
	fx.anchor = anchor
	fx.point = point
	fx.body_h = h
	_sa_root.add_child(fx)
	return fx



func dragon_breath(user: Node3D, target: Node3D = null, aim: = Vector3.FORWARD, mode: = "stream", point: = Vector3.ZERO, h: = 1.0, final: = false, tick_index: = 0) -> Control:
	_ensure_style_a_layer()
	var fx: = DragonBreath.new()
	fx.user = user
	fx.target = target
	fx.aim = aim
	fx.mode = mode
	fx.point = point
	fx.body_h = h
	fx.final = final
	fx.tick_index = tick_index
	_sa_root.add_child(fx)
	return fx



func twister(user: Node3D, target: Node3D = null, aim: = Vector3.FORWARD, point: = Vector3.ZERO, h: = 1.0, final: = false, tick_index: = 0, contact: = false) -> Control:
	_ensure_style_a_layer()
	var fx: = Twister.new()
	fx.user = user
	fx.target = target
	fx.aim = aim
	fx.point = point
	fx.body_h = h
	fx.final = final
	fx.tick_index = tick_index
	fx.contact = contact
	_sa_root.add_child(fx)
	return fx


func windup_dust(body: Node3D, generation: int) -> void :
	_ensure_style_a_layer()
	var fx: = WindupDust.new()
	fx.body = body
	fx.generation = generation
	_sa_root.add_child(fx)



func water_splash(body: Node3D, entering: bool, size_mult: float, opacity: float, at: = Vector3.INF) -> void :
	var fx: = preload("res://scripts/vfx_shore_splash.gd").new()
	fx.body = body
	fx.shore_kind = "entry" if entering else "exit"
	fx.size_mult = size_mult
	fx.anchor = at
	fx.modulate.a = opacity
	var scene: = body.get_tree().current_scene
	(scene if scene != null else body.get_tree().root).add_child(fx)



func turn_dust(body: Node3D, size_mult: = 0.65, opacity: = 0.6, water: = false) -> void :
	_ensure_style_a_layer()
	var fx: = WindupDust.new()
	fx.body = body
	fx.turn = true
	fx.water = water
	fx.size_mult = size_mult
	fx.modulate.a = opacity
	_sa_root.add_child(fx)



func style_a_spore_bomb(user: Node3D, status: = "poison", drop: = false) -> Control:
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_spore_bomb.gd").new()
	fx.user = user
	fx.drop = drop
	fx.powder_status = status
	fx.arena = Battle.arena_rect
	if not fx.arena.has_area():
		fx.arena = Rect2(Vector2(user.global_position.x, user.global_position.z) - Vector2(12, 9), Vector2(24, 18))
	_sa_root.add_child(fx)
	return fx


func mean_look_eye(target: Node3D, art: = "eye") -> Node:
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_mean_look.gd").new()
	fx.art = art
	fx.target = target
	_sa_root.add_child(fx)
	return fx



func disable_seal(target: Node3D) -> Node:
	_ensure_style_a_layer()
	var fx: = DisableFx.new()
	fx.target = target
	_sa_root.add_child(fx)
	return fx


func sing_notes(body: Node3D) -> void :
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_sing.gd").new()
	fx.body = body
	_sa_root.add_child(fx)



func grudge_mask(user: Node3D) -> Node:
	for old in get_tree().get_nodes_in_group("vulpix_seal_fx"):
		if old.kind == "grudge" and old.user == user and old.revenge < 0.0:
			old.queue_free()
	return _vulpix_seal(user, user, "grudge")

func imprison_seals(user: Node3D) -> void :
	var existing: = get_tree().get_nodes_in_group("vulpix_seal_fx")
	for foe in get_tree().get_nodes_in_group("combatant"):
		if foe.side == user.side or not foe.alive() or foe.recalling:
			continue
		var found: = false
		for old in existing:
			if old.kind == "imprison" and old.user == user and old.target == foe and old.ending < 0.0 and not old.is_queued_for_deletion():
				found = true
				break
		if not found:
			_vulpix_seal(user, foe, "imprison")

func imprison_flash(target: Node3D) -> void :
	for fx in get_tree().get_nodes_in_group("vulpix_seal_fx"):
		if fx.kind == "imprison" and fx.target == target and fx.ending < 0.0:
			fx.flash()

func _vulpix_seal(user: Node3D, target: Node3D, kind: String) -> Node:
	var host: = root()
	if host == null:
		return null
	var fx: = preload("res://scripts/vfx_vulpix_seals.gd").new()
	fx.user = user
	fx.target = target
	fx.kind = kind
	host.add_child(fx)
	return fx


func foresight_scan(user: Node3D, target: Node3D, scent: = false) -> Control:
	_ensure_style_a_layer()
	var fx: = preload("res://scripts/vfx_foresight.gd").new()
	fx.scent = scent
	fx.user = user
	fx.target = target
	_sa_root.add_child(fx)
	return fx
