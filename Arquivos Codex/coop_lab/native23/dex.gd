extends RefCounted




static var _species: = {}
static var _moves: = {}
static var _move_order: Array = []
static var _types: = {}
static var _abilities: = {}
static var _tutors: = {}
static var _loaded: = false


static func _load_json(path: String) -> Variant:
	var f: = FileAccess.open(path, FileAccess.READ)
	return JSON.parse_string(f.get_as_text()) if f else null


static func _ensure() -> void :
	if _loaded:
		return
	_loaded = true
	var s = _load_json("res://data/species.json")
	_species = s if s is Dictionary else {}
	_species.erase("_doc")
	var m = _load_json("res://data/moves.json")
	if m is Dictionary:
		for mv in m.get("moves", []):
			_moves[mv.id] = mv
			_move_order.append(mv.id)
	var t = _load_json("res://data/types.json")
	_types = t if t is Dictionary else {}
	var a = _load_json("res://data/abilities.json")
	_abilities = a if a is Dictionary else {}
	_abilities.erase("_doc")
	var tu = _load_json("res://data/move_tutors.json")
	_tutors = tu if tu is Dictionary else {}
	_tutors.erase("_source")


static func species(name: String) -> Dictionary:
	_ensure()
	return _species.get(name, {})





static func evolutions(name: String) -> Array:
	var sp: = species(name)
	var arr = sp.get("evolutions")
	if arr is Array:
		return arr
	var evo = sp.get("evolution")
	return [evo] if evo is Dictionary and not evo.is_empty() else []



static func evolution(name: String, method: String, item: = "") -> Dictionary:
	for evo in evolutions(name):
		if String(evo.get("method", "level")) != method:
			continue
		if item != "" and String(evo.get("item", "")) != item:
			continue
		return evo
	return {}



static func pre_evolutions(name: String) -> Array:
	_ensure()
	var out: Array = []
	for sp_name in _species:
		for evo in evolutions(String(sp_name)):
			if String(evo.get("into", "")) == name and not out.has(sp_name):
				out.append(String(sp_name))
	return out



static func evolution_line_before(name: String) -> Array:
	var out: Array = []
	var cur: = name
	for _i in 5:
		var pres: = pre_evolutions(cur)
		if pres.is_empty():
			break
		var pre: = String(pres[0])
		if pre == name or out.has(pre):
			break
		out.append(pre)
		cur = pre
	return out





static func jump_height(name: String) -> float:
	var sp: = species(name)
	if sp.has("jump_height_override"):
		return float(sp.get("jump_height_override", 0.0))
	return float(sp.get("jump_height", 0.9))




static func weight_kg(name: String) -> float:
	return float(species(name).get("weight_kg", 50.0))




static func locomotion(name: String) -> String:
	return String(species(name).get("locomotion", "ground"))




static func swim_sink(name: String) -> float:
	return float(species(name).get("swim_sink", -1.0))





static func whip_reach(species_name: String, mv: Dictionary) -> float:
	if String(mv.get("id", "")) in ["bind", "wrap"]:
		return float(mv.get("range", 4.0))
	var w: Dictionary = species(species_name).get("whip", {})

	return float(w["reach"]) * dist_scale if w.has("reach") else float(mv.get("range", 4.0))




static func whip_tips(species_name: String, mv: Dictionary) -> int:
	var w: Dictionary = species(species_name).get("whip", {})
	return int(w.get("tips", mv.get("tips", 1)))




static func mouth_px(species_name: String) -> Array:
	return species(species_name).get("mouth_px", [])




static func fly_height(name: String) -> float:
	var sp: = species(name)
	if sp.has("fly_height_override"):
		return float(sp.get("fly_height_override", 0.0))
	return float(sp.get("fly_height", 0.0))




static func moves_at(species_name: String, level: int) -> Array:
	var sp: = species(species_name)
	var learned: Array = []
	for e in sp.get("learnset", []):
		if int(e[0]) <= level and not learned.has(e[1]) and _moves.has(e[1]):
			learned.append(e[1])
	if learned.is_empty():
		return sp.get("moves", []).duplicate()
	return learned.slice(maxi(learned.size() - 4, 0))


static func all_species() -> Array:
	_ensure()
	return _species.keys()





static var dist_scale: = 1.0
static var _scaled: = {}
const DIST_KEYS: = ["range", "radius", "tip_radius"]


static func set_dist_scale(k: float) -> void :
	if not is_equal_approx(k, dist_scale):
		dist_scale = k
		_scaled.clear()


static func move(id: String) -> Dictionary:
	_ensure()
	var m: Dictionary = _moves.get(id, {})
	if m.is_empty() or is_equal_approx(dist_scale, 1.0):
		return m
	if not _scaled.has(id):
		var c: = m.duplicate(true)
		for key in DIST_KEYS:
			if c.has(key) and (c[key] is float or c[key] is int):
				c[key] = float(c[key]) * dist_scale
		_scaled[id] = c
	return _scaled[id]



static func ability(id: String) -> Dictionary:
	_ensure()
	return _abilities.get(id, {})


static func all_moves() -> Array:
	_ensure()
	return _move_order


static func all_types() -> Array:
	_ensure()
	return _types.get("colors", {}).keys()


static func type_color(t: String) -> Color:
	_ensure()
	var c: Array = _types.get("colors", {}).get(t, [1, 1, 1])
	return Color(c[0], c[1], c[2])



static func type_light(t: String) -> Color:
	return {
		"fire": Color8(255, 217, 168), "water": Color8(200, 232, 255), 
		"grass": Color8(200, 245, 201), "poison": Color8(230, 194, 245), 
	}.get(t, type_color(t).lerp(Color.WHITE, 0.62))



static func effectiveness(atk_type: String, def_types: Array) -> float:
	_ensure()
	var row: Dictionary = _types.get("chart", {}).get(atk_type, {})
	var m: = 1.0
	for t in def_types:
		m *= float(row.get(t, 1.0))
	return m



const PP_POOL_REF: = 100.0



static func hit_count(mv: Dictionary) -> int:
	var kind: = String(mv.get("kind", ""))
	var counts: Array = mv.get("hit_counts", [])
	if not counts.is_empty():
		return int(counts.max())
	if kind == "stream":
		if bool(mv.get("once", false)):
			return 1
		return maxi(1, int(round(float(mv.get("duration", 1.0)) / maxf(float(mv.get("tick", 0.15)), 0.001))))
	return maxi(1, int(mv.get("hits", 3 if kind == "multi_arc" else mv.get("count", 1))))









const FORMULA_KINDS: = ["dash", "arc", "multi_arc", "stream", "aoe_self", "aoe_target", "zone", "whip"]
const MELEE_KINDS: = ["dash", "arc", "multi_arc"]


static func _uses_formula(mv: Dictionary) -> bool:
	var kind: = String(mv.get("kind", ""))
	return kind in MELEE_KINDS or (kind in FORMULA_KINDS and float(mv.get("power", 0)) > 0.0)






const PP_COST_MULT: = 0.5


static func pp_cost(mv: Dictionary) -> float:
	return _pp_cost_base(mv) * PP_COST_MULT



static func _pp_cost_base(mv: Dictionary) -> float:
	var kind: = String(mv.get("kind", ""))
	var c: float
	if mv.has("pp_cost"):
		c = float(mv.pp_cost)
	elif _uses_formula(mv):
		c = _melee_pp_cost(mv)
	elif mv.has("uses"):
		c = PP_POOL_REF / maxf(1.0, float(mv.uses))
	elif mv.get("category", "") == "status":
		c = 3.0
	else:


		var total: = float(mv.get("power", 0)) * maxf(1.0, float(mv.get("count", 1)))
		c = clampf(ceilf(total / 20.0), 1.0, 12.0)
	return maxf(roundf(c), 1.0)




const PP_POWER_ANCHOR: = 35.0
const PP_SPEED_ANCHOR: = 10.0
const PP_ACC_ANCHOR: = 95.0
const PP_ANCHOR_COST: = 4.0

static func _melee_pp_cost(mv: Dictionary) -> float:
	var power: = maxf(float(mv.get("cost_power", mv.get("power", 0.0))), 1.0)
	var spd: = float(mv.get("speed", PP_SPEED_ANCHOR))
	var acc: = float(mv.get("accuracy", 100.0))
	var c: = PP_ANCHOR_COST * (power / PP_POWER_ANCHOR) * pow(spd / PP_SPEED_ANCHOR, 1.5) * pow(PP_ACC_ANCHOR / maxf(acc, 1.0), 0.5)
	return c





const FATIGUE_ANCHORS: = [[5.0, 20.0], [10.0, 17.0], [40.0, 10.0]]




static func fatigue_for_uses(uses: float) -> float:
	var u: = maxf(1.0, uses)
	if u <= float(FATIGUE_ANCHORS[0][0]):
		return float(FATIGUE_ANCHORS[0][1])
	for i in range(1, FATIGUE_ANCHORS.size()):
		var lo: Array = FATIGUE_ANCHORS[i - 1]
		var hi: Array = FATIGUE_ANCHORS[i]
		if u <= float(hi[0]):
			var t: = (log(u) - log(float(lo[0]))) / (log(float(hi[0])) - log(float(lo[0])))
			return lerpf(float(lo[1]), float(hi[1]), t)
	return float(FATIGUE_ANCHORS[-1][1])






static func fatigue(mv: Dictionary) -> float:
	if mv.has("fatigue"):
		return floorf(float(mv.fatigue))
	if mv.has("uses"):
		return floorf(fatigue_for_uses(float(mv.uses)))
	return floorf(_pp_cost_base(mv) * 10.0)











const COOLDOWN_SCALE: = 2.5


const RECOVERY_MULT: = 1.4
const MIN_COOLDOWN: = 1.6
const MIN_STATUS_COOLDOWN: = 3.0
const STAT_MOVE_COOLDOWN_MULT: = 2.5


const GLOBAL_COOLDOWN: = 0.5




const PREPARE_BY_KIND: = {
	"dash": 0.18, 
	"arc": 0.15, "multi_arc": 0.15, "whip": 0.15, 
	"projectile": 0.15, "homing": 0.15, 
	"stream": 0.2, 
	"self_buff": 0.2, "debuff_aoe": 0.2, "clones": 0.2, "zone": 0.2, 
}



static func prepare_time(mv: Dictionary) -> float:
	var kind: = String(mv.get("kind", ""))
	if kind in ["aoe_self", "aoe_target"]:
		return 0.0
	if mv.has("windup"):
		return float(mv.windup)
	return float(PREPARE_BY_KIND.get(kind, 0.15))



static func _cooldown_weight(mv: Dictionary) -> float:
	if mv.has("fatigue"):
		return float(mv.fatigue)
	return pp_cost(mv) * 10.0







const CD_ANCHOR_CD: = 1.0

const CD_ANCHOR_CD_LONG: = 2.5
const CD_ANCHOR_POWER: = 35.0
const CD_ANCHOR_SPEED: = 10.0
const CD_ANCHOR_RANGE: = 4.0
const CD_ANCHOR_ACC: = 95.0


const MELEE_KINDS_CD: = ["dash", "arc", "multi_arc", "whip"]
const CD_ANCHOR_MIN: = 0.6

static func _dash_arc_cooldown(mv: Dictionary) -> float:
	var melee: = String(mv.get("kind", "")) in MELEE_KINDS_CD
	var power: = maxf(float(mv.get("cost_power", mv.get("power", 0.0))), 1.0)

	var reach: = maxf(float(mv.get("range", mv.get("radius", CD_ANCHOR_RANGE))) / maxf(dist_scale, 0.01), 0.1)
	var spd: = float(mv.get("speed", CD_ANCHOR_SPEED))
	var acc: = float(mv.get("accuracy", 100.0))
	var cd: = (CD_ANCHOR_CD if melee else CD_ANCHOR_CD_LONG) * pow(power / CD_ANCHOR_POWER, 0.5)\
	* pow(spd / CD_ANCHOR_SPEED, 1.1) * pow(reach / CD_ANCHOR_RANGE, 0.3)\
	* pow(CD_ANCHOR_ACC / maxf(acc, 1.0), 0.2)
	return maxf(cd, CD_ANCHOR_MIN if melee else MIN_COOLDOWN)




static func front_speed(mv: Dictionary, default: = 25.0) -> float:

	return float(mv.get("front_speed", mv.get("speed", default))) * dist_scale





static func stream_active_time(mv: Dictionary) -> float:
	if String(mv.get("kind", "")) != "stream" or bool(mv.get("once", false)):
		return 0.0
	var front: = float(mv.get("range", 8.0)) / front_speed(mv) if String(mv.get("id", "")) == "dragon_breath" else 0.0
	return prepare_time(mv) + float(mv.get("duration", 1.0)) + front



const GRIP_COOLDOWN: = 3.0



static func cooldown(mv: Dictionary) -> float:
	if String(mv.get("id", "")) in ["bind", "wrap", "clamp"]:
		return GRIP_COOLDOWN
	if not mv.has("cooldown") and String(mv.get("kind", "")) == "stream" and not bool(mv.get("once", false))\
	and float(mv.get("power", 0.0)) > 0.0:


		return snappedf(maxf(3.0 + (float(mv.power) - 65.0) / 22.5, 2.0), 0.5)
	if not mv.has("cooldown"):
		if is_stat_move(mv):
			return STAT_MOVE_COOLDOWN
		if String(mv.get("kind", "")) == "projectile" and float(mv.get("power", 0.0)) > 0.0:
			return projectile_cooldown(mv)
	var cd: = _raw_cooldown(mv)
	if not mv.has("cooldown"):
		cd *= RECOVERY_MULT
		if float(mv.get("power", 0.0)) > 0.0:




			var tell: = float(mv.get("cd_tell", 0.3)) if String(mv.get("kind", "")) == "dash" else float(mv.get("windup", 0.3))
			cd *= pow(maxf(0.3 / maxf(tell, 0.15), 1.0), 0.75)
	return snappedf(cd, 0.5)


static func _raw_cooldown(mv: Dictionary) -> float:
	if _uses_formula(mv):
		return _dash_arc_cooldown(mv)
	if mv.has("cooldown"):
		return maxf(float(mv.cooldown), MIN_COOLDOWN)
	var cd: = (float(mv.get("windup", 0.0)) + float(mv.get("duration", 0.0)) + _cooldown_weight(mv) / 40.0) * COOLDOWN_SCALE
	cd = maxf(cd, MIN_STATUS_COOLDOWN if mv.get("category", "") == "status" else MIN_COOLDOWN)
	if is_stat_move(mv):
		cd *= STAT_MOVE_COOLDOWN_MULT
	return cd



const STAT_MOVE_COOLDOWN: = 6.0


const PROJ_CD_ANCHOR: = 2.5
const PROJ_CD_POWER: = 40.0
static func projectile_cooldown(mv: Dictionary) -> float:
	var power: = maxf(float(mv.get("power", 0.0)), 1.0)
	var acc: = maxf(float(mv.get("accuracy", 100.0)), 1.0)
	return snappedf(maxf(PROJ_CD_ANCHOR * pow(power / PROJ_CD_POWER, 0.3) * pow(100.0 / acc, 0.2), 1.5), 0.5)



static func is_stat_move(mv: Dictionary) -> bool:
	if float(mv.get("power", 0)) > 0.0:
		return false
	if String(mv.get("kind", "")) in ["self_buff", "debuff_aoe"]:
		return true
	var fx: Dictionary = mv.get("effect", {})
	return fx.has("stat") and not fx.has("status")





const CLOSE_BINDERS: = ["Onix", "Ekans", "Arbok", "Dratini", "Dragonair", "Pinsir"]


const COIL_MAX_SIZE: = 1.25
static func too_big_to_coil(user: Node, target: Node) -> bool:
	return String(user.species) in CLOSE_BINDERS and target.look_height() > user.look_height() * COIL_MAX_SIZE
static func move_for(id: String, species: String) -> Dictionary:
	var mv: = move(id)
	if id in ["bind", "wrap"] and species not in CLOSE_BINDERS:
		mv = mv.duplicate(true)
		mv["kind"] = "whip"
		mv["range"] = 6.0 * dist_scale


	if id == "sweet_scent" and species in ["Bulbasaur", "Ivysaur", "Venusaur", "Paras", "Parasect", "Butterfree"]:
		mv = mv.duplicate(true)
		mv["spore_bomb"] = true
		mv["kind"] = "zone"
		mv["arena"] = true
		mv["duration"] = 5.0
		if species in ["Butterfree", "Venomoth"]:
			mv["spore_flight"] = true
		mv["effect"] = {"stat": "eva", "stages": -1, "chance": 1.0}
	var sw: Dictionary = mv.get("species_windup", {})
	if sw.has(species):
		mv = mv.duplicate(true)
		mv["windup"] = float(sw[species])
	return mv



static func has_species_windup(id: String, species: String) -> bool:
	return (move(id).get("species_windup", {}) as Dictionary).has(species)




static func species_moves(species_name: String) -> Array:
	_ensure()
	var sp: = species(species_name)
	var out: Array = []
	if sp.is_empty():
		return out
	var cands: Array = []
	var ls: Array = (sp.get("learnset", []) as Array).duplicate()
	ls.append_array(sp.get("learnset_todo", []))
	ls.sort_custom( func(a, b): return int(a[0]) < int(b[0]))
	for e in ls:
		cands.append(e[1])
	cands.append_array(sp.get("evo_moves", []))
	cands.append_array(sp.get("tm", []))
	cands.append_array(sp.get("tm_todo", []))
	for id in cands:
		if _moves.has(id) and not out.has(id):
			out.append(id)
	return out



static func species_todo(species_name: String) -> Array:
	_ensure()
	var out: Array = []
	var sp: = species(species_name)
	var candidates: Array = sp.get("tm_todo", []).duplicate()
	for entry in sp.get("learnset_todo", []):
		candidates.append(entry[1])
	for id in candidates:
		if not _moves.has(id) and not out.has(id):
			out.append(id)
	return out



static func reload() -> void :
	_loaded = false
	_species = {}
	_moves = {}
	_move_order = []
	_types = {}
	_abilities = {}
	_tutors = {}
