class_name Coffin
extends Enemy

enum State { CHASE, ATTACK }

const HIT_START_FRAME := 3
const HIT_END_FRAME := 5

@export var attack_range: float = 30.0
@export var lunge_speed: float = 150.0
@export var attack_cooldown_time: float = 0.5

var state: State = State.CHASE

@onready var hit_box: HitBox = $HitBox
@onready var attack_cooldown: Timer = $AttackCooldown
@onready var swing_sound: AudioStreamPlayer2D = $Sounds/Swing
@onready var slam_sound: AudioStreamPlayer2D = $Sounds/Slam


func _think(delta: float) -> void:
	if state == State.ATTACK:
		return
	if not player_targetable():
		velocity = velocity.move_toward(Vector2.ZERO, 300.0 * delta)
		play_directional("idle", facing)
		return
	facing = direction_to_player()
	navigate_to(player.global_position, move_speed)
	play_directional("walk" if velocity.length() > 5.0 else "idle", facing)
	if attack_cooldown.is_stopped() and distance_to_player() <= attack_range:
		_start_attack()


func _start_attack() -> void:
	state = State.ATTACK
	velocity = Vector2.ZERO
	facing = direction_to_player()
	hit_box.position = facing * 14.0 + Vector2(0, -6)
	play_directional("attack", facing, true)
	swing_sound.play()


func _on_sprite_frame_changed() -> void:
	if state != State.ATTACK:
		return
	if sprite.frame == HIT_START_FRAME:
		hit_box.activate()
		velocity = facing * lunge_speed
		slam_sound.play()
	elif sprite.frame == HIT_START_FRAME + 1:
		velocity = Vector2.ZERO
	elif sprite.frame == HIT_END_FRAME:
		hit_box.deactivate()


func _on_sprite_animation_finished() -> void:
	if state == State.ATTACK:
		hit_box.deactivate()
		state = State.CHASE
		attack_cooldown.start(attack_cooldown_time)
