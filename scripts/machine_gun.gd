class_name MachineGun
extends Weapon

## Machine gun: automatic fire, half the main gun range, ten times less
## damage per bullet and a four times faster reload. White dash tracers.

const PROJECTILE_SCENE: PackedScene = preload("res://scenes/machine_gun_bullet.tscn")


func _init() -> void:
	cooldown = MainGun.COOLDOWN / 4.0
	max_range = MainGun.MAX_RANGE * 0.5
	start_speed = MainGun.START_SPEED
	base_damage = MainGun.BASE_DAMAGE / 10.0
	muzzle_flash_time = MainGun.MUZZLE_FLASH_TIME * 0.5
	projectile_scene = PROJECTILE_SCENE
