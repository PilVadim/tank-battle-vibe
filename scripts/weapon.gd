class_name Weapon
extends RefCounted

## Shared weapon data and reload timer. Concrete weapons define their own
## reload time, range, damage and projectile scene in _init().

## Seconds between two shots.
var cooldown := 0.5
## Maximum flight distance in pixels.
var max_range := 900.0
## Muzzle speed in pixels per second.
var start_speed := 780.0
## Damage before distance falloff is applied.
var base_damage := 1.0
## How long the muzzle flash stays visible after a shot.
var muzzle_flash_time := 0.06
## Size of the impact sparks relative to a cannon hit.
var impact_scale := 1.0
var projectile_scene: PackedScene = null

## Time left until the next shot can be fired.
var _cooldown_left := 0.0


func ready_to_fire() -> bool:
	return _cooldown_left <= 0.0


func tick(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)


func consume() -> void:
	_cooldown_left = cooldown
