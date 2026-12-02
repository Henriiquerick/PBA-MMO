extends SceneTree
var reports=[]
func _initialize(): call_deferred("run")
func run():
	await process_frame
	var audio=root.get_node("Audio")
	var original=float(audio.get_volume("Music"))
	var sfx=float(audio.get_volume("SFX"))
	var bus=AudioServer.get_bus_index("Music")
	for slot in ["music/title","music/viridian","music/indoors","music/battle_wild"]:
		audio.set_area_music(slot,0.05)
		var peak=-200.0
		var until=Time.get_ticks_msec()+2200
		while Time.get_ticks_msec()<until:
			await process_frame
			peak=maxf(peak,AudioServer.get_bus_peak_volume_left_db(bus,0))
		var player=audio.get("_music_player")
		reports.append({"slot":slot,"stream":audio.stream(slot)!=null,"current":audio.current_music,"playing":is_instance_valid(player) and player.playing,"player_db":player.volume_db if is_instance_valid(player) else -200,"bus_db":AudioServer.get_bus_volume_db(bus),"mute":AudioServer.is_bus_mute(bus),"peak_db":peak,"position":player.get_playback_position() if is_instance_valid(player) else 0})
	audio.set_volume("Music",0)
	var independent=is_equal_approx(float(audio.get_volume("SFX")),sfx)
	audio.set_volume("Music",original)
	var result={"driver":AudioServer.get_driver_name(),"music_volume":original,"sfx_volume":sfx,"independent":independent,"tracks":reports}
	var file=FileAccess.open("user://audio_probe.json",FileAccess.WRITE);file.store_string(JSON.stringify(result,"\t"));file.close()
	print("[audio-probe] ",JSON.stringify(result))
	audio.stop_music(0.0)
	await create_timer(1).timeout
	quit()
