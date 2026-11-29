extends SceneTree

## Balance harness, run headless:
##   godot --headless --path . --script res://balance_probe.gd
##
## Plays several matches with an evasive player that never shoots back, then
## reports survival time and where the damage came from. Useful after touching
## anything in scripts/tank_ai.gd or the archetypes. Not part of the game.

const MATCH_LIMIT_FRAMES := 3600
const MATCHES := 8
## The fake player changes throttle and steer on these timers.
const EVADE_MIN := 0.4
const EVADE_MAX := 0.9

var _main: Node = null
var _battle: Battle = null
var _frames := 0
var _matches_done := 0
var _match_frames := 0
var _death_frames: Array[int] = []
var _hit_events := 0
var _last_hp := 0.0
var _throttle := 1.0
var _steer := 0.0
var _evade_timer := 0.0
var _machine_gun_damage := 0.0
var _cannon_damage := 0.0
var _machine_gun_events := 0
var _cannon_events := 0


func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)


func _process(delta: float) -> bool:
	_frames += 1
	if _battle == null:
		if _frames < 3:
			return false
		_start_match()
		return false

	_match_frames += 1
	if _battle.player != null and _battle.player.health > 0.0:
		_evade_timer -= delta
		if _evade_timer <= 0.0:
			_evade_timer = randf_range(EVADE_MIN, EVADE_MAX)
			_throttle = 1.0 if randf() < 0.75 else -1.0
			_steer = randf_range(-1.0, 1.0)
		_battle.player.set_drive_input(_throttle, _steer)

	if (
		_match_frames >= MATCH_LIMIT_FRAMES
		or _battle.player == null
		or _battle.player.health <= 0.0
	):
		if _battle.player != null and _battle.player.health <= 0.0:
			_death_frames.append(_match_frames)
		else:
			_death_frames.append(MATCH_LIMIT_FRAMES)
		_matches_done += 1
		if _matches_done >= MATCHES:
			_report()
			return true
		_start_match()
	return false


func _start_match() -> void:
	_main._start_battle()
	_battle = _main.get_node("Battle") as Battle
	_match_frames = 0
	_last_hp = _battle.player.health
	# Drop the real player controller so the harness owns the tracks.
	_battle.player._controller = null
	_battle.player.health_changed.connect(_on_player_health_changed)


func _on_player_health_changed(current: float) -> void:
	if current < _last_hp:
		var amount := _last_hp - current
		_hit_events += 1
		# The machine gun does 0.1 per hit and never more; anything above that
		# is a cannon shell, possibly weakened by distance falloff.
		if amount <= 0.1001:
			_machine_gun_damage += amount
			_machine_gun_events += 1
		else:
			_cannon_damage += amount
			_cannon_events += 1
	_last_hp = current


func _report() -> void:
	var total := 0.0
	for value in _death_frames:
		total += value
	var average := total / maxf(_death_frames.size(), 1) / 60.0
	print("--- BALANCE ---")
	print("survival seconds per match: ", _death_frames.map(func(f): return snappedf(f / 60.0, 0.1)))
	print("average survival: ", snappedf(average, 0.1), " s")
	print("damage events (hits landing): ", _hit_events)
	print("cannon: ", _cannon_events, " hits, damage ", snappedf(_cannon_damage, 0.01))
	print(
		"machine gun: ",
		_machine_gun_events,
		" hits, damage ",
		snappedf(_machine_gun_damage, 0.01)
	)
