class_name SparkBurst
extends Node2D

## A free-floating spark spray: bullet impacts and anything else that does not
## belong to a moving node. The sparks themselves live in SparkSpray; the tank
## draws its own spray so that its turret stays on top of the explosion.

## Above tanks (1) and projectiles (2), so impacts are never hidden.
const DRAW_Z_INDEX := 10

var _spray := SparkSpray.new()


## Fills the burst with random sparks and places it at the impact point.
## See SparkSpray.setup for the spread modes and the colour.
func setup(
	hit_position: Vector2,
	hit_direction: Vector2,
	size_scale := 1.0,
	spread := SparkSpray.Spread.CONE,
	color := SparkSpray.SPARK_COLOR
) -> void:
	z_as_relative = false
	z_index = DRAW_Z_INDEX
	global_position = hit_position
	_spray.setup(hit_direction, size_scale, spread, color)
	queue_redraw()


func _process(delta: float) -> void:
	if _spray.advance(delta):
		queue_redraw()
	else:
		queue_free()


func _draw() -> void:
	_spray.draw_into(self)
