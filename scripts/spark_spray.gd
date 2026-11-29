class_name SparkSpray
extends RefCounted

## Sparks for one impact or explosion, simulated in the local space of whoever
## draws them. SparkBurst wraps a spray in a Node2D for free-floating effects;
## Tank draws its own destruction spray between the hull and the turrets, so the
## turret stays on top of the sparks.

## How the sparks are spread around the origin point.
enum Spread { CONE, FULL_CIRCLE }

## One spark: it moves, slows down and keeps shrinking until its life ends.
class Spark:
	var position := Vector2.ZERO
	var velocity := Vector2.ZERO
	var life := 0.0
	var max_life := 1.0
	var length := 0.0

	func _init(start_velocity: Vector2, lifetime: float, spark_length: float) -> void:
		velocity = start_velocity
		life = lifetime
		max_life = lifetime
		length = spark_length

	func advance(delta: float, drag: float) -> void:
		if life <= 0.0:
			return
		life = maxf(life - delta, 0.0)
		position += velocity * delta
		velocity *= maxf(1.0 - drag * delta, 0.0)

	func fade_ratio() -> float:
		return clampf(life / max_life, 0.0, 1.0)


const MIN_SPARKS := 5
const MAX_SPARKS := 10
## A destruction burst has to read as an explosion, so it throws more sparks.
const CIRCLE_MIN_SPARKS := 14
const CIRCLE_MAX_SPARKS := 22
## Half-angle of the spray cone around the projectile direction, in radians.
const CONE_HALF_ANGLE := 0.75
const MIN_SPEED := 110.0
const MAX_SPEED := 310.0
const MIN_LIFETIME := 0.1
const MAX_LIFETIME := 0.26
const MIN_SPARK_LENGTH := 20.0
const MAX_SPARK_LENGTH := 50.0
const DRAG := 5.0
const SPARK_WIDTH := 2.0
const SPARK_COLOR := Color(1.0, 0.88, 0.55)

var _sparks: Array[Spark] = []
var _time_left := 0.0
## Scales spark length and thickness. Weapons with a weaker round pass a
## smaller value so the machine gun never reads like a cannon hit.
var _size_scale := 1.0
var _color := SPARK_COLOR


## Fills the spray with random sparks starting at the local origin.
## In FULL_CIRCLE mode the direction is ignored and the sparks cover every
## angle, which is what a destroyed tank and a mine blast need.
func setup(
	hit_direction: Vector2,
	size_scale := 1.0,
	spread := Spread.CONE,
	color := SPARK_COLOR
) -> void:
	_size_scale = size_scale
	_color = color
	_sparks.clear()
	_time_left = 0.0

	var base_angle := 0.0
	var half_angle := PI
	var min_sparks := MIN_SPARKS
	var max_sparks := MAX_SPARKS
	if spread == Spread.CONE:
		base_angle = hit_direction.normalized().angle()
		half_angle = CONE_HALF_ANGLE
	else:
		min_sparks = CIRCLE_MIN_SPARKS
		max_sparks = CIRCLE_MAX_SPARKS

	for _i in randi_range(min_sparks, max_sparks):
		var angle := base_angle + randf_range(-half_angle, half_angle)
		var lifetime := randf_range(MIN_LIFETIME, MAX_LIFETIME)
		_sparks.append(
			Spark.new(
				Vector2.RIGHT.rotated(angle) * randf_range(MIN_SPEED, MAX_SPEED),
				lifetime,
				randf_range(MIN_SPARK_LENGTH, MAX_SPARK_LENGTH) * _size_scale
			)
		)
		_time_left = maxf(_time_left, lifetime)


## Moves every spark on. Returns true while there are sparks left to draw this
## frame, so the caller knows whether it has to redraw and when to free itself.
func advance(delta: float) -> bool:
	if _time_left <= 0.0:
		return false
	_time_left -= delta
	for spark in _sparks:
		spark.advance(delta, DRAG)
	return true


func draw_into(canvas: CanvasItem) -> void:
	for spark in _sparks:
		var ratio := spark.fade_ratio()
		if ratio <= 0.0:
			continue
		var tail := spark.velocity.normalized() * spark.length * ratio
		var color := _color
		color.a *= ratio
		canvas.draw_line(
			spark.position - tail, spark.position, color, SPARK_WIDTH * _size_scale
		)
