class_name HitBox
extends Area2D

@export var damage: int = 1


func _ready() -> void:
	monitorable = false
	monitoring = false
	area_entered.connect(_on_area_entered)


func activate() -> void:
	set_deferred("monitoring", true)


func deactivate() -> void:
	set_deferred("monitoring", false)


func _on_area_entered(area: Area2D) -> void:
	if area is HurtBox:
		(area as HurtBox).receive_hit(damage, self)
