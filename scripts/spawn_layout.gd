class_name SpawnLayout
extends RefCounted

## Picks random, non-overlapping enemy spawn points in the upper third of the
## arena, so reinforcements always arrive from in front of the player.

## Horizontal half-width of the spawn band, keeping hulls off the side walls.
const SPAWN_LIMIT_X := 360.0
## The band covers the upper third of the field: from one hull length below the
## top wall down to the one-third line at y = -150.
const SPAWN_MIN_Y := -410.0
const SPAWN_MAX_Y := -150.0
## Enemies never start this close to the player.
const PLAYER_CLEARANCE := 260.0
## Minimum distance between two enemy spawn points.
const ENEMY_CLEARANCE := 160.0
const MAX_ATTEMPTS := 300


## Returns a random point in the upper band that is far enough from the player
## and from every position already in `taken`. If the band is too crowded, the
## fallback still prefers a point outside the player clearance.
static func find_enemy_spawn(player_position: Vector2, taken: Array[Vector2]) -> Vector2:
	var last_candidate := Vector2.ZERO
	var player_safe_fallback := Vector2.ZERO
	var has_player_safe_fallback := false
	for _attempt in MAX_ATTEMPTS:
		var candidate := Vector2(
			randf_range(-SPAWN_LIMIT_X, SPAWN_LIMIT_X),
			randf_range(SPAWN_MIN_Y, SPAWN_MAX_Y)
		)
		last_candidate = candidate
		if candidate.distance_to(player_position) < PLAYER_CLEARANCE:
			continue
		player_safe_fallback = candidate
		has_player_safe_fallback = true
		if _is_clear_of_tanks(candidate, taken):
			return candidate

	if has_player_safe_fallback:
		return player_safe_fallback
	return last_candidate


static func _is_clear_of_tanks(candidate: Vector2, taken: Array[Vector2]) -> bool:
	for existing in taken:
		if candidate.distance_to(existing) < ENEMY_CLEARANCE:
			return false
	return true
