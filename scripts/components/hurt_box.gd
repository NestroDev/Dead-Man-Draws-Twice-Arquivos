class_name HurtBox
extends Area2D

signal hit_received(damage: int, source: Node)

@export var health: Health


func _ready() -> void:
	monitoring = false
	monitorable = true
	if health == null:
		health = get_parent().get_node_or_null("Health") as Health


func receive_hit(damage: int, source: Node = null) -> bool:
	if health == null:
		return false
	var applied: bool = health.take_damage(damage)
	if applied:
		hit_received.emit(damage, source)
	return applied
