class_name AmmoPickup
extends Area2D

@export_range(0.0, 1.0) var amount: float = 0.35

@onready var sprite: Sprite2D = $Sprite
@onready var sound: AudioStreamPlayer2D = $Sound


func _ready() -> void:
	sprite.position.y -= 8.0
	create_tween().tween_property(sprite, "position:y", sprite.position.y + 8.0, 0.3) \
		.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _on_body_entered(body: Node2D) -> void:
	if body is Player and (body as Player).add_ammo(amount):
		set_deferred("monitoring", false)
		visible = false
		sound.play()
		await sound.finished
		queue_free()
