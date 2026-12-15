extends CanvasLayer

@onready var sticks: Array[VirtualStick] = [$MoveStick, $AimStick]


func _ready() -> void:
	Controls.device_changed.connect(_update_visibility)
	_update_visibility()


func _update_visibility() -> void:
	visible = Controls.using_touch
	if not visible:
		for stick in sticks:
			stick.release()
