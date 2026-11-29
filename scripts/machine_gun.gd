class_name MachineGun
extends Weapon

## Machine gun: automatic fire, half the main gun range, ten times less damage
## per bullet and a four times faster reload. Fires white dash tracers.

const PROJECTILE_SCENE: PackedScene = preload("res://scenes/machine_gun_bullet.tscn")
## Machine-gun hits throw sparks a quarter the size of a cannon hit, so the
## two kinds of impact are distinguishable at a glance.
const IMPACT_SCALE := 0.25


func _init() -> void:
	## Every stat is expressed relative to the main gun, so tuning the cannon
	## automatically keeps the machine gun balanced against it.
	cooldown = MainGun.COOLDOWN / 4.0
	max_range = MainGun.MAX_RANGE * 0.5
	start_speed = MainGun.START_SPEED
	base_damage = MainGun.BASE_DAMAGE / 10.0
	muzzle_flash_time = MainGun.MUZZLE_FLASH_TIME * 0.5
	impact_scale = IMPACT_SCALE
	projectile_scene = PROJECTILE_SCENE
