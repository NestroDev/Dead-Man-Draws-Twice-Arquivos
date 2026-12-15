extends Node

signal device_changed

enum Device { KEYBOARD_MOUSE, GAMEPAD, TOUCH }

const STICK_THRESHOLD: float = 0.35
const MOUSE_SWITCH_DISTANCE: float = 24.0

var device: Device = Device.KEYBOARD_MOUSE
var using_gamepad: bool:
	get:
		return device == Device.GAMEPAD
var using_touch: bool:
	get:
		return device == Device.TOUCH
var stick_aim: bool:
	get:
		return device != Device.KEYBOARD_MOUSE

var _mouse_travel: float = 0.0
var _mouse_events: Dictionary = {}
var _mouse_actions_enabled: bool = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for action in InputMap.get_actions():
		var events: Array[InputEvent] = []
		for event in InputMap.action_get_events(action):
			if event is InputEventMouseButton:
				events.append(event)
		if not events.is_empty():
			_mouse_events[action] = events
	if is_touch_platform():
		_set_device(Device.TOUCH)
	elif not Input.get_connected_joypads().is_empty():
		_set_device(Device.GAMEPAD)
	else:
		_apply()


func is_touch_platform() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


func interact_hint() -> String:
	match device:
		Device.GAMEPAD:
			return "[A]"
		Device.TOUCH:
			return "[PEGAR]"
	return "[E]"


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		_mouse_travel = 0.0
		_set_device(Device.GAMEPAD)
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) > STICK_THRESHOLD:
			_mouse_travel = 0.0
			_set_device(Device.GAMEPAD)
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		_set_device(Device.TOUCH)
	elif event is InputEventKey:
		if (event as InputEventKey).pressed:
			_set_device(Device.KEYBOARD_MOUSE)
	elif event is InputEventMouse:
		_on_mouse_event(event as InputEventMouse)


func _on_mouse_event(event: InputEventMouse) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION or device == Device.KEYBOARD_MOUSE:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_set_device(Device.KEYBOARD_MOUSE)
		return
	if event is InputEventMouseMotion:
		_mouse_travel += (event as InputEventMouseMotion).relative.length()
		if _mouse_travel >= MOUSE_SWITCH_DISTANCE:
			_set_device(Device.KEYBOARD_MOUSE)
			return
	get_viewport().set_input_as_handled()


func _set_device(new_device: Device) -> void:
	if new_device == device:
		return
	device = new_device
	_apply()
	device_changed.emit()


func _apply() -> void:
	_mouse_travel = 0.0
	_set_mouse_actions(device != Device.TOUCH)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if device == Device.KEYBOARD_MOUSE else Input.MOUSE_MODE_HIDDEN


func _set_mouse_actions(enabled: bool) -> void:
	if enabled == _mouse_actions_enabled:
		return
	_mouse_actions_enabled = enabled
	for action in _mouse_events:
		for event in _mouse_events[action]:
			if enabled:
				if not InputMap.action_has_event(action, event):
					InputMap.action_add_event(action, event)
			else:
				InputMap.action_erase_event(action, event)
