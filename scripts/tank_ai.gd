class_name TankAI
extends TankController

## Base class for every enemy driver. It owns the parts that all behaviours
## share: finding the player, turning a world direction into track input,
## keeping away from the border and from other enemies, leading the shot for
## the projectile's deceleration, and holding fire until the turret is on
## target. Concrete behaviours override _think().
##
## The three tuning values below are the difficulty knobs. The cannon reloads
## in 0.275 s, which is lethal in AI hands, so enemies pace their own shots
## and aim with a small random error.

## Main turret error, in radians, that counts as on target.
var aim_tolerance := 0.06
## Random offset applied to every shot, in radians. The bigger, the more the
## enemy misses a moving player.
var aim_jitter := 0.06
## Minimum time between shots, on top of the cannon reload.
var fire_interval := 1.2
## The machine gun only sprays inside this distance, so the cannon stays the
## long-range weapon and the screen does not fill with tracers.
var machine_gun_range := 260.0

## Playable square of the arena, matching the inner faces of the border walls.
const ARENA_HALF := 450.0
## Enemy hull centres stay inside this square so they cannot grind the border.
const ARENA_LIMIT := 405.0
## Distance from the border at which wall avoidance starts pushing inward.
const WALL_MARGIN := 80.0
## Enemies push away from each other inside this radius.
const SEPARATION_RADIUS := 120.0
## How strongly the hull turns toward the requested heading.
const STEER_GAIN := 1.8
const WALL_PUSH_WEIGHT := 2.0
const SEPARATION_WEIGHT := 1.2
## A destination closer than this is treated as reached.
const ARRIVE_DISTANCE := 24.0

var _target: Tank = null
var _aim_offset := 0.0
var _aim_ready := false
var _fire_timer := 0.0


func update(tank: Tank, delta: float) -> void:
	_think(tank, delta)


## Override in a concrete behaviour.
func _think(_tank: Tank, _delta: float) -> void:
	pass


## The living player, or null once the match is over.
func _player() -> Tank:
	if is_instance_valid(_target) and not _target.disabled:
		return _target
	_target = null
	for node in get_tree().get_nodes_in_group(&"tanks"):
		var tank := node as Tank
		if tank != null and tank.is_player and not tank.disabled:
			_target = tank
			break
	return _target


## Aims both turrets at a world position, then either fires the cannon or
## sprays the machine gun. The machine gun locks the cannon, so it is only
## held while the main turret is still swinging off target and the player is
## close enough for tracers to be worth it.
func _update_guns(tank: Tank, point: Vector2, delta: float) -> void:
	if not _aim_ready:
		_aim_ready = true
		_roll_aim_offset()

	var angle := (point - tank.global_position).angle() + _aim_offset
	tank.set_turret_target(angle)
	tank.set_machine_gun_target(angle)

	var cannon_error := absf(wrapf(angle - tank.turret_angle, -PI, PI))
	var machine_gun_error := absf(wrapf(angle - tank.machine_gun_angle, -PI, PI))
	var cannon_aligned := cannon_error <= aim_tolerance
	var in_machine_gun_range := (
		tank.global_position.distance_to(point) <= machine_gun_range
	)

	tank.set_machine_gun_trigger(
		not cannon_aligned and in_machine_gun_range and machine_gun_error <= aim_tolerance
	)
	if cannon_aligned:
		_fire(tank, delta)


func _fire(tank: Tank, delta: float) -> void:
	_fire_timer = maxf(_fire_timer - delta, 0.0)
	if _fire_timer > 0.0:
		return
	_fire_timer = fire_interval
	tank.request_fire()
	_roll_aim_offset()


func _roll_aim_offset() -> void:
	_aim_offset = randf_range(-aim_jitter, aim_jitter)


## Where to point the gun so the shell meets a moving target. The loop is a
## fixed point: the aim point changes the flight time, which changes the aim.
func _lead_point(tank: Tank, target: Tank) -> Vector2:
	var point := target.global_position
	for _step in 2:
		var flight := _flight_time(
			tank.global_position.distance_to(point),
			tank.main_gun.start_speed,
			tank.main_gun.max_range
		)
		point = target.global_position + target.velocity * flight
	return point


## Time for a shell to cover `distance`. The projectile slows linearly with
## distance, so distance / speed underestimates this by 17% at half range,
## which is more than a tank hull.
static func _flight_time(distance: float, speed: float, max_range: float) -> float:
	if speed <= 0.0 or max_range <= 0.0:
		return 0.0
	var ratio := clampf(distance / max_range, 0.0, 0.999)
	return 2.0 * max_range / speed * (1.0 - sqrt(1.0 - ratio))


## Drives the hull toward a world position.
func _drive_toward(tank: Tank, point: Vector2, speed := 1.0) -> void:
	var direction := _clamp_to_arena(point) - tank.global_position
	if direction.length() < ARRIVE_DISTANCE:
		tank.set_drive_input(0.0, 0.0)
		return
	_drive(tank, direction, speed)


## Drives the hull along a world-space direction, blended with wall and crowd
## avoidance.
func _drive(tank: Tank, direction: Vector2, speed := 1.0) -> void:
	var blended := Vector2.ZERO
	if direction.length_squared() > 0.0001:
		blended = direction.normalized()
	blended += _wall_push(tank) * WALL_PUSH_WEIGHT
	blended += _separation(tank) * SEPARATION_WEIGHT
	if blended.length_squared() < 0.0001:
		tank.set_drive_input(0.0, 0.0)
		return
	_steer_vector(tank, blended, speed)


## Drives backwards along the hull without turning around, so the turret keeps
## tracking while the distance opens up.
func _back_off(tank: Tank, speed := 1.0) -> void:
	tank.set_drive_input(-clampf(speed, 0.0, 1.0), 0.0)


## Feeds the tracks so the hull heads along `direction`. The throttle shrinks
## as the hull turns away, so a badly aimed tank pivots in place instead of
## driving in a circle.
func _steer_vector(tank: Tank, direction: Vector2, speed: float) -> void:
	if direction.length_squared() < 0.0001:
		return
	var error := wrapf(direction.angle() - tank.rotation, -PI, PI)
	var steer := clampf(error * STEER_GAIN, -1.0, 1.0)
	var throttle := maxf(cos(error), 0.0) * clampf(speed, 0.0, 1.0)
	tank.set_drive_input(throttle, steer)


## How hard the border pushes the tank back toward the middle, per axis.
func _wall_push(tank: Tank) -> Vector2:
	var limit := ARENA_HALF - WALL_MARGIN
	var position := tank.global_position
	var push := Vector2.ZERO
	if absf(position.x) > limit:
		push.x = -signf(position.x) * minf((absf(position.x) - limit) / WALL_MARGIN, 1.0)
	if absf(position.y) > limit:
		push.y = -signf(position.y) * minf((absf(position.y) - limit) / WALL_MARGIN, 1.0)
	return push


## Repulsion from other tanks on the same side, so five enemies chasing the
## player do not pile into one blob.
func _separation(tank: Tank) -> Vector2:
	var push := Vector2.ZERO
	for node in get_tree().get_nodes_in_group(&"tanks"):
		var other := node as Tank
		if other == null or other == tank or other.disabled:
			continue
		if other.is_player != tank.is_player:
			continue
		var offset := tank.global_position - other.global_position
		var distance := offset.length()
		if distance < 0.01 or distance >= SEPARATION_RADIUS:
			continue
		push += offset.normalized() * (1.0 - distance / SEPARATION_RADIUS)
	return push.limit_length(1.0)


func _clamp_to_arena(point: Vector2) -> Vector2:
	var limit := Vector2(ARENA_LIMIT, ARENA_LIMIT)
	return point.clamp(-limit, limit)
