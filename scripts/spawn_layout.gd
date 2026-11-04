class_name SpawnLayout
extends RefCounted

## Picks random, non-overlapping enemy spawn points inside the arena.

const SPAWN_LIMIT := 360.0
const PLAYER_CLEARANCE := 260.0
const ENEMY_CLEARANCE := 160.0
const MAX_ATTEMPTS := 300


static func find_enemy_spawn(player_position: Vector2, taken: Array[Vector2]) -> Vector2:
	var fallback := Vector2.ZERO
	for attempt in MAX_ATTEMPTS:
		var candidate := Vector2(
			randf_range(-SPAWN_LIMIT, SPAWN_LIMIT),
			randf_range(-SPAWN_LIMIT, SPAWN_LIMIT)
		)
		fallback = candidate
		if candidate.distance_to(player_position) < PLAYER_CLEARANCE:
			continue

		var blocked := false
		for existing in taken:
			if candidate.distance_to(existing) < ENEMY_CLEARANCE:
				blocked = true
				break
		if not blocked:
			return candidate
	return fallback
