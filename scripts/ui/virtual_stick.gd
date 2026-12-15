class_name VirtualStick
extends Control

@export var action_left: StringName = &"move_left"
@export var action_right: StringName = &"move_right"
@export var action_up: StringName = &"move_up"
@export var action_down: StringName = &"move_down"
@export var hold_action: StringName = &""
@export_range(0.0, 1.0) var hold_threshold: float = 0.5
@export var radius: float = 22.0
@export var grab_radius_scale: float = 1.8

var value: Vector2 = Vector2.ZERO

var _finger: int = -1

@onready var knob: TextureRect = $Knob


func _ready() -> void:
	_set_value(Vector2.ZERO)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		var offset: Vector2 = touch.position - _center()
		if touch.pressed and _finger == -1 and offset.length() <= radius * grab_radius_scale:
			_finger = touch.index
			_set_value(offset)
			get_viewport().set_input_as_handled()
		elif not touch.pressed and touch.index == _finger:
			_finger = -1
			_set_value(Vector2.ZERO)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _finger:
			_set_value(drag.position - _center())
			get_viewport().set_input_as_handled()


func release() -> void:
	_finger = -1
	_set_value(Vector2.ZERO)


func _center() -> Vector2:
	return get_global_rect().get_center()


func _set_value(offset: Vector2) -> void:
	var limited: Vector2 = offset.limit_length(radius)
	value = limited / radius
	knob.position = (size - knob.size) * 0.5 + limited
	_apply(action_left, -value.x)
	_apply(action_right, value.x)
	_apply(action_up, -value.y)
	_apply(action_down, value.y)
	if hold_action != &"":
		if value.length() >= hold_threshold:
			Input.action_press(hold_action)
		else:
			Input.action_release(hold_action)


func _apply(action: StringName, strength: float) -> void:
	if strength > 0.05:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)
