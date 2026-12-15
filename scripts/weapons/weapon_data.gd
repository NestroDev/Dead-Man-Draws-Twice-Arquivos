class_name WeaponData
extends Resource

@export var display_name: String = "Arma"

@export_group("Visual")
@export var sprite: Texture2D
@export var grip: Vector2 = Vector2(2, 4)
@export var muzzle: Vector2 = Vector2(14, 1.5)
@export var ammo_icon_full: Texture2D
@export var ammo_icon_empty: Texture2D
@export var casing_texture: Texture2D
@export var break_action: bool = false
@export var hinge: Vector2 = Vector2(9, 3)
@export var loaded_shell_texture: Texture2D

@export_group("Disparo")
@export var automatic: bool = false
@export var fire_cooldown: float = 0.2
@export var projectile_scene: PackedScene
@export var projectiles_per_shot: int = 1
@export var spread_deg: float = 5.0
@export var projectile_speed: float = 280.0
@export_range(0.0, 0.5) var speed_variation: float = 0.0
@export var damage: int = 1
@export var max_distance: float = 0.0
@export var knockback: float = 70.0

@export_group("Munição")
@export var magazine_size: int = 6
@export var reload_per_shell: bool = false
@export var reload_time: float = 1.0
@export var max_reserve: int = -1

@export_group("Sensação")
@export var recoil_push: float = 25.0
@export var shake: float = 1.5
@export var kick: float = 1.0
@export var cycle_delay: float = 0.0
@export var cycle_sound: AudioStream
@export var laser_sight: bool = false
@export var camera_reach: float = 0.0

@export_group("Sons")
@export var shoot_sound: AudioStream
@export var reload_start_sound: AudioStream
@export var reload_step_sound: AudioStream
@export var reload_done_sound: AudioStream
