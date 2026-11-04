class_name PlayerControl
extends TankController

## Reads WASD and mouse, then feeds the tank with drive/turret/fire requests.


func update(tank: Tank, _delta: float) -> void:
	var throttle := Input.get_axis(&"move_back", &"move_forward")
	# A drives the right track, D the left one.
	var steer := (
		Input.get_action_strength(&"track_left")
		- Input.get_action_strength(&"track_right")
	)
	tank.set_drive_input(throttle, steer)

	var aim := (tank.get_global_mouse_position() - tank.global_position).angle()
	tank.set_turret_target(aim)
	# The machine gun sits on its own, faster turret and follows the same aim.
	tank.set_machine_gun_target(aim)

	# The right button fires the machine gun while held; it locks the main gun.
	tank.set_machine_gun_trigger(Input.is_action_pressed(&"shoot_mg"))
	if Input.is_action_just_pressed(&"shoot"):
		tank.request_fire()
