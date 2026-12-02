extends "res://scripts/npc.gd"




const StatCalc: = preload("res://scripts/stats/stat_calc.gd")
const DexData: = preload("res://scripts/dex.gd")

@export var train_options: PackedStringArray


@export var arena_center: = Vector3.INF
@export var arena_size: = Vector2.ZERO



static func parse_option(entry: String) -> Dictionary:
	var parts: = entry.split("|")
	if parts.size() < 3 or parts[0].strip_edges() == "":
		return {}
	return {"species": parts[0].strip_edges(), "level": int(parts[1]), "card": parts[2].strip_edges()}




static func ev_label(ev_yield: Dictionary) -> String:
	var parts: Array = []
	for s in ev_yield:
		parts.append("%s +%d" % [StatCalc.STAT_NAMES.get(s, String(s).to_upper()), int(ev_yield[s])])
	return ", ".join(parts)


func finish_talk() -> void :
	talking = false
	var options: Array = []
	var items: Array = []
	for entry in train_options:
		var o: = parse_option(entry)
		if o.is_empty():
			continue
		options.append(o)
		var sp: Dictionary = DexData.species(String(o["species"]))
		items.append({"id": str(options.size() - 1), 
			"label": "%s — %s" % [String(o["species"]).to_upper(), ev_label(sp.get("ev_yield", {}))]})
	if options.is_empty():
		return
	var hud: = Dialogue.hud()
	if hud == null:
		return
	var pick: String = await hud.ask_choice(npc_name, "Which standee would you like to face?", items)
	if pick == "" or not pick.is_valid_int() or int(pick) >= options.size():
		return
	var chosen: Dictionary = options[int(pick)]
	var slot: = String(chosen["card"])
	var card: = slot
	if not card.begins_with("res://"):
		card = "res://assets/sprites/%s.png" % card



	var board: = _nearest_board(slot)
	if board != null:
		board.visible = false
	await Battle.start_training_battle(self, String(chosen["species"]), int(chosen["level"]), card)
	if is_instance_valid(board):
		board.visible = true


func _nearest_board(card: String) -> Node3D:
	var best: Node3D = null
	var bd: = INF
	for n in get_tree().get_nodes_in_group("sprite_prop"):
		if String(n.get_meta("sprite", "")) != card:
			continue
		var d: float = n.global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = n
	return best
