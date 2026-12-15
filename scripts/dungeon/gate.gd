extends StaticBody2D

@export var vertical: bool = false

@onready var horizontal_sprite: Sprite2D = $Horizontal
@onready var vertical_sprite: Sprite2D = $Vertical
@onready var shape: CollisionShape2D = $Shape
@onready var slam_sound: AudioStreamPlayer2D = $Slam


func _ready() -> void:
	horizontal_sprite.visible = not vertical
	vertical_sprite.visible = vertical
	(shape.shape as RectangleShape2D).size = Vector2(16, 48) if vertical else Vector2(48, 16)
	var sprite: Sprite2D = vertical_sprite if vertical else horizontal_sprite
	sprite.scale.y = 0.0
	create_tween().tween_property(sprite, "scale:y", 1.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	slam_sound.play()


func open() -> void:
	shape.set_deferred("disabled", true)
	var sprite: Sprite2D = vertical_sprite if vertical else horizontal_sprite
	var tween := create_tween()
	tween.tween_property(sprite, "scale:y", 0.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)
