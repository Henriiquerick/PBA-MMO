extends RefCounted






const DATA_FILE: = "res://data/fields.json"

const WET_DRY: = 12.0

const LEAF_COUNT: = 55
const LEAF_LIFETIME: = 4.0
const LEAF_EXTENT: = 5.5

static var _table: = {}



static func data() -> Dictionary:
	if _table.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_FILE))
		_table = parsed if parsed is Dictionary else {}
	return _table


static func field(id: String) -> Dictionary:
	return data().get(id, {})



static func wet_mult(wet: bool, side: String, move_type: String) -> float:
	if not wet:
		return 1.0
	return float(field("wet_body").get(side, {}).get(move_type, 1.0))



static func mud_in(body: Node, move_type: String) -> float:
	if body == null or body.get_meta("mud_until", 0.0) <= Time.get_unix_time_from_system():
		return 1.0
	return float(field("mud_body").get("in", {}).get(move_type, 1.0))



static func is_wet(body: Node) -> bool:
	return body != null and body.get_meta("wet_until", 0.0) > Time.get_unix_time_from_system()





static func in_water(body: Node) -> bool:
	if body == null or body.get("combat") == null:
		return false
	return body.combat.surface() != Water.Surface.GROUND


static func wet_in(body: Node, move_type: String) -> float:
	if in_water(body):


		return wet_mult(true, "in", move_type) if move_type == "electric" else 1.0
	return wet_mult(is_wet(body), "in", move_type)



static func mults_for(active_ids: Array, move_type: String) -> float:
	var out: = 1.0
	for id in active_ids:
		out *= float(field(String(id)).get("buffs", {}).get(move_type, 1.0))
	return out



static func leaf_image() -> ImageTexture:
	var img: = Image.create(16, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in 24:
		for x in 16:
			var u: = (x - 7.5) / 7.5
			var v: = (y - 11.5) / 11.5
			var body_shape: = u * u + v * v * 0.55 <= 1.0
			var taper: = absf(u) <= (1.0 - absf(v)) * 1.15
			if body_shape and taper:
				var edge: = clampf(1.0 - (absf(u) * 0.7 + absf(v) * 0.3), 0.0, 1.0)
				var col: = Color(0.28, 0.68, 0.22).lerp(Color(0.72, 1.0, 0.52), edge)
				if absf(u) < 0.12:
					col = col.darkened(0.28)
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)



static func add_leaves(parent: Node, center: Vector2, ground_y: float) -> CPUParticles3D:
	var leaves: = CPUParticles3D.new()
	leaves.name = "FieldLeaves"
	leaves.amount = LEAF_COUNT
	leaves.lifetime = LEAF_LIFETIME
	leaves.preprocess = 3.0
	leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	leaves.emission_box_extents = Vector3(LEAF_EXTENT, 0.12, LEAF_EXTENT)
	leaves.direction = Vector3(0, 1, 0)
	leaves.spread = 28.0
	leaves.initial_velocity_min = 0.45
	leaves.initial_velocity_max = 1.05
	leaves.gravity = Vector3(0.18, 0.2, 0.1)
	leaves.angular_velocity_min = -150.0
	leaves.angular_velocity_max = 150.0
	leaves.scale_amount_min = 0.55
	leaves.scale_amount_max = 1.05
	leaves.color = Color(0.74, 1.0, 0.6)
	var quad: = QuadMesh.new()
	quad.size = Vector2(0.16, 0.12)
	var mat: = StandardMaterial3D.new()
	mat.albedo_texture = leaf_image()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	mat.emission_enabled = true
	mat.emission = Color(0.4, 1.0, 0.28)
	mat.emission_energy_multiplier = 0.9
	quad.material = mat
	leaves.mesh = quad
	parent.add_child(leaves)
	leaves.global_position = Vector3(center.x, ground_y + 0.22, center.y)
	leaves.emitting = true
	return leaves



static func add_badge(parent: Node, title_text: String, line_text: String, slot: = 0) -> CanvasLayer:

	var kit = load("res://scripts/ui/kit/ui_kit.gd")
	var layer: = CanvasLayer.new()
	layer.name = "FieldBadge"
	layer.layer = 10
	parent.add_child(layer)

	var panel: = PanelContainer.new()
	var sb: = StyleBoxFlat.new()
	sb.bg_color = Color(0.045, 0.085, 0.055, 0.9)
	sb.border_color = Color(0.55, 0.95, 0.45, 0.92)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(22)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.offset_left = -118
	panel.offset_right = 118
	panel.offset_top = 8 + slot * 58
	panel.offset_bottom = 66 + slot * 58
	layer.add_child(panel)

	var box: = VBoxContainer.new()
	box.add_theme_constant_override("separation", -2)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(box)
	var title: = Label.new()
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", kit.title_font())
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.72, 1.0, 0.62))
	box.add_child(title)
	var buff: = Label.new()
	buff.text = line_text
	buff.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	buff.add_theme_font_override("font", kit.body_font())
	buff.add_theme_font_size_override("font_size", 13)
	buff.add_theme_color_override("font_color", Color(0.93, 1.0, 0.9))
	box.add_child(buff)
	return layer
