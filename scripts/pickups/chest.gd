class_name Chest
extends StaticBody2D

@export var weapon_pool: Array[WeaponData] = [preload("res://resources/data/weapons/shotgun.tres"), preload("res://resources/data/weapons/sniper.tres")]
@export var weapon_pickup_scene: PackedScene = preload("res://scenes/pickups/weapon_pickup.tscn")
@export var ammo_pickup_scene: PackedScene = preload("res://scenes/pickups/ammo_pickup.tscn")
@export var ammo_boxes: int = 2
@export var health_pickup_scene: PackedScene = preload("res://scenes/pickups/health_pickup.tscn")

var is_open: bool = false
var _player: Player

@onready var sprite: Sprite2D = $Sprite
@onready var prompt: Label = $Prompt
@onready var open_sound: AudioStreamPlayer2D = $OpenSound
@onready var sparkles: CPUParticles2D = $Sparkles


func _ready() -> void:
	prompt.visible = false
	sprite.frame = 0
	sparkles.emitting = true


func _unhandled_input(event: InputEvent) -> void:
	if _player and not is_open and event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		_open()


func _on_interact_area_body_entered(body: Node2D) -> void:
	if body is Player and not is_open:
		_player = body
		prompt.text = "%s  ABRIR" % Controls.interact_hint()
		prompt.visible = true


func _on_interact_area_body_exited(body: Node2D) -> void:
	if body == _player:
		_player = null
		prompt.visible = false


func _open() -> void:
	is_open = true
	prompt.visible = false
	sprite.frame = 1
	sparkles.emitting = false
	open_sound.play()
	if health_pickup_scene and _player.needs_health():
		var heart := health_pickup_scene.instantiate() as Node2D
		get_parent().add_child(heart)
		heart.global_position = global_position + Vector2(-20, 10)
	var options: Array[WeaponData] = []
	for w in weapon_pool:
		if not _player.has_weapon(w):
			options.append(w)
	var has_extra: bool = _player.slots.size() > 1
	if options.is_empty() or (has_extra and _player.needs_ammo() and randf() < 0.5):
		for i in ammo_boxes:
			var ammo := ammo_pickup_scene.instantiate() as Node2D
			get_parent().add_child(ammo)
			ammo.global_position = global_position + Vector2((i - (ammo_boxes - 1) * 0.5) * 14.0, 18)
		return
	var pickup := weapon_pickup_scene.instantiate() as WeaponPickup
	pickup.weapon = options.pick_random()
	get_parent().add_child(pickup)
	pickup.global_position = global_position + Vector2(0, 18)
