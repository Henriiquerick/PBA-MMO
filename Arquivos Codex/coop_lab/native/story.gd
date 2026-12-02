extends "res://scripts/story/cutscene.gd"



const SafariGame: = preload("res://scripts/safari_game.gd")
const Daycare: = preload("res://scripts/daycare.gd")
const EggHatch: = preload("res://scripts/egg_hatch.gd")
const MonScript: = preload("res://scripts/stats/mon.gd")
const Trainers: = preload("res://scripts/trainers.gd")
const Dex: = preload("res://scripts/dex.gd")
const CreatureDef: = preload("res://scripts/creature.gd")
const StarterCard: = preload("res://scripts/ui/starter_card.gd")
const BattleTutorial: = preload("res://scripts/ui/battle_tutorial.gd")
const FrontEnd: = preload("res://scripts/front/front_end.gd")
const NpcScript: = preload("res://scripts/npc.gd")
const Evolution: = preload("res://scripts/evolution.gd")
const CapeEvent: = preload("res://scripts/story/cape_event.gd")
const CapeFx: = preload("res://scripts/world/cape_fx.gd")
const MewtwoEscape: = preload("res://scripts/story/mewtwo_escape.gd")

const RIVAL: = "Blue"

const POSSESSED_TINT: = Color(0.25, 0.85, 0.85)

const TOWER_GHOST_TINT: = Color(0.74, 0.7, 1.0)
const TOWER_GHOST_LEVEL: = 42
const TOWER_GHOST_MOVES: = ["bonemerang", "earthquake", "shadow_ball", "rock_slide"]
const TOWER_GHOST_ARENA: = Vector2(13.5, 9.9)
const OAK: = "Prof. Oak"
const VIRIDIAN_INTERIORS: = "res://scenes/interiors/viridian_city_interiors.tscn"
const LAVENDER_INTERIORS: = "res://scenes/interiors/lavender_interiors.tscn"
const BOOT: = "res://scenes/front/boot.tscn"
const RIVAL_LEVEL: = 5




const RIVAL_ARENA: = Vector2(10, 5.6)

const COUNTER: = {"Bulbasaur": "Charmander", "Charmander": "Squirtle", "Squirtle": "Bulbasaur"}






const RIVAL_STARTER_REACH: = 1.4

const STARTER_QUESTIONS: = {
	"Bulbasaur": "I see! BULBASAUR is your choice.\nIt's very easy to raise.\nSo, {PLAYER}, you want to go with\nthe GRASS POKéMON BULBASAUR?", 
	"Charmander": "Ah! CHARMANDER is your choice.\nYou should raise it patiently.\nSo, {PLAYER}, you're claiming the\nFIRE POKéMON CHARMANDER?", 
	"Squirtle": "Hm! SQUIRTLE is your choice.\nIt's one worth raising.\nSo, {PLAYER}, you've decided on the\nWATER POKéMON SQUIRTLE?", 
}


var debug_autoplay: = false

var scenario_mode: = false
var debug_pick: = "Bulbasaur"

var rival_ai_scale: = 1.6

var _auto_busy: = false
var _auto_went_out: = false

var _starter_previews: = 0


var _hold_release_playing: = false


func _ready() -> void :
	add_child(preload("res://scripts/story/sea_gate.gd").new())


func _process(_delta: float) -> void :

	if Game.flags.get("bill_helped", false) and not Game.flags.get(CapeEvent.FLAG_DONE, false):
		CapeEvent.normalize_flags(Game.flags)



	var release_due: bool = Game.flags.get("ss_anne_hold_cleared", false) and not Game.flags.get("vm_pokemon_freed", false)
	var homecoming_due: bool = Game.flags.get("ss_anne_homecoming_pending", false)
	if (release_due or homecoming_due) and not _hold_release_playing and not Game.is_busy() and _scene_node("SSAnneCargoHold") != null:
		if release_due:
			ss_anne_release()
		elif not running:
			_hold_release_playing = true
			await ss_anne_homecoming()
			_hold_release_playing = false
	if scenario_mode:
		return
	if not debug_autoplay or running or _auto_busy or Game.is_busy():
		return
	_auto_busy = true
	_auto_run()


func trigger(event: String, _source: Node) -> void :
	if running:
		return
	print("[story] trigger ", event)
	match event:
		"saffron_rocket_gate":
			saffron_rocket_gate(_source)
		"cycling_road_guard":
			cycling_road_guard(_source)
		"indigo_turnstile", "indigo_turnstile_out", "indigo_train_board", "indigo_welcome":
			await preload("res://scripts/story/indigo_station.gd").run(self, _source, event)
		"league_walk_in":
			await preload("res://scripts/story/league_arena.gd").run(self, _source, event)
		"league_desk", "league_online_desk", "league_bracket", "league_ranking", "league_exit_guard":
			await preload("res://scripts/story/league_hall.gd").run(self, _source, event)
		"mega_punch_tutor", "mega_kick_tutor", "substitute_tutor", "rock_slide_tutor", \
		"dream_eater_tutor", "seismic_toss_tutor", "counter_tutor", "mimic_tutor", "metronome_tutor", \
		"soft_boiled_tutor", "thunder_wave_tutor", "double_edge_tutor":
			await preload("res://scripts/story/move_tutor.gd").run(self, _source, event)
		"water_lesson":
			await preload("res://scripts/story/water_lesson.gd").run(self, _source)
		"battle_tower":
			var tower_room: = get_tree().get_first_node_in_group("battle_tower_room")
			if tower_room != null:
				tower_room.open()
		"daily_tower":

			var daily_room: = get_tree().get_first_node_in_group("daily_tower_room")
			if daily_room != null:
				daily_room.open()
		"mew_music":
			mew_music()
		"mew_night":
			mew_night()
		"oak_stop":
			oak_stop()
		"lab_exit":
			lab_exit()
		"mart_parcel":
			mart_parcel()
		"parcel_deliver":
			parcel_deliver()
		"pewter_east_block":
			pewter_east_block()
		"pewter_aide":
			pewter_aide()
		"mt_moon_thief":
			mt_moon_thief()
		"mt_moon_hook":
			mt_moon_hook()
		"mt_moon_shakedown":
			mt_moon_shakedown()
		"mt_moon_rescue":
			mt_moon_rescue()
		"grove_night":
			grove_night()
		"cerulean_police":
			cerulean_police()
		"cerulean_misty_thanks":
			cerulean_misty_thanks()
		"cerulean_gate_police":
			cerulean_gate_police()
		"cerulean_south_block":
			guard_block("NPC_SouthPolice", Vector3(0, 0, -2.6))
		"cerulean_east_block":
			guard_block("NPC_GatePolice", Vector3(-2.6, 0, 0))
		"cape_gyarados":
			cape_gyarados()
		"vm_president":
			vm_president()
		"ss_anne_surge":
			ss_anne_surge()
		"rescue_tutorial":
			rescue_tutorial()
		"mart_wounded_tutorial":
			mart_wounded_tutorial()
		"route22_rival":
			route22_rival(_source)
		"cerulean_rival":
			cerulean_rival()
		"vermilion_green":
			vermilion_green()
		"fuchsia_green":
			fuchsia_green()
		"cinnabar_green":
			cinnabar_green()
		"rh_aftermath":
			rh_aftermath()
		"tower_purified":
			tower_purified()
		"tower_purified_exit":
			tower_purified_exit()
		"tower_possessed_blue":
			tower_possessed_blue()
		"tower_koga":
			tower_koga()
		"blaine_lab":
			await preload("res://scripts/story/cinnabar_lab.gd").blaine(self)
		"lab_fossil":
			await preload("res://scripts/story/cinnabar_lab.gd").fossil_scientist(self)
		"lab_revive_ready":
			preload("res://scripts/story/cinnabar_lab.gd").revive_ready()
		"tower_fuji_rescue":
			tower_fuji_rescue()
		"fuji_flute_gift":
			fuji_flute_gift()
		"mr_psychic_tm29":
			mr_psychic_tm29()
		"warden_nugget":
			warden_nugget()
		"secret_house_prize":
			secret_house_prize()
		"safari_entry":
			safari_entry()
		"safari_return":
			safari_return()
		"dept_thirsty_girl":
			dept_thirsty_girl()
		"mansion_tea":
			mansion_tea()
		"rh_eevee", "coin_case", "coin_clerk", "coin_gift_fisher", "coin_gift_scientist", "coin_gift_gentleman", "prize_mons", "prize_clerk_other":
			await preload("res://scripts/story/game_corner.gd").run(self, _source, event)




func rival_display_name() -> String:
	return Game.state.rival_name


func lines_for(npc_name: String) -> PackedStringArray:

	return Dialogue.fill_lines(_lines_for(npc_name))


func _lines_for(npc_name: String) -> PackedStringArray:
	var f: = Game.flags
	match npc_name:
		"Mom":
			if not f.get("starter_chosen", false):
				var kids: = "girls" if Game.state.is_green() else "boys"
				return PackedStringArray(["…Right.\nAll %s leave home someday.\nIt said so on TV." % kids, 
					"Oh, yes. PROF. OAK, next door, was\nlooking for you."])
		"Mr. Fuji":


			if not f.get("tower_koga_done", false) and not f.get("rescued_mr_fuji", false):
				return PackedStringArray(["MR. FUJI: Be careful, child.\nThis man is dangerous.", 
					"He won't let me leave until you\nhave dealt with his men."])
		"Daisy":
			if daisy_owes_map():
				return PackedStringArray(["Oh, hi, {PLAYER}!", "Grandpa asked you to run an errand,\nI hear.", 
					"Here, this will help you on\nyour quest."])
			if f.get("rival_battle_done", false):
				return PackedStringArray(["{PLAYER}, I heard you had\na battle against {RIVAL}.", "I wish I'd seen that!"])
			return PackedStringArray(["Hi, {PLAYER}!", "My brother, {RIVAL}, is out at\nGrandpa's LAB."])
		"Head Researcher":
			if f.get("starter_chosen", false):
				return PackedStringArray(["That Pokémon already trusts you. Take good care of it!"])
		OAK:
			if f.get("has_pokedex", false):
				return PackedStringArray(["Come see me sometime.", 
					"After all, I want to know how your\nPOKéDEX is coming along."])
			if f.get("rival_battle_done", false):
				return PackedStringArray(["{PLAYER}, raise your young\nPOKéMON by making it battle.", 
					"It has to battle for it to grow."])
			if f.get("starter_chosen", false):
				return PackedStringArray(["If a wild POKéMON appears,\nyour POKéMON can battle it.", 
					"With it at your side, you should be\nable to reach the next town."])
			return PackedStringArray(["Now, {PLAYER}.", "Inside those three POKé BALLS are\nPOKéMON.", 
				"Which one will you choose for\nyourself?"])
		RIVAL:
			if f.get("starter_chosen", false):
				return PackedStringArray(["My POKéMON looks a lot\ntougher than yours."])
			return PackedStringArray(["Heh, I don't need to be\ngreedy like you. I'm mature!", 
				"Go ahead and choose, {PLAYER}!"])
		"Mart Clerk":

			if f.get("wounded_tutorial_potions", false):
				return PackedStringArray(["Hi! I work at a POKéMON MART.", 
					"It's part of a convenient chain selling\nall sorts of items.", 
					"Please, visit us in VIRIDIAN CITY."])
		"Clerk":
			if f.get("has_parcel", false) and not f.get("has_pokedex", false):
				return PackedStringArray(["Okay, thanks! Please say hi to\nPROF. OAK for me, too."])
			if f.get("has_pokedex", false):
				return PackedStringArray(["Hi there! May I help you?"])
		"Aide":


			if f.get("hm05_flash", false):
				return PackedStringArray(["How is your POKéDEX coming along?", "Keep up the good work!"])
		"Bill":


			if CapeEvent.is_done(f):
				return PackedStringArray(["BILL: That cruise ship S.S. ANNE is in\nVERMILION CITY.", 
					"I hear there are lots of TRAINERS\non board, too.", 
					"Feel like checking out some of my\nrare POKéMON instead?", 
					"Go on, check out my PC."])
			if f.get(CapeEvent.FLAG_SEEN, false):
				return PackedStringArray(["BILL: That GYARADOS is still\nthrashing out there!", 
					"Those ROCKET creeps did this to it.\nPlease, calm it down!"])
			return PackedStringArray()
		"Mr. Fuji":


			if f.get("got_poke_flute", false):
				return PackedStringArray(["MR. FUJI: Has my POKé FLUTE\nhelped you?"])
			return PackedStringArray()
		"Excavator":


			if f.get("mtmoon_rocket_hook", false):
				return PackedStringArray(["Miguel… my partner…", "TEAM ROCKET dragged him down\nthe ladder.", 
					"Please, find him. He was carrying\nsomething important."])
		"Robbed Man":

			if f.get("cerulean_tm_recovered", false):
				return PackedStringArray(["MISTY came by and told me everything.", 
					"Those thugs are gone and my house is\nquiet again. Thank you.", 
					"I'll tidy up in my own time.\nThe TM was the least of it."])
			return PackedStringArray()
		"Policeman":


			if f.get("cerulean_robbery_open", false):
				return PackedStringArray(["The owner's still shaken up.", 
					"Anything you find out there,\nyou bring it to me."])
			if f.get("cascade_badge", false):
				return PackedStringArray(["Oh! You're the one who beat MISTY!", 
					"The house is clear — we've been through it.", 
					"Go on in, kid. He'll want to talk."])
			if CapeEvent.is_done(f):

				return PackedStringArray(["The people here were robbed…", 
					"Nobody's going in that house\nuntil we've been through it.", 
					"LEADER MISTY is back at the GYM.\nGo and see her first."])
			return PackedStringArray()
		"Miguel":

			if f.get("FLAG_GOT_FOSSIL_FROM_MT_MOON", false):
				return PackedStringArray(["Far away, on CINNABAR ISLAND,", "there's a POKéMON LAB.", 
					"They do research on regenerating\nfossils."])
			return PackedStringArray(["Thank you! You drove those\nthugs off."])
		"Chairman":


			if f.get("vm_pokemon_freed", false):
				return PackedStringArray(["You found them! Every last one.", 
					"The FAN CLUB is itself again. Thank you,\n{PLAYER}."])
			if f.get("vm_president_met", false):
				return PackedStringArray(["The crates, {PLAYER}. The harbour watchers\nsaw them going aboard the S.S. ANNE.", 
					"Someone should look into that ship."])
			return PackedStringArray()
	return PackedStringArray()





const WAKE_SCENE: = "res://scenes/interiors/pallet_town_interiors.tscn"
const WAKE_SPAWN: = "bedroom_start"
const MEW_CIRCLE_SECS: = 7.5
const WAKE_FADE: = 2.5
var _mew_music_on: = false
const MEW_RADIUS: = 2.6
var _mew_night_running: = false



func mew_music() -> void :
	if _mew_music_on:
		return
	_mew_music_on = true
	Audio.push_music("mew", "music/mew_night", 5.0)





func mew_night() -> void :
	if _mew_night_running or bool(Game.flags.get("night_prologue_done", false)):
		return
	_mew_night_running = true
	await begin()
	var p: = player()
	print("[story] mew_night")
	var centre: Vector3 = p.global_position
	var cam: = Game.get_camera_rig()
	if cam:
		cam.focus_fixed(centre + Vector3(0, 0, 1.5), 13.0)
	await wait(1.2)

	var m = MonScript.create("Mew", 10)
	var mew: Creature = Encounters.spawn_mon(m, p.get_parent(), centre + Vector3(MEW_RADIUS, 1.0, 0), true, Creature.Behaviour.PASSIVE)
	mew.remove_from_group("wild")
	mew.mode = Creature.Mode.IDLE
	mew.peace_timer = 0.0
	mew.set_physics_process(false)
	var spr: = mew.get("sprite") as Sprite3D
	if spr != null:
		spr.shaded = false
		spr.modulate = Color(1.25, 1.2, 1.35, 0.0)
		create_tween().tween_property(spr, "modulate:a", 1.0, 0.5)
	var glow: = OmniLight3D.new()
	glow.light_color = Color(1.0, 0.7, 0.95)
	glow.light_energy = 1.4
	glow.omni_range = 6.0
	mew.add_child(glow)
	Audio.cry("Mew", centre)


	var t: = 0.0
	while t < MEW_CIRCLE_SECS:
		t += get_process_delta_time()
		var u: = minf(t / MEW_CIRCLE_SECS, 1.0)
		var ang: = TAU * (u - 0.85 * sin(3.0 * PI * u) / (3.0 * PI))
		var rise: = 1.3 + 0.25 * sin(ang)
		var next: = centre + Vector3(cos(ang) * MEW_RADIUS, rise, sin(ang) * MEW_RADIUS)
		mew.facing = (next - mew.global_position).normalized() if next != mew.global_position else mew.facing
		mew.global_position = next
		Transitions.reset_interp(mew)
		p.face_toward(mew.global_position)
		await get_tree().process_frame

	var from_at: Vector3 = mew.global_position
	var west: Vector3 = centre + Vector3(-5.5, 1.7, -0.5)
	var cross: = create_tween()
	cross.tween_method( func(k: float) -> void :
		var pos: = from_at.lerp(west, k)
		pos.z -= 3.0 * sin(PI * k)
		mew.facing = (pos - mew.global_position).normalized() if pos != mew.global_position else mew.facing
		mew.global_position = pos
		Transitions.reset_interp(mew)
		p.face_toward(mew.global_position), 0.0, 1.0, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await cross.finished
	await wait(0.5)
	var away: = create_tween().set_parallel(true)
	away.tween_property(mew, "global_position", west + Vector3(-7.0, 14.0, -3.0), 2.4).set_ease(Tween.EASE_IN)
	if spr != null:
		away.tween_property(spr, "modulate:a", 0.0, 2.4)
	while away.is_running():
		p.face_toward(mew.global_position)
		await get_tree().process_frame
	mew.queue_free()
	await wait(1.0)

	var blue: = spawn_npc(RIVAL, "res://assets/sprites/npc_rival.png", centre + Vector3(11.0, 0, 0))
	await blue.walk_to(centre + Vector3(2.2, 0, 0.4))
	face_each_other(blue, p)
	await say(rival_display_name(), ["Whoa! What POKéMON was that?!", "I've never seen one like it!"])
	await wait(0.4)
	await say(rival_display_name(), ["...Anyway. I'm going to bed.", "Tomorrow we get our first POKéMON,\n{PLAYER}. See you!"])
	await blue.walk_to(centre + Vector3(11.0, 0, 0.4))
	blue.queue_free()
	await wait(0.5)

	Game.flags["night_prologue_done"] = true
	var clock: = get_node_or_null("/root/Clock")
	if clock != null:
		clock.set_time(0, 9, 0)
	Audio.pop_music("mew", WAKE_FADE)
	_mew_music_on = false
	await Transitions.go_to(WAKE_SCENE, WAKE_SPAWN, true, WAKE_FADE)
	_mew_night_running = false
	end()




func oak_stop() -> void :
	await begin()
	var p: = player()
	print("[story] oak_stop")
	p.show_alert(true)
	await wait(0.6)
	Audio.push_music("story", "music/oak", 0.3)
	await say(OAK, ["Hey! Wait!\nDon't go out!"])
	p.show_alert(false)
	await p.walk_to(Vector3(0.0, p.global_position.y, p.global_position.z + 0.6))
	var y: = Game.ground_y(p.global_position + Vector3(0, 0, 7), p.global_position.y)
	var oak: = spawn_npc(OAK, "res://assets/sprites/npc_oak.png", Vector3(0.0, y, p.global_position.z + 7.0))
	p.face_toward(oak.global_position)
	await oak.walk_to(p.global_position + Vector3(0, 0, 1.5))
	face_each_other(oak, p)
	await say(OAK, ["It's unsafe!\nWild POKéMON live in tall grass!", "You need your own POKéMON for\nyour protection.", "I know!\nHere, come with me!"])
	var dest: = oak.global_position + Vector3(0, 0, 4.0)
	oak.walk_to(dest)

	await p.walk_to(dest - Vector3(0, 0, 1.0), 8.0, NpcScript.SCRIPT_SPEED)
	Game.flags["oak_stopped"] = true
	AnalyticsBeats.beat("oak_stopped")
	_starter_previews = 0
	await goto(INTERIORS, "lab")
	await lab_intro()
	Audio.pop_music("story", 1.5)
	end()


func lab_intro() -> void :
	await wait(0.3)
	var p: = player()
	var oak: = find_npc(OAK)
	var rival: = find_npc(RIVAL)
	if oak == null or rival == null:
		push_error("[story] lab_intro: Oak or Blue missing in the lab")
		return


	await p.walk_to(Vector3(p.global_position.x, 0, 0.0))

	await p.walk_to(oak.global_position + Vector3(-2.1, 0, 3.0))
	p.face_toward(oak.global_position)
	await say(rival_display_name(), ["Gramps! I'm fed up with waiting!"])
	await say(OAK, ["{RIVAL}?\nLet me think…", "Oh, that's right, I told you to\ncome! Just wait!", 
		"Here, {PLAYER}.", "There are three POKéMON here.", "Haha!", 
		"The POKéMON are held inside\nthese POKé BALLS.", 
		"When I was young, I was a serious\nPOKéMON TRAINER.", 
		"But now, in my old age, I have\nonly these three left.", 
		"You can have one.\nGo on, choose!"])
	await say(rival_display_name(), ["Hey! Gramps! No fair!\nWhat about me?"])
	await say(OAK, ["Be patient, {RIVAL}.\nYou can have one, too!"])
	print("[story] lab_intro done")





func mart_parcel() -> void :
	if running:
		return
	await begin()
	var p: = player()
	var clerk: = find_npc("Clerk")
	if p == null or clerk == null:
		push_error("[story] mart_parcel: player or Clerk missing")
		end()
		return
	print("[story] mart_parcel")
	clerk.face(p.global_position - clerk.global_position)
	await say("Clerk", ["Hey!\nYou came from PALLET TOWN?"])

	await p.walk_to(Vector3(p.global_position.x, p.global_position.y, 0.9))
	await p.walk_to(clerk.global_position + Vector3(0, 0, 2.0))
	p.face_toward(clerk.global_position)
	await say("Clerk", ["You know PROF. OAK, right?", "His order came in.\nCan I get you to take it to him?"])
	await receive_item("oaks_parcel", 1, "OAK'S PARCEL")
	Game.flags["has_parcel"] = true
	AnalyticsBeats.beat("parcel_received")
	await say("Clerk", ["Okay, thanks! Please say hi to\nPROF. OAK for me, too."])
	end()




func daisy_owes_map() -> bool:
	return Game.flags.get("parcel_delivered", false) and Game.item_count("town_map") == 0


func daisy_town_map() -> void :
	if not daisy_owes_map():
		return
	await receive_item("town_map", 1, "the TOWN MAP", "DAISY")



func parcel_deliver() -> void :
	if running:
		return
	await begin()
	var p: = player()
	var oak: = find_npc(OAK)
	if p == null or oak == null:
		push_error("[story] parcel_deliver: player or Oak missing in the lab")
		end()
		return
	print("[story] parcel_deliver")

	await p.walk_to(Vector3(p.global_position.x, 0, 0.0))
	await p.walk_to(oak.global_position + Vector3(0, 0, 1.5))
	p.face_toward(oak.global_position)
	await say(OAK, ["Oh, {PLAYER}!\nHow is my old POKéMON?", 
		"Well, it seems to be growing more\nattached to you.", 
		"You must be talented as a POKéMON\nTRAINER.", 
		"What's that?\nYou have something for me?"])
	Audio.play("sfx/world/item_pickup")
	Game.remove_item("oaks_parcel", 1)
	await say("", ["{PLAYER} delivered OAK'S PARCEL."])
	await say(OAK, ["Ah! \nIt's the custom POKé BALL!", "I had it on order.\nThank you!"])

	Audio.push_music("story", "music/rival", 0.3)
	var rival: = spawn_npc(RIVAL, "res://assets/sprites/npc_rival.png", _lab_door_pos())
	await rival.walk_path(_rival_enter_path(rival, p))
	rival.face(p.global_position - rival.global_position)
	await say(rival_display_name(), ["I almost forgot!\nWhat did you call me for?"])
	await say(OAK, ["Oh, right!\nI have a request for you two.", 
		"On the desk there is my invention,\nthe POKéDEX!", 
		"It automatically records data on\nPOKéMON you've seen or caught.", 
		"It's a high-tech encyclopedia!", 
		"{PLAYER} and {RIVAL}.\nTake these with you."])
	await receive_item("pokedex", 1, "the POKéDEX", "PROF. OAK")
	Game.flags["has_pokedex"] = true
	AnalyticsBeats.beat("pokedex_received")


	var sc: = get_tree().current_scene
	var lab: Node = sc.find_child("Lab", true, false) if sc else null
	if lab:
		for d in lab.find_children("Pokedex*", "Node3D", true, false):
			d.queue_free()
	await say(OAK, ["You can't get detailed data\non POKéMON by just seeing them.", 
		"You must catch them to obtain\ncomplete data.", 
		"So, here are some tools for\ncatching wild POKéMON."])
	await receive_item("poke_ball", 5, "5 POKé BALLS")
	await say(OAK, ["To make a complete guide on all\nthe POKéMON in the world…", "That was my dream!", 
		"But, I'm too old.\nI can't get the job done.", 
		"So, I want you two to fulfill my\ndream for me.", "Get moving, you two.", 
		"This is a great undertaking in\nPOKéMON history!"])
	Audio.push_music("story", "music/rival", 0.3)
	await say(rival_display_name(), ["All right, Gramps!\nLeave it all to me!", 
		"{PLAYER}, I hate to say it, but you\nwon't be necessary for this.", 
		"I know! I'll borrow a TOWN MAP\nfrom my sis!", 
		"I'll tell her not to lend you one,\n{PLAYER}! Hahaha!", 
		"Don't bother coming around to\nmy place after this!"])


	await rival.walk_to(_lab_door_pos())
	rival.queue_free()
	Audio.pop_music("story", 1.5)
	Game.flags["parcel_delivered"] = true
	AnalyticsBeats.beat("parcel_delivered")
	end()







func old_man_lesson(speaker: = "Old Man") -> void :
	if running:
		return
	await begin(false)
	if Game.flags.get("old_man_lesson", false):
		await say(speaker, ["Well, now, I've had my coffee, and\nthat's what I need to get going!", 
			"But I made it too strong.\nIt gave me a headache…", 
			"Incidentally, are you filling your\nPOKéDEX?", 
			"At first, focus on weakening the\nPOKéMON before trying to catch it."])
		end()
		return
	print("[story] old_man_lesson")

	if not await ask(speaker, "Shall I show you how to catch Pokémon?"):
		await say(speaker, ["Oh... Well, if you need to know, come back any time."])
		end()
		return
	var tut = BattleTutorial.new()
	var host: Node = get_tree().current_scene if get_tree().current_scene != null else get_tree().root
	host.add_child(tut)
	await tut.show_cards(["catch_weaken", "catch_status", "catch_throw"])
	tut.queue_free()
	await say(speaker, ["There! Now tell me, that was\neducational, was it not?", "And here, take this, too."])
	await receive_item("teachy_tv", 1, "the TEACHY TV")
	AnalyticsBeats.beat("catch_lesson")
	await say(speaker, ["If there's something you don't\nunderstand, watch that.", 
		"It will teach you about the basics\nof being a POKéMON TRAINER."])
	Game.flags["old_man_lesson"] = true
	end()







func aide_reward() -> void :
	if running or Game.flags.get("hm05_flash", false):
		return
	if Game.state.dex_caught_count() < 10:
		return
	await begin(false)
	print("[story] aide_reward")
	await receive_item("flashlight", 1, "the FLASHLIGHT")
	Game.flags["hm05_flash"] = true
	end()






const AIDE_EVERSTONE_NEED: = 20


func aide_everstone(npc: Node) -> void :
	if running or Game.flags.get("got_everstone_from_aide", false):
		return
	await begin(false)
	var need: = AIDE_EVERSTONE_NEED
	var yes: bool = await ask("", "Have you gathered data on at least\ntwenty kinds of POKéMON?")
	if not yes:
		await say("", ["…Oh. I see.", "When you get %d kinds of POKéMON,\ncome back for the EVERSTONE." % need])
		end()
		return
	var have: int = Game.state.dex_caught_count()
	if have < need:
		await say("", ["Let's see…\nUh-oh! You have caught only\n%d kinds of POKéMON!" % have, 
			"You need %d kinds\nif you want the EVERSTONE." % need])
		end()
		return
	await say("", ["Great! You have caught or owned\n%d kinds of POKéMON!" % have, "Congratulations!\nHere you go!"])
	await receive_item("everstone", 1, "the EVERSTONE", "the AIDE")
	Game.flags["got_everstone_from_aide"] = true
	if npc != null and npc.get("done_lines") != null and not npc.done_lines.is_empty():
		await say("", Array(npc.done_lines))
	end()









func trade_with_npc(npc) -> void :
	if running:
		return
	await begin(false)
	var who: = String(npc.npc_name)
	var wants: = String(npc.trade_wants)
	var gives: = String(npc.trade_gives)
	var nick: = String(npc.trade_nickname)
	var shows: = nick if nick != "" else gives
	var key: = String(npc.trade_flag)
	if key == "":
		key = "trade_" + who.to_lower().replace(" ", "_")
	if Game.flags.get(key, false):
		await say(who, ["Isn't my old %s great?" % shows.to_upper(), "Thanks again for the trade!"])
		end()
		return
	var slot: = _party_slot_of(wants)
	if slot < 0:
		await say(who, ["What? That's no %s!" % wants.to_upper(), 
			"Come back when you catch one, OK?"])
		end()
		return
	var given = Game.party[slot]
	if Game.party.size() == 1:
		await say(who, ["That's your only POKéMON!", "I can't take it from you."])
		end()
		return
	if not await ask(who, "I'm looking for %s.\nWanna trade it for my %s?" % [wants.to_upper(), gives.to_upper()]):
		await say(who, ["Aww, oh well."])
		end()
		return



	if not await ask(who, "You'll give me your %s\nand get my %s.\nThat's final — trade?" % [wants.to_upper(), shows.to_upper()]):
		await say(who, ["Aww, oh well."])
		end()
		return

	var mon = trade_swap(slot, gives, nick, String(npc.trade_ot) if npc.trade_ot != "" else who)
	await trade_transfer(given, mon, String(npc.trade_ot) if npc.trade_ot != "" else who.to_upper())
	Game.flags[key] = true
	Audio.jingle("music/item_get")
	await say(who, ["Hey! Thanks!", "Take good care of %s!" % shows.to_upper()])
	end()




func trade_swap(slot: int, gives: String, nick: String, ot: = "trade"):
	var level: = int(Game.party[slot].level)
	var mon = MonScript.create(gives, level)
	mon.owner = "player"
	mon.ot_id = "npc:" + ot
	if nick != "":
		mon.nickname = nick
	mon.met_level = level
	mon.met_zone = "trade"
	Game.party[slot] = mon
	Game.state.mark_caught(gives)
	Game.party_changed.emit()
	return mon



func _party_slot_of(sp: String) -> int:
	for i in Game.party.size():
		if String(Game.party[i].species) == sp:
			return i
	return -1




func trade_transfer(gave, got, ot_name: String) -> void :
	var hud: = hud()
	if hud == null:
		return
	if hud.has_method("set_overworld_hud_visible"):
		hud.set_overworld_hud_visible(false)
	var tr: = TradeTransfer.new()
	tr.peer_name = ot_name
	tr.gave = gave
	tr.got = got
	hud.add_child(tr)
	await tr.play()
	if is_instance_valid(tr):
		tr.queue_free()
	if hud.has_method("set_overworld_hud_visible"):
		hud.set_overworld_hud_visible(true)






const MAGIKARP_PRICE: = 500

func magikarp_sale() -> void :
	if running:
		return
	await begin(false)
	var salesman: = "Salesman"
	if Game.flags.get("bought_magikarp", false):
		await say(salesman, ["I already sold you a MAGIKARP!", "Take good care of it!"])
		end()
		return
	if Game.party.size() >= Game.MAX_PARTY:
		await say(salesman, ["You have no room for another POKéMON!", "Come back with a free slot."])
		end()
		return
	if Game.state.money < MAGIKARP_PRICE:
		await say(salesman, ["Sorry, kid. You don't have ₽%d." % MAGIKARP_PRICE])
		end()
		return
	if not await ask(salesman, "I'll sell you a MAGIKARP for ₽%d. Deal?" % MAGIKARP_PRICE):
		await say(salesman, ["Too bad. This is a real bargain!"])
		end()
		return
	var mon = MonScript.create("Magikarp", 5)
	mon.owner = "player"
	mon.met_level = mon.level
	mon.met_zone = SaveGame.location_name()
	Game.state.money -= MAGIKARP_PRICE
	Game.party.append(mon)
	Game.state.mark_caught("Magikarp")
	Game.party_changed.emit()
	print("[story] magikarp_sale")
	Audio.jingle("music/item_get")
	await say(salesman, ["Here you go!"])
	await say("", ["%s received the MAGIKARP!" % Game.state.player_name])
	Game.flags["bought_magikarp"] = true
	end()







func daycare_lady(who: String) -> void :
	if running:
		return
	await begin(false)
	var dc: Dictionary = Game.state.daycare
	var now: float = Game.state.clock_minutes
	var rng: = RandomNumberGenerator.new()
	rng.randomize()
	if Daycare.has_mon(dc):
		var m = Daycare.grown(dc, now)
		var gained: = Daycare.levels_gained(dc, now)
		var nm: = String(m.display_name).to_upper()
		if gained > 0:
			await say(who, ["Your %s has grown by %d level%s!" % [nm, gained, "" if gained == 1 else "s"]])
		else:
			await say(who, ["Your %s is doing just fine." % nm, "It loves playing in the yard."])
		if Daycare.egg_ready(dc, now):
			await say(who, ["Oh! There's something else...", "We found an EGG while taking care of your %s!" % nm])
			var egg = Daycare.take_egg(Game.state, rng)
			if egg == null:
				await say(who, ["But your party is full.", "Come back with room for it, dear."])
			else:
				egg.met_zone = SaveGame.location_name()
				Game.party_changed.emit()
				Audio.jingle("music/item_get")
				await say("", ["%s received the EGG!" % Game.state.player_name])
				await say(who, ["Keep it with you and walk around.", "It will hatch before long!"])


		var cost: = Daycare.price(gained)
		if await ask(who, "Take back your %s?\nThe fee is ₽%d." % [nm, cost]):
			var r: Dictionary = Daycare.take_back(Game.state)
			if r.ok:
				Game.party_changed.emit()
				Audio.jingle("music/item_get")
				await say("", ["%s took back %s!" % [Game.state.player_name, nm]])
				await say(who, ["That will be ₽%d, dear. Thank you!" % int(r.get("cost", cost))])
			else:
				await say(who, [String(r.text), "It costs ₽%d, and come back when you're ready." % cost])
		else:
			await say(who, ["All right, we'll keep looking after it.", "Come back any time!"])
		end()
		return
	var items: = []
	for i in Game.party.size():
		var mi = Game.party[i]
		if not mi.egg and not Game.state.is_out(i):
			items.append({"id": str(i), "label": "%s  Lv%d" % [String(mi.display_name).to_upper(), int(mi.level)]})
	if items.is_empty() or Game.state.healthy_count() < 2:
		await say(who, ["Leave a POKéMON and we'll raise it for you!", 
			"But you need another healthy POKéMON to travel with,", "and the one to leave must be back in its ball."])
		end()
		return
	if not await ask(who, "Would you like us to raise a POKéMON for you?"):
		await say(who, ["All right. Come back any time!"])
		end()
		return
	var pick: = await ask_choice(who, "Which POKéMON should we raise?", items)
	if pick == "":
		await say(who, ["All right. Come back any time!"])
		end()
		return
	var idx: = int(pick)
	var mon = Daycare.leave(Game.state, idx, rng)
	var mname: = String(mon.display_name).to_upper()
	Game.party_changed.emit()
	print("[story] daycare deposit ", mon.species)
	await say(who, ["Fine, we'll raise your %s for a while." % mname, 
		"It will play in the yard.", "Come back for it whenever you like!"])
	end()



func _egg_card(title: String, line: String, sub: String) -> void :
	var h: = hud()
	if h != null and h.level_card != null:
		h.level_card.show_card(title, line, sub, Color("f5c542"))




func hatch_egg(mon) -> void :
	if running:
		return
	await begin(false)
	_egg_card("EGG", "The EGG is hatching!", "Something is moving inside...")
	var slot: int = Game.party.find(mon)
	var pl: = player()
	if slot >= 0 and pl != null:
		var anim = EggHatch.begin(pl)
		await anim.crack()
		mon.hatch()
		mon.met_level = mon.level
		mon.met_zone = SaveGame.location_name()
		Game.state.mark_caught(String(mon.species))
		Game.party_changed.emit()
		await anim.reveal(slot)
	else:
		mon.hatch()
		Game.state.mark_caught(String(mon.species))
		Game.party_changed.emit()
	Audio.jingle("music/item_get")
	_egg_card("HATCHED · %s" % String(mon.species).to_upper(), "%s hatched from the EGG!" % String(mon.species).to_upper(), 
		"It follows you now. Take good care of it!")
	await wait(2.0)
	end()









func rescue_tutorial() -> void :
	await begin()
	await say("Camper Clay", ["Hey! Listen, do you hear that?", 
		"A POKéMON is crying over that way!", 
		"Something has it cornered in that clearing."])
	Game.flags["rescue_tutorial_seen"] = true
	var ev = Game.spawn_tutorial_standoff()
	if ev != null:

		var cam: = Game.get_camera_rig()
		var at: Vector3 = ev.global_position
		if cam != null:
			cam.focus_fixed(at, 8.0)
			await get_tree().create_timer(2.2).timeout
			var p: = Game.get_player()
			if p != null:
				cam.focus_follow(p)
	end()




func mart_wounded_tutorial() -> void :
	await begin()
	var p: = player()
	var clerk: = find_npc("Mart Clerk")
	if p == null or clerk == null:
		end()
		return
	var mark: = Label3D.new()
	mark.text = "!"
	mark.font_size = 96
	mark.outline_size = 18
	mark.modulate = Color(1.0, 0.85, 0.2)
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.no_depth_test = true
	var sp = clerk.get("sprite")
	var frame_h: = 1.2
	if sp != null and sp.texture:
		frame_h = float(sp.texture.get_height()) / float(maxi(sp.vframes, 1)) * sp.pixel_size * 0.6
	mark.position = Vector3(0, frame_h + 0.4, 0)
	clerk.add_child(mark)

	var side: = clerk.global_position + Vector3(0.0, 0.0, 1.6)
	if Vector2(p.global_position.x - side.x, p.global_position.z - side.z).length() > 1.0:
		await p.walk_to(side)
	var to: Vector3 = p.global_position - clerk.global_position
	to.y = 0.0
	if to.length() > 0.01:
		clerk.face(to.normalized())
	p.face_toward(clerk.global_position)
	await get_tree().create_timer(0.9).timeout
	mark.queue_free()
	await say("Mart Clerk", ["Hey, you! Over here!", 
		"See that RATTATA? It's hurt so badly\nthat it can't even stand up!", 
		"A hurt wild POKéMON won't fight you.\nWalk up to it and use a POTION on it.", 
		"If it feels better, it will want to\nfollow you. Go on, help it!", 
		"Here, take these. I'll give you 2."])
	await receive_item("potion", 2, "2 POTIONS", "the CLERK")
	Game.flags["wounded_tutorial_potions"] = true
	Game.flags["gift_mart_clerk"] = true
	AnalyticsBeats.beat("wounded_tutorial")

	for w in get_tree().get_nodes_in_group("wounded"):
		if is_instance_valid(w) and w.has_meta("tutorial"):
			await say("Mart Clerk", ["Go on, give it one now!"])
			await Game.heal_wounded(w)
			break
	end()


func saffron_rocket_gate(source: Node3D) -> void :

	if Game.is_busy():
		return
	await begin(false)
	var p: = player()
	p.show_alert(true)
	await say("TEAM ROCKET", ["Hold it! TEAM ROCKET controls SAFFRON CITY.", 
		"Nobody gets through. Turn around!"])
	p.show_alert(false)
	var back: Vector3 = source.get_parent().get_node("RocketRetreat").global_position
	var outward: Vector3 = (back - source.global_position).normalized()
	await p.walk_to(p.global_position + outward * (back - p.global_position).dot(outward))
	end()




func cycling_road_guard(source: Node3D) -> void :
	if Game.is_busy():
		return
	var bike: bool = Game.item_count("bicycle") > 0
	if bike and Game.flags.get("cycling_road_welcome", false):
		return
	await begin(false)
	var p: = player()
	if bike:
		Game.flags["cycling_road_welcome"] = true
		await say("GUARD", ["Nice BICYCLE! Welcome to the CYCLING ROAD.", 
			"Bicycles only past this point: no walking, no POKéMON rides, no surfing. Enjoy the slope!"])
		end()
		return
	p.show_alert(true)
	await say("GUARD", ["Hold it! You can't go on the CYCLING ROAD without a BICYCLE.", 
		"Come back when you have one."])
	p.show_alert(false)
	var back: Vector3 = source.get_parent().get_node("CyclingRetreat").global_position
	var outward: Vector3 = (back - source.global_position).normalized()
	await p.walk_to(p.global_position + outward * (back - p.global_position).dot(outward))
	end()


func pewter_east_block() -> void :
	await begin()
	var p: = player()
	p.show_alert(true)


	var guide: = _scene_node("NPC_Youngster")
	var guide_name: = String(guide.get("npc_name")) if guide != null else "Youngster"
	await say(guide_name, ["You can't go east to Route 3 without the Boulder Badge.", 
		"Beat Leader Brock at the Pewter Gym and come back!"])
	p.show_alert(false)
	var back: = p.global_position + Vector3(-2.5, 0, 0)
	await p.walk_to(Vector3(back.x, p.global_position.y, back.z))
	end()





const STARTERS: = ["Bulbasaur", "Charmander", "Squirtle"]




func leftover_starter() -> String:
	var taken: = {}
	for sp: String in STARTERS:
		if Game.flags.get("starter_" + sp.to_lower(), false):
			taken[sp] = true
	taken[String(Game.flags.get("rival_starter", ""))] = true
	for sp: String in STARTERS:
		if not taken.has(sp):
			return sp
	return STARTERS[0]





func pewter_aide() -> void :
	await begin()
	var p: = player()
	var sp: = leftover_starter()
	var thief: = "boy" if Game.state.is_green() else "girl"
	var y: = Game.ground_y(p.global_position + Vector3(0, 0, -9), p.global_position.y)
	var aide: = spawn_npc("Aide", "res://assets/sprites/npc_scientist.png", Vector3(0.0, y, p.global_position.z - 9.0))
	p.show_alert(true)
	p.face_toward(aide.global_position)
	await wait(0.5)
	p.show_alert(false)
	await aide.walk_to(p.global_position + Vector3(0, 0, -1.5))
	face_each_other(aide, p)
	await say("Aide", ["Wait, {PLAYER}! Thank goodness I caught you!", 
		"I'm one of PROF. OAK's aides.", 
		"Something terrible happened at the lab...", 
		"The last POKéMON left on the table, %s, was stolen!" % sp.to_upper(), 
		"A %s took it, and the third POKéDEX with it. Then they just walked out!" % thief, 
		"PROF. OAK is looking for her. If you see them, tell him right away!"])
	Game.flags["starter_stolen"] = true
	Game.flags["stolen_starter"] = sp
	Game.flags["starter_" + sp.to_lower()] = true
	AnalyticsBeats.beat("starter_stolen", {"species": sp})
	aide.walk_to(aide.global_position + Vector3(0, 0, -12.0))
	await wait(1.6)
	aide.queue_free()
	end()








func pick_starter(ball: Node3D) -> void :
	var sp: String = ball.species
	if not Game.flags.get("oak_stopped", false):
		await say("Poké Ball", ["Those are POKé BALLS.\nThey contain POKéMON!"])
		return
	if Game.flags.get("starter_chosen", false):
		await say("Poké Ball", ["It's a Poké Ball with %s inside." % sp, "It's waiting for another trainer."])
		return
	await begin(false)
	var p: = player()
	var mon = MonScript.create(sp, ball.level)
	mon.owner = "player"
	ball.hide_ball(true)

	var body = Encounters.spawn_mon(mon, p.get_parent(), ball.global_position + Vector3(0, 0.15, 0), false)
	body.mode = CreatureDef.Mode.IDLE
	body.facing = (p.global_position - body.global_position).normalized()
	Audio.cry(sp, body.global_position)
	var card = StarterCard.new()
	hud().add_child(card)
	_starter_previews += 1
	card.show_species(sp)
	Game.state.mark_seen(sp)
	var t: String = String(Dex.species(sp).get("types", ["normal"])[0]).capitalize()

	var yes: bool = await ask(OAK, STARTER_QUESTIONS.get(sp, "So! You want the %s-type Pokémon, %s?" % [t, sp]))
	card.close()
	if is_instance_valid(body):
		body.queue_free()
	if not yes:
		ball.hide_ball(false)
		end()
		return
	print("[story] starter: ", sp)
	AnalyticsBeats.beat("starter_chosen", {"species": sp, "previews_before_yes": _starter_previews})
	ball.take()
	Game.receive_starter(sp, ball.level, mon)
	await say(OAK, ["This POKéMON is really quite\nenergetic!"])
	var rsp: String = COUNTER.get(sp, "Bulbasaur")
	var rival: = find_npc(RIVAL)
	var scene: = get_tree().current_scene
	var rball: Node = scene.find_child("Starter_" + rsp, true, false) if scene else null
	await say(rival_display_name(), ["I'll take this one, then!"])
	if rival and rball:


		var tgt: Vector3 = rball.global_position + Vector3(0, 0, RIVAL_STARTER_REACH)
		if Vector2(tgt.x - p.global_position.x, tgt.z - p.global_position.z).length() < 0.9:
			tgt.x += 0.9 if tgt.x >= p.global_position.x else -0.9
		await rival.walk_to(tgt)
		rival.face(Vector3(0, 0, -1))
		rball.take()
	Game.flags["rival_starter"] = rsp
	Game.flags["starter_" + rsp.to_lower()] = true
	await say("", ["%s received the %s\nfrom PROF. OAK!" % [rival_display_name(), rsp]])
	end()




func lab_exit() -> void :
	if Game.flags.get("rival_battle_done", false):
		return
	if not Game.flags.get("starter_chosen", false):
		await begin()
		await say(OAK, ["Hey!\nDon't go away yet!"])
		var p: = player()
		await p.walk_to(p.global_position + Vector3(0, 0, -1.5))
		end()
		return
	await rival_battle()



func rival_battle() -> void :
	await begin()
	var p: = player()
	var rival: = find_npc(RIVAL)
	if rival == null:



		rival = _spawn_rival(p)
	if rival == null:
		push_error("[story] rival_battle: no %s to fight and no RivalBattleSpot to spawn one in %s" % [RIVAL, s_scene()])
		end()
		return
	print("[story] rival battle")
	face_each_other(rival, p)
	await say(rival_display_name(), ["Wait, {PLAYER}!\nLet's check out our POKéMON!", "Come on, I'll take you on!"])


	var spot: = get_tree().current_scene.find_child("RivalBattleSpot", true, false) as Node3D
	var centre: Vector3 = spot.global_position if spot else p.global_position
	var teaches: bool = Settings.battle_tips and not debug_autoplay and not Game.flags.has("tut_battle_lesson")\
	and not Game.flags.get("rival_battle_done", false)
	var oak: = find_npc(OAK)
	if teaches and oak:
		await _oak_take_lesson_spot(oak, centre)
		await say(OAK, ["Blue's always in such a rush.", 
			"{PLAYER}, this is your first battle.\nLet me show you how it's done."])
	var rmon = MonScript.create(String(Game.flags.get("rival_starter", "Charmander")), RIVAL_LEVEL)
	rmon.owner = rival_display_name()
	var tut = BattleTutorial.new()
	get_tree().current_scene.add_child(tut)
	Game.cutscene = false
	if debug_autoplay:
		Battle.autopilot = true


	var opts: = {"ai_think_scale": rival_ai_scale, "arena": RIVAL_ARENA, 
		"trainer_class": "rival", "scripted": true, 

		"versus": {"hero": "res://assets/ui/portraits/%s_battle.png" % Game.state.player_gender, 
			"foe": "res://assets/ui/portraits/blue_battle.png", "hero_name": Game.state.player_name, 
			"hero_theme": Game.state.player_gender}}
	if spot:
		opts["center"] = centre
	var result: String = await Battle.start_trainer_battle(rival, rival_display_name(), [rmon], opts)
	if not debug_autoplay:
		Battle.autopilot = false
	Game.cutscene = true
	p.controls_enabled = false


	var cam: = Game.get_camera_rig()
	if cam:
		cam.focus_fixed(opts.get("center", (p.global_position + rival.global_position) * 0.5), Battle._battle_cam_dist())
	print("[story] rival battle: ", result)
	Game.flags["rival_battle_won"] = result == "won"
	if result == "aborted":
		push_warning("[story] rival battle aborted (no battle ran)")
		if is_instance_valid(tut):
			tut.queue_free()
	elif result == "won":
		await say(rival_display_name(), ["WHAT?\nUnbelievable!\nI picked the wrong POKéMON!"])
	else:
		await say(rival_display_name(), ["Yeah!\nAm I great or what?"])
	await say(OAK, ["If a wild POKéMON appears,\nyour POKéMON can battle it.", 
		"With it at your side, you should be\nable to reach the next town."])
	await Game.heal_with_fade()
	Audio.push_music("story", "music/rival", 0.3)
	await say(rival_display_name(), ["Okay! I'll make my\nPOKéMON battle to toughen it up!", "{PLAYER}! Gramps!\nSmell you later!"])
	if cam:
		cam.focus_follow(rival)
	await rival.walk_to(_lab_door_pos())
	rival.queue_free()
	Audio.pop_music("story", 1.5)
	Game.flags["rival_battle_done"] = true
	AnalyticsBeats.beat("rival_battle_done", {"won": bool(Game.flags.get("rival_battle_won", false))})
	end()




func route22_rival(source: Node) -> void :
	if running or Debug.no_trainers or not Game.flags.get("has_pokedex", false)\
	or Game.flags.get("rival2_done", false) or Game.flags.get("trainer_rival_blue_route22", false):
		return
	if Game.state.first_healthy() < 0:
		return
	var spot: = _marker("Route22RivalEntry")
	if source != null:
		spot = source.get_parent().get_parent().find_child("Route22RivalEntry", true, false) as Node3D
	if spot == null or player() == null:
		return
	var zone: = spot.get_parent().get_parent()
	await begin()
	var p: = player()
	p.velocity = Vector3.ZERO

	await p.walk_to(Vector3(p.global_position.x, 0, clampf(p.global_position.z, -123.3, -121.7)), 16.0, 3.6)
	p.face_toward(spot.global_position)
	var rival: Node = NPC_SCENE.instantiate()
	rival.set_script(load("res://scripts/trainer.gd"))
	rival.name = "Trainer_Blue"
	rival.trainer_id = "rival_blue_route22"
	rival.sprite_sheet = load("res://assets/sprites/npc_rival.png")
	rival.start_facing = 2
	rival.script_speed = 3.6
	rival.position = (zone as Node3D).to_local(spot.global_position)
	zone.add_child(rival)
	Transitions.reset_interp(rival)
	Audio.push_music("story", "music/rival", 0.3)
	await rival.walk_to(p.global_position + Vector3(-1.3, 0, 0), 8.0)
	face_each_other(rival, p)
	await wait(0.25)
	var result: String = await rival._battle_sequence(true)
	Audio.pop_music("story", 1.0)
	if result == "lost":
		running = false
		return
	if is_instance_valid(rival):
		rival.queue_free()
	end()






func cerulean_rival() -> void :
	if running or Game.flags.get("cerulean_rival_done", false):
		return
	await begin()
	var p: = player()
	var spot: = _marker("CeruleanRivalSpot")
	var meet: = _marker("CeruleanRivalMeet")
	if p == null or spot == null or meet == null:
		push_error("[story] cerulean_rival: player or the Cerulean rival markers are missing")
		end()
		return
	var rival: Node = NPC_SCENE.instantiate()
	rival.set_script(load("res://scripts/trainer.gd"))
	rival.trainer_id = "rival_blue_cerulean"
	rival.sprite_sheet = load("res://assets/sprites/npc_rival.png")
	rival.start_facing = 0
	rival.sight = 0.0
	spot.get_parent().add_child(rival)
	rival.global_position = spot.global_position
	Transitions.reset_interp(rival)
	Audio.push_music("story", "music/rival", 0.3)
	await rival.walk_path([meet.global_position])
	face_each_other(rival, p)
	await wait(0.4)
	var result: String = await rival._battle_sequence(true)
	if result == "lost":
		running = false
		return
	Game.cutscene = true
	p.controls_enabled = false
	if result == "won":
		await say(rival_display_name(), Trainers.get_def("rival_blue_cerulean").get("after", []))
		if is_instance_valid(rival):
			await rival.walk_path([spot.global_position])
	Audio.pop_music("story", 1.5)
	if is_instance_valid(rival):
		rival.queue_free()
	end()






func vermilion_green() -> void :
	if running or Game.flags.get("vermilion_green_done", false):
		return
	await begin()
	var p: = player()
	var spot: = _marker("VermilionGreenSpot")
	var meet: = _marker("VermilionGreenMeet")
	if p == null or spot == null or meet == null:
		push_error("[story] vermilion_green: player or the Vermilion Green markers are missing")
		end()
		return
	for crew in get_tree().get_nodes_in_group("pier_crew"):
		if crew.has_method("park_at_home"):
			crew.park_at_home()
	var tid: = "red_vermilion" if Game.state.is_green() else "green_vermilion"
	var foe: Node = NPC_SCENE.instantiate()
	foe.set_script(load("res://scripts/trainer.gd"))
	foe.trainer_id = tid
	foe.sprite_sheet = load("res://assets/sprites/%s" % String(Trainers.get_def(tid).get("sprite", "trainer_green.png")))
	foe.start_facing = 1
	foe.sight = 0.0
	spot.get_parent().add_child(foe)
	foe.global_position = spot.global_position
	Transitions.reset_interp(foe)
	Audio.push_music("story", "music/rival", 0.3)
	await foe.walk_path([meet.global_position])
	face_each_other(foe, p)
	await wait(0.4)
	var result: String = await foe._battle_sequence(true)
	if result == "lost":
		running = false
		return
	Game.cutscene = true
	p.controls_enabled = false
	if result == "won":
		await say("", Trainers.get_def(tid).get("after", []))
		if is_instance_valid(foe):
			await foe.walk_path([spot.global_position])
	Audio.pop_music("story", 1.5)
	if is_instance_valid(foe):
		foe.queue_free()
	end()





func fuchsia_green() -> void :
	if running or Game.flags.get("fuchsia_green_met", false):
		return
	await _green_scene(Vector3(364.0, 0.0, 100.0), ["{PLAYER}! Over here!", 
		"I've been keeping an eye on TEAM ROCKET ever since VERMILION.", 
		"They're pulling all their people into SAFFRON CITY. The whole town is under their control now.", 
		"GIOVANNI is behind it. He's after something inside the SILPH CO. building.", 
		"And one of their officers is here in FUCHSIA... KOGA. He's waiting at the GYM, so be careful.", 
		"I'll keep watching them. Take care, {PLAYER}!"], ["fuchsia_green_met"])





func cinnabar_green() -> void :
	if running or Game.flags.get("saffron_open", false):
		return
	await _green_scene(Vector3(66.0, 0.0, 236.0), ["{PLAYER}! I heard you beat BLAINE. Nice!", 
		"I've been watching SAFFRON from the sea road. Something changed.", 
		"GIOVANNI ordered his men off the four gates. They've all pulled back inside the SILPH CO. building.", 
		"The city is still under their siege, but the way in is open. If you're going, go now.", 
		"Be careful in there, {PLAYER}. I'll see you!"], ["cinnabar_green_met", "saffron_open"])




func _green_scene(toward: Vector3, lines: Array, set_flags: Array) -> void :
	await begin()
	var p: = player()
	if p == null:
		end()
		return
	var green: = Game.state.is_green()
	var who: = "Red" if green else "Green"
	var inward: = Vector3(toward.x - p.global_position.x, 0.0, toward.z - p.global_position.z).normalized()
	var from: = p.global_position + inward * 9.0
	var y: = Game.ground_y(from, p.global_position.y)
	var npc: = spawn_npc(who, "res://assets/sprites/%s.png" % ("trainer" if green else "trainer_green"), 
		Vector3(from.x, y, from.z))
	npc.script_speed = MT_THIEF_SPEED
	npc.face( - inward)
	p.face_toward(npc.global_position)
	p.show_alert(true)
	await wait(0.8)
	p.show_alert(false)
	await npc.walk_to(p.global_position + inward * 1.6, 10.0)
	face_each_other(npc, p)
	await say(who.to_upper(), lines)
	for f in set_flags:
		Game.flags[f] = true
		AnalyticsBeats.beat(String(f))
	npc.walk_to(npc.global_position + inward * 30.0, 14.0)
	var left: = 10.0
	while is_instance_valid(npc) and _mt_on_screen(npc) and left > 0.0:
		left -= get_process_delta_time()
		await get_tree().process_frame
	if is_instance_valid(npc):
		npc.queue_free()
	end()






func rh_aftermath() -> void :
	if running or Game.flags.get("erika_thanked", false):
		return
	await begin()
	var p: = player()
	if p == null:
		end()
		return
	await _rh_free_all()
	await say("", ["ARIANA hit the emergency release as she fled!", "Every tube in the lab drained at once and the POKéMON ran off."
		+ ("" if Game.flags.get("got_hideout_eevee", false) else "\nOnly the EEVEE tube stayed sealed...")])
	var erika: = spawn_npc("Erika", "res://assets/sprites/hd2d/NPC_151_Gym_Leader_Erika.png", 
		p.global_position + Vector3(0.0, 0.0, 3.2))
	var spr: = erika.get("sprite") as Sprite3D
	if spr != null:
		spr.modulate.a = 0.0
		create_tween().tween_property(spr, "modulate:a", 1.0, 0.8)
	face_each_other(erika, p)
	await wait(0.9)
	var has_badge: bool = Game.flags.get("rainbow_badge", false)
	var lines: = ["Oh my... So it was you.", "The whole lab went dark and every tube opened. I felt it all the way from the GYM, so I came as quickly as I could.", 
		"You have freed every one of those POKéMON. CELADON owes you far more than a badge."]
	if not Game.flags.get("got_hideout_eevee", false):
		lines.append("Only the EEVEE tube is still sealed... it seems frightened. Please, free it gently.")
	if has_badge:
		lines.append("Thank you, {PLAYER}. Truly.")
	else:
		lines.append_array(["My name is ERIKA. I am the LEADER of CELADON GYM.", 
			"Thank you, {PLAYER}. When you are ready, come to the GYM. I would like to see how you and your POKéMON bloom."])
		Game.flags["erika_invited"] = true
	await say("ERIKA", lines)
	Game.flags["erika_thanked"] = true
	AnalyticsBeats.beat("erika_thanked")
	if spr != null:
		var out: = create_tween()
		out.tween_property(spr, "modulate:a", 0.0, 0.9)
		await out.finished
	if is_instance_valid(erika):
		erika.queue_free()
	end()




func _rh_free_all() -> void :
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/rocket_lab_free.json"))
	var freed: = {}
	for f in (d.get("flags", []) if d is Dictionary else []):
		Game.flags[String(f)] = true
		freed[String(f)] = true
	var sc: = get_tree().current_scene
	if sc == null:
		return
	for n in sc.find_children("*", "Node3D", true, false):
		var hf = n.get("hidden_by_flag")
		if hf is String and freed.has(hf):
			Vfx.shockwave(n.global_position + Vector3(0, 0.9, 0), 1.6, Color(0.7, 0.95, 1.0), 0.3)
			n.queue_free()
	await wait(0.6)





func tower_purified() -> void :
	if running or Game.flags.get("tower_5f_purified", false):
		return
	await begin()


	await Game.heal_with_fade()
	Game.flags["tower_5f_purified"] = true
	await say("", ["Entered the purified and protected\nzone.", 
		"{PLAYER}'s POKéMON were fully\nhealed."])
	end()



func tower_purified_exit() -> void :
	Game.flags["tower_5f_purified"] = false








func tower_possessed_blue() -> void :
	if running or Game.flags.get("tower_6f_done", false):
		return
	await begin()
	var p: = player()
	var spot: = _marker("TowerBlueSpot")
	var ring: = _marker("Tower6FArenaBlue")
	if p == null or spot == null or ring == null:
		push_error("[story] tower_possessed_blue: player, TowerBlueSpot or Tower6FArenaBlue missing")
		end()
		return
	var possessed: bool = not Game.flags.get("tower_6f_blue_done", false)
	_tower_arena_cam(ring)
	var rival: Node = NPC_SCENE.instantiate()
	rival.set_script(load("res://scripts/trainer.gd"))
	rival.trainer_id = "rival_blue_tower"
	rival.sprite_sheet = load("res://assets/sprites/npc_rival.png")
	rival.start_facing = 2
	rival.sight = 0.0
	spot.get_parent().add_child(rival)

	var at: = spot.global_position
	at.x = maxf(p.global_position.x - 4.5, spot.global_position.x - 0.5)
	at.z = clampf(p.global_position.z, spot.global_position.z - 4.5, spot.global_position.z + 4.5)
	rival.global_position = at
	Transitions.reset_interp(rival)
	var spr: = rival.get("sprite") as Sprite3D
	if possessed:
		if spr != null:
			spr.modulate.a = 0.0
		CapeFx.serum_on(rival, POSSESSED_TINT)
		if spr != null:
			var fade: = create_tween()
			fade.tween_property(spr, "modulate:a", 1.0, 1.4)
			await fade.finished
		face_each_other(rival, p)
		await wait(0.6)
		var result: String = await rival._battle_sequence(true)
		if result == "lost":
			running = false
			return
		Game.cutscene = true
		p.controls_enabled = false
		_tower_arena_cam(ring)
		if result != "won":
			await _tower_push_east(p)
			_tower_release_cam(p)
			rival.queue_free()
			end()
			return
		await CapeFx.serum_drain(rival)
		await say("", ["The restless spirit left %s…" % rival_display_name()])
	else:
		face_each_other(rival, p)
	await _tower_marowak_phase(p, rival, ring, possessed)




func _tower_marowak_phase(p: Node3D, rival: Node, ring: Node3D, woke: bool) -> void :
	var rname: = rival_display_name()
	if woke:

		await say(rname, ["...Huh? What... happened?", "My POKéMON... and yours... they're all\nknocked out.", "Hold on. I'll heal them."])
		await Game.heal_with_fade()
		_tower_arena_cam(ring)
	var m = MonScript.create("Marowak", TOWER_GHOST_LEVEL)
	m.moves = TOWER_GHOST_MOVES.duplicate()
	var ghost_at: Vector3 = rival.global_position + Vector3(-2.5, 0, 0)
	ghost_at.x = maxf(ghost_at.x, ring.global_position.x - 5.0)
	var ghost: Creature = Encounters.spawn_mon(m, rival.get_parent(), ghost_at, true, Creature.Behaviour.PASSIVE)
	ghost.remove_from_group("wild")
	ghost.static_uid = "tower_6f_ghost"
	ghost.static_arena_center = ring.global_position
	ghost.static_arena_size = TOWER_GHOST_ARENA
	ghost.mode = Creature.Mode.IDLE
	ghost.peace_timer = 0.0
	ghost.facing = Vector3.RIGHT
	ghost.combat.auto_brain("high")
	var gspr: = ghost.get("sprite") as Sprite3D
	if gspr != null:
		gspr.modulate.a = 0.0
	CapeFx.serum_on(ghost, TOWER_GHOST_TINT)
	Audio.cry("Marowak", ghost_at)
	if gspr != null:
		var rise: = create_tween()
		rise.tween_property(gspr, "modulate:a", 1.0, 1.4)
		await rise.finished
	face_each_other(rival, p)
	await say(rname, ["That thing... it was inside me?!\nGrr... not on my watch!", "Let's take it down together,\n{PLAYER}!"] if woke
		else ["Again?! Let's take it down together,\n{PLAYER}!"])


	var def: Dictionary = Trainers.get_def("rival_blue_tower")
	var party: Array = (def.get("parties", {}) as Dictionary).get(String(Game.flags.get("rival_starter", "")), def.get("party", []))
	var team: Array = []
	for e in party:
		var tm = MonScript.create(String(e[0]), int(e[1]))
		tm.owner = rname
		team.append(tm)
	var first = team.pop_front()
	var partner: Node3D = Encounters.spawn_mon(first, rival.get_parent(), rival.global_position + Vector3(1.2, 0, 0), false)
	Battle.guest_allies = [partner]
	Battle.guest_queue = team
	Battle.guest_trainer = rival
	Battle.max_fighters = 2
	Battle.no_capture = true
	Battle.trainer_callout(rival, "Go, %s!" % String(first.species).to_upper())
	Game.cutscene = false
	Battle.engage(ghost)
	var t0: = Time.get_ticks_msec()
	while not Battle.in_battle and Time.get_ticks_msec() - t0 < 4000:
		await get_tree().process_frame
	if not Battle.in_battle:
		Battle.guest_allies = []
		Battle.guest_queue = []
		Battle.guest_trainer = null
		Battle.max_fighters = 0
		Battle.no_capture = false
		partner.queue_free()
		ghost.queue_free()
		rival.queue_free()
		end()
		return


	while Battle.in_battle and Battle._intro:
		await get_tree().process_frame
	if Battle.in_battle and is_instance_valid(rival):
		rival.global_position = p.global_position + Vector3(0, 0, -1.3)
		Transitions.reset_interp(rival)
		rival.face(Vector3.LEFT)
	var result: String = await Game.battle_ended
	await begin()
	if result == "lost":
		running = false
		return
	_tower_arena_cam(ring)
	if result != "won":
		await _tower_push_east(p)
		_tower_release_cam(p)
		if is_instance_valid(ghost):
			ghost.queue_free()
		rival.queue_free()
		end()
		return
	Audio.cry("Marowak", p.global_position)
	await say("", ["The ghost was the restless spirit\nof CUBONE's mother!", 
		"The mother's spirit was calmed.", "It departed to the afterlife…"])
	await say(rname, ["...Hmph. Don't think I owe you one.", "Smell ya later!"])
	var rspr: = rival.get("sprite") as Sprite3D
	if rspr != null:
		var out: = create_tween()
		out.tween_property(rspr, "modulate:a", 0.0, 0.9)
		await out.finished
	_tower_ghost_win()
	_tower_release_cam(p)
	rival.queue_free()
	end()




func _tower_ghost_win() -> void :
	Game.flags["tower_6f_done"] = true








func tower_koga() -> void :
	if running or Game.flags.get("tower_koga_done", false):
		return
	await begin()
	var p: = player()
	var koga: Node3D = find_npc("KOGA")
	if koga == null:
		for n in get_tree().get_nodes_in_group("npc"):
			if str(n.get("trainer_id")) == "koga_tower" and not n.is_queued_for_deletion():
				koga = n
	if koga == null or p == null:
		Game.flags["tower_koga_done"] = true
		end()
		return
	if str(koga.get("trainer_id")) != "koga_tower":

		var t: Node = NPC_SCENE.instantiate()
		t.set_script(load("res://scripts/trainer.gd"))
		t.trainer_id = "koga_tower"
		t.sprite_sheet = load("res://assets/sprites/npc_koga.png")
		t.start_facing = 0
		t.sight = 0.0
		koga.get_parent().add_child(t)
		t.global_position = koga.global_position
		Transitions.reset_interp(t)
		koga.queue_free()
		koga = t
	face_each_other(koga, p)
	if not Game.flags.get("trainer_koga_tower", false):
		var result: String = await koga._battle_sequence(true)
		if result == "lost":
			running = false
			return
		Game.cutscene = true
		p.controls_enabled = false
		if result != "won":
			end()
			return
	await say("KOGA", _koga_lines("farewell"))

	for i in 4:
		var at: Vector3 = koga.global_position + Vector3(randf_range(-0.45, 0.45), 0.55, 
			randf_range(-0.45, 0.45))
		Vfx.pmd_fx("smoke_black", at, Vector3(0, 0, 1), {"scale": 0.9 + float(i) * 0.15})
	var sprite: = koga.get("sprite") as Sprite3D
	if sprite != null:
		var tw: = create_tween()
		tw.tween_property(sprite, "modulate:a", 0.0, 0.55)
		await tw.finished
	Game.flags["tower_koga_done"] = true
	koga.queue_free()
	end()



func _koga_lines(key: String) -> Array:
	var doc = JSON.parse_string(FileAccess.get_file_as_string("res://data/tower_koga.json"))
	var out: Array = []
	for line in (doc as Dictionary).get(key, []):
		for part in String(line).split("\\p"):
			out.append(part)
	return out




func _tower_arena_cam(ring: Node3D) -> void :
	var rig = Game.get_camera_rig()
	if rig != null and is_instance_valid(ring):
		rig.focus_fixed(ring.global_position, Battle._fit_cam_dist(TOWER_GHOST_ARENA, 2.0))


func _tower_release_cam(p: Node3D) -> void :
	var rig = Game.get_camera_rig()
	if rig != null:
		rig.focus_follow(p)



func _tower_push_east(p: Node3D) -> void :
	var to: Vector3 = p.global_position + Vector3(2.7, 0, 0)
	to.y = Transitions.ground_y(to, p.global_position.y)
	var tw: = create_tween()
	tw.tween_property(p, "global_position", to, 0.5)
	await tw.finished






func tower_fuji_rescue() -> void :
	if running:
		return
	if not Game.flags.get("tower_koga_done", false) and not Game.flags.get("rescued_mr_fuji", false):

		var down: = true
		for id in ["rocket_grunt_tower_1", "rocket_grunt_tower_2", "rocket_grunt_tower_3"]:
			down = down and bool(Game.flags.get("trainer_" + id, false))
		if down:
			await tower_koga()
		return
	await begin()
	Game.flags["hide_tower_fuji"] = true
	Game.flags["hide_pokehouse_fuji"] = false
	Game.flags["rescued_mr_fuji"] = true
	await goto(LAVENDER_INTERIORS, "lv_volunteer_in")
	end()




func _spawn_rival(p: Node3D) -> Node3D:
	var scene: = get_tree().current_scene
	if p == null or scene == null or scene.find_child("RivalBattleSpot", true, false) == null:
		return null
	return spawn_npc(RIVAL, "res://assets/sprites/npc_rival.png", _lab_door_pos())



func _lab_door_pos() -> Vector3:
	var exit_pos: Vector3 = player().global_position + Vector3(0, 0, 4.0)
	for sp in get_tree().get_nodes_in_group("spawn_point"):
		if sp.name == "lab":
			exit_pos = sp.global_position + Vector3(0, 0, 1.2)
	return exit_pos










func _oak_lesson_spot(centre: Vector3) -> Vector3:
	return centre + Vector3(RIVAL_ARENA.x * 0.5 + 0.7, 0, - (RIVAL_ARENA.y * 0.5 + 1.0))





func _oak_lesson_route(oak: Node3D, centre: Vector3) -> Array:
	var top: = _oak_lesson_spot(centre)
	return [Vector3(top.x, oak.global_position.y, oak.global_position.z), top]




func _oak_take_lesson_spot(oak: Node3D, centre: Vector3) -> void :
	await oak.walk_path(_oak_lesson_route(oak, centre))
	oak.face(centre - oak.global_position)



func _rival_enter_path(rival: Node3D, p: Node3D) -> Array:
	var door: = _lab_door_pos()
	return [Vector3(door.x, rival.global_position.y, p.global_position.z), p.global_position + Vector3(-1.2, 0, 0)]




const MIGUEL: = "super_nerd_miguel"










func grove_night() -> void :
	if Game.flags.get("grove_rite_done", false):
		return
	await begin()
	print("[story] grove_night")
	AnalyticsBeats.beat_once("clefairy_grove_found")
	var p: = player()
	_grove_celebrate(true)

	if not Game.flags.get("grove_night_fell", false):
		var clock: = get_node_or_null("/root/Clock")
		if clock != null:
			var day: int = clock.day_index()
			if clock.hour() >= 21:
				day = (day + 1) % 7
			clock.set_time(day, 21, 0)
		if p != null:
			p.show_alert(true)
		await wait(0.6)
		await say("", ["The cave mouth goes dark.", "Moonlight spills through the broken roof,", 
			"and the MOON STONE begins to glow."])
		if p != null:
			p.show_alert(false)
		Game.flags["grove_night_fell"] = true
	if p == null:
		_grove_celebrate(false)
		end()
		return



	var room: = p.get_parent().get_node_or_null("MtMoonGrove")
	var host: Node = room if room != null else p.get_parent()
	var base: Vector3 = room.global_position if room != null else Vector3.ZERO

	var stone_node: Node3D = null
	if room != null:
		stone_node = room.find_child("GroveMoonStone", true, false) as Node3D
	var stone: Vector3 = stone_node.global_position if stone_node != null else base
	var fairy: Creature = Encounters.spawn_creature(
		{"species": "Clefairy", "level": 20, "behaviour": "passive"}, host, _spawn_at("mm_grove_in"))
	fairy.mode = Creature.Mode.IDLE


	var cam: = Game.get_camera_rig()
	if cam:
		cam.focus_fixed(stone + Vector3(0, 0, 3.0), 15.0)
	await wait(0.4)



	await _grove_walk_pair(p, fairy, [stone + Vector3(0, 0, 2.6)])
	await wait(0.2)
	fairy.facing = Vector3(0, 0, -1)
	fairy._animate(0.0, false)
	await say("", ["A CLEFAIRY steps into the moonlight."])
	var evo = Evolution.begin(self, fairy, "Clefable", false)
	await evo.finished
	fairy.static_uid = "mtmoon_clefable"
	Game.flags["grove_rite_done"] = true
	await say("", ["The MOON STONE's light fills the grove.", "CLEFAIRY evolved into CLEFABLE!"])
	_grove_celebrate(false)
	end()



func _grove_celebrate(on: bool) -> void :
	var p: = player()
	var room: = p.get_parent().get_node_or_null("MtMoonGrove") if p != null else null
	if room == null:
		return
	for m in room.find_children("GroveClefairy*", "", true, false):
		m.celebrate(on)






const GROVE_GAP: = 5.0

func _grove_walk_pair(p: Node3D, fairy: Creature, points: Array, gap: = GROVE_GAP) -> void :
	for wp in points:
		var target: = Vector3(wp.x, fairy.global_position.y, wp.z)
		while is_instance_valid(fairy):
			var to: = target - fairy.global_position
			to.y = 0.0
			if to.length() <= 0.15:
				break
			var delta: = get_physics_process_delta_time()
			var dir: = to.normalized()
			fairy.facing = dir
			fairy.global_position += dir * minf(fairy.move_speed * delta, to.length())
			fairy._animate(delta, true)
			_grove_trail(p, fairy, gap)
			await get_tree().physics_frame

	while is_instance_valid(p) and is_instance_valid(fairy):
		if _grove_trail(p, fairy, gap) <= 0.12:
			break
		await get_tree().physics_frame
	if is_instance_valid(p):
		p.script_move = Vector2.ZERO
		p.script_speed = 0.0





func _grove_trail(p: Node3D, leader: Node3D, gap: float) -> float:
	var to: = leader.global_position - p.global_position
	to.y = 0.0
	var dist: = to.length()
	p.script_move = Vector2.ZERO
	if dist > gap + 0.05:
		var dir: = to / dist
		p.script_move = Vector2(dir.x, dir.z)
		p.script_speed = leader.move_speed
	return dist - gap



func _spawn_at(name: String) -> Vector3:
	for sp in get_tree().get_nodes_in_group("spawn_point"):
		if sp.name == name:
			return sp.global_position
	return Vector3.ZERO





const MT_MOON: = "res://scenes/interiors/mt_moon_interiors.tscn"
const PROTON: = "rocket_proton"
const PropModel: = preload("res://scripts/interiors/prop_model.gd")


const MT_MM_HOOK_PATH: = [Vector2(-4.05, 7.65), Vector2(2.25, 7.65), Vector2(2.25, -3.15), 
	Vector2(10.35, -3.15), Vector2(10.35, -9.45), Vector2(-4.05, -9.45), Vector2(-4.05, -4.95)]





const MT_MM_GUIDE_PATH: = [Vector2(-13.05, -13.95), Vector2(-9.45, -13.95), Vector2(-9.45, -14.85)]
const MT_MM_FOLLOW_PATH: = [Vector2(-9.45, -9.45), Vector2(-9.45, -13.05), Vector2(-9.45, -14.85)]

var _mt_guide: Creature = null
const GROVE_RUN_SPEED: = 4.0
const ClefairyGuideScript: = preload("res://scripts/story/clefairy_guide.gd")





func _mt_room() -> Node3D:
	var p: = player()
	if p == null:
		return null
	var shell: = p.get_parent()
	if shell != null and shell.has_method("room_at"):
		var nm: = String(shell.room_at(p.global_position))
		if nm != "":
			var at: = shell.get_node_or_null(nm)
			if at is Node3D:
				return at
	for n in shell.get_children():
		if n is Node3D and String(n.name).begins_with("MtMoon"):
			return n
	return null



func _scene_node(n: String) -> Node3D:
	var sc: = get_tree().current_scene
	return sc.find_child(n, true, false) as Node3D if sc else null






func _trail_back(trail: Array[Vector3], back: float) -> Vector3:
	var left: = back
	for i in range(trail.size() - 1, 0, -1):
		var seg: = trail[i].distance_to(trail[i - 1])
		if seg >= left:
			var at: = trail[i].lerp(trail[i - 1], left / maxf(seg, 0.0001))
			trail.assign(trail.slice(i - 1))
			return at
		left -= seg
	return trail[0]



func _mt_pet_step(trail: Array[Vector3], lead: Node3D, pet: Node3D, gap: float, dt: float, fallback: Vector3) -> void :
	if trail[-1].distance_to(lead.global_position) > 0.05:
		trail.append(lead.global_position)
	var want: = _trail_back(trail, gap)
	var pto: = want - pet.global_position
	pto.y = 0.0
	pet.facing = pto.normalized() if pto.length() > 0.02 else fallback
	pet.global_position = Vector3(want.x, lead.global_position.y, want.z)
	Transitions.reset_interp(pet)
	pet._animate(dt, true)


func _mt_escort(lead: Node3D, pet: Node3D, room: Node3D, points: Array, speed: = 4.0, gap: = 1.0) -> void :
	var base: = room.global_position
	var trail: Array[Vector3] = [lead.global_position]
	if is_instance_valid(pet):
		pet.set_physics_process(false)
		trail.push_front(pet.global_position)
	for off in points:
		if not is_instance_valid(lead):
			break
		var target: = Vector3(base.x + off.x, lead.global_position.y, base.z + off.y)
		while is_instance_valid(lead):
			var to: = target - lead.global_position
			to.y = 0.0
			if to.length() <= 0.15:
				break
			var dt: = get_physics_process_delta_time()
			var dir: = to.normalized()
			var move: = minf(speed * dt, to.length())
			lead.global_position += dir * move
			if lead.has_method("face"):
				lead.face(dir)
			if is_instance_valid(pet):
				_mt_pet_step(trail, lead, pet, gap, dt, dir)
			await get_tree().physics_frame
	if is_instance_valid(pet):
		pet._animate(0.0, false)





const MT_THIEF_PATH: = [Vector2(1.35, -3.15), Vector2(10.35, -3.15), Vector2(10.35, -9.45), 
	Vector2(-4.05, -9.45), Vector2(-4.05, -4.95)]
const MT_THIEF_SPEED: = 3.2


func mt_moon_thief() -> void :
	if Game.flags.get("mtmoon_thief_seen", false):
		return
	await begin()
	var p: = player()
	var room: = _mt_room()
	if p == null or room == null:
		push_error("[story] mt_moon_thief: player or room missing in %s" % s_scene())
		end()
		return
	print("[story] mt_moon_thief")
	var green: = Game.state.is_green()
	var base: = room.global_position
	var at: = Vector3(base.x + 1.35, p.global_position.y, base.z - 1.8)
	var thief: = spawn_npc("Red" if green else "Green", 
		"res://assets/sprites/%s.png" % ("trainer" if green else "trainer_green"), at)
	thief.script_speed = MT_THIEF_SPEED
	thief.face(Vector3(0, 0, -1))
	var sp: = String(Game.flags.get("stolen_starter", "Bulbasaur"))
	var pet: Creature = Encounters.spawn_creature({"species": sp, "level": 8, "behaviour": "passive"}, room, 
		at + Vector3(0, 0, 1.0))
	pet.mode = Creature.Mode.IDLE
	pet.set_physics_process(false)
	pet._animate(0.0, false)
	p.face_toward(thief.global_position)
	p.show_alert(true)
	await wait(0.9)
	p.show_alert(false)
	Game.flags["mtmoon_thief_seen"] = true
	AnalyticsBeats.beat("mtmoon_thief_seen")
	_mt_thief_walk(thief, pet, room, MT_THIEF_PATH)
	await wait(1.5)
	end()




func _mt_thief_walk(thief: Node3D, pet: Node3D, room: Node3D, points: Array) -> void :
	var base: = room.global_position
	var trail: Array[Vector3] = [pet.global_position, thief.global_position]
	var seen_on_screen: = false
	for off in points:
		if is_instance_valid(thief) and seen_on_screen and not _mt_on_screen(thief):
			break
		var target: = Vector3(base.x + off.x, thief.global_position.y, base.z + off.y)
		thief.walk_to(target, 12.0)
		while is_instance_valid(thief) and is_instance_valid(pet) and thief.get("_walk_target") != null\
		and (_mt_on_screen(thief) or not seen_on_screen):
			seen_on_screen = seen_on_screen or _mt_on_screen(thief)
			_mt_pet_step(trail, thief, pet, 1.1, get_physics_process_delta_time(), Vector3(0, 0, -1))
			await get_tree().physics_frame
	if is_instance_valid(thief):
		thief.queue_free()
	if is_instance_valid(pet):
		pet.queue_free()




func mt_moon_hook() -> void :
	if Game.flags.get("mtmoon_rocket_hook", false):
		return
	await begin()
	var p: = player()
	var room: = _mt_room()
	if p == null or room == null:
		push_error("[story] mt_moon_hook: player or room missing in %s" % s_scene())
		end()
		return
	print("[story] mt_moon_hook")
	var grunt: = spawn_npc("Rocket Grunt", "res://assets/sprites/npc_rocket_m.png", 
		p.global_position + Vector3(0, 0, -4.0))
	var pet: Creature = Encounters.spawn_creature(
		{"species": "Clefairy", "level": 12, "behaviour": "passive"}, room, 
		p.global_position + Vector3(0, 0, -2.6))
	pet.mode = Creature.Mode.IDLE
	pet.facing = Vector3(0, 0, -1)
	pet._animate(0.0, false)
	await wait(0.25)
	await say("TEAM ROCKET", ["Outta my way, kid!", "This pink thing's worth\na fortune!"])
	_mt_hook_run(grunt, pet, room)
	var left: = 12.0
	while is_instance_valid(grunt) and _mt_on_screen(grunt) and left > 0.0:
		left -= get_process_delta_time()
		await get_tree().process_frame
	if is_instance_valid(grunt):
		grunt.queue_free()
	if is_instance_valid(pet):
		pet.queue_free()
	Game.flags["mtmoon_rocket_hook"] = true
	AnalyticsBeats.beat("mtmoon_rocket_hook")
	end()


func _mt_hook_run(grunt: Node3D, pet: Node3D, room: Node3D) -> void :
	await _mt_escort(grunt, pet, room, MT_MM_HOOK_PATH)
	if is_instance_valid(grunt):
		grunt.queue_free()
	if is_instance_valid(pet):
		pet.queue_free()



func _mt_on_screen(n: Node3D) -> bool:
	var cam: = get_viewport().get_camera_3d()
	return cam == null or cam.is_position_in_frustum(n.global_position + Vector3(0, 0.8, 0))




func mt_moon_shakedown() -> void :
	if Game.flags.get("mtmoon_rocket_shakedown", false):
		return
	await begin()
	var p: = player()
	var m: = _scene_node("NPC_RocketShakedownM")
	var f: = _scene_node("NPC_RocketShakedownF")
	if p == null or m == null or f == null:
		push_error("[story] mt_moon_shakedown: player or grunts missing in %s" % s_scene())
		end()
		return
	print("[story] mt_moon_shakedown")
	face_each_other(m, p)
	f.face(p.global_position - f.global_position)

	await say("TEAM ROCKET", ["Well, well. A kid with POKéMON,\nsniffing around our garden.", 
		"Lucky for you, we've got bigger\nfish to fry today.", 
		"The boss is digging below.\nGo bother him, if you dare.", 
		"He'll deal with you — he likes it\nwhen they cry."])

	var ladder: = Vector3(p.global_position.x, p.global_position.y, p.global_position.z)
	var room: = _mt_room()
	if room != null:
		ladder = room.global_position + Vector3(-1.35, 0.0, -1.35)
	m.walk_to(ladder)
	f.walk_to(ladder)
	await wait(1.0)
	if is_instance_valid(m):
		m.queue_free()
	if is_instance_valid(f):
		f.queue_free()
	Game.flags["mtmoon_rocket_shakedown"] = true
	AnalyticsBeats.beat("mtmoon_rocket_shakedown")
	end()




func mt_moon_rescue() -> void :
	if Game.flags.get("FLAG_MTMOON_ROCKET_BEATEN", false):
		return
	await begin()
	var p: = player()
	var proton: = _scene_node("Trainer_Proton")
	var miguel: = _scene_node("NPC_MiguelCaged")
	if p == null or proton == null or miguel == null:
		push_error("[story] mt_moon_rescue: player, Proton or Miguel missing in %s" % s_scene())
		end()
		return
	var miguel_home: = miguel.global_position
	print("[story] mt_moon_rescue")
	var name: = Trainers.display_name(PROTON)
	var def: = Trainers.get_def(PROTON)
	face_each_other(proton, p)
	await say(name, def.get("intro", []))
	Game.state.reward_override = int(def.get("reward", -1))
	if debug_autoplay:
		Battle.autopilot = true
	var opts: Dictionary = proton._battle_opts(p)
	var result: String = await Battle.start_trainer_battle(proton, name, proton._mons(), opts)
	Game.state.reward_override = -1
	if not debug_autoplay:
		Battle.autopilot = false
	if result == "lost":
		running = false
		return
	if result != "won":
		end()
		return
	Game.flags["trainer_%s" % PROTON] = true
	await say(name, def.get("defeat", []))
	await say(name, ["CERULEAN, then. I've got business\nthere.", "Don't follow me, kid. You won't\nlike what you find."])

	await proton.walk_to(proton.global_position + Vector3(-7.2, 0, 0.0))
	if is_instance_valid(proton):
		proton.queue_free()
	Game.flags["FLAG_HIDE_MISC_KANTO_ROCKETS"] = true

	for g in ["Trainer_Grunt1", "Trainer_Grunt2", "Trainer_Grunt3", "Trainer_Grunt4"]:
		var grunt: = _scene_node(g)
		if grunt != null:
			grunt.queue_free()
	_swap_cages()
	await _free_captives()







	if is_instance_valid(miguel):
		miguel.global_position = miguel_home + Vector3(0, 0, 0.9)
		Transitions.reset_interp(miguel)
		miguel.face(Vector3(0, 0, 1))
		await miguel.walk_to(miguel.global_position + Vector3(-2.7, 0, 0))
		var gap: = miguel.global_position
		var side: = -0.9
		var marker: = _scene_node("BossArenaCenter")
		if marker is Node3D and p.global_position.x <= (marker as Node3D).global_position.x:
			side = 0.9
		await miguel.walk_path([
			Vector3(gap.x, gap.y, gap.z + 3.6), 
			p.global_position + Vector3(side, 0, 0.9), 
		])
		face_each_other(miguel, p)
	_arm_cages()
	var mname: = Trainers.display_name(MIGUEL)
	await say(mname, ["You saved me! Thank you!", "We'll each take a fossil!", "No being greedy!"])

	var took: = ""
	while took == "":
		took = await ask_choice(mname, "Which fossil will you take?", 
			[{"id": "dome", "label": "DOME FOSSIL", "texture": "res://assets/sprites/prop_fossil_dome.png"}, 
			{"id": "helix", "label": "HELIX FOSSIL", "texture": "res://assets/sprites/prop_fossil_helix.png"}])
	var upper: = took.to_upper()
	Game.add_item(String(took) + "_fossil", 1)
	Audio.jingle("music/key_item")
	await say("", ["Obtained the %s FOSSIL!" % upper])
	Game.flags["FLAG_GOT_%s_FOSSIL" % upper] = true
	Game.flags["FLAG_GOT_FOSSIL_FROM_MT_MOON"] = true
	AnalyticsBeats.beat("fossil_taken", {"fossil": String(took)})
	await say(mname, ["All right.", "Then this fossil is mine!"])
	await say(mname, ["Far away, on CINNABAR ISLAND,", "there's a POKéMON LAB.", 
		"They do research on regenerating\nfossils."])
	Game.flags["FLAG_MTMOON_ROCKET_BEATEN"] = true
	AnalyticsBeats.beat("mtmoon_rocket_beaten")
	await _mt_follow_to_grove()
	end()
	if Game.flags.get("mm06_guide_done", false):
		Transitions.go_to("res://scenes/interiors/mt_moon_interiors.tscn", "mm_grove_in")





func _mt_follow_to_grove() -> void :
	var p: = player()
	var room: = _mt_room()
	if p == null or room == null or _mt_guide == null or not is_instance_valid(_mt_guide):
		return
	var fairy: = _mt_guide
	fairy.facing = (p.global_position - fairy.global_position).normalized()
	fairy._animate(0.0, false)
	await say("", ["CLEFAIRY wants you to follow it!"])
	var base: = room.global_position
	var pts: Array = []
	for off in MT_MM_FOLLOW_PATH:
		pts.append(Vector3(base.x + off.x, fairy.global_position.y, base.z + off.y))
	await _grove_walk_pair(p, fairy, pts, 1.6)
	fairy.queue_free()
	_mt_guide = null
	Game.flags["mm06_guide_done"] = true




func _swap_cages() -> void :
	var room: = _mt_room()
	if room == null:
		return

	for i in 4:
		var w: = _scene_node("CageTallWall%d" % (i + 1))
		if w != null:
			w.queue_free()
	for spec in [["CageTallClosed", "CageTallOpen", "hgss/mt_moon/cage_tall_open"], 
			["CageWideClosed", "CageWideOpen", "hgss/mt_moon/cage_wide_open"]]:
		var old: = _scene_node(spec[0])
		if old == null:
			continue
		var at: = old.global_position
		old.queue_free()
		var node: = Node3D.new()
		node.name = spec[1]
		node.set_script(PropModel)
		node.base = "res://assets/models/"
		node.model = spec[2]
		node.model_scale = 1.0
		node.collide = false
		node.position = room.to_local(at)
		room.add_child(node)




func _arm_cages() -> void :
	for n in ["CageTallOpen", "CageWideOpen"]:
		var cage: = _scene_node(n)
		if cage != null:
			cage.set("collide", true)





func _free_captives() -> void :
	var room: = _mt_room()
	var runners: = []
	var guide_pet: Creature = null
	for i in 3:
		var n: = _scene_node("CagedClefairy%d" % i)
		if n == null:
			continue
		var pet = n.get("_pet")
		if pet == null or not is_instance_valid(pet) or room == null:
			n.queue_free()
			continue
		if guide_pet == null:

			guide_pet = pet
			pet.get_parent().remove_child(pet)
			room.add_child(pet)
			n.queue_free()
			_mt_guide = pet
		else:
			runners.append({"node": n, "pet": pet})


	var p: = player()
	var floor_y: float = p.global_position.y if p != null else 0.0
	for pet in [guide_pet] + runners.map( func(r): return r["pet"]):
		if pet != null and is_instance_valid(pet):
			pet.global_position.y = floor_y
			Transitions.reset_interp(pet)
	if not runners.is_empty():
		var pets: = []
		for r in runners:
			pets.append(r["pet"])
		await _mt_run_to_grove(pets, room)
	for r in runners:
		if is_instance_valid(r["pet"]):
			r["pet"].queue_free()
		if is_instance_valid(r["node"]):
			r["node"].queue_free()
	if guide_pet == null or not is_instance_valid(guide_pet):
		return


	if p != null:
		var base: = room.global_position
		var pts: Array = []
		for off in MT_MM_CAGE_TO_DIG:
			pts.append(Vector3(base.x + off.x, floor_y, base.z + off.y))
		pts.append(_mt_free_beside(p, floor_y))
		await _mt_pet_walk(guide_pet, pts)
		guide_pet.facing = (p.global_position - guide_pet.global_position).normalized()
		guide_pet._animate(0.0, false)






const MT_MM_CAGE_TO_DIG: = [Vector2(-13.05, -13.05), Vector2(-9.45, -13.05), Vector2(-9.45, -10.35)]




func _mt_free_beside(p: Node3D, floor_y: float) -> Vector3:
	var space: = p.get_world_3d().direct_space_state
	var shape: = SphereShape3D.new()
	shape.radius = 0.35
	var q: = PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 1
	q.exclude = [p.get_rid()]
	for off in [Vector3(-1.1, 0, 1.1), Vector3(1.1, 0, 1.1), Vector3(0, 0, 1.3), Vector3(1.3, 0, 0), 
			Vector3(-1.3, 0, 0), Vector3(1.1, 0, -1.1), Vector3(-1.1, 0, -1.1), Vector3(0, 0, -1.3)]:
		var at: = Vector3(p.global_position.x + off.x, floor_y, p.global_position.z + off.z)
		q.transform = Transform3D(Basis(), at + Vector3(0, 0.6, 0))
		if space.intersect_shape(q, 1).is_empty():
			return at
	return Vector3(p.global_position.x, floor_y, p.global_position.z + 1.1)




func _mt_pet_walk(pet: Creature, points: Array) -> void :
	for wp in points:
		while is_instance_valid(pet):
			var to: Vector3 = wp - pet.global_position
			to.y = 0.0
			if to.length() <= 0.12:
				break
			var dt: = get_physics_process_delta_time()
			var dir: = to.normalized()
			pet.facing = dir
			pet.global_position += dir * minf(pet.move_speed * dt, to.length())
			pet._animate(dt, true)
			await get_tree().physics_frame
	if is_instance_valid(pet):
		pet._animate(0.0, false)




func _mt_run_to_grove(pets: Array, room: Node3D) -> void :
	var base: = room.global_position
	for off in MT_MM_GUIDE_PATH:
		while true:
			var dt: = get_physics_process_delta_time()
			var arrived: = 0
			for pet in pets:
				if not is_instance_valid(pet):
					arrived += 1
					continue
				var target: Vector3 = Vector3(base.x + off.x, pet.global_position.y, base.z + off.y)
				var to: Vector3 = target - pet.global_position
				to.y = 0.0
				if to.length() <= 0.15:
					arrived += 1
					continue
				var dir: Vector3 = to.normalized()
				pet.global_position += dir * minf(GROVE_RUN_SPEED * dt, to.length())
				pet.facing = dir
				pet._animate(dt, true)
			if arrived >= pets.size():
				break
			await get_tree().physics_frame
	for pet in pets:
		if is_instance_valid(pet):
			pet._animate(0.0, false)










func _cape_gyarados_body() -> Node3D:
	for w in get_tree().get_nodes_in_group("wild"):
		if String(w.get("static_uid")) == CapeEvent.STATIC_UID and not w.is_queued_for_deletion():
			return w
	return null




const CAPE_FOCUS: = Vector3(628.0, 1.2, -529.0)
const CAPE_CAM_DIST: = 15.5
const CAPE_PLAYER: = Vector3(622.6, 0.0, -530.0)
const CAPE_MUSIC: = "music/rocket_hideout"
const CAPE_MUSIC_KEY: = "cape"

const CAPE_MISTY_RESERVE: = [["Staryu", 18], ["Goldeen", 19]]



func _cape_place_player() -> void :
	var p: = player()
	if p == null:
		return
	if p.has_method("walk_to"):
		await p.walk_to(Vector3(CAPE_PLAYER.x, p.global_position.y, CAPE_PLAYER.z), 6.0)
	if p.has_method("face_toward"):
		p.face_toward(CAPE_FOCUS)




func cape_gyarados() -> void :
	if running or CapeEvent.is_done(Game.flags):
		return
	var misty: = find_npc("Misty")
	var bill: = find_npc("Bill")
	if misty == null or bill == null:
		push_error("[story] cape_gyarados: MISTY or BILL is missing from the cape")
		return
	await begin()
	var gy: = _cape_gyarados_body()
	if Game.flags.get("static_" + CapeEvent.STATIC_UID, false) or gy == null:

		await _cape_ending(misty, bill, null)
		return


	Audio.push_music(CAPE_MUSIC_KEY, CAPE_MUSIC, 1.0)
	await _cape_place_player()
	if not Game.flags.get(CapeEvent.FLAG_SEEN, false):
		Game.flags[CapeEvent.FLAG_SEEN] = true
		await _cape_intro(misty, bill, gy)

	Game.cutscene = false
	var party_before: int = Game.party.size()


	var starmie: Node3D = CapeFx.spawn_starmie(misty)
	starmie.set_meta("tactic_unit", "cape/Misty")
	Battle.guest_allies = [starmie]

	var team: Array = []
	for e in CAPE_MISTY_RESERVE:
		var tm = MonScript.create(String(e[0]), int(e[1]))
		tm.owner = "Misty"
		tm.set_meta("tactic_unit", "cape/Misty")
		team.append(tm)
	Battle.guest_queue = team
	Battle.guest_trainer = misty
	Battle.max_fighters = 2
	Battle.wild_music = CAPE_MUSIC
	Battle.trainer_callout(misty, "Go, STARMIE!")


	gy.set_meta("capture_blocked", true)
	gy.set_meta("capture_block_msg", "MISTY: Don't! Leave it to me -\njust calm it down!")
	gy.set_meta("persist_fainted", true)
	Battle.engage(gy)
	var t0: = Time.get_ticks_msec()
	while not Battle.in_battle and Time.get_ticks_msec() - t0 < 4000:
		await get_tree().process_frame
	if not Battle.in_battle:
		Battle.guest_allies = []
		Battle.guest_queue = []
		Battle.guest_trainer = null
		Battle.max_fighters = 0
		Battle.wild_music = ""
		Audio.pop_music(CAPE_MUSIC_KEY)
		if is_instance_valid(starmie):
			starmie.queue_free()
		end()
		return
	var result: String = await Game.battle_ended
	Battle.wild_music = ""
	var ending: = CapeEvent.outcome(result)
	if ending != "retry":


		Game.flags[CapeEvent.FLAG_RESULT] = result
		Game.flags[CapeEvent.FLAG_PARTY_BEFORE] = party_before
	await begin()
	if ending == "retry":
		Audio.pop_music(CAPE_MUSIC_KEY)
		end()
		return

	await _cape_ending(misty, bill, gy if is_instance_valid(gy) else null)



func _cape_intro(misty: Node3D, bill: Node3D, gy: Node3D) -> void :
	var lady: = Game.state.player_gender == "green"
	var rig = Game.get_camera_rig()
	if rig:
		rig.focus_fixed(CAPE_FOCUS, CAPE_CAM_DIST)
	var starmie: Node3D = CapeFx.spawn_starmie(misty, Vector3(5.0, 0, 3.0))
	await CapeFx.eruption(gy)
	await say("Misty", ["Stay back! That GYARADOS has gone\ncompletely berserk!"])
	await CapeFx.tide_slam(gy, starmie)
	await CapeFx.hyper_beam(gy, starmie)
	if is_instance_valid(starmie):
		starmie.queue_free()
	await say("Misty", ["My STARMIE can't take it alone…\nBut together, we might beat this thing!"])
	face_each_other(bill, player())
	await say("Bill", ["BILL: Hey, you! You're a trainer, right?", 
		"That GYARADOS was a calm one, until\nTEAM ROCKET got its hands on it.", 
		"They ran experiments on it, and it\nlost its mind!", 
		"MISTY came running to calm it down,\nbut it's too strong for her."])
	face_each_other(misty, player())
	await say("Misty", ["Please%s! Fight with us! STARMIE and I\nwill back you up!" % (", miss" if lady else "")])




func _cape_ending(misty: Node3D, bill: Node3D, gy: Node3D) -> void :
	var result: = String(Game.flags.get(CapeEvent.FLAG_RESULT, "won"))
	var rig = Game.get_camera_rig()
	if rig:
		rig.focus_fixed(CAPE_FOCUS, CAPE_CAM_DIST)
	if not Game.flags.get(CapeEvent.FLAG_ASKED, false):
		if CapeEvent.outcome(result) == "player_caught":
			if await ask("Misty", "That's… that's a GYARADOS you caught!\nCould you let me have it? I'll nurse it\nback to health."):
				_cape_hand_over()
				await say("Misty", ["Thank you! I'll take good care of it.\nIt's not ready to battle yet."])
			else:
				Game.flags["cape_gyarados_kept"] = true
				await say("Misty", ["…You're right. It's yours.\nPlease be gentle with it."])
		else:
			if gy == null:
				gy = _cape_gyarados_body()
			if is_instance_valid(gy):

				await CapeFx.serum_drain(gy)
			await say("Misty", ["It's calmed down… I'll take it."])
			if is_instance_valid(gy):
				await CapeFx.misty_catch(misty, gy)
			await say("Misty", ["It's safe now. It's not ready to\nbattle yet, though."])
		Game.flags[CapeEvent.FLAG_ASKED] = true
	if not Game.flags.get(CapeEvent.FLAG_TICKET, false):
		face_each_other(bill, player())
		await say("Bill", ["BILL: Thanks%s! That's a weight off." % (", lady" if Game.state.player_gender == "green" else ", bud"), 
			"I've got to thank you…\nOh, here, maybe this'll do."])

		Game.flags[CapeEvent.FLAG_TICKET] = true
		await receive_item("ss_ticket", 1, "S.S. Ticket", "Bill")
		await say("Bill", ["That cruise ship S.S. ANNE is in\nVERMILION CITY.", 
			"I hear there are lots of TRAINERS\non board, too.", 
			"They invited me to their party, but\nI can't stand fancy do's.", 
			"Why don't you go instead of me?\nGo on and have a good time."])
	Game.flags[CapeEvent.FLAG_DONE] = true
	AnalyticsBeats.beat("cape_gyarados_done", {"result": result})
	await say("Misty", ["I'm going back to the GYM.\nCome and challenge me!"])
	await _cape_leave(misty, bill)
	Audio.pop_music(CAPE_MUSIC_KEY, 2.0)
	end()



func _cape_hand_over() -> void :
	var where: Dictionary = CapeEvent.newest_caught(int(Game.flags.get(CapeEvent.FLAG_PARTY_BEFORE, 0)), 
		Game.party, Game.state.box)
	var i: = int(where.index)
	if where.from == "party":
		if i >= 0 and i < Game.party.size() and String(Game.party[i].species) == "Gyarados":
			Game.state.remove_from_party(i)
			Game.party_changed.emit()
	elif i >= 0 and i < Game.state.box.size() and String(Game.state.box[i].species) == "Gyarados":
		Game.state.box.remove_at(i)



func _cape_leave(misty: Node3D, bill: Node3D) -> void :
	if is_instance_valid(misty):
		misty.walk_to(Vector3(612.0, misty.global_position.y, -532.0), 10.0)
	if is_instance_valid(bill):
		await bill.walk_to(Vector3(606.0, bill.global_position.y, -537.0), 10.0)
		bill.queue_free()
	await wait(0.5)
	if is_instance_valid(misty):
		misty.queue_free()





func fuji_flute_gift() -> void :
	if running or not Game.flags.get("rescued_mr_fuji", false):
		return
	if Game.flags.get("got_poke_flute", false):
		return
	await begin()
	Game.flags["got_poke_flute"] = true
	Game.add_item("poke_flute", 1)
	Audio.jingle(receive_jingle("poke_flute"))

	await say("", ["{PLAYER} received a POKé FLUTE\nfrom MR. FUJI."])
	await say("", ["Upon hearing the POKé FLUTE,\nsleeping POKéMON will spring awake.", 
		"Try using it on POKéMON that are\nsleeping obstacles."])
	end()





const THIRSTY_DRINKS: = [
	["fresh_water", "tm16", "FRESH WATER", ["TM16 contains LIGHT SCREEN.", 
		"It's a move that weakens the power\nof special attacks by your foe."]], 
	["soda_pop", "tm20", "SODA POP", ["TM20 contains SAFEGUARD.", 
		"It's a move that prevents status\nproblems among your POKéMON."]], 
	["lemonade", "tm33", "LEMONADE", ["TM33 contains REFLECT.", 
		"It's a move that weakens the power\nof physical attacks by your foe."]], 
]







func mansion_tea() -> void :
	if running or Game.flags.get("got_tea", false):
		return
	await begin()
	Game.flags["got_tea"] = true
	await say("", ["Nothing beats thirst like some hot\nTEA.", "It really is the best."])
	end()





func mr_psychic_tm29() -> void :
	if running or Game.flags.get("got_tm29", false):
		return
	await begin()
	Game.flags["got_tm29"] = true
	Game.add_item("tm29", 1)
	Audio.jingle(receive_jingle("tm29"))
	await say("", ["{PLAYER} received TM29\nfrom MR. PSYCHIC."])
	await say("", ["You already know, don't you?\nTM29 is PSYCHIC.", 
		"It's an attack that may also lower\nthe target's special stats."])
	end()




func safari_entry() -> void :
	if running:
		return
	await begin()
	var att: = "ATTENDANT"
	if SafariGame.active():
		await _safari_leave_prompt(att)
		end()
		return
	if not await ask(att, "For just ₽%d, you can play the SAFARI GAME.\nYou can roam the wide-open safari and catch what you like.\nWould you like to play?" % SafariGame.FEE):
		await say(att, ["Okay.\nPlease come again!"])
		end()
		return
	if Game.state.money < SafariGame.FEE:
		await say(att, ["Oops!\nNot enough money!"])
		end()
		return
	Game.state.money -= SafariGame.FEE
	await say(att, ["That'll be ₽%d, please!\nWe only use a special kind of POKé BALLS here." % SafariGame.FEE])
	SafariGame.start()
	Audio.jingle(receive_jingle("safari_ball"))
	await say("", ["{PLAYER} received %d SAFARI BALLS\nfrom the attendant." % SafariGame.BALLS])
	await say(att, ["We'll call you on the PA when you run out of time or SAFARI BALLS.", "Well, I'll wish you the best of luck!"])

	Audio.play("sfx/world/door")
	await Transitions.go_to(SafariGame.ZONE_SCENE, "sz_gate", true)
	end()



func safari_return() -> void :
	if running or not SafariGame.active():
		return
	await begin()
	Game.flags["safari_in_zone"] = false
	await _safari_leave_prompt("ATTENDANT")
	end()


func _safari_leave_prompt(att: String) -> void :
	if await ask(att, "Are you going to leave the SAFARI ZONE early?"):
		SafariGame.clear()
		await say(att, ["Please return any SAFARI BALLS you may have left.", "Did you catch your fair share?\nCome again!"])
	else:
		await say(att, ["Good luck!"])




func secret_house_prize() -> void :
	if running or Game.flags.get("got_secret_house_prize", false):
		return
	await begin()
	await say("", ["ATTENDANT: Ah! Finally!\nYou're the first person to reach the SECRET HOUSE!", 
		"Although I made a campaign for our grand opening, I was getting worried that no one would win our campaign prize.", 
		"Congratulations!\nYou have won!"])
	Game.flags["got_secret_house_prize"] = true
	Game.add_item("rare_candy", 1)
	Audio.jingle(receive_jingle("rare_candy"))
	await say("", ["{PLAYER} received a RARE CANDY\nfrom the attendant!"])
	await say("", ["ATTENDANT: A RARE CANDY raises a POKéMON's level by one.\nYou're super lucky for winning this fabulous prize!"])
	end()




func warden_nugget() -> void :
	if running or Game.flags.get("got_warden_nugget", false):
		return
	await begin()
	Game.flags["got_warden_nugget"] = true
	Game.add_item("nugget", 1)
	Audio.jingle(receive_jingle("nugget"))
	await say("", ["{PLAYER} received a NUGGET\nfrom the WARDEN."])
	await say("", ["WARDEN: Ha lof ha feef ee hafahi ho!\nHeff hee fwee!"])
	end()


func dept_thirsty_girl() -> void :
	if running:
		return
	var have: Array = []
	for d in THIRSTY_DRINKS:
		if Game.item_count(d[0]) > 0:
			have.append(d)
	if have.is_empty():
		return
	await begin()
	if not await ask("", "Give her a drink?"):
		end()
		return
	var items: Array = []
	for d in have:
		items.append({"id": d[0], "label": d[2]})
	items.append({"id": "cancel", "label": "CANCEL"})
	var pick: String = await ask_choice("", "Give her which drink?", items)
	for d in have:
		if d[0] != pick:
			continue
		var flag: = "got_%s_from_thirsty_girl" % d[1]
		if Game.flags.get(flag, false):
			await say("Little Girl", ["No, thank you!\nI'm not thirsty after all!"])
			break
		await say("Little Girl", ["Yay!", "%s!" % d[2], "Thank you!\nYou can have this from me!"])
		Game.flags[flag] = true
		Game.remove_item(d[0])
		await receive_item(d[1], 1, preload("res://scripts/items.gd").item_name(d[1]), "the little girl")
		await say("Little Girl", d[3])
		break
	end()






func cerulean_police() -> void :
	if running or Game.flags.get("cerulean_robbery_open", false):
		return
	if not Game.flags.get("cascade_badge", false):
		return
	var police: = find_npc("Policeman")
	if police == null:
		push_error("[story] cerulean_police: the POLICEMAN is missing")
		return
	await begin()

	Game.flags["cerulean_robbery_open"] = true
	await say("", ["{PLAYER} showed the CASCADE BADGE.", "The POLICEMAN steps aside."])

	await police.walk_to(police.global_position + Vector3(2.4, 0.0, 2.8), 4.0)
	end()






func cerulean_misty_thanks() -> void :
	if running or Game.flags.get("cerulean_misty_thanked", false):
		return
	await begin()
	var p: = player()
	if p == null:
		end()
		return


	var centre: = _marker("AlcoveArena")
	if centre != null:
		await p.walk_to(Vector3(centre.global_position.x, p.global_position.y, centre.global_position.z + 0.5), 6.0)
	var mouth: = _marker("ce_pocket")
	var from: Vector3 = p.global_position + Vector3(0.0, 0.0, 9.0)
	if mouth != null:
		from = Vector3(mouth.global_position.x, p.global_position.y, mouth.global_position.z)
	var misty: = spawn_npc("Misty", "res://assets/sprites/hd2d/NPC_149_Gym_Leader_Misty.png", from)
	if p.has_method("face"):
		p.face(from - p.global_position)
	await misty.walk_to(p.global_position + Vector3(0.0, 0.0, 2.4), 8.0)
	face_each_other(misty, p)
	await wait(0.3)
	await say("MISTY", ["{PLAYER}! I saw the smoke over the ridge and ran all the way from the GYM.", 
		"So TEAM ROCKET was behind all of it: the raging GYARADOS, the burglary and that TM. Thank you for putting a stop to it.", 
		"Keep TM28, it's yours. There's no need to go back to the house, I'll explain everything to its owner.", 
		"The road south to ROUTE 5 is open again.", 
		"But listen: SAFFRON CITY is under siege by TEAM ROCKET and nobody is getting in through its gates.", 
		"Take the UNDERGROUND PATH on ROUTE 5 instead. It runs from CERULEAN straight to VERMILION CITY.", 
		"Good luck, {PLAYER}!"])
	Game.flags["cerulean_misty_thanked"] = true
	if is_instance_valid(misty):
		await misty.walk_to(from, 8.0)
		misty.queue_free()
	end()





func guard_block(node: String, push: Vector3) -> void :
	if running:
		return
	var guard: = _scene_node(node)
	var p: = player()
	if guard == null or p == null:
		push_error("[story] guard_block: %s or the player is missing" % node)
		return
	await begin()
	var mark: = Label3D.new()
	mark.text = "!"
	mark.font_size = 96
	mark.outline_size = 18
	mark.modulate = Color(1.0, 0.85, 0.2)
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.no_depth_test = true
	mark.position = Vector3(0, 1.6, 0)
	guard.add_child(mark)
	if guard.has_method("face"):
		guard.face(p.global_position - guard.global_position)
	await wait(0.6)
	mark.queue_free()
	var lines: PackedStringArray = guard.get("lines") if guard.get("lines") != null else PackedStringArray()
	await say(String(guard.get("npc_name")) if guard.get("npc_name") != null else "Officer", lines)
	var back: = p.global_position + push
	await p.walk_to(Vector3(back.x, p.global_position.y, back.z))
	end()





func cerulean_gate_police() -> void :
	if running or Game.flags.get("cerulean_gate_briefed", false):
		return
	await begin()
	Game.flags["cerulean_gate_briefed"] = true
	var p: = player()
	p.show_alert(true)
	await wait(0.4)
	p.show_alert(false)
	await say("Officer", ["Hold it! …Oh, just a TRAINER.\nWelcome to CERULEAN CITY.", 
		"Watch yourself in town. There's been a burglary.", 
		"TEAM ROCKET broke into a house on NORTH STREET\nand made off with a TM.", 
		"Until it turns up, nobody leaves by the\nsouth road to ROUTE 5."])
	end()





const VERMILION_INTERIORS: = "res://scenes/interiors/vermilion_interiors.tscn"

const VM_CLUB_DOOR: = Vector3(448.0, 0.0, -83.0)

func vm_president() -> void :
	if running or Game.flags.get("vm_president_met", false):
		return
	var pres: = find_npc("Chairman")
	var p: = player()
	if pres == null or p == null:
		push_error("[story] vm_president: the President or the player is missing")
		return
	await begin()
	p.show_alert(true)
	await wait(0.5)
	p.show_alert(false)

	var base_y: = pres.global_position.y
	pres.walk_path([Vector3(448.2, base_y, -70.8), Vector3(VM_CLUB_DOOR.x, base_y, VM_CLUB_DOOR.z)])


	p.controls_enabled = true
	Game.cutscene = false
	var t: = 0.0
	while is_instance_valid(pres) and pres.get("_walk_target") != null and t < 30.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	while is_instance_valid(pres) and p.global_position.distance_to(pres.global_position) > 3.0:

		if p.global_position.distance_to(pres.global_position) > 60.0:
			end()
			return
		await get_tree().physics_frame
	if not is_instance_valid(pres):
		end()
		return
	Game.cutscene = true
	p.controls_enabled = false
	p.script_move = Vector2.ZERO
	p.debug_move = Vector2.ZERO
	await goto(VERMILION_INTERIORS, "vm_club_in")
	await wait(0.4)
	p = player()

	var chair: = find_npc("Chairman")
	if chair != null and p != null:
		await p.walk_to(chair.global_position + Vector3(0, 0, 5.0), 6.0)
		face_each_other(chair, p)
		await say("Chairman", ["Thank you for coming. Look around - half\nthe chairs are empty.", 
			"Our members' POKéMON have gone missing.\nNot wandered off. Taken.", 
			"The harbour watchers saw crates carried\naboard the S.S. ANNE after dark.", 
			"They won't let me aboard. Someone ought\nto look into that ship."])
	Game.flags["vm_president_met"] = true
	AnalyticsBeats.beat("vm_president_met")
	end()




func hide_pier_crew() -> void :
	for n in get_tree().get_nodes_in_group("pier_crew"):
		n.queue_free()




const SURGE_SPRITE: = "res://assets/sprites/hd2d/NPC_150_Gym_Leader_Lt_Surge.png"
const CHAIRMAN_SPRITE: = "res://assets/sprites/npc_fan_club_chairman.png"
const HOLD_CARGO: = Vector2(9.2, -7.9)
const HOLD_WEST_GATE: = Vector2(-9.7, -7.9)

const HOLD_CRATES: = [
	{"node": "HoldCrate1", "species": "Pikachu", "open_scale": 0.4, "x": 7.0}, 
	{"node": "HoldCrate2", "species": "Clefairy", "open_scale": 0.4, "x": 10.5}, 
	{"node": "HoldCrate3", "species": "Eevee", "open_scale": 0.25, "x": 8.0}, 
	{"node": "HoldCrate4", "species": "Growlithe", "open_scale": 0.25, "x": 12.2}, 
]




const HOLD_CRATE_CLEAR: = 1.25
const HOLD_CRATE_LANE: = -7.7





func ss_anne_surge() -> void :
	if running or Game.flags.get("ss_anne_surge_seen", false):
		return
	var p: = player()
	var room: = _scene_node("SSAnneCargoHold")
	if p == null or room == null:
		push_error("[story] ss_anne_surge: player or cargo hold missing")
		return
	await begin()
	print("[story] ss_anne_surge")
	var surge: = spawn_npc("Lt. Surge", SURGE_SPRITE, 
		room.global_position + Vector3(9.2, 0.0, -1.2))
	surge.script_speed = 4.0
	face_each_other(surge, p)
	await wait(0.45)
	await say("Lt. Surge", ["So you're the brat making a mess of my hold.", 
		"""These ELECTRIC POKéMON? They work for me now.
Better pay than any trainer.""", 
		"The grunts can mop up. I have a GYM to run."])

	await surge.walk_path(_hold_points(room, [Vector2(9.2, 6.9), Vector2(11.8, 6.9)]), 8.0)
	await wait(0.25)
	if is_instance_valid(surge):
		surge.queue_free()
	Game.flags["ss_anne_surge_seen"] = true
	AnalyticsBeats.beat("ss_anne_surge_seen")
	end()





func ss_anne_release() -> void :
	if _hold_release_playing:
		return
	_hold_release_playing = true
	if running or Game.flags.get("vm_pokemon_freed", false) or not Game.flags.get("ss_anne_hold_cleared", false):
		_hold_release_playing = false
		return
	var p: = player()
	var room: = _scene_node("SSAnneCargoHold")
	if p == null or room == null:
		push_error("[story] ss_anne_release: player or cargo hold missing")
		_hold_release_playing = false
		return
	await begin()
	print("[story] ss_anne_release")

	var g4: = _scene_node("Trainer_ShipGrunt4")
	if g4 != null:
		face_each_other(g4, p)
	await say("Grunt", ["The boss... he'll hear about this!"])
	var run_off: = {"Trainer_ShipGrunt1": Vector2(10.8, 7.9), "Trainer_ShipGrunt2": Vector2(-9.4, 0.0), 
		"Trainer_ShipGrunt3": Vector2(-7.0, -7.9), "Trainer_ShipGrunt4": Vector2(0.5, -7.9)}
	for n in run_off:
		var grunt: = _scene_node(n)
		if grunt != null:
			grunt.script_speed = 4.0
			grunt.walk_to(room.global_position + Vector3(run_off[n].x, 0.0, run_off[n].y), 6.0)
	await wait(2.6)
	for n in run_off:
		var gone: = _scene_node(n)
		if gone != null:
			gone.queue_free()

	var pres: = spawn_npc("Chairman", CHAIRMAN_SPRITE, 
		room.global_position + Vector3(HOLD_WEST_GATE.x, 0.0, HOLD_WEST_GATE.y))
	pres.script_speed = 4.5
	pres.face(Vector3.RIGHT)
	await say("", ["Footsteps hurry down the stairs and along the hold."])
	await pres.walk_path(_hold_points(room, [Vector2(-6.0, -7.9), HOLD_CARGO]), 8.0)
	if is_instance_valid(pres):
		face_each_other(pres, p)
	await say("Chairman", ["The crates - you found them!", 
		"""Every POKéMON in this hold was stolen
from the FAN CLUB.""", 
		"Please, {PLAYER}. Let them out."])

	var pets: Array = []
	for c in HOLD_CRATES:
		var box: = _scene_node(String(c["node"]))
		var back: = -9.9
		if box != null:
			back = box.global_position.z - room.global_position.z
			box.set("model", "container_open")
			box.set("model_scale", float(c["open_scale"]))
			box.set("rot", 90.0)
		var at: = room.global_position + Vector3(float(c["x"]), 0.0, back + HOLD_CRATE_CLEAR)
		var pet: Creature = Encounters.spawn_creature(
			{"species": String(c["species"]), "level": 20, "behaviour": "passive"}, room, at)
		pet.mode = Creature.Mode.IDLE
		pet.facing = Vector3(0, 0, 1)
		pet._animate(0.0, false)
		pet.add_to_group("released_pokemon")
		_tame_display(pet)
		pet.name = "Released" + String(c["species"])
		Audio.cry(String(c["species"]), at)
		await wait(0.35)
		pets.append(pet)


	var paths: Array = []
	var lane: = room.global_position.z + HOLD_CRATE_LANE
	for i in pets.size():
		var side: = -1.65 + float(i) * 1.1
		var slot: = p.global_position + Vector3(side, 0.0, 1.9 - absf(side) * 0.25)
		var pet: Node3D = pets[i]
		paths.append([
			Vector3(pet.global_position.x, pet.global_position.y, lane), 
			Vector3(slot.x, pet.global_position.y, lane), 
			slot])
	await _hold_drive(pets, paths, 3.6)
	Game.flags["vm_pokemon_freed"] = true
	Game.flags["ss_anne_homecoming_pending"] = true
	AnalyticsBeats.beat("vm_pokemon_freed")
	hide_pier_crew()
	var sign_node: = _scene_node("HoldCrateSign")
	if sign_node != null:
		sign_node.queue_free()
	var gym_door: = _scene_node("Door_gym")
	if gym_door != null:
		gym_door.set("requires_flag", "")
	await say("Chairman", ["Thank you, {PLAYER}. Every last one, safe.", 
		"I'll see them home to the FAN CLUB myself.", 
		"The GYM can open again. He'll be expecting you."])

	await Transitions.fade(1.0, 0.7)
	for n in [pres] + pets:
		if is_instance_valid(n):
			n.queue_free()
	await ss_anne_homecoming()
	_hold_release_playing = false




func ss_anne_homecoming() -> void :
	if Game.flags.get("mewtwo_escaped", false):
		Game.flags.erase("ss_anne_homecoming_pending")
		return
	if not running:
		await begin()
	await Transitions.fade(1.0, 0.5)
	var cine: = MewtwoEscape.new()
	get_tree().root.add_child(cine)



	var cine_done: = [false]
	cine.finished.connect( func() -> void : cine_done[0] = true)
	cine.play()
	var cine_cap: = 150.0
	var cine_waited: = 0.0
	while is_instance_valid(cine) and not cine_done[0] and cine_waited < cine_cap:
		await get_tree().process_frame
		cine_waited += get_process_delta_time()
	if is_instance_valid(cine) and not cine_done[0]:
		push_warning("[story] the MEWTWO scene overran %.0f s — forcing the arc on" % cine_cap)
		if cine.has_method("abort"):
			cine.abort()
		cine_done[0] = true
	print("[story] mewtwo scene finished after %.1f s" % cine_waited)



	Game.flags["fan_club_pets_home"] = true
	await goto(VERMILION_INTERIORS, "vm_club_in")
	await wait(0.4)
	var p: = player()
	var chair: = find_npc("Chairman")
	if p == null or chair == null:
		push_error("[story] ss_anne_homecoming: the Fan Club is not up")
		end()
		return
	await p.walk_to(chair.global_position + Vector3(0, 0, 5.0), 6.0)
	face_each_other(chair, p)
	await say("Chairman", ["Welcome home, everyone. Every chair\nis full again.", 
		"And {PLAYER}, take this. The BIKE SHOP in\nCERULEAN still owes the FAN CLUB a favour."])

	if not Game.flags.get("vm_bike_voucher", false):
		Game.flags["vm_bike_voucher"] = true
		await receive_item("bike_voucher", 1, "BIKE VOUCHER", "the CHAIRMAN")
	Game.flags["mewtwo_escaped"] = true
	Game.flags.erase("ss_anne_homecoming_pending")
	AnalyticsBeats.beat("mewtwo_escaped")
	end()




func _tame_display(pet: Creature) -> void :
	pet.is_wild = false
	pet.remove_from_group("wild")
	var plate: = pet.get_node_or_null("WildNameplate")
	if plate != null:
		plate.queue_free()



func _hold_points(room: Node3D, pts: Array) -> Array:
	var out: Array = []
	for q in pts:
		out.append(room.global_position + Vector3(q.x, 0.0, q.y))
	return out






func _hold_drive(pets: Array, paths: Array, speed: = 4.0) -> void :
	var legs: Array = []
	var stall_at: Array = []
	var stall: Array = []
	for i in pets.size():
		legs.append(0)
		stall_at.append(Vector3.INF)
		stall.append(0.0)
	while true:
		var arrived: = 0
		var dt: = get_physics_process_delta_time()
		for i in pets.size():
			var pet = pets[i]
			if not is_instance_valid(pet):
				arrived += 1
				continue
			var path: Array = paths[i]
			var last: = path.size() - 1
			var leg: int = mini(int(legs[i]), last)
			if pet.global_position.distance_to(stall_at[i]) > 0.08:
				stall_at[i] = pet.global_position
				stall[i] = 0.0
			else:
				stall[i] = float(stall[i]) + dt
				if float(stall[i]) >= 1.0 and leg < last:
					legs[i] = leg + 1
					stall[i] = 0.0
					continue
			var target: Vector3 = path[leg]
			var to: Vector3 = target - pet.global_position
			to.y = 0.0
			if to.length() <= 0.15:
				if leg < last:
					legs[i] = leg + 1
					continue
				pet._animate(0.0, false)
				arrived += 1
				continue
			var dir: = to.normalized()
			pet.global_position += dir * minf(speed * dt, to.length())
			pet.facing = dir
			pet._animate(dt, true)
		if arrived >= pets.size():
			return
		await get_tree().physics_frame









const E2E_WORLD: = "res://scenes/world/overworld.tscn"
const E2E_PALLET: = "res://scenes/interiors/pallet_town_interiors.tscn"
const E2E_MART: = "res://scenes/interiors/viridian_city_interiors.tscn"
const E2E_FOREST: = "res://scenes/interiors/viridian_forest_interiors.tscn"
const E2E_PEWTER: = "res://scenes/interiors/pewter_city_interiors.tscn"



const W_SPINE_TO_VIRIDIAN: = [
	Vector2(7.2, 6.5), Vector2(0.0, 6.5), Vector2(0.0, -18.0), Vector2(0.0, -30.0), 
	Vector2(-8.5, -31.5), Vector2(-8.5, -44.0), Vector2(-8.5, -56.0), Vector2(6.5, -57.5), 
	Vector2(6.5, -68.0), Vector2(6.5, -82.0), Vector2(0.0, -83.5), Vector2(0.0, -90.0), 
	Vector2(0.0, -105.0), Vector2(0.0, -113.0), Vector2(0.0, -120.0)]
const W_MART_SPUR: = [Vector2(0.0, -141.5), Vector2(18.9, -141.5), Vector2(18.9, -145.3)]
const W_VIRIDIAN_GATE: = [
	Vector2(0.0, -141.5), Vector2(0.0, -188.0), Vector2(0.0, -195.0), Vector2(0.0, -203.0), 
	Vector2(-6.0, -204.0), Vector2(-6.0, -213.0), Vector2(-6.0, -221.0), Vector2(-4.0, -221.0), 
	Vector2(-4.0, -228.0), Vector2(1.5, -228.0), Vector2(2.5, -233.0), Vector2(2.5, -236.0), 
	Vector2(0.0, -236.0), Vector2(-1.0, -240.0), Vector2(-1.0, -246.0), Vector2(-6.0, -246.0), 
	Vector2(-6.0, -247.4)]



const W_FOREST_GATE: = [
	Vector2(-6.0, -286.0), Vector2(12.0, -289.0), Vector2(12.0, -326.0), Vector2(-18.0, -329.0), 
	Vector2(-18.0, -347.0), Vector2(-14.0, -346.0), Vector2(-14.0, -344.0), 
	Vector2(-6.0, -344.0), Vector2(-6.0, -350.5), Vector2(-6.0, -352.9)]
const W_R2N_PEWTER: = [
	Vector2(-6.0, -359.5), Vector2(0.0, -370.0), Vector2(0.0, -378.0), Vector2(0.0, -386.0)]

var _auto_failed: = ""


var _auto_boost_level: = 0



func _auto_run() -> void :
	var f: = Game.flags
	if not f.get("oak_stopped", false):
		if not _auto_went_out:
			_auto_went_out = true
			print("[story] autoplay step 0")
			print("[e2e] teleport to pallet start (opening skip)")
			await wait(1.5)
			await goto(OVERWORLD, "start")
			_auto_busy = false
			return
		print("[story] autoplay step 1")
		var p: = player()
		if p == null:
			_auto_busy = false
			return
		print("[e2e] teleport onto the Pallet road (opening skip)")
		var y: = Game.ground_y(Vector3(0, p.global_position.y, -13.5), p.global_position.y)
		p.global_position = Vector3(0, y, -13.5)
		Transitions.reset_interp(p)
		await p.walk_to(Vector3(0, y, -17.5))
		_auto_busy = false
		return
	if not f.get("starter_chosen", false):
		print("[story] autoplay step 2")
		var scene: = get_tree().current_scene
		var ball: Node = scene.find_child("Starter_" + debug_pick, true, false) if scene else null
		var p: = player()
		if p == null or ball == null:
			_auto_busy = false
			return
		p.global_position = ball.global_position + Vector3(0, 0, 1.0)
		Transitions.reset_interp(p)
		Game.start_dialogue(ball)
		_auto_busy = false
		return
	if not f.get("rival_battle_done", false):
		print("[story] autoplay step 3")
		trigger("lab_exit", null)
		_auto_busy = false
		return
	if not f.get("has_parcel", false):
		print("[story] autoplay step 4 -> Viridian Mart")
		await _auto_to_mart()
		_auto_busy = false
		return
	if not f.get("has_pokedex", false):
		print("[story] autoplay step 5 -> Oak's lab")
		await _auto_to_oak()
		_auto_busy = false
		return
	if not f.get("auto_pewter_reached", false):
		print("[story] autoplay step 6 -> Pewter")
		await _auto_to_pewter()
		if _zone() == "pewter_city":
			Game.flags["auto_pewter_reached"] = true
		_auto_busy = false
		return
	if not f.get("auto_gym_entered", false):
		print("[story] autoplay step 6b -> Pewter Gym")
		await _auto_to_gym()
		if _scene_path() == E2E_PEWTER:
			Game.flags["auto_gym_entered"] = true
		_auto_busy = false
		return
	if not f.get("trainer_camper_liam", false) or not f.get("trainer_hiker_dudley", false):
		print("[story] autoplay step 7 -> Camper Liam + Hiker Dudley")
		await _auto_gym_liam()
		_auto_busy = false
		return
	if not f.get("boulder_badge", false):
		print("[story] autoplay step 8 -> Brock")
		await _auto_gym_brock()
		_auto_busy = false
		return
	if s_zone() != "route_3":
		print("[story] autoplay step 9 -> Route 3")
		await _auto_gym_exit()
		_auto_busy = false
		return
	print("[story] autoplay done")
	debug_autoplay = false
	_auto_busy = false





func _auto_to_mart() -> void :
	var guard: = 0
	while debug_autoplay and not Game.flags.get("has_parcel", false) and guard < 30:
		guard += 1
		var sc: = _scene_path()
		if sc == "":
			await wait(0.2)
			continue
		if sc == E2E_WORLD and _zone() == "":
			await wait(0.2)
			continue
		if sc == E2E_MART:
			break
		if sc == E2E_PALLET:
			await _leave_room("Lab")
			continue
		if sc == E2E_WORLD:
			match _zone():
				"pallet_town", "route_1":
					await _walk_chain(W_SPINE_TO_VIRIDIAN)
					await _walk_chain(W_MART_SPUR)
				"viridian_city":

					var p: = player()
					var z0: float = p.global_position.z if p else -141.5
					await _walk_chain([Vector2(0.0, z0), Vector2(0.0, -141.5), 
						Vector2(18.9, -141.5), Vector2(18.9, -145.3)])
				_:
					_auto_failed = "to_mart: unexpected zone %s" % _zone()
					await wait(0.5)
			continue
		_auto_failed = "to_mart: unexpected scene %s" % sc
		await wait(0.5)
	await _wait_flag("has_parcel", 180.0)



func _auto_to_oak() -> void :
	Debug.autoplay_boost(14)
	_auto_boost_level = 14
	var guard: = 0
	while debug_autoplay and not Game.flags.get("parcel_delivered", false) and guard < 30:
		guard += 1
		var sc: = _scene_path()
		if sc == "":
			await wait(0.2)
			continue
		if sc == E2E_WORLD and _zone() == "":
			await wait(0.2)
			continue
		if sc == E2E_MART:
			await _leave_room("PokeMart")
			continue
		if sc == E2E_PALLET:
			break
		if sc == E2E_WORLD:
			var chain: Array = _concat([Vector2(18.9, -141.5), Vector2(0.0, -141.5)], _reversed(W_SPINE_TO_VIRIDIAN))



			chain.append(Vector2(7.2, 3.7))
			await _walk_chain(chain)
			continue
		_auto_failed = "to_oak: unexpected scene %s" % sc
		await wait(0.5)
	await _wait_flag("parcel_delivered", 240.0)



func _auto_to_pewter(stop_zone: = "pewter_city") -> void :
	Debug.autoplay_boost(18)
	_auto_boost_level = 18
	var guard: = 0
	while debug_autoplay and _zone() != stop_zone and not _in_pewter_interior() and guard < 40:
		guard += 1
		var sc: = _scene_path()
		if sc == "":
			await wait(0.2)
			continue
		if sc == E2E_WORLD and _zone() == "":
			await wait(0.2)
			continue
		if sc == E2E_PALLET:
			await _leave_room("Lab")
			continue
		if sc == E2E_FOREST:
			var p: = player()
			var room: = "ForestNorthGate" if (p and p.global_position.x > 20.0) else "ForestSouthGate"
			var nd: = _room_child(room, "NorthDoor")
			var sp: = _room_child(room, "vf_gate_n_in" if room == "ForestNorthGate" else "vf_gate_s_in")
			if nd == null:
				_auto_failed = "to_pewter: no NorthDoor in %s" % room
				return

			var pts: Array = []
			if sp != null:
				pts.append(Vector2(sp.global_position.x, sp.global_position.z))
			pts.append(Vector2(nd.global_position.x, nd.global_position.z))
			await _walk_chain(pts)
			continue
		if sc == E2E_MART:
			await _leave_room("PokeMart")
			continue
		if sc == E2E_WORLD:
			match _zone():
				"pallet_town", "route_1":
					await _walk_chain(_concat(W_SPINE_TO_VIRIDIAN, W_VIRIDIAN_GATE))
				"viridian_city":
					await _walk_chain(W_VIRIDIAN_GATE)
				"route_2":
					if player() and player().global_position.z < -353.0:
						await _walk_chain(W_R2N_PEWTER)
					else:
						await _walk_chain(W_VIRIDIAN_GATE.slice(3))
				"viridian_forest":
					await _walk_chain(W_FOREST_GATE)
				"pewter_city":
					return
				_:
					_auto_failed = "to_pewter: unexpected zone %s" % _zone()
					await wait(0.5)
			continue
		_auto_failed = "to_pewter: unexpected scene %s" % sc
		await wait(0.5)



func _auto_to_gym() -> void :
	if _scene_path() == E2E_PEWTER:
		return
	if _zone() != "pewter_city":
		await _auto_to_pewter()
		if _zone() != "pewter_city":
			return
	var p: = player()



	var chain: Array = []

	var front: = _marker("pw_gym_front")
	var gx: float = front.global_position.x if front else -17.35
	var gz: float = front.global_position.z if front else -429.5
	if p and p.global_position.z < -427.0:
		chain = [Vector2(gx, gz), Vector2(gx, gz - 3.5)]
	else:
		chain = [Vector2(0.0, -415.0), Vector2(0.0, gz), Vector2(gx, gz), Vector2(gx, gz - 3.5)]
	await _walk_chain(chain)

	var t0: = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 10000 and (_scene_path() != E2E_PEWTER or Transitions.busy()
			or not is_instance_valid(player())):
		await get_tree().process_frame


func _in_pewter_interior() -> bool:
	return _scene_path() == E2E_PEWTER




func _auto_gym_liam() -> void :
	Debug.autoplay_boost(20)
	_auto_boost_level = 20
	var liam: = _marker("LiamSpot")
	var dudley: = _marker("DudleySpot")
	if liam == null or dudley == null:
		_auto_failed = "gym: no LiamSpot / DudleySpot"
		return
	await _walk_chain([Vector2(0.4 + _room_x(liam), liam.global_position.z + 4.0), 
		Vector2(0.4 + _room_x(liam), liam.global_position.z)])
	if not await _wait_flag("trainer_camper_liam", 240.0):
		_auto_failed = "Liam battle never finished (trainer_camper_liam)"
		return
	await _walk_chain([Vector2(-0.4 + _room_x(dudley), dudley.global_position.z)])
	if not await _wait_flag("trainer_hiker_dudley", 240.0):
		_auto_failed = "Dudley battle never finished (trainer_hiker_dudley)"



func _room_x(spot: Node3D) -> float:
	var room: = spot.get_parent() as Node3D
	return room.global_position.x if room else spot.global_position.x



func _auto_gym_brock() -> void :
	Debug.autoplay_boost(26)
	_auto_boost_level = 26
	var center: = _marker("GymArenaCenter")
	var spot: = _marker("BrockSpot")
	if center == null or spot == null:
		_auto_failed = "gym: no arena markers"
		return
	await _walk_chain([Vector2(center.global_position.x, center.global_position.z), 
		Vector2(spot.global_position.x, spot.global_position.z)])
	var brock: = _room_child("PewterGym", "NPC_Brock")
	if brock == null:
		_auto_failed = "gym: Brock missing"
		return
	await Game.start_dialogue(brock)
	if not await _wait_flag("boulder_badge", 300.0):
		_auto_failed = "Brock battle never finished (boulder_badge)"




func _auto_gym_exit() -> void :
	var door: = _room_door("PewterGym")
	if door == null:
		_auto_failed = "gym: no ExitDoor"
		return
	var p: = player()
	await _walk_chain([Vector2(door.global_position.x, p.global_position.z if p else door.global_position.z), 
		Vector2(door.global_position.x, door.global_position.z)])
	if not is_instance_valid(player()):
		return
	await _walk_chain([Vector2(44.0, -429.0), Vector2(72.0, -428.0)])
	if not await _wait_zone("route_3", 90.0):
		_auto_failed = "the Pewter east gate never opened (route_3)"



func _wait_zone(id: String, secs: float) -> bool:
	var t0: = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		await get_tree().process_frame
		if s_zone() == id:
			return true
	return false





func _walk_chain(points: Array) -> bool:
	for pt in points:
		if not is_instance_valid(player()):
			return true
		var r: String = await _step_to(pt)
		if r == "changed":
			return true
		if r == "timeout":
			_auto_failed = "walk stuck heading to %s (at %s)" % [pt, player().global_position]
			print("[e2e] STUCK -> %s from %s" % [pt, player().global_position])
			return false
	return true




func _step_to(pos: Vector2, secs: = 60.0, tol: = 0.6, stop_on_battle: = false) -> String:
	var p: = player()
	if p == null:
		return "changed"
	var scene0: = _scene_path()
	var t0: = Time.get_ticks_msec()
	var last: = Vector2(p.global_position.x, p.global_position.z)
	var stalled: = 0
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		if not is_instance_valid(p) or not p.is_inside_tree():
			await _await_transition()
			return "changed"
		if Game.is_busy():
			p.debug_move = Vector2.ZERO
			if stop_on_battle and (Battle.in_battle or Battle._ambush or (Game.cutscene and not Transitions.busy())):
				return "battle_started"
			var w0: = Time.get_ticks_msec()
			while Game.is_busy() and Time.get_ticks_msec() - w0 < 200000:
				await get_tree().physics_frame
				if not is_instance_valid(p) or not p.is_inside_tree():
					await _await_transition()
					return "changed"

			if _scene_path() != scene0:
				return "changed"
			last = Vector2(p.global_position.x, p.global_position.z)
			if _auto_boost_level > 0:
				Debug.autoplay_boost(_auto_boost_level)
			continue
		if _scene_path() != scene0:
			return "changed"
		var cur: = Vector2(p.global_position.x, p.global_position.z)
		var d: = pos - cur
		if d.length() < tol:
			p.debug_move = Vector2.ZERO
			for i in 4:
				await get_tree().physics_frame
			return "arrived"
		p.debug_move = d.normalized()
		await get_tree().physics_frame
		if cur.distance_to(last) < 0.0015:
			stalled += 1
			if stalled > 90:
				p.debug_move = Vector2.ZERO
				return "timeout"
		else:
			stalled = 0
		last = cur
	p.debug_move = Vector2.ZERO
	return "timeout"



func _leave_room(room: String) -> void :
	var door: = _room_door(room)
	if door == null:
		_auto_failed = "no ExitDoor in %s" % room
		return
	var p: = player()
	var pz: float = p.global_position.z if p else door.global_position.z
	await _walk_chain([Vector2(door.global_position.x, pz), 
		Vector2(door.global_position.x, door.global_position.z)])



func _await_transition() -> void :
	var t0: = Time.get_ticks_msec()
	while Transitions.busy() and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().physics_frame


func _room_child(room: String, child: String) -> Node3D:
	var sc: = get_tree().current_scene
	var r: Node = sc.find_child(room, true, false) if sc else null
	return r.find_child(child, true, false) as Node3D if r else null


func _room_door(room: String) -> Node3D:
	return _room_child(room, "ExitDoor")


func _marker(n: String) -> Node3D:
	var sc: = get_tree().current_scene
	return sc.find_child(n, true, false) as Node3D if sc else null


func _scene_path() -> String:
	var sc: = get_tree().current_scene
	return sc.scene_file_path if sc else ""


func _zone() -> String:
	var s: = get_tree().get_first_node_in_group("zone_streamer")
	return String(s.active) if s else ""


func _wait_flag(name: String, secs: float) -> bool:
	var t0: = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		await get_tree().process_frame
		if Game.flags.get(name, false):
			return true
	return false


func _reversed(a: Array) -> Array:
	var out: = a.duplicate()
	out.reverse()
	return out


func _concat(a: Array, b: Array) -> Array:
	var out: = a.duplicate()
	out.append_array(b)
	return out





func s_walk(points: Array) -> bool:
	return await _walk_chain(points)


func s_step(xz: Vector2, secs: = 60.0, tol: = 0.6, stop_on_battle: = false) -> String:
	return await _step_to(xz, secs, tol, stop_on_battle)


func s_leave_room(room: String) -> void :
	await _leave_room(room)


func s_wait_flag(name: String, secs: float) -> bool:
	return await _wait_flag(name, secs)


func s_zone() -> String:
	return _zone()


func s_scene() -> String:
	return _scene_path()


func s_to_mart() -> void :
	await _auto_to_mart()


func s_to_oak() -> void :
	await _auto_to_oak()


func s_to_pewter(stop: = "pewter_city") -> void :
	await _auto_to_pewter(stop)


func s_to_gym() -> void :
	await _auto_to_gym()


func s_gym_liam() -> void :
	await _auto_gym_liam()


func s_gym_brock() -> void :
	await _auto_gym_brock()


func s_gym_exit() -> void :
	await _auto_gym_exit()
