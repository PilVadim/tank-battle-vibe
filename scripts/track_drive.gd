class_name TrackDrive
extends RefCounted

## Differential track drive: each track eases toward the speed requested by
## throttle and steering, and the hull turns from the difference between them.


var left_speed := 0.0
var right_speed := 0.0


## Eases both tracks toward the speeds asked for by throttle and steer, which
## are expected in the range [-1, 1].
func advance(
	throttle: float, steer: float, max_speed: float, acceleration: float, delta: float
) -> void:
	var left_target := clampf(throttle + steer, -1.0, 1.0) * max_speed
	var right_target := clampf(throttle - steer, -1.0, 1.0) * max_speed
	left_speed = move_toward(left_speed, left_target, acceleration * delta)
	right_speed = move_toward(right_speed, right_target, acceleration * delta)


## Forward speed of the hull, in pixels per second.
func linear_speed() -> float:
	return (left_speed + right_speed) * 0.5


## Hull turn rate. Each track pulls its own side: a faster left track turns the
## hull right, a faster right track turns it left.
func angular_velocity(max_speed: float, turn_rate: float) -> float:
	return (left_speed - right_speed) / max_speed * turn_rate


func stop() -> void:
	left_speed = 0.0
	right_speed = 0.0
