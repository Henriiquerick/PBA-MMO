extends Control


const UI: = preload("res://scripts/ui/ui_draw.gd")
const ExpMath: = preload("res://scripts/ui/exp_bar_math.gd")
const Growth: = preload("res://scripts/stats/growth.gd")
const StatCalc: = preload("res://scripts/stats/stat_calc.gd")
const Dex: = preload("res://scripts/dex.gd")
const DURATION: = 10.0
const FILL_SECONDS: = 1.4
const WIDTH: = 320.0
const TOP: = 110.0
const PAGE_SIZE: = 3

var rows: Array = []
var payout: = 0
var elapsed: = 0.0
var _level_announced: = false
var _filling: = false

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

func _exit_tree() -> void :

	var audio: = get_node_or_null("/root/Audio")
	if _filling and audio:
		audio.stop_loop("exp_fill", 0.06)

func _unhandled_input(event: InputEvent) -> void :
	if visible and event.is_action_pressed("confirm"):
		dismiss()
		get_viewport().set_input_as_handled()

func show_results(results: Array, ev_results: Dictionary, money: int) -> void :
	dismiss()
	var merged: = {}
	for result in results:
		var mon: RefCounted = result.mon
		if not merged.has(mon):
			merged[mon] = {"gain": 0, "events": []}
		merged[mon].gain += int(result.gain)
		merged[mon].events.append_array(result.events)
	for mon in ev_results:
		if not merged.has(mon):
			merged[mon] = {"gain": 0, "events": []}
	for mon in merged:
		var reward: Dictionary = merged[mon]
		var details: Array = []
		var evs: Dictionary = ev_results.get(mon, {})
		var known: Array = Game.state.ev_known()
		var hidden: = 0
		for stat in StatCalc.STATS:
			if int(evs.get(stat, 0)) > 0:
				if known.has(stat):
					details.append("+%d %s EV" % [evs[stat], StatCalc.STAT_NAMES[stat]])
				else:
					hidden += int(evs[stat])
		if hidden > 0:
			details.append("+%d EV" % hidden)
		for event in reward.events:
			if event.type == "move" and event.learned:
				details.append("Learned %s" % Dex.move(event.move).get("name", event.move))
		rows.append({"name": String(mon.display_name), "growth": String(mon.growth), 
			"from": maxi(0, int(mon.xp) - int(reward.gain)), "to": int(mon.xp), 
			"gain": int(reward.gain), "details": details})
	payout = money
	elapsed = 0.0
	_level_announced = false
	visible = not rows.is_empty() or payout > 0
	_filling = visible and rows.any( func(r): return r.gain > 0)
	if _filling:
		Audio.start_loop("exp_fill", "sfx/battle/exp_fill")
	queue_redraw()

func dismiss() -> void :
	if _filling:
		Audio.stop_loop("exp_fill", 0.06)
	_filling = false
	visible = false
	rows.clear()

func xp_at(row: Dictionary) -> int:
	return roundi(lerpf(float(row.from), float(row.to), smoothstep(0.0, FILL_SECONDS, elapsed)))

func _process(delta: float) -> void :
	if not visible:
		return
	if Battle.in_battle:
		dismiss()
		return

	elapsed += delta / maxf(Engine.time_scale, 0.001)
	if elapsed >= DURATION:
		dismiss()
		return
	if _filling and elapsed >= FILL_SECONDS:
		Audio.stop_loop("exp_fill", 0.06)
		_filling = false
	if not _level_announced:
		for row in rows:
			if ExpMath.level_at(row.growth, xp_at(row)) > ExpMath.level_at(row.growth, row.from):
				_level_announced = true
				Audio.jingle("music/level_up", true)
				break
	var enter: = 1.0 - pow(1.0 - clampf(elapsed / 0.25, 0, 1), 3)
	var vp: = get_viewport_rect().size
	var inset: = 20.0
	var hud: = get_parent()
	if hud and hud.party_orbs and hud.party_orbs.visible:
		inset += hud.party_orbs.panel_size().x + 14.0
	position = Vector2(vp.x - WIDTH - inset + (1.0 - enter) * (WIDTH + inset), TOP)
	modulate.a = minf(1.0, (DURATION - elapsed) / 0.3)
	queue_redraw()

func _draw() -> void :
	var pages: = maxi(1, ceili(float(rows.size()) / PAGE_SIZE))
	var page: = mini(pages - 1, int(elapsed / (DURATION / pages)))
	var first: = page * PAGE_SIZE
	var last: = mini(first + PAGE_SIZE, rows.size())
	var height: = 112.0 + (26.0 if payout > 0 else 0.0)
	for i in range(first, last):
		height += 78.0 + rows[i].details.size() * 20.0
	size = Vector2(WIDTH, height)
	UI.rounded(self, Rect2(0, 3, WIDTH, height), Color(0, 0, 0, 0.25), 9)
	UI.rounded(self, Rect2(Vector2.ZERO, size), Color(UiKit.SLATE_900, 0.95), 9, 2, UiKit.SLATE_700)
	UI.rounded(self, Rect2(12, 15, 4, 20), UiKit.PP_BLUE, 2)
	UI.text(self, Vector2(26, 30), "BATTLE LOG", 16, UiKit.SLATE_200, 0, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.header_font())
	if pages > 1:
		UI.text(self, Vector2(WIDTH - 52, 30), "%d/%d" % [page + 1, pages], 12, UiKit.DIM, 0)
	var y: = 54.0
	for i in range(first, last):
		var row: Dictionary = rows[i]
		var xp: = xp_at(row)
		var lv: = ExpMath.level_at(row.growth, xp)
		var name: = String(row.name)
		while name.length() > 1 and UI.text_width(name, 17, UiKit.header_font()) > 145:
			name = name.left(-1)
		var icon: = Vector2(25, y + 13)
		draw_polyline(PackedVector2Array([icon + Vector2(0, -12), icon + Vector2(12, 0), icon + Vector2(0, 12), icon + Vector2(-12, 0), icon + Vector2(0, -12)]), UiKit.AMBER, 2, true)
		draw_polyline(PackedVector2Array([icon + Vector2(-4, 2), icon + Vector2(0, -3), icon + Vector2(4, 2)]), UiKit.AMBER, 2, true)
		UI.text(self, Vector2(48, y + 16), name, 17, UiKit.WHITE, 0, HORIZONTAL_ALIGNMENT_LEFT, 145, UiKit.header_font())
		UI.text(self, Vector2(200, y + 16), "+%d EXP" % row.gain, 16, UiKit.AMBER, 0, HORIZONTAL_ALIGNMENT_RIGHT, 100, UiKit.header_font())
		UI.bar(self, Rect2(48, y + 29, WIDTH - 68, 6), ExpMath.ratio(row.growth, xp), UiKit.AMBER)
		UI.text(self, Vector2(48, y + 53), "Lv. %d" % lv, 12, UiKit.SLATE_200, 0, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.body_font())
		var progress: = "MAX LEVEL"
		if lv < Growth.MAX_LEVEL:
			var lo: = Growth.exp_for_level(row.growth, lv)
			var hi: = Growth.exp_for_level(row.growth, lv + 1)
			progress = "%d / %d EXP" % [xp - lo, hi - lo]
		UI.text(self, Vector2(94, y + 53), progress, 12, UiKit.DIM, 0, HORIZONTAL_ALIGNMENT_RIGHT, WIDTH - 114, UiKit.body_font())
		var start_lv: = ExpMath.level_at(row.growth, row.from)
		if lv > start_lv:
			UI.text(self, Vector2(88, y + 53), "↑", 12, UiKit.AMBER, 0)
		y += 72
		for detail in row.details:
			var color: = UiKit.PP_BLUE if String(detail).begins_with("Learned") else Color("9aef73")
			draw_circle(Vector2(25, y + 7), 3, color)
			UI.text(self, Vector2(48, y + 12), detail, 13, UiKit.SLATE_200, 0, HORIZONTAL_ALIGNMENT_LEFT, WIDTH - 68, UiKit.body_font())
			y += 20
		y += 6
	if payout > 0:
		UI.text(self, Vector2(20, y + 15), "+%s won" % GameState.format_money(payout), 15, UiKit.AMBER, 0, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.header_font())
	UI.rounded(self, Rect2(20, height - 23, WIDTH - 64, 3), UiKit.SLATE_700, 2)
	UI.rounded(self, Rect2(20, height - 23, (WIDTH - 64) * (1.0 - elapsed / DURATION), 3), UiKit.PP_BLUE, 2)
	UI.text(self, Vector2(WIDTH - 36, height - 17), "%ds" % ceili(DURATION - elapsed), 12, UiKit.DIM, 0, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.body_font())
	UI.key_pill(self, Vector2(30, height - 48), Controls.key_label("confirm"), 18)
	UI.text(self, Vector2(46, height - 43), "to dismiss", 12, UiKit.DIM, 0, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.body_font())
