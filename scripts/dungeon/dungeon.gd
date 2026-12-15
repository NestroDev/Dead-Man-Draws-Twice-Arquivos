extends Node2D

const FLOOR_SOURCE := 0
const WALL_TERRAIN_SET := 0
const WALL_TERRAIN := 0
const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

@export var start_rooms: Array[PackedScene] = []
@export var combat_rooms: Array[PackedScene] = []
@export var exit_rooms: Array[PackedScene] = []
@export var enemy_scenes: Array[PackedScene] = []
@export var spawn_effect: PackedScene
@export var gate_scene: PackedScene
@export var chest_scene: PackedScene = preload("res://scenes/pickups/chest.tscn")
@export var weapon_pool: Array[WeaponData] = [preload("res://resources/data/weapons/shotgun.tres"), preload("res://resources/data/weapons/sniper.tres")]
@export_range(0.0, 1.0) var chest_chance: float = 0.3
@export var themes: Array[FloorTheme] = [
	preload("res://resources/data/floors/canyon.tres"),
	preload("res://resources/data/floors/fort.tres"),
	preload("res://resources/data/floors/town.tres"),
]
@export var rooms_per_floor: PackedInt32Array = PackedInt32Array([6, 8, 10])
@export var cell_size: Vector2i = Vector2i(36, 28)
@export var corridor_width: int = 3
@export var wall_thickness: int = 2
@export var floor_bonus: int = 100
@export var victory_bonus: int = 500

var floor_index: int = 0
var theme: FloorTheme

var _rooms: Dictionary = {}

@onready var floor_tiles: TileMapLayer = $Floor
@onready var world: Node2D = $World
@onready var wall_tiles: TileMapLayer = $World/Walls
@onready var player: Player = $World/Player
@onready var nav_region: NavigationRegion2D = $NavigationRegion2D
@onready var hud: HUD = $HUD
@onready var crosshair: Crosshair = $Crosshair
@onready var restart_timer: Timer = $RestartTimer
@onready var music: AudioStreamPlayer = $Music
@onready var pause_menu: PauseMenu = $PauseMenu
@onready var end_screen: EndScreen = $EndScreen


func _ready() -> void:
	add_to_group(&"navigation_rebake")
	RunStats.start_run()
	hud.bind_player(player)
	crosshair.player = player
	generate_floor(0)


func generate_floor(index: int) -> void:
	floor_index = index
	RunStats.reach_floor(index + 1)
	theme = themes[mini(index, themes.size() - 1)]
	_clear_floor()
	floor_tiles.tile_set = theme.tile_set
	wall_tiles.tile_set = theme.tile_set
	RenderingServer.set_default_clear_color(theme.background_color)
	if music.stream != theme.music:
		music.stream = theme.music
		music.play()
	var count: int = rooms_per_floor[mini(index, rooms_per_floor.size() - 1)]
	var layout: Dictionary = _make_layout(count)
	var cells: Array = layout["cells"]
	var edges: Array = layout["edges"]
	var exit_cell: Vector2i = layout["exit"]

	var floors: Dictionary = {}
	var walls: Dictionary = {}
	var corridor: Dictionary = {}
	var interiors: Dictionary = {}
	for cell in cells:
		var pool: Array[PackedScene] = combat_rooms
		if cell == Vector2i.ZERO:
			pool = start_rooms
		elif cell == exit_cell:
			pool = exit_rooms
		var room := pool.pick_random().instantiate() as Room
		world.add_child(room)
		var offset: Vector2i = _place_room(room, cell)
		interiors[cell] = Rect2i(room.interior_rect().position + offset, room.interior_rect().size)
		_copy_room_tiles(room, offset, floors, walls)
		_rooms[cell] = room

	for edge in edges:
		_connect_rooms(edge[0], edge[1], interiors, floors, walls, corridor)

	for cell in floors:
		walls.erase(cell)
	for cell in floors:
		floor_tiles.set_cell(cell, FLOOR_SOURCE, _pick_floor_tile())
	wall_tiles.set_cells_terrain_connect(walls.keys(), WALL_TERRAIN_SET, WALL_TERRAIN, false)
	_decorate(interiors, floors, walls, corridor)

	var combat: Array = []
	for cell in _rooms:
		_setup_room(_rooms[cell])
		if (_rooms[cell] as Room).type == Room.Type.COMBAT:
			combat.append(_rooms[cell])
	if not combat.is_empty():
		(combat.pick_random() as Room).spawn_chest = true
	_place_player(_rooms[Vector2i.ZERO])
	var banner: String = "ANDAR %d\n%s" % [index + 1, theme.display_name]
	if index == 0:
		banner += "\nACHE A CARROÇA DE SAÍDA"
	hud.show_banner(banner, 3.0 if index == 0 else 2.0)
	await get_tree().process_frame
	_bake_navigation(floors.keys())


func _make_layout(count: int) -> Dictionary:
	var cells: Array[Vector2i] = [Vector2i.ZERO]
	var taken: Dictionary = {Vector2i.ZERO: true}
	var edges: Array = []
	var tries: int = 0
	while cells.size() < count and tries < 1000:
		tries += 1
		var recent: int = maxi(cells.size() - 3, 0)
		var from: Vector2i = cells[randi_range(recent, cells.size() - 1)] if randf() < 0.7 else cells.pick_random()
		var to: Vector2i = from + DIRECTIONS.pick_random()
		if taken.has(to):
			continue
		taken[to] = true
		cells.append(to)
		edges.append([from, to])
	var links: Dictionary = {}
	for e in edges:
		links.get_or_add(e[0], []).append(e[1])
		links.get_or_add(e[1], []).append(e[0])
	var dist: Dictionary = {Vector2i.ZERO: 0}
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	var far: Vector2i = Vector2i.ZERO
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if dist[c] > dist[far]:
			far = c
		for n in links.get(c, []):
			if not dist.has(n):
				dist[n] = dist[c] + 1
				queue.append(n)
	return {"cells": cells, "edges": edges, "exit": far}


func _place_room(room: Room, cell: Vector2i) -> Vector2i:
	var rect: Rect2i = room.interior_rect()
	var room_center: Vector2i = rect.get_center()
	var offset: Vector2i = cell * cell_size - room_center
	room.position = Vector2(offset * 16)
	return offset


func _copy_room_tiles(room: Room, offset: Vector2i, floors: Dictionary, walls: Dictionary) -> void:
	for c in room.floor_layer.get_used_cells():
		floors[c + offset] = true
	for c in room.walls_layer.get_used_cells():
		walls[c + offset] = true
	room.floor_layer.queue_free()
	room.walls_layer.queue_free()


func _connect_rooms(a: Vector2i, b: Vector2i, interiors: Dictionary, floors: Dictionary, walls: Dictionary, corridor: Dictionary) -> void:
	if a.x > b.x or a.y > b.y:
		var t := a
		a = b
		b = t
	var ra: Rect2i = interiors[a]
	var rb: Rect2i = interiors[b]
	@warning_ignore("integer_division")
	var half: int = corridor_width / 2
	var horizontal: bool = a.y == b.y
	var center: int
	var from: int
	var to: int
	if horizontal:
		center = ra.get_center().y
		from = ra.end.x
		to = rb.position.x - 1
	else:
		center = ra.get_center().x
		from = ra.end.y
		to = rb.position.y - 1
	for i in range(from, to + 1):
		for w in range(-half - wall_thickness, half + wall_thickness + 1):
			var cell: Vector2i = Vector2i(i, center + w) if horizontal else Vector2i(center + w, i)
			if absi(w) <= half:
				floors[cell] = true
				corridor[cell] = true
			elif not floors.has(cell):
				walls[cell] = true
	var side: Vector2i = Vector2i.RIGHT if horizontal else Vector2i.DOWN
	var door_a: Vector2i = Vector2i(ra.end.x, center) if horizontal else Vector2i(center, ra.end.y)
	var door_b: Vector2i = Vector2i(rb.position.x - 1, center) if horizontal else Vector2i(center, rb.position.y - 1)
	_rooms[a].doors.append({"side": side, "position": Vector2(door_a * 16) + Vector2(8, 8)})
	_rooms[b].doors.append({"side": -side, "position": Vector2(door_b * 16) + Vector2(8, 8)})


func _pick_floor_tile() -> Vector2i:
	if not theme.rare_floor_tiles.is_empty() and randf() < theme.rare_floor_chance:
		return theme.rare_floor_tiles.pick_random()
	return theme.floor_tiles.pick_random()


func _decorate(interiors: Dictionary, floors: Dictionary, walls: Dictionary, corridor: Dictionary) -> void:
	var blocked: Dictionary = {}
	for c in corridor:
		_block_around(blocked, c, 2)
	for cell in _rooms:
		var room: Room = _rooms[cell]
		for group in ["Props", "Spawns"]:
			var node := room.get_node_or_null(group)
			if node:
				for child in node.get_children():
					_block_around(blocked, _to_cell((child as Node2D).global_position), 2)
		for marker in ["PlayerStart", "ChestSpot", "Exit"]:
			var m := room.get_node_or_null(marker) as Node2D
			if m:
				_block_around(blocked, _to_cell(m.global_position), 3)

	for cell in interiors:
		var rect: Rect2i = interiors[cell]
		var room: Room = _rooms[cell]
		var cells: Array[Vector2i] = []
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				var c := Vector2i(x, y)
				if floors.has(c) and not blocked.has(c):
					cells.append(c)
		cells.shuffle()
		if room.type == Room.Type.COMBAT and not theme.cover.is_empty():
			var covers: int = randi_range(theme.cover_per_room.x, theme.cover_per_room.y)
			for c in cells:
				if covers <= 0:
					break
				if not Rect2i(rect.position + Vector2i(2, 2), rect.size - Vector2i(4, 4)).has_point(c):
					continue
				if not _area_free(c, 1, floors, blocked):
					continue
				var cover := theme.cover.pick_random().instantiate() as Node2D
				world.add_child(cover)
				cover.position = Vector2(c * 16) + Vector2(8, 12)
				_block_around(blocked, c, 2)
				covers -= 1
		var want: int = 0 if room.type != Room.Type.COMBAT else randi_range(theme.obstacles_per_room.x, theme.obstacles_per_room.y)
		for c in cells:
			if want <= 0 or theme.obstacles.is_empty():
				break
			if not Rect2i(rect.position + Vector2i(2, 2), rect.size - Vector2i(4, 4)).has_point(c):
				continue
			if not _area_free(c, 2, floors, blocked):
				continue
			_spawn_obstacle(theme.obstacles.pick_random(), c)
			_block_around(blocked, c, 3)
			want -= 1
		var small: int = randi_range(theme.decor_per_room.x, theme.decor_per_room.y)
		for c in cells:
			if small <= 0 or theme.decor.is_empty():
				break
			if blocked.has(c) or not _area_free(c, 1, floors, {}):
				continue
			_spawn_decor(theme.decor.pick_random(), c)
			blocked[c] = true
			small -= 1

	for c in corridor:
		if not theme.decor.is_empty() and randf() < theme.corridor_decor_chance and _area_free(c, 1, floors, {}):
			_spawn_decor(theme.decor.pick_random(), c)

	if theme.wall_decor_chance > 0.0 and not theme.wall_decor.is_empty():
		for c in walls:
			var below: Vector2i = c + Vector2i.DOWN
			if floors.has(below) and not corridor.has(below) and not _near(corridor, below, 3) and randf() < theme.wall_decor_chance:
				_spawn_wall_decor(theme.wall_decor.pick_random(), c)


func _spawn_decor(region: Rect2, cell: Vector2i) -> void:
	var sprite := _make_sprite(region)
	sprite.z_index = -5
	sprite.position = Vector2(cell * 16) + Vector2(8 + randf_range(-4, 4), 12 + randf_range(-3, 2))
	world.add_child(sprite)


func _spawn_obstacle(region: Rect2, cell: Vector2i) -> void:
	var body := StaticBody2D.new()
	body.position = Vector2(cell * 16) + Vector2(8, 12)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(maxf(region.size.x * 0.7, 8.0), clampf(region.size.y * 0.3, 6.0, 12.0))
	shape.shape = rect
	shape.position = Vector2(0, -rect.size.y * 0.5)
	body.add_child(shape)
	body.add_child(_make_sprite(region))
	world.add_child(body)


func _spawn_wall_decor(region: Rect2, wall_cell: Vector2i) -> void:
	var sprite := _make_sprite(region, false)
	sprite.position = Vector2(wall_cell * 16) + Vector2(8, 15)
	world.add_child(sprite)


func _make_sprite(region: Rect2, allow_flip: bool = true) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = theme.decor_texture
	sprite.region_enabled = true
	sprite.region_rect = region
	sprite.centered = false
	sprite.offset = Vector2(-roundf(region.size.x * 0.5), -region.size.y)
	sprite.flip_h = allow_flip and randf() < 0.5
	return sprite


func _to_cell(pos: Vector2) -> Vector2i:
	return Vector2i(floori(pos.x / 16.0), floori(pos.y / 16.0))


func _block_around(blocked: Dictionary, cell: Vector2i, radius: int) -> void:
	for y in range(-radius, radius + 1):
		for x in range(-radius, radius + 1):
			blocked[cell + Vector2i(x, y)] = true


func _area_free(cell: Vector2i, radius: int, floors: Dictionary, blocked: Dictionary) -> bool:
	for y in range(-radius, radius + 1):
		for x in range(-radius, radius + 1):
			var c: Vector2i = cell + Vector2i(x, y)
			if not floors.has(c) or blocked.has(c):
				return false
	return true


func _near(cells: Dictionary, cell: Vector2i, radius: int) -> bool:
	for y in range(-radius, radius + 1):
		for x in range(-radius, radius + 1):
			if cells.has(cell + Vector2i(x, y)):
				return true
	return false


func _bake_navigation(floor_cells: Array) -> void:
	var bounds := Rect2i(floor_cells[0], Vector2i.ONE)
	for c in floor_cells:
		bounds = bounds.expand(c)
	var r := Rect2(Vector2(bounds.position * 16) - Vector2(32, 32), Vector2(bounds.size * 16) + Vector2(80, 80))
	var poly: NavigationPolygon = nav_region.navigation_polygon
	poly.clear_outlines()
	poly.add_outline(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]))
	nav_region.bake_navigation_polygon()


func rebake_navigation() -> void:
	await get_tree().process_frame
	if not nav_region.is_baking():
		nav_region.bake_navigation_polygon()


func _setup_room(room: Room) -> void:
	room.enemy_scenes = theme.enemy_scenes if not theme.enemy_scenes.is_empty() else enemy_scenes
	room.spawn_effect = spawn_effect
	room.gate_scene = gate_scene
	room.spawn_parent = world
	room.extra_enemies = floor_index
	room.chest_scene = chest_scene
	room.chest_weapons = weapon_pool
	room.spawn_chest = randf() < chest_chance
	if room.type == Room.Type.EXIT:
		room.exit_reached.connect(_on_exit_reached, CONNECT_ONE_SHOT)


func _place_player(start_room: Room) -> void:
	var marker := start_room.get_node_or_null("PlayerStart") as Node2D
	player.global_position = marker.global_position if marker else start_room.global_position
	player.velocity = Vector2.ZERO
	player.camera.reset_smoothing()


func _clear_floor() -> void:
	_rooms.clear()
	floor_tiles.clear()
	wall_tiles.clear()
	for child in world.get_children():
		if child != player and child != wall_tiles:
			child.queue_free()


func _on_exit_reached() -> void:
	RunStats.add_score(floor_bonus * (floor_index + 1))
	if floor_index + 1 < themes.size():
		generate_floor.call_deferred(floor_index + 1)
	else:
		RunStats.add_score(victory_bonus)
		pause_menu.enabled = false
		end_screen.show_result.call_deferred(true)


func _on_player_died_for_good() -> void:
	pause_menu.enabled = false
	restart_timer.start()


func _on_restart_timer_timeout() -> void:
	end_screen.show_result(false)
