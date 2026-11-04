class_name Weapon
extends RefCounted

## Shared weapon data and reload timer. Concrete weapons define their own
## reload time, range, damage and projectile scene in _init().

var cooldown := 0.5
var max_range := 900.0
var start_speed := 780.0
var base_damage := 1.0
var muzzle_flash_time := 0.06
var projectile_scene: PackedScene = null

var _cooldown_left := 0.0


func ready_to_fire() -> bool:
	return _cooldown_left <= 0.0


func tick(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)


func consume() -> void:
	_cooldown_left = cooldown
