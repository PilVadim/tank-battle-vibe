class_name AIOrbiter
extends TankAI

## SpinBot: never stops moving. It circles the player at a fixed radius and
## keeps its gun on the tangent, so the hull rotation never drags the aim.

## Radius the orbiter tries to keep around the player.
const ORBIT_DISTANCE := 300.0
## Orbiting is slower than a straight chase, which keeps the circle tight.
const ORBIT_SPEED := 0.95
## Under this distance the hull turns across the circle to break away.
const BREAK_AWAY_DISTANCE := 150.0
## Distance error at which the radial pull reaches full strength. Small values
## make the orbit hold its radius tightly instead of drifting outward.
const RADIAL_GAIN := 130.0

## +1 circles one way, -1 the other.
var _direction := 1.0


func _init() -> void:
	aim_tolerance = 0.06
	aim_jitter = 0.09
	fire_interval = 1.6
	# Random per tank, so two orbiters in one match circle in opposite ways.
	_direction = 1.0 if randf() < 0.5 else -1.0


func _think(tank: Tank, delta: float) -> void:
	var player := _player()
	if player == null:
		tank.set_drive_input(0.0, 0.0)
		return

	_update_guns(tank, _lead_point(tank, player), delta)
	_update_movement(tank, player)


func _update_movement(tank: Tank, player: Tank) -> void:
	var offset := tank.global_position - player.global_position
	if offset.length_squared() < 1.0:
		offset = Vector2.RIGHT
	var distance := offset.length()

	# Tangent of the circle plus a radial correction toward ORBIT_DISTANCE.
	var tangent := offset.normalized().orthogonal() * _direction
	var radial := clampf((ORBIT_DISTANCE - distance) / RADIAL_GAIN, -1.5, 1.5)
	var direction := tangent + offset.normalized() * radial

	if distance < BREAK_AWAY_DISTANCE:
		# Too close to keep circling: drive straight out before resuming.
		direction = offset.normalized()

	_drive(tank, direction, ORBIT_SPEED)
