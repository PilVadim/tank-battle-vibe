class_name Bullet
extends Node2D

## Projectile with a weapon-defined range, deceleration and damage falloff.
## Same-team tanks are ignored by the ray query, so bullets fly through them.

## Emitted when the projectile hits a tank. The battle uses it for sparks and
## other impact effects, keeping visuals out of the projectile itself.
signal impacted(hit_position: Vector2, hit_direction: Vector2, impact_scale: float)

## Layer 1 contains tanks, layer 2 contains arena walls.
const COLLISION_MASK := 3
const SAFETY_LIFETIME := 3.0

## Normalised travel direction, fixed by setup().
var direction := Vector2.RIGHT
## Tank that fired the projectile; all tanks on its team are ignored.
var shooter: Tank = null
## Weapon-derived flight and damage values.
var max_distance := 900.0
var start_speed := 780.0
var base_damage := 1.0
## Size of the impact sparks, so the machine gun looks lighter than the cannon.
var impact_scale := 1.0

var _speed := 780.0
var _traveled := 0.0
var _time_left := SAFETY_LIFETIME
var _ignored_rids: Array[RID] = []
var _first_cast_origin := Vector2.ZERO
var _has_first_cast := false


## Configures the projectile. The muzzle position is needed because the
## machine-gun barrel is offset from the hull centre.
func setup(
	new_direction: Vector2,
	new_shooter: Tank,
	weapon: Weapon,
	muzzle_position: Vector2 = Vector2.ZERO
) -> void:
	direction = new_direction.normalized()
	shooter = new_shooter
	if is_instance_valid(new_shooter):
		# Keep the first ray on the projectile's own line of flight, starting
		# back at the hull centre plane. A shell spawned on an offset turret
		# therefore still catches tanks standing right next to the hull.
		var forward_offset := maxf(
			(muzzle_position - new_shooter.global_position).dot(direction), 0.0
		)
		_first_cast_origin = muzzle_position - direction * forward_offset
		_has_first_cast = true
	if weapon != null:
		max_distance = weapon.max_range
		start_speed = weapon.start_speed
		base_damage = weapon.base_damage
		impact_scale = weapon.impact_scale
	_speed = start_speed
	rotation = direction.angle()


func _ready() -> void:
	_build_ignore_list()
	queue_redraw()


func _build_ignore_list() -> void:
	if not is_instance_valid(shooter):
		return
	for node in get_tree().get_nodes_in_group(&"tanks"):
		var tank := node as Tank
		if tank != null and tank.is_player == shooter.is_player:
			_ignored_rids.append(tank.get_rid())


func _physics_process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		queue_free()
		return

	if _speed <= 0.0 or _traveled >= max_distance:
		queue_free()
		return

	var step := minf(_speed * delta, max_distance - _traveled)
	if step <= 0.0:
		queue_free()
		return

	var from := global_position
	if _has_first_cast:
		_has_first_cast = false
		# The shell is drawn from the muzzle, but at point-blank range the
		# muzzle can already be inside the target. The first ray therefore
		# starts on the shot line at the hull centre plane, so close targets
		# cannot be skipped.
		from = _first_cast_origin
	var to := global_position + direction * step
	var query := PhysicsRayQueryParameters2D.create(from, to, COLLISION_MASK)
	query.collide_with_areas = false
	# A ray that starts inside a hull must still report it: at point-blank the
	# first cast starts at the shooter's hull centre, which can already be
	# inside an enemy that is ramming. Without this the shell passes through.
	query.hit_from_inside = true
	query.exclude = _ignored_rids

	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var collider: Object = hit["collider"]
		if collider is Tank:
			var hit_position: Vector2 = hit["position"]
			var hit_distance := maxf(
				_traveled + (hit_position - global_position).dot(direction), 0.0
			)
			(collider as Tank).take_damage(_damage_at(hit_distance))
			impacted.emit(hit_position, direction, impact_scale)
		global_position = hit["position"]
		queue_free()
		return

	global_position = to
	_traveled += step
	# Constant deceleration: speed reaches zero exactly at max_distance.
	_speed = start_speed * sqrt(maxf(1.0 - _traveled / max_distance, 0.0))
	queue_redraw()

	if _traveled >= max_distance or _speed <= 0.0:
		queue_free()


func _damage_at(distance: float) -> float:
	var ratio := clampf(distance / max_distance, 0.0, 1.0)
	if ratio <= 0.5:
		return base_damage
	# Past half range the damage falls linearly with distance: 100% at 50%
	# of the range, 50% at 75%, and it approaches 0% at the very end.
	return base_damage * (1.0 - ratio) * 2.0


func _draw() -> void:
	var ratio := clampf(_speed / start_speed, 0.0, 1.0)
	var trail_length := 3.0 + 9.0 * ratio
	draw_line(
		Vector2(-trail_length, 0.0),
		Vector2(2.0, 0.0),
		Color(1.0, 0.75, 0.3, 0.2 + 0.5 * ratio),
		2.0
	)
	draw_circle(
		Vector2.ZERO,
		2.0 + 1.5 * ratio,
		Color(1.0, 0.88, 0.5, 0.5 + 0.5 * ratio)
	)
