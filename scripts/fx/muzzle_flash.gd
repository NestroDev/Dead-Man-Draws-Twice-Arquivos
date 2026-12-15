class_name MuzzleFlash
extends AnimatedSprite2D


func _ready() -> void:
	visible = false
	animation_finished.connect(hide)


func flash() -> void:
	visible = true
	frame = 0
	play()
