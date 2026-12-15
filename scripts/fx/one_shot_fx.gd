extends AnimatedSprite2D


func _ready() -> void:
	play()
	await animation_finished
	visible = false
	for child in get_children():
		var sound := child as AudioStreamPlayer2D
		if sound and sound.playing:
			await sound.finished
	queue_free()
