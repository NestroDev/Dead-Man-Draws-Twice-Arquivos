class_name Enemy
extends CharacterBody2D

signal died(enemy: Enemy)

@export var move_speed: float = 40.0
@export var bounty: int = 10
@export var max_per_wave: int = 0
@export var knockback_scale: float = 1.0
@export var max_knockback: float = 220.0
@export var death_effect: PackedScene = preload("res://scenes/fx/death_explosion.tscn")
@export var ammo_drop_scene: PackedScene = preload("res://scenes/pickups/ammo_pickup.tscn")
@export_range(0.0, 1.0) var ammo_drop_chance: float = 0.2
@export var health_drop_scene: PackedScene = preload("res://scenes/pickups/health_pickup.tscn")
@export_range(0.0, 1.0) var health_drop_chance: float = 0.12

var player: Player
var facing: Vector2 = Vector2.DOWN

var _knock: Vector2 = Vector2.ZERO

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var health: Health = $Health
@onready var hurt_box: HurtBox = $HurtBox
@onready var nav: NavigationAgent2D = $NavigationAgent2D
@onready var sight: RayCast2D = $Sight
@onready var hit_sound: AudioStreamPlayer2D = $Sounds/Hit


func _ready() -> void:
	player = get_tree().get_first_node_in_group(&"player") as Player


func _physics_process(delta: float) -> void:
	if health.is_dead:
		return
	_think(delta)
	var desired: Vector2 = velocity
	velocity = desired + _knock
	move_and_slide()
	velocity = desired
	_knock = _knock.move_toward(Vector2.ZERO, 500.0 * delta)


func _think(_delta: float) -> void:
	pass


func player_targetable() -> bool:
	return is_instance_valid(player) and (player.state == Player.State.NORMAL or player.state == Player.State.ROLLING)


func direction_to_player() -> Vector2:
	return global_position.direction_to(player.global_position)


func distance_to_player() -> float:
	return global_position.distance_to(player.global_position)


func can_see_player() -> bool:
	sight.target_position = sight.to_local(player.global_position + Vector2(0, -8))
	sight.force_raycast_update()
	return not sight.is_colliding()


func aim_at_player(from: Vector2, bullet_speed: float, lead: float = 1.0) -> Vector2:
	var target: Vector2 = player.global_position + Vector2(0, -8)
	var to_target: Vector2 = target - from
	var vel: Vector2 = player.velocity * lead
	var a: float = vel.dot(vel) - bullet_speed * bullet_speed
	var b: float = 2.0 * to_target.dot(vel)
	var c: float = to_target.dot(to_target)
	var t: float = -1.0
	if absf(a) < 0.001:
		if absf(b) > 0.001:
			t = -c / b
	else:
		var disc: float = b * b - 4.0 * a * c
		if disc >= 0.0:
			var r: float = sqrt(disc)
			var t1: float = (-b - r) / (2.0 * a)
			var t2: float = (-b + r) / (2.0 * a)
			t = minf(t1, t2) if minf(t1, t2) > 0.0 else maxf(t1, t2)
	if t > 0.0:
		target += vel * t
	return from.direction_to(target)


func navigate_to(target: Vector2, speed: float) -> void:
	nav.target_position = target
	if nav.is_navigation_finished():
		velocity = Vector2.ZERO
		return
	var next: Vector2 = nav.get_next_path_position()
	if next.is_equal_approx(global_position):
		next = target
	velocity = global_position.direction_to(next) * speed


func play_directional(base: String, dir: Vector2, restart: bool = false) -> void:
	var side: String
	if absf(dir.x) > absf(dir.y) * 1.2:
		side = "side"
		sprite.flip_h = dir.x < 0.0
	else:
		side = "back" if dir.y < 0.0 else "front"
		sprite.flip_h = false
	var anim := StringName(base + "_" + side)
	if restart or sprite.animation != anim:
		var keep_frame: bool = not restart and String(sprite.animation).begins_with(base + "_")
		var frame_now: int = sprite.frame
		sprite.play(anim)
		if restart:
			sprite.frame = 0
		elif keep_frame:
			sprite.frame = frame_now


func _on_hurt_box_hit_received(_damage: int, source: Node) -> void:
	hit_sound.play()
	var mat := sprite.material as ShaderMaterial
	mat.set_shader_parameter(&"flash", 1.0)
	create_tween().tween_property(mat, "shader_parameter/flash", 0.0, 0.12)
	if source is Bullet:
		var bullet := source as Bullet
		_knock = (_knock + bullet.direction * bullet.knockback * knockback_scale).limit_length(max_knockback)


func _on_health_died() -> void:
	if death_effect:
		var fx := death_effect.instantiate() as Node2D
		get_parent().add_child(fx)
		fx.global_position = global_position
	if ammo_drop_scene and is_instance_valid(player) and player.needs_ammo() and randf() < ammo_drop_chance:
		_drop(ammo_drop_scene, Vector2(-6, 0))
	if health_drop_scene and is_instance_valid(player) and player.needs_health() and randf() < health_drop_chance:
		_drop(health_drop_scene, Vector2(6, 0))
	RunStats.add_kill(bounty)
	died.emit(self)
	queue_free()


func _drop(scene: PackedScene, offset: Vector2) -> void:
	var drop := scene.instantiate() as Node2D
	drop.position = (get_parent() as Node2D).to_local(global_position) + offset
	get_parent().add_child.call_deferred(drop)


func _on_sprite_frame_changed() -> void:
	pass


func _on_sprite_animation_finished() -> void:
	pass
