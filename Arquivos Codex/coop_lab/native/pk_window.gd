class_name PkWindow
extends PanelContainer



@export var title: = "":
	set(v):
		title = v
		_apply_title_margin()
		queue_redraw()


func _init() -> void :
	theme = UiKit.theme()
	UiKit.connect_version(_on_version)
	_apply_title_margin()


func _on_version() -> void :
	queue_redraw()



func _apply_title_margin() -> void :
	if title == "":
		remove_theme_stylebox_override("panel")
		return
	var sb: = UiKit.window_box()
	sb.content_margin_top += 12
	add_theme_stylebox_override("panel", sb)


func _draw() -> void :
	if title == "":
		return
	var f: = UiKit.header_font()
	var fs: = UiKit.SIZE_SMALL
	var w: = f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 34.0
	var tab: = Rect2(Vector2(20, - fs * 0.9), Vector2(w, fs + 14))
	UiKit.skew_rect(self, tab, UiKit.accent(), UiKit.accent_border())

	draw_string(f, tab.position + Vector2(17 + UiKit.skew_dx(tab.size.y) * 0.5, fs + 5), 
		title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiKit.WHITE)
