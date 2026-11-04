class_name TankController
extends Node

## Base class for anything that drives a tank: player input or AI.
## The tank owns movement, turret rotation and the gun; controllers
## only publish the desired inputs every physics frame.


func update(_tank, _delta: float) -> void:
	pass
