extends Control
const MonDef=preload("res://scripts/stats/mon.gd")
const DexDef=preload("res://scripts/dex.gd")
const GrowthDef=preload("res://scripts/stats/growth.gd")
func _ready(): run.call_deferred()
func uid(): return Crypto.new().generate_random_bytes(16).hex_encode()
func run():
	var input=""
	var output=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--input="): input=arg.trim_prefix("--input=")
		if arg.begins_with("--output="): output=arg.trim_prefix("--output=")
	var snap=JSON.parse_string(FileAccess.get_file_as_string(input))
	if not snap is Dictionary or not snap.has("state"): get_tree().quit(50);return
	var state=snap.state
	var old_trainer=str(state.trainer_id)
	state.trainer_id=randi_range(10000,99999)
	while str(state.trainer_id)==old_trainer: state.trainer_id=randi_range(10000,99999)
	reidentify(state,old_trainer,str(state.trainer_id))
	var starter_index=-1
	for i in state.party.size():
		if state.party[i].species in ["Bulbasaur","Ivysaur","Venusaur"]: starter_index=i;break
	if starter_index<0: get_tree().quit(51);return
	var source=state.party[starter_index]
	var stage={"Bulbasaur":"Charmander","Ivysaur":"Charmeleon","Venusaur":"Charizard"}
	var starter=MonDef.from_dict(source)
	starter.species=stage[source.species]
	starter.moves=DexDef.moves_at(starter.species,starter.level)
	starter.moves2=[];starter.active_loadout=0
	starter.evo_pending=false;starter.evo_cancelled_level=0
	starter.meal_buff={}
	starter.xp=clampi(starter.xp,GrowthDef.exp_for_level(starter.growth,starter.level),GrowthDef.exp_for_level(starter.growth,starter.level+1)-1)
	starter.recalc();starter.heal_full()
	var team=[starter.to_dict()]
	var chosen=[
		["Pikachu",15,["thunder_shock","quick_attack","thunder_wave","growl"]],
		["Wartortle",25,["water_gun","bite","withdraw","tackle"]],
		["Graveler",35,["rock_throw","magnitude","defense_curl","tackle"]],
		["Alakazam",45,["psychic","recover","reflect","confusion"]]]
	for row in chosen:
		if DexDef.species(row[0]).is_empty(): get_tree().quit(52);return
		for move in row[2]:
			if DexDef.move(move).is_empty(): push_error("Unknown move: "+move);get_tree().quit(53);return
		var m=MonDef.create(row[0],row[1])
		m.make_good_specimen();m.moves=row[2];m.coop_uid=uid()
		m.ot_id=str(state.trainer_id);m.owner="player"
		m.met_level=row[1];m.met_zone="Mt Moon"
		m.heal_full();team.append(m.to_dict())
	# Keep one original teammate and move the remaining four to the existing PC.
	for i in state.party.size():
		if i==starter_index: continue
		var m=MonDef.from_dict(state.party[i]);m.heal_full()
		if team.size()<6: team.append(m.to_dict())
		else: state.box.append(m.to_dict())
	state.party=team
	state.money=999999
	state.flags["coop_pending_learning"]=[]
	for mon in state.party:
		for key in ["dex_seen","dex_caught"]:
			if state[key] is Array:
				if not state[key].has(mon.species): state[key].append(mon.species)
			elif state[key] is Dictionary: state[key][mon.species]=true
	snap.game_version="0.6.2a"
	var f=FileAccess.open(output,FileAccess.WRITE)
	if f==null: get_tree().quit(54);return
	f.store_string(JSON.stringify(snap,"\t"));f.close()
	var rows=[]
	for d in state.party:
		var m=MonDef.from_dict(d)
		if m.hp!=m.max_hp or m.level<1 or m.moves.is_empty(): get_tree().quit(55);return
		rows.append({"species":m.species,"level":m.level,"hp":m.hp,"max_hp":m.max_hp,"moves":m.moves})
	print("[secondary-save] ",JSON.stringify({"scene":snap.scene,"pos":snap.pos,"money":state.money,"team":rows,"box":state.box.size()}))
	get_tree().quit(0)
func reidentify(value,old_ot: String,new_ot: String):
	if value is Dictionary:
		if value.has("species") and value.has("level"):
			value.coop_uid=uid()
			if str(value.get("ot_id",""))==old_ot: value.ot_id=new_ot
		for key in value: reidentify(value[key],old_ot,new_ot)
	elif value is Array:
		for entry in value: reidentify(entry,old_ot,new_ot)
