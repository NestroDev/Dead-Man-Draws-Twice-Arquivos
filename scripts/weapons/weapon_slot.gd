class_name WeaponSlot
extends RefCounted

var data: WeaponData
var ammo: int
var reserve: int


func _init(weapon_data: WeaponData) -> void:
	data = weapon_data
	ammo = data.magazine_size
	reserve = data.max_reserve


func has_infinite_reserve() -> bool:
	return data.max_reserve < 0


func can_reload() -> bool:
	return ammo < data.magazine_size and (has_infinite_reserve() or reserve > 0)


func take_from_reserve(amount: int) -> int:
	if has_infinite_reserve():
		return amount
	var taken: int = mini(amount, reserve)
	reserve -= taken
	return taken
