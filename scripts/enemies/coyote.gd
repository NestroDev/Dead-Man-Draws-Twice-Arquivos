class_name Coyote
extends Enemy

enum State { REPOSITION, ATTACK }

const CHARGE_FRAME := 7
const FIRE_FRAME := 17

@export var orb_scene: PackedScene = preload("res://scenes/enemies/magic_orb.tscn")
@export var orb_speed: float = 75.0
@export var orbs_per_ring: int = 8
@export var aimed_orbs: int = 2
@export var aimed_spread_deg: float = 20.0
@export var preferred_min_distance: float = 70.0
@export var preferred_max_distance: float = 115.0
@export var attack_range: float = 130.0
@export var attack_cooldown_min: float = 3.0
@export var attack_cooldown_max: float = 4.5

var state: State = State.REPOSITION

var _fired: bool = false
var _ring_offset: float = 0.0
var _wander: Vector2 = Vector2.ZERO

@onready var attack_cooldown: Timer = $AttackCooldown
@onready var wander_timer: Timer = $WanderTimer
@onready var cast_sound: AudioStreamPlayer2D = $Sounds/Cast
@onready var charge_sound: AudioStreamPlayer2D = $Sounds/Charge


func _ready() -> void:
	super()
	attack_cooldown.start(randf_range(1.8, 3.0))
	_on_wander_timer_timeout()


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
		velocity = (-to_player + _wander * 0.5).normalized() * move_speed
	else:
		velocity = _wander * move_speed * 0.5
	play_directional("walk" if velocity.length() > 5.0 else "idle", facing)
	if attack_cooldown.is_stopped() and sees and dist <= attack_range:
		_start_attack()


func _start_attack() -> void:
	state = State.ATTACK
	velocity = Vector2.ZERO
	facing = direction_to_player()
	_fired = false
	play_directional("attack", facing, true)


func _cast() -> void:
	cast_sound.play()
	var origin: Vector2 = global_position + Vector2(0, -6)
	_ring_offset = fmod(_ring_offset + 0.5, 1.0)
	for i in orbs_per_ring:
		var angle: float = TAU * (float(i) + _ring_offset) / orbs_per_ring
		_spawn_orb(origin, Vector2.RIGHT.rotated(angle), orb_speed)
	if player_targetable() and aimed_orbs > 0:
		var aim: Vector2 = origin.direction_to(player.global_position + Vector2(0, -8))
		for i in aimed_orbs:
			var offset: float = (i - (aimed_orbs - 1) / 2.0) * deg_to_rad(aimed_spread_deg)
			_spawn_orb(origin, aim.rotated(offset), orb_speed * 1.3)


func _spawn_orb(origin: Vector2, direction: Vector2, speed: float) -> void:
	var orb := orb_scene.instantiate() as Bullet
	orb.direction = direction
	orb.speed = speed
	get_parent().add_child(orb)
	orb.global_position = origin


func _on_sprite_frame_changed() -> void:
	if state != State.ATTACK:
		return
	if sprite.frame == CHARGE_FRAME:
		charge_sound.play()
	elif sprite.frame == FIRE_FRAME and not _fired:
		_fired = true
		_cast()


func _on_sprite_animation_finished() -> void:
	if state == State.ATTACK:
		state = State.REPOSITION
		attack_cooldown.start(randf_range(attack_cooldown_min, attack_cooldown_max))


func _on_wander_timer_timeout() -> void:
	_wander = Vector2.RIGHT.rotated(randf() * TAU)
	wander_timer.start(randf_range(0.8, 1.6))
