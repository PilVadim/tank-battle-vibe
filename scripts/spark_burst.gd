class_name SparkBurst
extends Node2D

## Short-lived spray of small sparks thrown out of a tank impact point in the
## direction the projectile was travelling.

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
## Above tanks (1) and projectiles (2), so impacts are never hidden.
const DRAW_Z_INDEX := 10

var _sparks: Array[Spark] = []
var _time_left := 0.0
## Scales spark length and thickness. Weapons with a weaker round pass a
## smaller value so the machine gun never reads like a cannon hit.
var _size_scale := 1.0


## Fills the burst with random sparks and places it at the impact point.
func setup(
	hit_position: Vector2, hit_direction: Vector2, size_scale := 1.0
) -> void:
	z_as_relative = false
	z_index = DRAW_Z_INDEX
	global_position = hit_position
	_size_scale = size_scale

	var base_angle := hit_direction.normalized().angle()
	for _i in randi_range(MIN_SPARKS, MAX_SPARKS):
		var angle := base_angle + randf_range(-CONE_HALF_ANGLE, CONE_HALF_ANGLE)
		var lifetime := randf_range(MIN_LIFETIME, MAX_LIFETIME)
		_sparks.append(
			Spark.new(
				Vector2.RIGHT.rotated(angle) * randf_range(MIN_SPEED, MAX_SPEED),
				lifetime,
				randf_range(MIN_SPARK_LENGTH, MAX_SPARK_LENGTH) * _size_scale
			)
		)
		_time_left = maxf(_time_left, lifetime)
	queue_redraw()


func _process(delta: float) -> void:
	_time_left -= delta
	for spark in _sparks:
		spark.advance(delta, DRAG)
	queue_redraw()
	if _time_left <= 0.0:
		queue_free()


func _draw() -> void:
	for spark in _sparks:
		var ratio := spark.fade_ratio()
		if ratio <= 0.0:
			continue
		var tail := spark.velocity.normalized() * spark.length * ratio
		var color := SPARK_COLOR
		color.a *= ratio
		draw_line(spark.position - tail, spark.position, color, SPARK_WIDTH * _size_scale)
