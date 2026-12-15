extends Node

signal changed

const SAVE_PATH := "user://save.cfg"

var score: int = 0
var kills: int = 0
var time: float = 0.0
var floor_reached: int = 1
var running: bool = false
var victory: bool = false
var best_score: int = 0
var new_record: bool = false


func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		best_score = int(config.get_value("records", "best_score", 0))


func _process(delta: float) -> void:
	if running:
		time += delta


func start_run() -> void:
	score = 0
	kills = 0
	time = 0.0
	floor_reached = 1
	victory = false
	new_record = false
	running = true
	changed.emit()


func add_kill(bounty: int) -> void:
	kills += 1
	score += bounty
	changed.emit()


func add_score(amount: int) -> void:
	score += amount
	changed.emit()


func reach_floor(number: int) -> void:
	floor_reached = number
	changed.emit()


func end_run(won: bool) -> void:
	running = false
	victory = won
	new_record = score > best_score
	if new_record:
		best_score = score
		var config := ConfigFile.new()
		config.set_value("records", "best_score", best_score)
		config.save(SAVE_PATH)
	changed.emit()


func reset_save() -> void:
	best_score = 0
	new_record = false
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)
	changed.emit()


func format_time() -> String:
	return "%02d:%02d" % [floori(time / 60.0), int(time) % 60]
