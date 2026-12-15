class_name PauseMenu
extends CanvasLayer

const TITLE_SCENE := "res://scenes/ui/title_screen.tscn"

@export var settings_menu: SettingsMenu

var enabled: bool = true

@onready var panel: PanelContainer = $Panel
@onready var continue_button: Button = %ContinueButton
@onready var settings_button: Button = %SettingsButton
@onready var quit_button: Button = %QuitButton


func _ready() -> void:
	hide()
	quit_button.visible = not OS.has_feature("web")
	if settings_menu:
		settings_menu.closed.connect(_on_settings_closed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") or (visible and event.is_action_pressed(&"ui_cancel")):
		get_viewport().set_input_as_handled()
		toggle()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if settings_menu and settings_menu.visible:
			return
		toggle()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and OS.has_feature("mobile") and not visible:
		open()


func toggle() -> void:
	if visible:
		close()
	elif enabled and not get_tree().paused:
		open()


func open() -> void:
	if not enabled or get_tree().paused:
		return
	show()
	panel.show()
	get_tree().paused = true
	RunStats.running = false
	continue_button.grab_focus()


func close() -> void:
	hide()
	get_tree().paused = false
	RunStats.running = true


func _on_continue_button_pressed() -> void:
	close()


func _on_settings_button_pressed() -> void:
	panel.hide()
	settings_menu.open()


func _on_settings_closed() -> void:
	if visible:
		panel.show()
		settings_button.grab_focus()


func _on_menu_button_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(TITLE_SCENE)


func _on_quit_button_pressed() -> void:
	get_tree().quit()
