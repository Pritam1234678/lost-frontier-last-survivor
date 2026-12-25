extends Node

## Local offline save/load manager for progress and settings.

const SAVE_PATH := "user://save_slot_0.json"
const SETTINGS_PATH := "user://settings.json"


func _ready() -> void:
	load_settings()
	apply_settings()


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> bool:
	var data := GameState.to_save_dict()
	var json_str := JSON.stringify(data, "\t")
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(json_str)
	file.close()
	return true


func load_game() -> bool:
	if not has_save():
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var txt := file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	GameState.from_save_dict(parsed)
	return true


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func save_settings() -> void:
	var json_str := JSON.stringify(GameState.settings, "\t")
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(json_str)
		file.close()
	apply_settings()


func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		for k in parsed.keys():
			GameState.settings[k] = parsed[k]


func apply_settings() -> void:
	var fps: int = int(GameState.settings.get("target_fps", 30))
	Engine.max_fps = 60 if fps >= 60 else 30
	AudioManager.update_volumes()
	var q: int = int(GameState.settings.get("graphics_quality", 1))
	var root_vp := get_viewport()
	if root_vp != null:
		if q == 0:
			root_vp.scaling_3d_scale = 0.72
		elif q == 1:
			root_vp.scaling_3d_scale = 0.88
		else:
			root_vp.scaling_3d_scale = 1.0
