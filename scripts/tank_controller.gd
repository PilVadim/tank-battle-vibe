class_name TankController
extends Node

## Base class for anything that drives a tank: player input or AI.
## The tank owns movement, turret rotation and the guns; controllers only
## publish the desired inputs every physics frame.


func update(_tank: Tank, _delta: float) -> void:
	pass
