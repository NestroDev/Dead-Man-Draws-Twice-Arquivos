class_name CactusBandit
extends Enemy

enum State { REPOSITION, ATTACK }

const FIRE_FRAME := 7

@export var bullet_scene: PackedScene = preload("res://scenes/enemies/enemy_bullet.tscn")
@export var bullet_speed: float = 170.0
@export var preferred_min_distance: float = 55.0
@export var preferred_max_distance: float = 110.0
@export var attack_range: float = 160.0
@export_range(0.0, 1.0) var aim_lead: float = 0.4
@export var aim_error_deg: float = 6.0
@export var bullets_per_shot: int = 1
@export var spread_deg: float = 14.0
@export var attack_cooldown_min: float = 0.9
@export var attack_cooldown_max: float = 1.6

var state: State = State.REPOSITION

var _aim: Vector2 = Vector2.DOWN
var _strafe_sign: float = 1.0
var _fired: bool = false

@onready var attack_cooldown: Timer = $AttackCooldown
@onready var strafe_timer: Timer = $StrafeTimer
@onready var shoot_sound: AudioStreamPlayer2D = $Sounds/Shoot
@onready var telegraph_sound: AudioStreamPlayer2D = $Sounds/Telegraph


func _ready() -> void:
	super()
	attack_cooldown.start(randf_range(0.8, 1.6))


func _think(delta: float) -> void:
	if not player_targetable():
		velocity = velocity.move_toward(Vector2.ZERO, 300.0 * delta)
		if state == State.REPOSITION:
			play_directional("idle", facing)
		return
	if state == State.ATTACK:
		velocity = Vector2.ZERO
		return
	var to_player: Vector2 = direction_to_player()
	var dist: float = distance_to_player()
	var sees: bool = can_see_player()
	facing = to_player
	if dist > preferred_max_distance or not sees:
		navigate_to(player.global_position, move_speed)
	elif dist < preferred_min_distance:
		velocity = -to_player * move_speed
	else:
		velocity = to_player.orthogonal() * _strafe_sign * move_speed * 0.6
	play_directional("walk" if velocity.length() > 5.0 else "idle", facing)
	if attack_cooldown.is_stopped() and sees and dist <= attack_range:
		_start_attack()


func _start_attack() -> void:
	state = State.ATTACK
	velocity = Vector2.ZERO
	facing = direction_to_player()
	_fired = false
	play_directional("attack", facing, true)
	telegraph_sound.play()


func _fire() -> void:
	shoot_sound.play()
	var origin: Vector2 = global_position + Vector2(0, -14) + facing * 10.0
	if player_targetable():
		var lead: float = aim_lead * randf_range(0.5, 1.3)
		_aim = aim_at_player(origin, bullet_speed, lead).rotated(deg_to_rad(randf_range(-aim_error_deg, aim_error_deg)))
	else:
		_aim = facing
	facing = _aim
	play_directional("attack", facing)
	for i in bullets_per_shot:
		var offset: float = (i - (bullets_per_shot - 1) / 2.0) * deg_to_rad(spread_deg)
		var bullet := bullet_scene.instantiate() as Bullet
		bullet.direction = _aim.rotated(offset)
		bullet.speed = bullet_speed
		get_parent().add_child(bullet)
		bullet.global_position = origin


func _on_sprite_frame_changed() -> void:
	if state != State.ATTACK:
		return
	if sprite.frame < FIRE_FRAME and player_targetable():
		facing = direction_to_player()
		play_directional("attack", facing)
	elif sprite.frame == FIRE_FRAME and not _fired:
		_fired = true
		_fire()


func _on_sprite_animation_finished() -> void:
	if state == State.ATTACK:
		state = State.REPOSITION
		attack_cooldown.start(randf_range(attack_cooldown_min, attack_cooldown_max))


func _on_strafe_timer_timeout() -> void:
	_strafe_sign = -_strafe_sign
	strafe_timer.start(randf_range(1.0, 2.0))
