class_name TurretMount
extends RefCounted

## One turret's aim: a world-space angle that eases toward a target angle.
##
## The tank owns two mounts, one per weapon, with different speed and response.
## Keeping the smoothing here means the tank only asks each mount to advance.

## Angles closer than this snap to the target instead of creeping up to it.
const SNAP_ANGLE := 0.006

var angle := 0.0
var target := 0.0
## Maximum angular speed in radians per second.
var max_speed := 2.0
## Proportional response: the closer to the target, the slower the turn.
var response := 9.0


func _init(p_max_speed: float = 2.0, p_response: float = 9.0) -> void:
	max_speed = p_max_speed
	response = p_response


## Points the turret at a world-space angle.
func aim_at(world_angle: float) -> void:
	target = wrapf(world_angle, -PI, PI)


## Moves the angle toward the target. Returns true when the drawn angle moved,
## so the tank knows it has to redraw.
func advance(delta: float) -> bool:
	var difference := wrapf(target - angle, -PI, PI)
	var next := angle
	if absf(difference) <= SNAP_ANGLE:
		next = target
	else:
		var speed := minf(absf(difference) * response, max_speed)
		next = wrapf(angle + signf(difference) * speed * delta, -PI, PI)
	if is_equal_approx(next, angle):
		return false
	angle = next
	return true
