class_name HUD
extends CanvasLayer

const HEART_FULL: Texture2D = preload("res://assets/sprites/ui/heart_full.png")
const HEART_EMPTY: Texture2D = preload("res://assets/sprites/ui/heart_empty.png")
const HAT: Texture2D = preload("res://assets/sprites/ui/hat.png")

var player: Player

@onready var hearts: HBoxContainer = %Hearts
@onready var hats: HBoxContainer = %Hats
@onready var bullets: HBoxContainer = %Bullets
@onready var weapon_icon: TextureRect = %WeaponIcon
@onready var reserve_label: Label = %Reserve
@onready var infinity_icon: TextureRect = %Infinity
@onready var reload_bar: TextureProgressBar = %ReloadBar
@onready var score_label: Label = %Score
@onready var floor_label: Label = %FloorInfo
@onready var time_label: Label = %Time
@onready var wave_label: Label = %Wave
@onready var banner: Label = %Banner

var _banner_tween: Tween


func _ready() -> void:
	RunStats.changed.connect(_on_stats_changed)
	_on_stats_changed()


func bind_player(p: Player) -> void:
	player = p
	player.health.health_changed.connect(_on_health_changed)
	player.weapon.ammo_changed.connect(_on_ammo_changed)
	player.weapon.reloading_changed.connect(_on_reloading_changed)
	player.lives_changed.connect(_on_lives_changed)
	_on_health_changed(player.health.current, player.health.max_health)
	_on_ammo_changed(player.weapon.slot)
	_on_lives_changed(player.revives_left)
	_on_reloading_changed(player.weapon.is_reloading)


func _process(_delta: float) -> void:
	time_label.text = RunStats.format_time()
	if reload_bar.visible:
		reload_bar.value = player.weapon.get_reload_progress()


func show_wave(number: int) -> void:
	wave_label.text = "ONDA %d" % number
	wave_label.visible = true
	wave_label.scale = Vector2(1.6, 1.6)
	create_tween().tween_property(wave_label, "scale", Vector2.ONE, 0.3) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func show_banner(text: String, duration: float = 2.0) -> void:
	banner.text = text
	banner.visible = true
	banner.modulate.a = 0.0
	if _banner_tween:
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.tween_property(banner, "modulate:a", 1.0, 0.25)
	_banner_tween.tween_interval(duration)
	_banner_tween.tween_property(banner, "modulate:a", 0.0, 0.5)
	_banner_tween.tween_callback(banner.hide)


func _on_health_changed(current: int, max_value: int) -> void:
	_fill_row(hearts, max_value, current, HEART_FULL, HEART_EMPTY)


func _on_ammo_changed(slot: WeaponSlot) -> void:
	if slot == null:
		return
	var data: WeaponData = slot.data
	weapon_icon.texture = data.sprite
	_fill_row(bullets, data.magazine_size, slot.ammo, data.ammo_icon_full, data.ammo_icon_empty)
	infinity_icon.visible = slot.has_infinite_reserve()
	reserve_label.visible = not slot.has_infinite_reserve()
	reserve_label.text = str(slot.reserve)


func _on_lives_changed(revives_left: int) -> void:
	_fill_row(hats, revives_left, revives_left, HAT, HAT)


func _on_reloading_changed(is_reloading: bool) -> void:
	reload_bar.visible = is_reloading
	reload_bar.value = 0.0


func _on_stats_changed() -> void:
	score_label.text = "$%d" % RunStats.score
	floor_label.text = "ANDAR %d/3" % RunStats.floor_reached


func _fill_row(row: HBoxContainer, total: int, filled: int, full: Texture2D, empty: Texture2D) -> void:
	while row.get_child_count() < total:
		var icon := TextureRect.new()
		icon.stretch_mode = TextureRect.STRETCH_KEEP
		row.add_child(icon)
	while row.get_child_count() > total:
		var extra := row.get_child(row.get_child_count() - 1)
		row.remove_child(extra)
		extra.queue_free()
	for i in total:
		(row.get_child(i) as TextureRect).texture = full if i < filled else empty
