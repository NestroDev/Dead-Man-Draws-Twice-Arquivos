class_name MenuController
extends Node

const STICK_THRESHOLD: float = 0.6

@export var move_sound: AudioStream = preload("res://assets/audio/sfx/ui_move.wav")
@export var select_sound: AudioStream = preload("res://assets/audio/sfx/ui_select.wav")
@export var pointer_texture: Texture2D = preload("res://assets/sprites/weapons/revolver.png")

var _move_player: AudioStreamPlayer
var _select_player: AudioStreamPlayer
var _controls: Array[Control] = []
var _stick_direction: Vector2i = Vector2i.ZERO
var _pointer: TextureRect
var _pointer_tween: Tween


func _ready() -> void:
	_move_player = _make_player(move_sound)
	_select_player = _make_player(select_sound)
	_connect_controls(get_parent())
	_make_pointer()
	Controls.device_changed.connect(_on_device_changed)
	_apply_mouse_filter()


func _input(event: InputEvent) -> void:
	if not _is_menu_active():
		return
	var motion := event as InputEventJoypadMotion
	if motion == null or (motion.axis != JOY_AXIS_LEFT_X and motion.axis != JOY_AXIS_LEFT_Y):
		return
	var stick := Vector2(Input.get_joy_axis(motion.device, JOY_AXIS_LEFT_X), Input.get_joy_axis(motion.device, JOY_AXIS_LEFT_Y))
	var direction := Vector2i.ZERO
	if absf(stick.y) >= STICK_THRESHOLD and absf(stick.y) >= absf(stick.x):
		direction.y = 1 if stick.y > 0.0 else -1
	elif absf(stick.x) >= STICK_THRESHOLD:
		direction.x = 1 if stick.x > 0.0 else -1
	if direction == _stick_direction:
		return
	_stick_direction = direction
	var action: StringName = &""
	match direction:
		Vector2i.UP: action = &"ui_up"
		Vector2i.DOWN: action = &"ui_down"
		Vector2i.LEFT: action = &"ui_left"
		Vector2i.RIGHT: action = &"ui_right"
	if action != &"":
		var press := InputEventAction.new()
		press.action = action
		press.pressed = true
		Input.parse_input_event(press)


func focus_first() -> void:
	for control in _controls:
		if control.is_visible_in_tree():
			control.grab_focus()
			return


func _make_player(stream: AudioStream) -> AudioStreamPlayer:
	var audio := AudioStreamPlayer.new()
	audio.stream = stream
	audio.bus = &"SFX"
	add_child(audio)
	return audio


func _connect_controls(node: Node) -> void:
	for child in node.get_children():
		if child is CanvasLayer:
			continue
		if child is BaseButton or child is Slider:
			var control := child as Control
			_controls.append(control)
			control.focus_entered.connect(_on_control_focused.bind(control))
			control.focus_exited.connect(_on_control_unfocused)
			control.mouse_entered.connect(_on_control_hovered.bind(control))
			if child is BaseButton:
				(child as BaseButton).button_down.connect(_play.bind(_select_player))
		_connect_controls(child)


func _play(audio: AudioStreamPlayer) -> void:
	if audio.is_inside_tree():
		audio.play()


func _make_pointer() -> void:
	_pointer = TextureRect.new()
	_pointer.texture = pointer_texture
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.top_level = true
	_pointer.visible = false
	get_parent().add_child.call_deferred(_pointer)


func _on_control_focused(control: Control) -> void:
	_play(_move_player)
	_move_pointer.call_deferred(control)


func _on_control_unfocused() -> void:
	_hide_pointer.call_deferred()


func _hide_pointer() -> void:
	if not is_inside_tree() or not is_instance_valid(_pointer):
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused == null or not _controls.has(focused):
		_pointer.visible = false


func _move_pointer(control: Control) -> void:
	if not is_inside_tree() or not is_instance_valid(control) or not control.has_focus():
		return
	var anchor: Control = control.get_meta(&"pointer_anchor", control) as Control
	var target := Vector2(anchor.global_position.x - pointer_texture.get_width() - 3.0, anchor.global_position.y + (anchor.size.y - pointer_texture.get_height()) * 0.5).round()
	if _pointer_tween:
		_pointer_tween.kill()
	if not _pointer.visible:
		_pointer.global_position = target
		_pointer.visible = true
	_pointer_tween = create_tween().set_loops()
	_pointer_tween.tween_property(_pointer, "global_position", target, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_pointer_tween.tween_property(_pointer, "global_position:x", target.x - 2.0, 0.35).set_trans(Tween.TRANS_SINE)
	_pointer_tween.tween_property(_pointer, "global_position:x", target.x, 0.35).set_trans(Tween.TRANS_SINE)


func _apply_mouse_filter() -> void:
	for control in _controls:
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE if Controls.using_gamepad else Control.MOUSE_FILTER_STOP


func _on_control_hovered(control: Control) -> void:
	if Controls.device == Controls.Device.KEYBOARD_MOUSE:
		control.grab_focus()


func _on_device_changed() -> void:
	_apply_mouse_filter()
	if not Controls.using_gamepad or not _is_menu_active():
		return
	if get_viewport().gui_get_focus_owner() == null:
		focus_first()


func _is_menu_active() -> bool:
	var parent := get_parent()
	if parent is CanvasLayer:
		return (parent as CanvasLayer).visible
	if parent is CanvasItem:
		return (parent as CanvasItem).is_visible_in_tree()
	return true
