class_name AIHunter
extends TankAI

## Tracker: closes on the player in a straight line, stops at a firing
## distance to duel, and reverses away when the player tries to get too close.
## Its turret never stops tracking, so it shoots on the move.

## Distance the hunter tries to hold while shooting.
const STANDOFF_DISTANCE := 280.0
## Under this distance it reverses instead of closing further.
const TOO_CLOSE_DISTANCE := 165.0
## A hunter this close to the border stops backing up and drives out instead.
const WALL_ESCAPE := 0.25


func _init() -> void:
	aim_tolerance = 0.05
	aim_jitter = 0.07
	fire_interval = 1.4


func _think(tank: Tank, delta: float) -> void:
	var player := _player()
	if player == null:
		tank.set_drive_input(0.0, 0.0)
		return

	_update_guns(tank, _lead_point(tank, player), delta)
	_update_movement(tank, player)


func _update_movement(tank: Tank, player: Tank) -> void:
	var distance := tank.global_position.distance_to(player.global_position)
	var escaping_wall := _wall_push(tank).length() > WALL_ESCAPE

	if distance < TOO_CLOSE_DISTANCE and not escaping_wall:
		_back_off(tank, 1.0)
		return

	_drive_toward(tank, _standoff_point(tank, player), 1.0)


## Point on the line between the two tanks, at the preferred firing distance.
## Driving toward it keeps the hunter at range instead of ramming the player.
func _standoff_point(tank: Tank, player: Tank) -> Vector2:
	var offset := tank.global_position - player.global_position
	if offset.length_squared() < 1.0:
		offset = Vector2.RIGHT
	return player.global_position + offset.normalized() * STANDOFF_DISTANCE
