class_name TankAI
extends TankController

## Very simple random AI: picks new throttle/steering and turret angles
## on timers, then fires occasionally without locking onto the player.

var _throttle := 1.0
var _steer := 0.0
var _move_timer := 0.0
var _aim_timer := 0.0
var _machine_gun_aim_timer := 0.0
var _fire_timer := 0.0
var _burst_timer := 0.0
var _burst_left := 0.0
var _target_turret_angle := 0.0
var _target_machine_gun_angle := 0.0
var _initialized := false


func _ready() -> void:
	_steer = randf_range(-0.7, 0.7)
	_move_timer = randf_range(0.2, 0.9)
	_aim_timer = randf_range(0.1, 0.7)
	_machine_gun_aim_timer = randf_range(0.1, 0.4)
	_fire_timer = randf_range(1.4, 2.8)
	_burst_timer = randf_range(1.5, 4.0)


func update(tank, delta: float) -> void:
	if not _initialized:
		_initialized = true
		_target_turret_angle = tank.turret_angle + randf_range(-PI, PI)
		_target_machine_gun_angle = tank.machine_gun_angle + randf_range(-PI, PI)

	_move_timer -= delta
	if _move_timer <= 0.0:
		_move_timer = randf_range(0.7, 1.9)
		_steer = randf_range(-0.8, 0.8)
		_throttle = -1.0 if randf() < 0.22 else 1.0

	_aim_timer -= delta
	if _aim_timer <= 0.0:
		_aim_timer = randf_range(0.8, 1.8)
		_target_turret_angle = tank.turret_angle + randf_range(-1.6, 1.6)

	# The machine-gun turret picks new targets more often because it turns
	# much faster than the main turret.
	_machine_gun_aim_timer -= delta
	if _machine_gun_aim_timer <= 0.0:
		_machine_gun_aim_timer = randf_range(0.3, 0.8)
		_target_machine_gun_angle = tank.machine_gun_angle + randf_range(-1.2, 1.2)

	_update_machine_gun(tank, delta)

	tank.set_drive_input(_throttle, _steer)
	tank.set_turret_target(_target_turret_angle)
	tank.set_machine_gun_target(_target_machine_gun_angle)

	_fire_timer -= delta
	if _fire_timer <= 0.0:
		_fire_timer = randf_range(1.5, 3.4)
		tank.request_fire()


func _update_machine_gun(tank, delta: float) -> void:
	if _burst_left > 0.0:
		_burst_left = maxf(_burst_left - delta, 0.0)
		tank.set_machine_gun_trigger(_burst_left > 0.0)
		return
	_burst_timer -= delta
	if _burst_timer <= 0.0:
		_burst_timer = randf_range(2.5, 5.5)
		_burst_left = randf_range(0.5, 1.2)
		tank.set_machine_gun_trigger(true)
	else:
		tank.set_machine_gun_trigger(false)
