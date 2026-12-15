extends CPUParticles2D


func _ready() -> void:
	one_shot = true
	emitting = true
	await finished
	for child in get_children():
		var sound := child as AudioStreamPlayer2D
		if sound and sound.playing:
			await sound.finished
	queue_free()
