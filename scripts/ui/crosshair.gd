class_name Crosshair
extends Sprite2D

var player: Player


func _process(_delta: float) -> void:
	var active: bool = is_instance_valid(player) and (player.state == Player.State.NORMAL or player.state == Player.State.ROLLING)
	visible = Controls.stick_aim and active
	if visible:
		global_position = player.get_aim_target().round()
