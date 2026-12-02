extends RefCounted







const POCKETS: = [["medicine", "Medicine"], ["berries", "Berries"], ["ingredients", "Ingredients"], ["balls", "Poké Balls"], ["battle", "Battle Items"], ["tm", "TM Case"], ["valuable", "Valuables"], ["key", "Key Items"]]

static var _items: = {}


static func _ensure() -> void :
	if not _items.is_empty():
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
	for b in d.get("balls", []):
		var e: Dictionary = b.duplicate()
		e["category"] = "balls"
		_items[e.id] = e
	for it in d.get("items", []):
		_items[it.id] = it


static func item(id: String) -> Dictionary:
	_ensure()
	return _items.get(id, {"id": id, "name": id.capitalize(), "category": "key", "description": ""})


static func item_name(id: String) -> String:
	return item(id).get("name", id)


static func pocket_of(id: String) -> String:
	return item(id).get("category", "key")




static func registrable(id: String) -> bool:
	return bool(item(id).get("register", false))


static func all_ids() -> Array:
	_ensure()
	return _items.keys()





static func berry_pool() -> Array:
	_ensure()
	var out: Array = []
	for id in _items:
		var w: = int(_items[id].get("forage_weight", 0)) if _items[id].get("category", "") == "berries" else 0
		if w > 0:
			out.append([String(id), w])
	out.sort_custom( func(a, b): return a[0] < b[0])
	return out



static func berry_roll(roll: int) -> String:
	var pool: = berry_pool()
	var total: = 0
	for p in pool:
		total += int(p[1])
	if total <= 0:
		return "oran_berry"
	var r: = posmod(roll, total)
	for p in pool:
		r -= int(p[1])
		if r < 0:
			return String(p[0])
	return String(pool[-1][0])






const HOLD_ITEMS: = ["everstone", "leftovers", "quick_claw", "soothe_bell", "cleanse_tag", 
	"silver_powder", "poison_barb", "sharp_beak", "soft_sand", "twisted_spoon", "focus_band", 
	"hard_stone", "magnet", "spell_tag", "never_melt_ice", "thick_club", "lucky_egg", 
	"metal_powder", "dragon_fang"]


static func held_assignable(id: String) -> bool:
	var pk: = pocket_of(id)
	return pk == "berries" or pk == "valuable" or HOLD_ITEMS.has(id)




static func held_trigger(id: String, hp: int, max_hp: int, status: String, 
		confused: = false, pp: = 100.0) -> String:
	if hp <= 0 or pocket_of(id) != "berries":
		return ""
	var e: Dictionary = item(id).get("effect", {})
	var cure: = String(e.get("cure", ""))
	if cure == "all" and (status in ["burn", "poison", "paralysis", "sleep", "freeze"] or confused):
		return "cure"
	if cure == "confusion" and confused:
		return "confusion"
	if cure != "" and cure == status:
		return "cure"
	if e.has("hp") and max_hp > 0 and hp * 2 <= max_hp:
		return "hp"
	if e.has("pp") and pp <= 0.0:
		return "pp"
	return ""
