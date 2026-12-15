class_name Weapon
extends Node2D

signal fired(data: WeaponData)
signal ammo_changed(slot: WeaponSlot)
signal reloading_changed(is_reloading: bool)

const ORBIT := 5.0
const BREAK_ANGLE := 0.7
const LASER_LENGTH := 320.0
const WORLD_LAYER := 1

@export var casing_scene: PackedScene = preload("res://scenes/fx/casing.tscn")

var spawn_parent: Node2D
var slot: WeaponSlot
var is_reloading: bool = false
var aim_direction: Vector2 = Vector2.RIGHT

var _kick: float = 0.0
var _cycle: float = 0.0
var _break_tween: Tween
var _shell_tween: Tween

@onready var sprite: Sprite2D = $GunSprite
@onready var barrel: Sprite2D = $GunSprite/Barrel
@onready var loading_shell: Sprite2D = $GunSprite/Barrel/LoadingShell
@onready var tip: Marker2D = $GunSprite/Tip
@onready var muzzle_flash: MuzzleFlash = $GunSprite/MuzzleFlash
@onready var fire_timer: Timer = $FireCooldown
@onready var reload_timer: Timer = $Reload
@onready var sfx_shoot: AudioStreamPlayer2D = $Sounds/Shoot
@onready var sfx_reload_start: AudioStreamPlayer2D = $Sounds/ReloadStart
@onready var sfx_reload_step: AudioStreamPlayer2D = $Sounds/ReloadStep
@onready var sfx_reload_done: AudioStreamPlayer2D = $Sounds/ReloadDone
@onready var sfx_empty: AudioStreamPlayer2D = $Sounds/Empty
@onready var sfx_cycle: AudioStreamPlayer2D = $Sounds/Cycle
@onready var laser: Line2D = $Laser


func equip(new_slot: WeaponSlot) -> void:
	cancel_reload()
	slot = new_slot
	var data: WeaponData = slot.data
	sprite.texture = data.sprite
	sprite.offset = -data.grip
	_setup_break_action(data)
	tip.position = data.muzzle - data.grip
	muzzle_flash.position = tip.position
	sfx_shoot.stream = data.shoot_sound
	sfx_reload_start.stream = data.reload_start_sound
	sfx_reload_step.stream = data.reload_step_sound
	sfx_reload_done.stream = data.reload_done_sound
	sfx_cycle.stream = data.cycle_sound
	laser.visible = false
	_cycle = 0.0
	fire_timer.stop()
	ammo_changed.emit(slot)


func pull_trigger(just_pressed: bool, held: bool) -> void:
	var data: WeaponData = slot.data
	if not (just_pressed or (held and data.automatic)):
		return
	if not fire_timer.is_stopped():
		return
	if is_reloading:
		if data.reload_per_shell and slot.ammo > 0 and just_pressed:
			cancel_reload()
		else:
			return
	if slot.ammo <= 0:
		if just_pressed:
			sfx_empty.play()
		start_reload()
		return
	_fire()


func _cycle_action(data: WeaponData) -> void:
	var tween := create_tween()
	tween.tween_interval(data.cycle_delay * 0.3)
	tween.tween_callback(sfx_cycle.play)
	tween.tween_property(self, "_cycle", 1.0, data.cycle_delay * 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "_cycle", 0.0, data.cycle_delay * 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func start_reload() -> void:
	if is_reloading or not slot.can_reload():
		return
	is_reloading = true
	_eject_casings(slot.data.magazine_size - slot.ammo)
	sfx_reload_start.play()
	reload_timer.start(slot.data.reload_time)
	reloading_changed.emit(true)
	if slot.data.break_action:
		_split_gun(true)
		_swing_barrel(BREAK_ANGLE, 0.12)
		_feed_shell()


func cancel_reload() -> void:
	if is_reloading:
		reload_timer.stop()
		is_reloading = false
		reloading_changed.emit(false)
		_close_barrel()


func get_reload_progress() -> float:
	if not is_reloading:
		return 0.0
	return 1.0 - reload_timer.time_left / reload_timer.wait_time


func aim(direction: Vector2) -> void:
	aim_direction = direction
	var flip: bool = direction.x < 0.0
	scale.y = -1.0 if flip else 1.0
	var kick_amount: float = _kick * (slot.data.kick if slot else 1.0)
	rotation = direction.angle() - 0.35 * kick_amount * (-1.0 if flip else 1.0)
	sprite.position.x = ORBIT - 3.0 * kick_amount
	var spin: bool = is_reloading and not slot.data.reload_per_shell
	sprite.rotation = -TAU * ease(get_reload_progress(), -2.0) if spin else 0.45 * _cycle
	show_behind_parent = direction.y < -0.3
	_update_laser()


func _update_laser() -> void:
	var show_laser: bool = slot != null and slot.data.laser_sight and visible and not is_reloading
	laser.visible = show_laser
	if not show_laser:
		return
	var from: Vector2 = tip.global_position
	var to: Vector2 = from + aim_direction * LASER_LENGTH
	var query := PhysicsRayQueryParameters2D.create(from, to, WORLD_LAYER)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		to = hit["position"]
	laser.points = PackedVector2Array([laser.to_local(from), laser.to_local(to)])


func _fire() -> void:
	var data: WeaponData = slot.data
	slot.ammo -= 1
	fire_timer.start(data.fire_cooldown)
	var count: int = maxi(data.projectiles_per_shot, 1)
	var spread: float = deg_to_rad(data.spread_deg)
	for i in count:
		var angle: float
		if count == 1:
			angle = randf_range(-spread, spread) * 0.5
		else:
			angle = lerpf(-spread * 0.5, spread * 0.5, float(i) / (count - 1)) + randf_range(-0.04, 0.04)
		var bullet := data.projectile_scene.instantiate() as Bullet
		bullet.direction = aim_direction.rotated(angle)
		bullet.speed = data.projectile_speed * (1.0 - randf() * data.speed_variation)
		bullet.damage = data.damage
		bullet.max_distance = data.max_distance
		bullet.knockback = data.knockback
		spawn_parent.add_child(bullet)
		bullet.global_position = tip.global_position
	muzzle_flash.flash()
	_kick = 1.0
	create_tween().tween_property(self, "_kick", 0.0, 0.12)
	sfx_shoot.play()
	ammo_changed.emit(slot)
	fired.emit(data)
	if slot.ammo == 0:
		start_reload()
	elif data.cycle_delay > 0.0:
		_cycle_action(data)


func _on_reload_timeout() -> void:
	var data: WeaponData = slot.data
	if data.reload_per_shell:
		slot.ammo += slot.take_from_reserve(1)
		sfx_reload_step.play()
		ammo_changed.emit(slot)
		if slot.can_reload():
			reload_timer.start(data.reload_time)
			if data.break_action:
				_feed_shell()
			return
	else:
		slot.ammo += slot.take_from_reserve(data.magazine_size - slot.ammo)
		ammo_changed.emit(slot)
	is_reloading = false
	sfx_reload_done.play()
	reloading_changed.emit(false)
	_close_barrel()


func _setup_break_action(data: WeaponData) -> void:
	_stop_tween(_break_tween)
	_stop_tween(_shell_tween)
	loading_shell.visible = false
	_split_gun(false)
	if not data.break_action:
		return
	var size: Vector2 = data.sprite.get_size()
	sprite.region_rect = Rect2(0, 0, data.hinge.x, size.y)
	barrel.texture = data.sprite
	barrel.region_enabled = true
	barrel.region_rect = Rect2(data.hinge.x, 0, size.x - data.hinge.x, size.y)
	barrel.position = data.hinge - data.grip
	barrel.offset = Vector2(0, -data.hinge.y)
	loading_shell.texture = data.loaded_shell_texture


func _split_gun(split: bool) -> void:
	sprite.region_enabled = split
	barrel.visible = split
	if not split:
		barrel.rotation = 0.0


func _swing_barrel(angle: float, duration: float) -> void:
	_stop_tween(_break_tween)
	_break_tween = create_tween()
	_break_tween.tween_property(barrel, "rotation", angle, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if is_zero_approx(angle):
		_break_tween.tween_callback(_split_gun.bind(false))


func _feed_shell() -> void:
	if loading_shell.texture == null:
		return
	_stop_tween(_shell_tween)
	loading_shell.visible = true
	loading_shell.position = Vector2(-7, -3)
	loading_shell.modulate.a = 1.0
	var duration: float = slot.data.reload_time
	_shell_tween = create_tween()
	_shell_tween.tween_interval(duration * 0.25)
	_shell_tween.tween_property(loading_shell, "position:x", 0.0, duration * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_shell_tween.tween_callback(loading_shell.hide)


func _close_barrel() -> void:
	if slot == null or not slot.data.break_action:
		return
	_stop_tween(_shell_tween)
	loading_shell.visible = false
	_swing_barrel(0.0, 0.08)


func _stop_tween(tween: Tween) -> void:
	if tween and tween.is_valid():
		tween.kill()


func _eject_casings(count: int) -> void:
	if count <= 0 or slot.data.casing_texture == null:
		return
	var feet: Vector2 = (owner as Node2D).global_position if owner is Node2D else global_position
	for i in count:
		var casing := casing_scene.instantiate() as Casing
		spawn_parent.add_child(casing)
		casing.global_position = feet + Vector2(0.0, 1.0)
		casing.launch(Vector2(randf_range(-14.0, 14.0), randf_range(-5.0, 5.0)), 12.0, slot.data.casing_texture)
