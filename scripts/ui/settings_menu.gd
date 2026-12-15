class_name SettingsMenu
extends CanvasLayer

signal closed

@onready var fullscreen_check: CheckButton = %FullscreenCheck
@onready var shake_check: CheckButton = %ShakeCheck
@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SfxSlider
@onready var back_button: Button = %BackButton
@onready var reset_button: Button = %ResetButton
@onready var menu: MenuController = $MenuController


func _ready() -> void:
	hide()
	fullscreen_check.visible = Settings.can_toggle_fullscreen()
	music_slider.set_meta(&"pointer_anchor", %MusicLabel)
	sfx_slider.set_meta(&"pointer_anchor", %SfxLabel)


func open() -> void:
	fullscreen_check.set_pressed_no_signal(Settings.is_fullscreen())
	shake_check.set_pressed_no_signal(Settings.screen_shake)
	music_slider.set_value_no_signal(Settings.music_volume)
	sfx_slider.set_value_no_signal(Settings.sfx_volume)
	_set_reset_text("APAGAR RECORDE")
	show()
	menu.focus_first()


func close() -> void:
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		close()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and visible:
		close()


func _on_fullscreen_check_toggled(pressed: bool) -> void:
	Settings.set_fullscreen(pressed)


func _on_shake_check_toggled(pressed: bool) -> void:
	Settings.set_screen_shake(pressed)


func _on_music_slider_value_changed(value: float) -> void:
	Settings.set_music_volume(value)


func _on_sfx_slider_value_changed(value: float) -> void:
	Settings.set_sfx_volume(value)


func _on_back_button_pressed() -> void:
	close()


func _on_reset_button_pressed() -> void:
	if reset_button.get_meta(&"confirming", false):
		RunStats.reset_save()
		_set_reset_text("RECORDE APAGADO")
	elif RunStats.best_score > 0:
		_set_reset_text("TEM CERTEZA?")
		reset_button.set_meta(&"confirming", true)
	else:
		_set_reset_text("NADA PARA APAGAR")


func _on_reset_button_focus_exited() -> void:
	if reset_button.get_meta(&"confirming", false):
		_set_reset_text("APAGAR RECORDE")


func _set_reset_text(text: String) -> void:
	reset_button.text = text
	reset_button.set_meta(&"confirming", false)
