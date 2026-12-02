extends Node




















signal tracked(event: String, props: Dictionary)

const DATA_PATH: = "res://data/analytics.json"
const DEFAULT_HOST: = "https://api-eu.mixpanel.com"

const BLOCKED_KEYS: = ["name", "player_name", "rival_name", "user_name", "user", "path", "file_path"]


const MIXPANEL_ONLY: = ["token", "$insert_id", "time", "distinct_id"]

const STORY_FLAGS: = ["oak_stopped", "starter_chosen", "rival_battle_done", "has_parcel", 
	"parcel_delivered", "has_pokedex", "old_man_lesson", "demo_end_seen"]
const BACKOFF_START: = 5.0
const BACKOFF_MAX: = 120.0
const PERF_WAIT: = 10.0
const PERF_SECS: = 5.0
const MAX_ERRORS: = 3
const AsyncAssets: = preload("res://scripts/async_assets.gd")
const DexData: = preload("res://scripts/dex.gd")
const StatData: = preload("res://scripts/stats/stat_calc.gd")
static var _crypto: = Crypto.new()



var enabled: = false

var debug_force: = false
var data: = {}
var queue: Array = []

var id_path: = "user://analytics.cfg"
var max_batch: = 50
var flush_secs: = 30.0
var queue_cap: = 500

var distinct_id: = ""


var duckpanel: Node = null
var session_id: = ""
var session_start: = 0.0
var _consent: = 0
var _consent_sent: = false
var _notice_shown: = false
var _first_launch: = true
var _last_zone: = ""
var _inflight: = false
var _sent: = 0
var _backoff: = 0.0
var _retry_delay: = 0.0
var _flush_t: = 0.0
var _send_generation: = 0
var _errors: = 0
var _in_error: = false
var _shut: = false
var _app_sent: = false
var _last_mode: = ""
var _last_device_t: = -10.0
var _quitting: = false
var _http: HTTPRequest
var _profile_http: HTTPRequest
var _device_props: = {}
var _build_start: = {}
var _perf_wait: = -1.0
var _perf_left: = 0.0
var _perf_zone: = ""
var _perf_samples: Array = []


const BATTLE_COUNTERS: = ["battles_total", "battles_wild", "battles_trainer", "battles_won", 
	"battles_lost", "battles_abandoned", "faints_total"]
var _battles: = {}


class _ErrLogger extends Logger:
	var host: Node

	func _init(h: Node) -> void :
		host = h


	func _log_error(function: String, file: String, line: int, msg: String, _rationale: String, 
			_editor_notify: bool, _error_type: int, _backtrace: Array) -> void :
		if host != null:
			host._on_error(function, file, line, msg)


func _ready() -> void :
	if OS.has_feature("no_analytics"):
		set_process(false)
		return
	_load_data()
	device_properties()
	_load_id()
	_first_launch = not FileAccess.file_exists(id_path)
	if distinct_id == "":
		distinct_id = _uuid()
		_save_id()
	_consent = _settings_analytics()
	if _consent == 0:
		_consent = 1
	var args: = OS.get_cmdline_user_args() + OS.get_cmdline_args()
	debug_force = "--analytics-debug" in args
	var dbg: = _autoload("Debug")
	var checkpoint: = ("--start=" in " ".join(args)) or (dbg != null and String(dbg.checkpoint) != "")
	enabled = DisplayServer.get_name() != "headless" and not checkpoint\
	and not ("--no-analytics" in args) and (debug_force or dbg == null or not dbg.enabled)
	set_process(enabled)
	if enabled:
		get_tree().auto_accept_quit = false
	if enabled and _consent == 1:
		_init_duckpanel()
	_http = HTTPRequest.new()
	_http.use_threads = OS.has_feature("threads")
	_http.timeout = 20.0
	_http.request_completed.connect(_on_request_completed)
	add_child(_http)
	_profile_http = HTTPRequest.new()
	_profile_http.use_threads = OS.has_feature("threads")
	_profile_http.timeout = 20.0
	_profile_http.request_completed.connect(_on_profile_completed)
	add_child(_profile_http)
	session_id = _uuid()
	session_start = Time.get_unix_time_from_system()
	var settings: = _autoload("Settings")
	if settings != null:
		settings.changed.connect(_on_setting_changed)
	get_tree().node_added.connect(_on_node_added)
	Controls.on_device_changed(_on_device_changed)
	OS.add_logger(_ErrLogger.new(self))
	_last_mode = _input_mode()




func track(event: String, props: = {}) -> void :
	if OS.has_feature("no_analytics"):
		return
	tracked.emit(event, props)
	if not enabled or _consent != 1 or _shut:
		return
	queue.append(build_event(event, props))
	_forward_event(queue[-1])
	_trim()
	if queue.size() >= max_batch:
		flush.call_deferred()




func count_battle(kind: String, result: String) -> void :
	if OS.has_feature("no_analytics") or not enabled or _consent != 1 or _shut:
		return
	_bump("battles_total", 1)
	_bump("battles_wild" if kind == "wild" else "battles_trainer", 1)
	match result:
		"won": _bump("battles_won", 1)
		"lost": _bump("battles_lost", 1)
		"aborted": _bump("battles_abandoned", 1)
	_save_id()


func _bump(key: String, n: int) -> void :
	_battles[key] = int(_battles.get(key, 0)) + n




func count_faint() -> void :
	if OS.has_feature("no_analytics") or not enabled or _consent != 1 or _shut:
		return
	_bump("faints_total", 1)
	_save_id()



func needs_notice() -> bool:
	return enabled and not _notice_shown and _consent != 2



func notice_acknowledged() -> void :
	if OS.has_feature("no_analytics"):
		return
	_notice_shown = true
	_consent_sent = true
	_save_id()
	var settings: = _autoload("Settings")
	if settings != null and settings.analytics != 1:
		settings.set_value("analytics", 1)
	track("analytics_consent", {"source": "notice"})



func set_consent(yes: bool, source: String) -> void :
	if OS.has_feature("no_analytics"):
		return
	_consent = 1 if yes else 2
	if not yes:
		queue.clear()
		for k in _battles:
			_battles[k] = 0
		_send_generation += 1
		if _http != null:
			_http.cancel_request()
		if _profile_http != null:
			_profile_http.cancel_request()
		_inflight = false
		_sent = 0

		if duckpanel != null and duckpanel.has_method("opt_out"):
			duckpanel.call("opt_out")
	else:

		if duckpanel == null:
			_init_duckpanel()
		elif duckpanel.has_method("opt_in") and bool(duckpanel.call("is_opted_out")):
			duckpanel.call("opt_in")
	var settings: = _autoload("Settings")
	if settings != null:
		settings.set_value("analytics", _consent)
	track("analytics_consent", {"source": source, "on": yes})



func app_opened(new_daily_user: = false) -> void :
	if OS.has_feature("no_analytics"):
		return
	if _app_sent or not enabled or _consent != 1:
		return
	_app_sent = true
	if new_daily_user and _first_launch:
		track("new_user", {"source": "daily"})
	var size: = DisplayServer.window_get_size()
	track("app_opened", {
		"first_launch": _first_launch, 
		"screen_w": size.x, "screen_h": size.y, 
		"renderer": RenderingServer.get_current_rendering_method(), 
		"gpu": RenderingServer.get_video_adapter_name(), 
		"ram_mb": int(float(OS.get_memory_info().get("physical", 0)) / 1048576.0), 
		"locale": OS.get_locale(), 
		"device_model": OS.get_model_name(), 
		"os_version": OS.get_version(), 
		"touch_available": DisplayServer.is_touchscreen_available(), 
		"touch_forced": Controls.emulate_touch, 
	})
	send_profile()
	flush.call_deferred()




func send_profile() -> void :
	if not enabled or _consent != 1 or _profile_http == null or not is_inside_tree():
		return
	var records: = profile_records()
	_forward_profile(records)
	var generation: = _send_generation
	var body: String = await AsyncAssets.cpu(body_for.bind(records))
	if generation != _send_generation or not enabled or _consent != 1 or not is_inside_tree():
		return
	if debug_force:
		print("[analytics] POST profile")
	var error: = _profile_http.request(engage_url(), HEADERS, HTTPClient.METHOD_POST, body)
	if error != OK:
		push_warning("[analytics] Profile request could not start: %s" % error_string(error))


func profile_records() -> Array:
	_load_data()
	var now: = int(Time.get_unix_time_from_system())
	var identity: = {
		"$token": String(data.get("token", "")), 
		"$distinct_id": distinct_id, 
	}
	var device: = device_properties()
	var props: = sanitize({
			"platform": String(device["$os"]).to_lower(), 
			"os_version": device["$os_version"], 
			"device_model": device["$model"], 
			"locale": OS.get_locale(), 
			"build_version": String(ProjectSettings.get_setting("application/config/version", "")), 
			"input_mode": _input_mode(), 
			"last_seen": now, 
		})
	props.merge(device)


	var add: = {"launch_count": 1}
	for k in _battles:
		if int(_battles[k]) > 0:
			add[k] = int(_battles[k])
	return [identity.merged({"$set": props}), 
		identity.merged({"$set_once": {"first_seen": now}}), 
		identity.merged({"$add": add})]


func _on_profile_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void :
	if not enabled or _consent != 1:
		return
	var reply = JSON.parse_string(body.get_string_from_utf8()) if not body.is_empty() else null
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or not (reply is Dictionary) or int(reply.get("status", 0)) != 1:
		push_warning("[analytics] Profile update failed (HTTP %d): %s" % [code, 
			String(reply.get("error", "no valid response")) if reply is Dictionary else "no valid response"])
	else:

		for k in _battles:
			_battles[k] = 0
		_save_id()
		if debug_force:
			print("[analytics] Profile accepted")


func device_properties() -> Dictionary:
	if _device_props.is_empty():
		_device_props = {"$os": OS.get_name(), "$os_version": OS.get_version(), "$model": OS.get_model_name()}
	return _device_props



func quit_game() -> void :
	if _quitting:
		return
	_quitting = true
	_shut = true
	get_tree().quit()






func build_event(event: String, props: Dictionary) -> Dictionary:
	_load_data()
	var p: = super_props()
	var clean: = sanitize(props)
	for k in clean:
		p[k] = clean[k]
	p["time"] = int(Time.get_unix_time_from_system())
	p["$insert_id"] = _uuid()
	return {"event": event, "properties": p}



func sanitize(props: Dictionary) -> Dictionary:
	var out: = {}
	var names: = _player_names()
	for k in props:
		if BLOCKED_KEYS.has(k):
			continue
		var v = props[k]
		out[k] = _redact(v, names) if v is String and not _canonical_value(String(k), v) else v
	return out




static func _canonical_value(key: String, value: String) -> bool:
	match key:
		"binding_context": return value in ["menu", "battle", "overworld"]
		"binding_device": return value in ["keyboard", "mouse", "controller", "all"]
		"binding_action": return Controls.ACTIONS.has(value) or value in Controls.binding_actions("battle")
		"binding_label":
			for action in InputMap.get_actions():
				for event in InputMap.action_get_events(action):
					if Controls.event_label(event) == value:
						return true
			for context in ["menu", "battle", "overworld"]:
				for action in Controls.binding_actions(context):
					for event in Controls.binding_events(action, context):
						if Controls.event_label(event) == value:
							return true
			return false
		"species", "foe_species", "fighter_species", "target_species", "opponent_species", "rental_species":
			return not DexData.species(value).is_empty()
		"move_id": return not DexData.move(value).is_empty()
		"ability": return not DexData.ability(value).is_empty()
		"nature": return StatData.NATURES.has(value)
		"attempt_id": return value.length() == 32 and value.is_valid_hex_number(false)
		"balance_data_hash": return value.length() == 64 and value.is_valid_hex_number(false)
		"actor_id", "target_id": return value in ["player_1", "player_2", "player_3", "opponent_1", "opponent_2", "opponent_3"]
		"side", "target_side": return value in ["player", "opponent"]
		"difficulty": return value in ["easy", "medium", "hard"]
		"battle_speed": return value in ["fast", "slow"]
		"result": return value in ["won", "lost", "fled", "caught", "aborted", "abandoned", "unavailable"]
		"category": return value in ["physical", "special", "status"]
		"move_type": return value in ["normal", "fire", "water", "grass", "electric", "flying", "ground", "dark", "poison", "bug", "psychic", "fighting", "rock", "ghost", "dragon", "steel", "ice"]
		"kind": return value in ["dash", "arc", "multi_arc", "whip", "projectile", "homing", "stream", "beam", "aoe_self", "aoe_target", "zone", "self_buff", "debuff_aoe", "clones", "transform"]
		"source": return value == "daily"
		"mode": return value in ["rental", "underdog"]
		"arena_id": return value in ["neutral", "water"]
		"day": return value.length() == 10 and value[4] == "-" and value[7] == "-" and value.replace("-", "").is_valid_int()
		"challenge_id": return value.begins_with("daily_tower_") and _canonical_value("day", value.trim_prefix("daily_tower_"))
	return false



func super_props() -> Dictionary:
	var p: = {
		"token": String(data.get("token", "")), 
		"session_id": session_id, 
		"session_seconds": int(Time.get_unix_time_from_system() - session_start), 
		"platform": OS.get_name().to_lower(), 
		"build_version": String(ProjectSettings.get_setting("application/config/version", "")), 
		"input_mode": _input_mode(), 
	}
	p.merge(device_properties())
	if distinct_id != "":
		p["distinct_id"] = distinct_id
	var game: = _autoload("Game")
	if game != null:
		var st = game.state
		var tower: = _autoload("BattleTower")
		if tower != null and tower.story_state != null:
			st = tower.story_state
		p["play_time_min"] = int(st.play_time / 60.0)
		p["badges"] = st.badges.size()
		p["party_size"] = st.party.size()
		p["party_top_level"] = _top_level(st.party)
		p["dex_caught"] = st.dex_caught.size()
		var cp: = checkpoint_of(st.flags)
		if cp != "":
			p["checkpoint"] = cp
	var settings: = _autoload("Settings")
	if settings != null:
		p["quality"] = String(settings.QUALITY_NAMES[settings.quality]).to_lower()
	var z: = _zone()
	if z != "":
		p["zone"] = z
	return p



static func checkpoint_of(flags: Dictionary) -> String:
	var out: = ""
	for f in STORY_FLAGS:
		if flags.get(f, false):
			out = f
	return out







const HEADERS: = ["Content-Type: application/x-www-form-urlencoded"]


static func body_for(batch: Array) -> String:
	return "data=" + JSON.stringify(batch).uri_encode()


func api_url() -> String:
	return "%s/track?ip=1" % String(data.get("api_host", DEFAULT_HOST)).trim_suffix("/")


func engage_url() -> String:
	return "%s/engage?ip=1&strict=1&verbose=1" % String(data.get("api_host", DEFAULT_HOST)).trim_suffix("/")


func flush() -> void :
	if not enabled or _consent != 1 or _inflight or _backoff > 0.0 or queue.is_empty() or _http == null or not is_inside_tree():
		return
	_inflight = true
	_sent = mini(queue.size(), mini(max_batch, queue_cap))
	var generation: = _send_generation
	var body: String = await AsyncAssets.cpu(body_for.bind(queue.slice(0, _sent).duplicate(true)))
	if generation != _send_generation or not enabled or _consent != 1 or not is_inside_tree():
		return
	if debug_force:
		print("[analytics] POST %d events" % _sent)
	var error: = _http.request(api_url(), HEADERS, HTTPClient.METHOD_POST, body)
	if error != OK:

		_inflight = false
		_sent = 0
		_schedule_retry()


func _on_request_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void :
	_inflight = false

	var ok: = result == HTTPRequest.RESULT_SUCCESS and (code == 204 or (code == 200 and body.get_string_from_utf8().strip_edges() == "1"))
	if debug_force:
		print("[analytics] response %d body '%s'" % [code, body.get_string_from_utf8().strip_edges()])
	if ok:
		for i in _sent:
			if not queue.is_empty():
				queue.pop_front()
		_sent = 0
		_backoff = 0.0
		_retry_delay = 0.0
		if not queue.is_empty():
			flush.call_deferred()
	else:

		_schedule_retry()


func _schedule_retry() -> void :

	_retry_delay = minf(maxf(_retry_delay * 2.0, BACKOFF_START), BACKOFF_MAX)
	_backoff = _retry_delay


func _trim() -> void :
	while queue.size() > queue_cap:

		queue.remove_at(_sent if _inflight else 0)




func _process(delta: float) -> void :
	if _backoff > 0.0:
		_backoff = maxf(0.0, _backoff - delta)
	_flush_t += delta
	if _flush_t >= flush_secs:
		_flush_t = 0.0
		if _backoff <= 0.0:
			flush()
	if _perf_wait >= 0.0:
		_perf_wait -= delta
		if _perf_wait <= 0.0:
			_perf_wait = -1.0
			_perf_left = PERF_SECS
			_perf_samples = []
	elif _perf_left > 0.0:
		_perf_left -= delta
		_perf_samples.append(Engine.get_frames_per_second())
		if _perf_left <= 0.0:
			_track_perf()


func _notification(what: int) -> void :
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		_shutdown()
		if enabled and _consent == 1 and not _inflight:
			flush()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_shut = false


func _shutdown() -> void :
	if _shut:
		return
	if enabled and _consent == 1:
		track("session_ended", {"session_seconds": int(Time.get_unix_time_from_system() - session_start)})
	_shut = true


func _on_node_added(n: Node) -> void :
	if not enabled:
		return
	if n.has_signal("zone_changed") and not n.zone_changed.is_connected(_on_zone_changed):
		n.zone_changed.connect(_on_zone_changed)
	if n.has_signal("built") and n.get_script() != null\
	and n.get_script().resource_path == "res://scripts/world/world_builder.gd":
		_build_start[n.get_instance_id()] = Time.get_ticks_msec()
		n.built.connect(_on_builder_built.bind(n), CONNECT_ONE_SHOT)


func _on_zone_changed(zone_id: String, _zone_name: String) -> void :
	track("zone_entered", {
		"zone": zone_id, "from": _last_zone, 
		"period": _period(), "weather": _weather_name(), 
	})
	_last_zone = zone_id
	_perf_zone = zone_id
	_perf_wait = PERF_WAIT


func _on_builder_built(b: Node) -> void :
	var t0: int = _build_start.get(b.get_instance_id(), 0)
	_build_start.erase(b.get_instance_id())
	track("load_time", {
		"ms": 0.0 if t0 == 0 else float(Time.get_ticks_msec() - t0), 
		"zone": String(b.map_file).get_file().get_basename(), 
	})



func _on_device_changed(device: String) -> void :
	var now: = Time.get_ticks_msec() / 1000.0
	var to: = mode_name(device)
	if not device_change_due(now, _last_device_t, to, _last_mode):
		return
	track("controls_changed", {"from": _last_mode, "to": to})
	_last_mode = to
	_last_device_t = now



static func device_change_due(now: float, last_t: float, to: String, last_mode: String) -> bool:
	return to != last_mode and now - last_t >= 2.0


func _on_setting_changed(key: String) -> void :
	var settings: = _autoload("Settings")
	track("setting_changed", {"key": key, "value": settings.get(key) if settings != null else null})


func _on_error(function: String, file: String, line: int, msg: String) -> void :


	if String(msg).begins_with("duckpanel:"):
		return
	if not enabled or _consent != 1 or _errors >= MAX_ERRORS or _in_error:
		return
	_in_error = true
	_errors += 1
	track("error_logged", {
		"message": _strip_paths(msg).substr(0, 200), 
		"file": String(file).get_file(), "line": line, 
	})
	_in_error = false


func _track_perf() -> void :
	if _perf_samples.is_empty():
		return
	var sorted: = _perf_samples.duplicate()
	sorted.sort()
	var sum: = 0.0
	for f in _perf_samples:
		sum += f
	track("perf_sample", {
		"fps_avg": sum / _perf_samples.size(), 
		"fps_p5": sorted[clampi(int(sorted.size() * 0.05), 0, sorted.size() - 1)], 
		"zone": _perf_zone, "quality": _quality(), "weather": _weather_name(), "period": _period(), 
	})






func _init_duckpanel() -> void :
	if duckpanel == null:
		duckpanel = _autoload("Duckpanel")
	if duckpanel == null:
		return
	duckpanel.call("init", String(data.get("duckpanel_key", "")), String(data.get("duckpanel_endpoint", "")))


	duckpanel.call("identify", distinct_id)




func _forward_event(ev: Dictionary) -> void :
	if duckpanel == null:
		return
	var props: Dictionary = (ev["properties"] as Dictionary).duplicate()
	for k in MIXPANEL_ONLY:
		props.erase(k)
	duckpanel.call("track", String(ev["event"]), props)




func _forward_profile(records: Array) -> void :
	if duckpanel == null:
		return
	for rec in records:
		var r: Dictionary = rec
		if r.has("$set"):
			duckpanel.call("set_user_properties", r["$set"])
		elif r.has("$set_once"):
			duckpanel.call("set_user_properties_once", r["$set_once"])
		elif r.has("$add"):
			for k in r["$add"]:
				duckpanel.call("increment_user_property", String(k), float(r["$add"][k]))




func _load_data() -> void :
	if not data.is_empty():
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if parsed is Dictionary:
		var tower_web: = OS.has_feature("web") and OS.has_feature("daily_tower_build")
		var origin: = String(JavaScriptBridge.eval("window.location.origin")) if tower_web else ""
		data = config_for_build(parsed, OS.has_feature("web"), OS.has_feature("daily_tower_build"), origin)
	max_batch = maxi(1, int(data.get("max_batch", 50)))
	flush_secs = maxf(1.0, float(data.get("flush_secs", 30)))



static func config_for_build(config: Dictionary, web_build: bool, daily_build: bool, origin: = "") -> Dictionary:
	var resolved: = config.duplicate()
	if web_build and daily_build:
		resolved["token"] = String(config.get("daily_web_token", config.get("token", "")))
		if origin != "":
			resolved["api_host"] = origin.trim_suffix("/") + "/api/telemetry"
	resolved.erase("daily_web_token")
	return resolved


func _load_id() -> void :
	var cfg: = ConfigFile.new()
	if cfg.load(id_path) != OK:
		return
	distinct_id = String(cfg.get_value("analytics", "distinct_id", ""))
	_consent_sent = bool(cfg.get_value("analytics", "consent_sent", false))
	_notice_shown = bool(cfg.get_value("analytics", "notice_shown", false))
	for k in BATTLE_COUNTERS:
		_battles[k] = int(cfg.get_value("analytics", k, 0))


func _save_id() -> void :
	var cfg: = ConfigFile.new()
	cfg.set_value("analytics", "distinct_id", distinct_id)
	cfg.set_value("analytics", "consent_sent", _consent_sent)
	cfg.set_value("analytics", "notice_shown", _notice_shown)
	for k in BATTLE_COUNTERS:
		cfg.set_value("analytics", k, int(_battles.get(k, 0)))
	cfg.save(id_path)


func _settings_analytics() -> int:
	var s: = _autoload("Settings")
	return clampi(int(s.analytics), 0, 2) if s != null else 0



func _autoload(n: String) -> Node:
	return get_node_or_null("/root/" + n) if is_inside_tree() else null


func _zone() -> String:
	var streamer: = get_tree().get_first_node_in_group("zone_streamer") if is_inside_tree() else null
	return String(streamer.active) if streamer != null else ""


func _period() -> String:
	var clock: = _autoload("Clock")
	return clock.period() if clock != null else ""


func _quality() -> String:
	var s: = _autoload("Settings")
	return String(s.QUALITY_NAMES[s.quality]).to_lower() if s != null else ""


func _weather_name() -> String:
	if not is_inside_tree():
		return ""
	var w: = get_tree().get_first_node_in_group("weather")
	if w == null:
		return ""
	var c: Dictionary = w.camera_cover()
	var best: = ""
	var best_v: = 0.05
	for k in ["snow", "wet", "fog", "cloud"]:
		if float(c.get(k, 0.0)) > best_v:
			best_v = float(c[k])
			best = k
	return best if best != "" else "clear"


static func _top_level(party: Array) -> int:
	var top: = 0
	for m in party:
		top = maxi(top, int(m.level))
	return top


static func _input_mode() -> String:
	return mode_name(Controls.device())


static func mode_name(device: String) -> String:
	match device:
		"pad":
			return "gamepad"
		"touch":
			return "touch"
	return "keyboard"


func _player_names() -> Array:
	var game: = _autoload("Game")
	if game == null:
		return []
	return [String(game.state.player_name), String(game.state.rival_name)]



static func _redact(v: Variant, names: Array) -> Variant:
	if not (v is String):
		return v
	var s: = _strip_paths(v)
	for n in names:
		if String(n) != "":
			s = s.replace(String(n), "<name>")
	return s


static func _strip_paths(s: String) -> String:
	var home: = OS.get_environment("HOME")
	if home != "":
		s = s.replace(home, "<path>")
	return s



static func _uuid() -> String:
	var b: = _crypto.generate_random_bytes(16)
	b[6] = (b[6] & 15) | 64
	b[8] = (b[8] & 63) | 128
	var h: = b.hex_encode()
	return "%s-%s-%s-%s-%s" % [h.substr(0, 8), h.substr(8, 4), h.substr(12, 4), h.substr(16, 4), h.substr(20, 12)]
