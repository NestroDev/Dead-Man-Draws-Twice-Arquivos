class_name Bullet
extends Area2D

@export var speed: float = 280.0
@export var damage: int = 1
@export var max_distance: float = 0.0
@export var knockback: float = 70.0
@export var pierce: int = 0
@export var wall_impact: PackedScene
@export var hit_effect: PackedScene

var direction: Vector2 = Vector2.RIGHT

var _spent: bool = false
var _traveled: float = 0.0
var _hit: Array[Area2D] = []


func _ready() -> void:
	rotation = direction.angle()


func _physics_process(delta: float) -> void:
	var step: float = speed * delta
	position += direction * step
	_traveled += step
	if max_distance > 0.0 and _traveled >= max_distance and not _spent:
		_finish(null)


func _on_area_entered(area: Area2D) -> void:
	if _spent or not area is HurtBox or _hit.has(area):
		return
	if not (area as HurtBox).receive_hit(damage, self):
		return
	_hit.append(area)
	if pierce > 0:
		pierce -= 1
		_spawn_effect(hit_effect)
	else:
		_finish(hit_effect)


func _on_body_entered(_body: Node2D) -> void:
	if not _spent:
		_finish(wall_impact)


func _finish(effect: PackedScene) -> void:
	_spent = true
	_spawn_effect(effect)
	queue_free()


func _spawn_effect(effect: PackedScene) -> void:
	if effect == null:
		return
	var fx := effect.instantiate() as Node2D
	get_parent().add_child(fx)
	fx.global_position = global_position
