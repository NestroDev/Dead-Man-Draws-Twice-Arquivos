class_name Cover
extends StaticBody2D

signal destroyed

@export var debris_effect: PackedScene = preload("res://scenes/fx/debris.tscn")

@onready var sprite: Sprite2D = $Sprite
@onready var hit_sound: AudioStreamPlayer2D = $HitSound


func _on_health_damaged(_amount: int) -> void:
	hit_sound.play()
	var mat := sprite.material as ShaderMaterial
	mat.set_shader_parameter(&"flash", 1.0)
	create_tween().tween_property(mat, "shader_parameter/flash", 0.0, 0.1)
	var shake := create_tween()
	shake.tween_property(sprite, "position:x", 1.0, 0.03)
	shake.tween_property(sprite, "position:x", -1.0, 0.03)
	shake.tween_property(sprite, "position:x", 0.0, 0.03)


func _on_health_died() -> void:
	if debris_effect:
		var fx := debris_effect.instantiate() as Node2D
		get_parent().add_child(fx)
		fx.global_position = global_position + Vector2(0, -8)
	destroyed.emit()
	get_tree().call_group(&"navigation_rebake", &"rebake_navigation")
	queue_free()
