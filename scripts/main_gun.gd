class_name MainGun
extends Weapon

## Main cannon: single shot, full range and full damage. Its constants are
## public so the machine gun can derive its own stats from them.

const COOLDOWN := 0.275
const MAX_RANGE := 900.0
const START_SPEED := 780.0
const BASE_DAMAGE := 1.0
const MUZZLE_FLASH_TIME := 0.06
const PROJECTILE_SCENE: PackedScene = preload("res://scenes/bullet.tscn")


func _init() -> void:
	cooldown = COOLDOWN
	max_range = MAX_RANGE
	start_speed = START_SPEED
	base_damage = BASE_DAMAGE
	muzzle_flash_time = MUZZLE_FLASH_TIME
	projectile_scene = PROJECTILE_SCENE
