class_name FloorTheme
extends Resource

@export var display_name: String = "ANDAR"
@export var tile_set: TileSet
@export var floor_tiles: Array[Vector2i] = []
@export var rare_floor_tiles: Array[Vector2i] = []
@export_range(0.0, 1.0) var rare_floor_chance: float = 0.08
@export var music: AudioStream
@export var background_color: Color = Color(0.17, 0.11, 0.18)
@export var enemy_scenes: Array[PackedScene] = []

@export_group("Decoração")
@export var decor_texture: Texture2D
@export var decor: Array[Rect2] = []
@export var obstacles: Array[Rect2] = []
@export var wall_decor: Array[Rect2] = []
@export var cover: Array[PackedScene] = []
@export var cover_per_room: Vector2i = Vector2i(3, 5)
@export var decor_per_room: Vector2i = Vector2i(6, 12)
@export var obstacles_per_room: Vector2i = Vector2i(1, 3)
@export_range(0.0, 1.0) var wall_decor_chance: float = 0.0
@export_range(0.0, 1.0) var corridor_decor_chance: float = 0.04
