class_name OptionsScreen
extends Control




signal closed

signal reset_confirmed(home: bool)


const ControlsScreenScript: = preload("res://scripts/ui/controls_screen.gd")

var _win: PkWindow
var _list: PkOptionList
var _speed: PkOptionRow
var _battle_speed: PkOptionRow
var _ai_diff: PkOptionRow
var _music: PkOptionRow
var _sound: PkOptionRow
var _window: PkOptionRow
var _quality: PkOptionRow
var _resolution_info: Label
var _resolution: PkOptionRow
var _tips: PkOptionRow
var _discord: PkOptionRow
var _first_mon: PkOptionRow
var _zoom_battle: PkOptionRow
var _analytics: PkOptionRow
var _perf_log: PkOptionRow
var _controls_row: PkOptionRow
var _controls: Control
var _bindings: Control
var _bindings_row: PkOptionRow
var _reset_row: PkOptionRow
var _dialog: PkDialogBox


func _init() -> void :
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var dim: = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_win = PkWindow.new()
	_win.title = "OPTIONS"
	_win.custom_minimum_size = Vector2(620, 0)
	center.add_child(_win)
	var col: = VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	_win.add_child(col)
	_list = PkOptionList.new()
	col.add_child(_list)
	_speed = PkOptionRow.make("TEXT SPEED", PkOptionRow.Kind.CHOICE, Settings.text_speed, Settings.TEXT_SPEEDS)
	_speed.changed.connect( func(v): Settings.set_value("text_speed", v))
	_battle_speed = PkOptionRow.make("BATTLE SPEED", PkOptionRow.Kind.CHOICE, Settings.battle_speed, Settings.BATTLE_SPEED_NAMES)
	_battle_speed.changed.connect( func(v): Settings.set_value("battle_speed", v))
	_ai_diff = PkOptionRow.make("TRAINER AI", PkOptionRow.Kind.CHOICE, Settings.ai_difficulty, Settings.AI_DIFFICULTY_NAMES)
	_ai_diff.changed.connect( func(v): Settings.set_value("ai_difficulty", v))
	_music = PkOptionRow.make("MUSIC", PkOptionRow.Kind.VOLUME, 8)
	_music.changed.connect( func(v): Audio.set_volume("Music", v / 10.0))
	_sound = PkOptionRow.make("SOUND", PkOptionRow.Kind.VOLUME, 10)
	_sound.changed.connect( func(v):
		Audio.set_volume("SFX", v / 10.0)
		Audio.set_volume("UI", v / 10.0))
	_window = PkOptionRow.make("WINDOW", PkOptionRow.Kind.CHOICE, Settings.window_mode, Settings.WINDOW_MODES)
	_window.changed.connect( func(v): Settings.set_value("window_mode", v))
	_quality = PkOptionRow.make("GRAPHICS", PkOptionRow.Kind.CHOICE, Settings.quality, Settings.QUALITY_NAMES)
	_quality.changed.connect( func(v): Settings.set_value("quality", v))
	_resolution = PkOptionRow.make("RESOLUTION", PkOptionRow.Kind.CHOICE, Settings.resolution, Settings.RESOLUTION_NAMES)
	_resolution.changed.connect( func(v): Settings.set_value("resolution", v))
	_tips = PkOptionRow.make("BATTLE TIPS", PkOptionRow.Kind.TOGGLE, Settings.battle_tips)
	_tips.changed.connect( func(v): Settings.set_value("battle_tips", v))
	_discord = PkOptionRow.make("DISCORD STATUS", PkOptionRow.Kind.TOGGLE, Settings.discord)
	_discord.changed.connect( func(v): Settings.set_value("discord", v))
	_first_mon = PkOptionRow.make("SEND FIRST POKÉMON", PkOptionRow.Kind.TOGGLE, Settings.first_mon)
	_first_mon.changed.connect( func(v): Settings.set_value("first_mon", v))
	_zoom_battle = PkOptionRow.make("CINEMATIC BATTLES", PkOptionRow.Kind.TOGGLE, Settings.zoom_battle)
	_zoom_battle.changed.connect( func(v): Settings.set_value("zoom_battle", v))

	_analytics = PkOptionRow.make("SEND PLAY DATA", PkOptionRow.Kind.TOGGLE, Settings.analytics == 1)
	_analytics.changed.connect( func(v): Analytics.set_consent(v, "options"))
	_bindings_row = PkOptionRow.make("KEY BINDINGS", PkOptionRow.Kind.ACTION, 0)
	_bindings_row.activated.connect(_open_bindings)
	_controls_row = PkOptionRow.make("CONTROLS", PkOptionRow.Kind.ACTION, 0)
	_controls_row.activated.connect(_open_controls)
	var rows: = [_speed, _battle_speed, _ai_diff, _music, _sound, _window, _quality, _resolution, _tips, _first_mon, _zoom_battle, _analytics, _bindings_row, _controls_row]
	if DiscordPresence.available:
		rows.insert(rows.find(_analytics) + 1, _discord)


	if Debug.enabled or SpikeLog.on():
		_perf_log = PkOptionRow.make("PERF LOG", PkOptionRow.Kind.TOGGLE, SpikeLog.on())
		_perf_log.changed.connect( func(v):
			SpikeLog.set_on(bool(v))
			if not bool(v):
				SpikeLog.dump())
		rows.append(_perf_log)

	if Game.get_player() != null and not Game.daily_build:
		_reset_row = PkOptionRow.make("RESET POSITION", PkOptionRow.Kind.ACTION, 0)
		_reset_row.activated.connect(_reset_position)
		rows.append(_reset_row)
	if OS.has_feature("no_analytics"):
		rows.erase(_analytics)
		_analytics.free()
	if OS.has_feature("mobile"):
		rows.erase(_resolution)
		_resolution.free()
	for r in rows:
		_list.add_row(r)

	if rows.size() > 13:
		_list.add_theme_constant_override("separation", 0)
	_resolution_info = Label.new()
	_resolution_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_resolution_info.add_theme_font_size_override("font_size", 14)
	col.add_child(_resolution_info)
	var hints: = PkHintBar.new()
	hints.set_hints([[["pk_up", "pk_down"], "Choose"], [["pk_left", "pk_right"], "Change"], ["pk_ok", "Open"], ["pk_back", "Back"]])
	hints.size_flags_horizontal = Control.SIZE_SHRINK_END
	col.add_child(hints)
	_controls = ControlsScreenScript.new()
	_controls.closed.connect( func():
		_win.visible = true
		_list.active = true)
	add_child(_controls)
	_bindings = preload("res://scripts/ui/key_bindings_screen.gd").new()
	_bindings.closed.connect( func():
		_win.visible = true
		_list.active = true)
	add_child(_bindings)
	_list.active = false
	_list.cancelled.connect(_close)
	_dialog = PkDialogBox.new()
	_dialog.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_dialog.offset_left = 120
	_dialog.offset_right = -120
	_dialog.offset_top = -190
	_dialog.offset_bottom = -30
	add_child(_dialog)


func _ready() -> void :
	Settings.changed.connect(_refresh_display_info)
	get_window().size_changed.connect(_refresh_display_info)
	_refresh_display_info()


func _refresh_display_info(_key: = "") -> void :

	_resolution_info.text = Settings.display_summary()


func open() -> void :
	_speed.set_value_silent(Settings.text_speed)
	_battle_speed.set_value_silent(Settings.battle_speed)
	_ai_diff.set_value_silent(Settings.ai_difficulty)
	_music.set_value_silent(roundi(Audio.get_volume("Music") * 10.0))
	_sound.set_value_silent(roundi(Audio.get_volume("SFX") * 10.0))
	_window.set_value_silent(Settings.window_mode)
	_quality.set_value_silent(Settings.quality)
	if is_instance_valid(_resolution):
		_resolution.set_value_silent(Settings.resolution)
	_tips.set_value_silent(Settings.battle_tips)
	_first_mon.set_value_silent(Settings.first_mon)
	_zoom_battle.set_value_silent(Settings.zoom_battle)
	if is_instance_valid(_analytics):
		_analytics.set_value_silent(Settings.analytics == 1)
	if is_instance_valid(_perf_log):
		_perf_log.set_value_silent(SpikeLog.on())
	_refresh_display_info()
	visible = true
	UiKit.sfx("menu_open")
	UiKit.pop_in(_win)
	_list.active = true



func _reset_position() -> void :
	if Battle.in_battle:
		UiKit.sfx("menu_close")
		return
	_list.active = false
	var pick: String = await _dialog.ask_choice("", "Stuck? Where should you go?", [
		{"id": "center", "label": "LAST POKéMON CENTER"}, 
		{"id": "home", "label": "HOME (PALLET TOWN)"}, 
		{"id": "cancel", "label": "CANCEL"}])
	if pick == "" or pick == "cancel":
		_list.active = true
		return
	var home: = pick == "home"
	var question: = "Go home to Pallet Town?" if home else "Go to the last Pokémon Center?"
	if not await _dialog.ask_yes_no("", question + " Your position will be reset."):
		_list.active = true
		return
	reset_confirmed.emit(home)


func _open_bindings() -> void :
	_list.active = false
	_win.visible = false
	_bindings.open()


func _open_controls() -> void :
	_list.active = false
	_win.visible = false
	_controls.open()


func _close() -> void :
	_list.active = false
	UiKit.sfx("menu_close")
	await UiKit.pop_out(_win)
	visible = false
	_win.visible = true
	closed.emit()
