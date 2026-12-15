class_name HealthPickup
extends Area2D

@export var amount: int = 1

@onready var sprite: Sprite2D = $Sprite
@onready var sound: AudioStreamPlayer2D = $Sound
@onready var sparkles: CPUParticles2D = $Sparkles


func _ready() -> void:
	sprite.position.y -= 8.0
	var drop := create_tween()
	drop.tween_property(sprite, "position:y", sprite.position.y + 8.0, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	drop.tween_callback(_start_bob)


func _start_bob() -> void:
	var bob := create_tween().set_loops()
	bob.tween_property(sprite, "position:y", sprite.position.y - 2.0, 0.5).set_trans(Tween.TRANS_SINE)
	bob.tween_property(sprite, "position:y", sprite.position.y, 0.5).set_trans(Tween.TRANS_SINE)


func _on_body_entered(body: Node2D) -> void:
	if body is Player and (body as Player).heal(amount):
		set_deferred("monitoring", false)
		visible = false
		sound.play()
		await sound.finished
		queue_free()
