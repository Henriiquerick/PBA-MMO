extends Control

var field: Node
var arena: Rect2
var age: = 0.0
var sparkles: Texture2D = preload("res://assets/vfx/pmd/captivate_sparkles.png")

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("battle_field_fx")

func _process(delta: float) -> void :
	age += delta
	queue_redraw()

func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(field):
		return
	for i in range(32):
		var u: = fposmod(i * 0.61803398875 + 0.17, 1.0)
		var v: = fposmod(i * 0.41421356237 + 0.29, 1.0)
		var p: = Vector3(arena.position.x + u * arena.size.x, 0.035, arena.position.y + v * arena.size.y)
		if cam.is_position_behind(p):
			continue
		var at: = cam.unproject_position(p)
		if field.scent:
			p.y += 0.2 + 0.3 * sin(age * 0.6 + i)
			at = cam.unproject_position(p)
			var hp: = absf(cam.unproject_position(p + Vector3.UP).y - at.y)
			var fade: = 0.12 + 0.06 * sin(age + i)
			draw_circle(at, hp * 0.42, Color(0.94, 0.42, 0.65, fade))
			var frame: = int(age * 22.0 + i * 3) % 12
			draw_texture_rect_region(sparkles, Rect2(at - Vector2.ONE * hp * 0.35, Vector2.ONE * hp * 0.7), Rect2(frame * 64, 0, 64, 64), Color(1, 0.8, 0.9, 0.65))
