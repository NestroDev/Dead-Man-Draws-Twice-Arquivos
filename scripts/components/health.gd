class_name Health
extends Node

signal health_changed(current: int, max_value: int)
signal damaged(amount: int)
signal died

@export var max_health: int = 5
@export var invulnerability_time: float = 0.8

var current: int = 0
var is_dead: bool = false

var _iframes := Timer.new()


func _ready() -> void:
	current = max_health
	_iframes.one_shot = true
	add_child(_iframes)


func is_invulnerable() -> bool:
	return not _iframes.is_stopped()


func take_damage(amount: int) -> bool:
	if is_dead or amount <= 0 or is_invulnerable():
		return false
	current = maxi(current - amount, 0)
	damaged.emit(amount)
	health_changed.emit(current, max_health)
	if current == 0:
		is_dead = true
		died.emit()
	elif invulnerability_time > 0.0:
		_iframes.start(invulnerability_time)
	return true


func heal(amount: int) -> void:
	if is_dead or amount <= 0:
		return
	current = mini(current + amount, max_health)
	health_changed.emit(current, max_health)


func revive(invulnerable_for: float = 0.0) -> void:
	is_dead = false
	current = max_health
	health_changed.emit(current, max_health)
	if invulnerable_for > 0.0:
		_iframes.start(invulnerable_for)


func make_invulnerable(seconds: float) -> void:
	if seconds > _iframes.time_left:
		_iframes.start(seconds)
