class_name Room
extends Node2D

signal cleared(room: Room)
signal exit_reached

enum Type { START, COMBAT, EXIT }

@export var type: Type = Type.COMBAT
@export var waves: int = 1
@export var enemies_per_wave: int = 3

var enemy_scenes: Array[PackedScene] = []
var spawn_effect: PackedScene
var gate_scene: PackedScene
var extra_enemies: int = 0
var spawn_parent: Node2D
var chest_scene: PackedScene
var chest_weapons: Array[WeaponData] = []
var spawn_chest: bool = false
var doors: Array[Dictionary] = []

var is_cleared: bool = false
var _active: bool = false
var _alive: int = 0
var _wave: int = 0
var _gates: Array[Node2D] = []

@onready var floor_layer: TileMapLayer = $Floor
@onready var walls_layer: TileMapLayer = $Walls
@onready var spawns: Node2D = $Spawns
@onready var trigger: Area2D = $Trigger


func _ready() -> void:
	if type != Type.COMBAT:
		is_cleared = true


func interior_rect() -> Rect2i:
	return floor_layer.get_used_rect()


func _on_trigger_body_entered(body: Node2D) -> void:
	if body is Player and not is_cleared and not _active and type == Type.COMBAT:
		_active = true
		_start_combat.call_deferred()


func _start_combat() -> void:
	for door in doors:
		var gate := gate_scene.instantiate() as Node2D
		gate.set("vertical", (door["side"] as Vector2i).x != 0)
		spawn_parent.add_child(gate)
		gate.global_position = door["position"]
		_gates.append(gate)
	_next_wave()


func _next_wave() -> void:
	_wave += 1
	var count: int = enemies_per_wave + extra_enemies
	_alive = count
	var player := get_tree().get_first_node_in_group(&"player") as Node2D
	var points: Array[Vector2] = []
	for marker in spawns.get_children():
		var p: Vector2 = (marker as Node2D).global_position
		if player == null or p.distance_to(player.global_position) > 70.0:
			points.append(p)
	if points.is_empty():
		for marker in spawns.get_children():
			points.append((marker as Node2D).global_position)
	var counts: Dictionary = {}
	for i in count:
		_spawn(_pick_enemy(counts), points.pick_random() + Vector2(randf_range(-10, 10), randf_range(-10, 10)), i * 0.3)


func _pick_enemy(counts: Dictionary) -> Enemy:
	var pool: Array[PackedScene] = enemy_scenes.duplicate()
	pool.shuffle()
	for scene in pool:
		var enemy := scene.instantiate() as Enemy
		if enemy.max_per_wave <= 0 or counts.get(scene, 0) < enemy.max_per_wave:
			counts[scene] = counts.get(scene, 0) + 1
			return enemy
		enemy.free()
	return enemy_scenes[0].instantiate() as Enemy


func _spawn(enemy: Enemy, pos: Vector2, delay: float) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	if spawn_effect:
		var fx := spawn_effect.instantiate() as Node2D
		spawn_parent.add_child(fx)
		fx.global_position = pos
	await get_tree().create_timer(0.6).timeout
	if not is_inside_tree():
		enemy.free()
		return
	spawn_parent.add_child(enemy)
	enemy.global_position = pos
	enemy.died.connect(_on_enemy_died)


func _on_enemy_died(_enemy: Enemy) -> void:
	_alive -= 1
	if _alive > 0:
		return
	if _wave < waves:
		await get_tree().create_timer(0.8).timeout
		_next_wave()
	else:
		_finish_combat()


func _finish_combat() -> void:
	_active = false
	is_cleared = true
	for gate in _gates:
		if is_instance_valid(gate) and gate.has_method("open"):
			gate.call("open")
	_gates.clear()
	if spawn_chest and chest_scene:
		_spawn_chest.call_deferred()
	cleared.emit(self)


func _spawn_chest() -> void:
	var chest := chest_scene.instantiate() as Chest
	if not chest_weapons.is_empty():
		chest.weapon_pool = chest_weapons
	spawn_parent.add_child(chest)
	var spot := get_node_or_null("ChestSpot") as Node2D
	chest.global_position = spot.global_position if spot else global_position


func _on_exit_reached() -> void:
	exit_reached.emit()
