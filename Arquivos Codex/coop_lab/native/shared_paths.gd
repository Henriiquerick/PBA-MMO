class_name SharedPaths
extends RefCounted












const FOLDER: = "PokemonBattleAdvanced"




static func folder(platform: String, downloads: String) -> String:
	if platform != "Android" or downloads == "":
		return ""
	return downloads.path_join(FOLDER)



static func android_downloads() -> String:
	if not OS.has_feature("android"):
		return ""
	return OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)




static func for_user_path(user_path: String) -> String:
	var dir: = folder(OS.get_name(), android_downloads())
	return "" if dir == "" else dir.path_join(user_path.get_file())





static func ensure_access(shared_file: String) -> void :
	if not OS.has_feature("android") or not FileAccess.file_exists(shared_file):
		return
	if FileAccess.open(shared_file, FileAccess.READ) != null:
		return
	if "android.permission.MANAGE_EXTERNAL_STORAGE" in OS.get_granted_permissions():
		return
	OS.request_permission("android.permission.MANAGE_EXTERNAL_STORAGE")
