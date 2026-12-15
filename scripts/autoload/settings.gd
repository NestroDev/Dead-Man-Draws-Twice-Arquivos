extends Node

signal changed

const SAVE_PATH := "user://settings.cfg"

var music_volume: float = 0.8
var sfx_volume: float = 0.9
var fullscreen: bool = false
var screen_shake: bool = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		music_volume = float(config.get_value("audio", "music", music_volume))
		sfx_volume = float(config.get_value("audio", "sfx", sfx_volume))
		fullscreen = bool(config.get_value("video", "fullscreen", fullscreen))
		screen_shake = bool(config.get_value("video", "screen_shake", screen_shake))
	_apply_audio()
	if can_toggle_fullscreen() and not OS.has_feature("web"):
		_apply_fullscreen()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_fullscreen") and can_toggle_fullscreen():
		get_viewport().set_input_as_handled()
		set_fullscreen(not is_fullscreen())


func can_toggle_fullscreen() -> bool:
	return not OS.has_feature("mobile")


func is_fullscreen() -> bool:
	var mode := DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


func set_fullscreen(value: bool) -> void:
	fullscreen = value
	_apply_fullscreen()
	save()


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	_apply_audio()
	save()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	_apply_audio()
	save()


func set_screen_shake(value: bool) -> void:
	screen_shake = value
	save()


func save() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "music", music_volume)
	config.set_value("audio", "sfx", sfx_volume)
	config.set_value("video", "fullscreen", fullscreen)
	config.set_value("video", "screen_shake", screen_shake)
	config.save(SAVE_PATH)
	changed.emit()


func _apply_audio() -> void:
	_set_bus_volume(&"Music", music_volume)
	_set_bus_volume(&"SFX", sfx_volume)


func _set_bus_volume(bus_name: StringName, value: float) -> void:
	var bus := AudioServer.get_bus_index(bus_name)
	if bus == -1:
		return
	AudioServer.set_bus_mute(bus, value <= 0.001)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(value, 0.001)) + _base_db(bus_name))


func _base_db(bus_name: StringName) -> float:
	return -6.0 if bus_name == &"Music" else 0.0


func _apply_fullscreen() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
