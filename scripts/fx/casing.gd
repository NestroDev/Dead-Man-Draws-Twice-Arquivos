class_name Casing
extends Node2D

@export var stay_time: float = 4.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var land_sound: AudioStreamPlayer2D = $LandSound


func launch(drift: Vector2, height: float = 12.0, texture: Texture2D = null) -> void:
	if texture:
		sprite.texture = texture
	sprite.position.y = -height
	var ground := create_tween()
	ground.tween_property(self, "position", position + drift, 0.45) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var spin := create_tween()
	spin.tween_property(sprite, "rotation", randf_range(-1.0, 1.0) * TAU * 2.0, 0.4)
	var hop := create_tween()
	hop.tween_property(sprite, "position:y", -height - 6.0, 0.12) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.tween_property(sprite, "position:y", 0.0, 0.2) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	hop.tween_callback(land_sound.play)
	hop.tween_property(sprite, "position:y", -2.0, 0.06).set_ease(Tween.EASE_OUT)
	hop.tween_property(sprite, "position:y", 0.0, 0.06).set_ease(Tween.EASE_IN)
	hop.tween_interval(stay_time)
	hop.tween_property(self, "modulate:a", 0.0, 1.0)
	hop.tween_callback(queue_free)
