extends Control

const GAME_SCENE := "res://scenes/main/main.tscn"

var _leaving: bool = false

@onready var title: Label = %Title
@onready var play_button: Button = %PlayButton
@onready var controls_button: Button = %ControlsButton
@onready var settings_button: Button = %SettingsButton
@onready var quit_button: Button = %QuitButton
@onready var settings_menu: SettingsMenu = $SettingsMenu
@onready var buttons: VBoxContainer = $Buttons
@onready var controls_panel: PanelContainer = %ControlsPanel
@onready var back_button: Button = %BackButton
@onready var best_label: Label = %Best
@onready var fade: ColorRect = %Fade
@onready var tumbleweed: Sprite2D = %Tumbleweed
@onready var tumbleweed_timer: Timer = $TumbleweedTimer
@onready var music: AudioStreamPlayer = $Music


func _ready() -> void:
	get_tree().paused = false
	RenderingServer.set_default_clear_color(Color(0.13, 0.08, 0.1))
	quit_button.visible = not OS.has_feature("web")
	best_label.text = "MAIOR RECOMPENSA: $%d" % RunStats.best_score
	controls_panel.hide()
	fade.color.a = 1.0
	create_tween().tween_property(fade, "color:a", 0.0, 0.5)
	title.scale = Vector2(1.15, 1.15)
	title.modulate.a = 0.0
	var intro := create_tween().set_parallel()
	intro.tween_property(title, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	intro.tween_property(title, "modulate:a", 1.0, 0.4)
	play_button.grab_focus.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if controls_panel.visible:
			_on_back_button_pressed()
		elif not settings_menu.visible:
			get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if controls_panel.visible and (event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause")):
		get_viewport().set_input_as_handled()
		_on_back_button_pressed()


func _on_play_button_pressed() -> void:
	if _leaving:
		return
	_leaving = true
	buttons.process_mode = Node.PROCESS_MODE_DISABLED
	var out := create_tween().set_parallel()
	out.tween_property(fade, "color:a", 1.0, 0.45)
	out.tween_property(music, "volume_db", -40.0, 0.45)
	out.chain().tween_callback(get_tree().change_scene_to_file.bind(GAME_SCENE))


func _on_controls_button_pressed() -> void:
	controls_panel.show()
	buttons.hide()
	back_button.grab_focus()


func _on_back_button_pressed() -> void:
	controls_panel.hide()
	buttons.show()
	controls_button.grab_focus()


func _on_settings_button_pressed() -> void:
	buttons.hide()
	settings_menu.open()


func _on_settings_closed() -> void:
	best_label.text = "MAIOR RECOMPENSA: $%d" % RunStats.best_score
	buttons.show()
	settings_button.grab_focus()


func _on_quit_button_pressed() -> void:
	get_tree().quit()


func _on_tumbleweed_timer_timeout() -> void:
	var from_left: bool = randf() < 0.5
	var start_x: float = -20.0 if from_left else 340.0
	var end_x: float = 340.0 if from_left else -20.0
	var duration: float = randf_range(3.5, 5.0)
	tumbleweed.position = Vector2(start_x, 158)
	var roll := create_tween().set_parallel()
	roll.tween_property(tumbleweed, "position:x", end_x, duration)
	roll.tween_property(tumbleweed, "rotation", TAU * 4.0 * (1.0 if from_left else -1.0), duration).from(0.0)
	var hop := create_tween().set_loops(int(duration / 0.5))
	hop.tween_property(tumbleweed, "position:y", 152.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.tween_property(tumbleweed, "position:y", 158.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tumbleweed_timer.start(duration + randf_range(3.0, 7.0))
