class_name WeaponPickup
extends Area2D

@export var weapon: WeaponData

var _player: Player

@onready var sprite: Sprite2D = $Sprite
@onready var prompt: Label = $Prompt
@onready var pickup_sound: AudioStreamPlayer2D = $PickupSound


func _ready() -> void:
	sprite.texture = weapon.sprite
	prompt.visible = false
	var bob := create_tween().set_loops()
	bob.tween_property(sprite, "position:y", sprite.position.y - 2.0, 0.6).set_trans(Tween.TRANS_SINE)
	bob.tween_property(sprite, "position:y", sprite.position.y, 0.6).set_trans(Tween.TRANS_SINE)


func _unhandled_input(event: InputEvent) -> void:
	if _player and event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		_collect()


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		_player = body
		prompt.text = "%s  PEGAR %s" % [Controls.interact_hint(), weapon.display_name.to_upper()]
		prompt.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body == _player:
		_player = null
		prompt.visible = false


func _collect() -> void:
	var dropped: WeaponData = _player.give_weapon(weapon)
	if dropped:
		var other := (load(scene_file_path) as PackedScene).instantiate() as WeaponPickup
		other.weapon = dropped
		get_parent().add_child(other)
		other.global_position = global_position
	_player = null
	set_deferred("monitoring", false)
	visible = false
	pickup_sound.play()
	await pickup_sound.finished
	queue_free()
