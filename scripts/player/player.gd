class_name Player
extends CharacterBody2D

signal weapon_changed(slot: WeaponSlot)
signal lives_changed(revives_left: int)
signal rolled
signal revived
signal died_for_good

enum State { NORMAL, ROLLING, DYING, REVIVING, DEAD }

const FACINGS: Array = [
	["side", false], ["angle_1", false], ["front", false], ["angle_1", true],
	["side", true], ["angle_2", true], ["back", false], ["angle_2", false],
]
const STEP_FRAMES: Array[int] = [1, 5]
const ROLL_FRAMES := 6.0
const ROLL_FPS := 15.0
const MAX_SLOTS := 2

@export var starting_weapon: WeaponData = preload("res://resources/data/weapons/revolver.tres")

@export_group("Movimento")
@export var move_speed: float = 92.0
@export var acceleration: float = 1400.0
@export var friction: float = 1600.0

@export_group("Esquiva")
@export var roll_distance: float = 62.0
@export var roll_duration: float = 0.4
@export var roll_iframe_ratio: float = 0.75
@export var roll_cooldown: float = 0.15

@export_group("Mira e câmera")
@export var gamepad_aim_distance: float = 48.0
@export var camera_look_ahead: float = 0.2
@export var camera_look_max: float = 40.0

@export_group("Segunda vida")
@export var revives: int = 1
@export var revive_delay: float = 0.7
@export var revive_invulnerability: float = 1.5

var state: State = State.NORMAL
var aim_direction: Vector2 = Vector2.RIGHT
var revives_left: int = 0
var slots: Array[WeaponSlot] = []
var current_slot: int = 0

var _roll_dir: Vector2 = Vector2.RIGHT
var _shake: float = 0.0
var _cam_look: Vector2 = Vector2.ZERO
var _blink_tween: Tween

@onready var visual: Node2D = $Visual
@onready var sprite: AnimatedSprite2D = $Visual/Sprite
@onready var weapon: Weapon = $Visual/Sprite/Gun
@onready var health: Health = $Health
@onready var hurt_box: HurtBox = $HurtBox
@onready var camera: Camera2D = $Camera2D
@onready var roll_timer: Timer = $Timers/Roll
@onready var roll_cooldown_timer: Timer = $Timers/RollCooldown
@onready var walk_dust: CPUParticles2D = $WalkDust
@onready var burst_dust: CPUParticles2D = $BurstDust
@onready var sfx_roll: AudioStreamPlayer2D = $Sounds/Roll
@onready var sfx_step: AudioStreamPlayer2D = $Sounds/Step
@onready var sfx_hurt: AudioStreamPlayer2D = $Sounds/Hurt
@onready var sfx_death: AudioStreamPlayer2D = $Sounds/Death
@onready var sfx_revive: AudioStreamPlayer2D = $Sounds/Revive


func _ready() -> void:
	add_to_group(&"player")
	revives_left = revives
	weapon.spawn_parent = get_parent()
	slots.append(WeaponSlot.new(starting_weapon))
	_equip(0)


func _physics_process(delta: float) -> void:
	match state:
		State.NORMAL:
			_update_aim()
			_update_movement(delta)
			if Input.is_action_just_pressed(&"dodge") and roll_cooldown_timer.is_stopped():
				_start_roll()
			else:
				_update_weapon_input()
		State.ROLLING:
			_update_aim()
			_update_roll()
		_:
			velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
	move_and_slide()
	walk_dust.emitting = state == State.NORMAL and velocity.length() > move_speed * 0.5
	if weapon.visible:
		weapon.aim(aim_direction)
	_update_body_animation()
	_update_camera(delta)


func get_aim_target() -> Vector2:
	if Controls.stick_aim:
		return weapon.global_position + aim_direction * gamepad_aim_distance
	return get_global_mouse_position()


func shake(amount: float) -> void:
	if Settings.screen_shake:
		_shake = maxf(_shake, amount)


func give_weapon(data: WeaponData) -> WeaponData:
	var dropped: WeaponData = null
	if slots.size() < MAX_SLOTS:
		slots.append(WeaponSlot.new(data))
	else:
		dropped = slots[MAX_SLOTS - 1].data
		slots[MAX_SLOTS - 1] = WeaponSlot.new(data)
	_equip(slots.size() - 1)
	return dropped


func has_weapon(data: WeaponData) -> bool:
	for s in slots:
		if s.data == data:
			return true
	return false


func needs_health() -> bool:
	return not health.is_dead and health.current < health.max_health


func heal(amount: int) -> bool:
	if not needs_health():
		return false
	health.heal(amount)
	var mat := sprite.material as ShaderMaterial
	mat.set_shader_parameter(&"flash_color", Color(0.55, 1.0, 0.6))
	mat.set_shader_parameter(&"flash", 0.8)
	var tween := create_tween()
	tween.tween_property(mat, "shader_parameter/flash", 0.0, 0.3)
	tween.tween_callback(mat.set_shader_parameter.bind(&"flash_color", Color.WHITE))
	return true


func needs_ammo() -> bool:
	for s in slots:
		if not s.has_infinite_reserve() and s.reserve < s.data.max_reserve:
			return true
	return false


func add_ammo(fraction: float) -> bool:
	var used: bool = false
	for s in slots:
		if s.has_infinite_reserve() or s.reserve >= s.data.max_reserve:
			continue
		s.reserve = mini(s.data.max_reserve, s.reserve + ceili(s.data.max_reserve * fraction))
		used = true
	if used:
		weapon.ammo_changed.emit(slots[current_slot])
	return used


func _equip(index: int) -> void:
	current_slot = index
	weapon.equip(slots[index])
	weapon_changed.emit(slots[index])


func _update_aim() -> void:
	if Controls.stick_aim:
		var stick: Vector2 = Input.get_vector(&"aim_left", &"aim_right", &"aim_up", &"aim_down")
		if stick.length() > 0.2:
			aim_direction = stick.normalized()
		else:
			var move: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
			if move.length() > 0.2:
				aim_direction = move.normalized()
	else:
		var to_mouse: Vector2 = get_global_mouse_position() - weapon.global_position
		if to_mouse.length_squared() > 9.0:
			aim_direction = to_mouse.normalized()


func _update_movement(delta: float) -> void:
	var input: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if input != Vector2.ZERO:
		velocity = velocity.move_toward(input * move_speed, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)


func _update_weapon_input() -> void:
	if Input.is_action_just_pressed(&"switch_weapon") and slots.size() > 1:
		_equip((current_slot + 1) % slots.size())
	if Input.is_action_just_pressed(&"reload"):
		weapon.start_reload()
	var held: bool = Input.is_action_pressed(&"shoot")
	var tapped: bool = Input.is_action_just_pressed(&"shoot")
	if Controls.using_touch and held and weapon.slot.ammo > 0:
		tapped = true
	weapon.pull_trigger(tapped, held)


func _on_weapon_fired(data: WeaponData) -> void:
	velocity -= aim_direction * data.recoil_push
	shake(data.shake)


func _start_roll() -> void:
	var input: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	_roll_dir = input.normalized() if input.length() > 0.2 else aim_direction
	state = State.ROLLING
	roll_timer.start(roll_duration)
	health.make_invulnerable(roll_duration * roll_iframe_ratio)
	weapon.visible = false
	sprite.flip_h = _roll_dir.x < 0.0
	sprite.speed_scale = ROLL_FRAMES / (roll_duration * ROLL_FPS)
	sprite.play(&"roll")
	burst_dust.restart()
	sfx_roll.play()
	rolled.emit()


func _update_roll() -> void:
	var p: float = 1.0 - roll_timer.time_left / roll_timer.wait_time
	var top_speed: float = roll_distance / roll_duration / 0.675
	velocity = _roll_dir * lerpf(top_speed, top_speed * 0.35, p)


func _on_roll_timeout() -> void:
	if state != State.ROLLING:
		return
	state = State.NORMAL
	roll_cooldown_timer.start(roll_cooldown)
	weapon.visible = true
	sprite.speed_scale = 1.0
	burst_dust.restart()


func _facing_index(dir: Vector2) -> int:
	return wrapi(roundi(dir.angle() / (PI / 4.0)), 0, 8)


func _update_body_animation() -> void:
	if state != State.NORMAL:
		return
	var facing: Array = FACINGS[_facing_index(aim_direction)]
	var base: String = "walk" if velocity.length() > 8.0 else "idle"
	var anim := StringName(base + "_" + str(facing[0]))
	sprite.flip_h = facing[1]
	if sprite.animation != anim:
		var keep_frame: bool = String(sprite.animation).begins_with(base + "_")
		var frame_now: int = sprite.frame
		sprite.play(anim)
		if keep_frame:
			sprite.frame = frame_now


func _update_camera(delta: float) -> void:
	var look: Vector2 = Vector2.ZERO
	if state == State.NORMAL or state == State.ROLLING:
		var reach: float = camera_look_max + (weapon.slot.data.camera_reach if weapon.slot else 0.0)
		look = ((get_aim_target() - global_position) * (camera_look_ahead * reach / camera_look_max)).limit_length(reach)
	_cam_look = _cam_look.lerp(look, 0.15)
	_shake = move_toward(_shake, 0.0, delta * 12.0)
	var jitter := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
	camera.offset = _cam_look + jitter


func _on_sprite_frame_changed() -> void:
	if String(sprite.animation).begins_with("walk_") and sprite.frame in STEP_FRAMES:
		sfx_step.play()


func _flash_white() -> void:
	var mat := sprite.material as ShaderMaterial
	mat.set_shader_parameter(&"flash", 1.0)
	create_tween().tween_property(mat, "shader_parameter/flash", 0.0, 0.15)


func _blink(duration: float) -> void:
	if _blink_tween:
		_blink_tween.kill()
	sprite.modulate.a = 1.0
	_blink_tween = create_tween().set_loops(maxi(int(duration / 0.1), 1))
	_blink_tween.tween_property(sprite, "modulate:a", 0.35, 0.05)
	_blink_tween.tween_property(sprite, "modulate:a", 1.0, 0.05)


func _on_health_damaged(_amount: int) -> void:
	shake(3.0)
	if health.is_dead:
		return
	sfx_hurt.play()
	_flash_white()
	_blink(health.invulnerability_time)


func _on_health_died() -> void:
	state = State.DYING
	weapon.cancel_reload()
	roll_timer.stop()
	if _blink_tween:
		_blink_tween.kill()
	sprite.speed_scale = 1.0
	sprite.modulate.a = 1.0
	weapon.visible = false
	hurt_box.set_deferred("monitorable", false)
	sprite.flip_h = false
	sprite.play(&"death")
	sfx_death.play()
	shake(4.0)


func _on_sprite_animation_finished() -> void:
	match state:
		State.DYING:
			if revives_left > 0:
				_begin_revive()
			else:
				state = State.DEAD
				died_for_good.emit()
		State.REVIVING:
			_finish_revive()


func _begin_revive() -> void:
	revives_left -= 1
	lives_changed.emit(revives_left)
	state = State.REVIVING
	await get_tree().create_timer(revive_delay).timeout
	if state != State.REVIVING:
		return
	sprite.play(&"death", -1.5, true)
	sfx_revive.play()


func _finish_revive() -> void:
	health.revive(revive_invulnerability)
	for s in slots:
		s.ammo = s.data.magazine_size
	weapon.ammo_changed.emit(slots[current_slot])
	hurt_box.set_deferred("monitorable", true)
	state = State.NORMAL
	weapon.visible = true
	_blink(revive_invulnerability)
	revived.emit()
