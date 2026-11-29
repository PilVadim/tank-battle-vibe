class_name AIWanderer
extends TankAI

## The original random opponent, kept as the easy behaviour: it changes
## throttle, steering and both turret targets on independent timers. It still
## never locks onto the player on purpose, but it no longer shoots at walls:
## the cannon only fires when the sweeping turret happens to cross the player,
## and it turns away from the border instead of grinding along it.

## Chance to switch from forward to reverse when a new driving phase starts.
const REVERSE_CHANCE := 0.22
## Wall push that counts as "too close to the border" and overrides driving.
const WALL_ESCAPE := 0.35
## Turret error to the player that makes a stray sweep worth a shot.
const STRAY_FIRE_TOLERANCE := 0.12

var _throttle := 1.0
var _steer := 0.0
var _move_timer := 0.0
var _aim_timer := 0.0
var _machine_gun_aim_timer := 0.0
var _stray_fire_timer := 0.0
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
	_stray_fire_timer = randf_range(1.4, 2.8)
	_burst_timer = randf_range(1.5, 4.0)


func _think(tank: Tank, delta: float) -> void:
	if not _initialized:
		_initialized = true
		# Start from the tank's spawn direction instead of snapping the
		# turrets to a fixed world angle.
		_target_turret_angle = tank.turret_angle + randf_range(-PI, PI)
		_target_machine_gun_angle = tank.machine_gun_angle + randf_range(-PI, PI)

	_update_driving(tank, delta)
	_update_aiming(tank, delta)
	_update_machine_gun(tank, delta)

	tank.set_turret_target(_target_turret_angle)
	tank.set_machine_gun_target(_target_machine_gun_angle)


func _update_driving(tank: Tank, delta: float) -> void:
	_move_timer -= delta
	if _move_timer <= 0.0:
		_move_timer = randf_range(0.7, 1.9)
		_steer = randf_range(-0.8, 0.8)
		_throttle = -1.0 if randf() < REVERSE_CHANCE else 1.0

	var push := _wall_push(tank)
	if push.length() > WALL_ESCAPE:
		# Forget the random phase and head back inside the field.
		_drive(tank, push, 1.0)
		_throttle = 1.0
		_steer = 0.0
		_move_timer = maxf(_move_timer, 0.4)
		return
	tank.set_drive_input(_throttle, _steer)


func _update_aiming(tank: Tank, delta: float) -> void:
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

	_stray_fire_timer -= delta
	if _stray_fire_timer <= 0.0:
		_stray_fire_timer = randf_range(1.5, 3.4)
		if _turret_faces_player(tank):
			tank.request_fire()


## True when the random turret sweep happens to cross the player. This is what
## stops the wanderer from shooting into empty space.
func _turret_faces_player(tank: Tank) -> bool:
	var player := _player()
	if player == null:
		return false
	var to_player := (player.global_position - tank.global_position).angle()
	return absf(wrapf(to_player - tank.turret_angle, -PI, PI)) <= STRAY_FIRE_TOLERANCE


## Runs occasional machine-gun bursts. The main gun stays locked while a burst
## is active, matching the player's controls. This behaviour keeps its bursts
## even when they block a cannon shot: it is supposed to be careless.
func _update_machine_gun(tank: Tank, delta: float) -> void:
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
