class_name SpawnLayout
extends RefCounted

## Picks random, non-overlapping enemy spawn points inside the arena.

const SPAWN_LIMIT := 360.0
## Enemies never start this close to the player.
const PLAYER_CLEARANCE := 260.0
## Minimum distance between two enemy spawn points.
const ENEMY_CLEARANCE := 160.0
const MAX_ATTEMPTS := 300


## Returns a random point that is far enough from the player and from every
## position already in `taken`. If the arena is too crowded, the fallback still
## prefers a point outside the player clearance.
static func find_enemy_spawn(player_position: Vector2, taken: Array[Vector2]) -> Vector2:
	var last_candidate := Vector2.ZERO
	var player_safe_fallback := Vector2.ZERO
	var has_player_safe_fallback := false
	for _attempt in MAX_ATTEMPTS:
		var candidate := Vector2(
			randf_range(-SPAWN_LIMIT, SPAWN_LIMIT),
			randf_range(-SPAWN_LIMIT, SPAWN_LIMIT)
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
