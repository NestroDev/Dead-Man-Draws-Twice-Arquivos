class_name EndScreen
extends CanvasLayer

const TITLE_SCENE := "res://scenes/ui/title_screen.tscn"

@export var victory_sound: AudioStream
@export var defeat_sound: AudioStream

@onready var title: Label = %Header
@onready var message: Label = %Message
@onready var stats: Label = %Stats
@onready var record: Label = %Record
@onready var restart_button: Button = %RestartButton
@onready var sound: AudioStreamPlayer = $Sound


func _ready() -> void:
	hide()


func show_result(won: bool) -> void:
	RunStats.end_run(won)
	if won:
		title.text = "PROCURADOS ABATIDOS!"
		title.add_theme_color_override(&"font_color", Color(1, 0.88, 0.54))
		message.text = "Você atravessou os três andares e cobrou todas as recompensas."
		sound.stream = victory_sound
	else:
		title.text = "MORTO DE VEZ"
		title.add_theme_color_override(&"font_color", Color(0.84, 0.27, 0.36))
		message.text = "Nem a segunda vida bastou. O oeste não perdoa."
		sound.stream = defeat_sound
	stats.text = "RECOMPENSA: $%d\nINIMIGOS ABATIDOS: %d\nANDAR ALCANÇADO: %d de 3\nTEMPO: %s" % [
		RunStats.score, RunStats.kills, RunStats.floor_reached, RunStats.format_time()]
	record.visible = RunStats.new_record
	show()
	get_tree().paused = true
	if sound.stream:
		sound.play()
	restart_button.grab_focus()


func _on_restart_button_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_menu_button_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(TITLE_SCENE)
