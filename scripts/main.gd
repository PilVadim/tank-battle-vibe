extends Node2D

## Game flow only: wait for a key, run the battle, show the result,
## restart on the next key press.

## WAITING shows the title, PLAYING runs the match, ENDED shows the result.
enum State { WAITING, PLAYING, ENDED }

## Delay before a finished match accepts the restart key, so the shot that
## ended the battle cannot restart it immediately.
const RESTART_DELAY := 0.7

@onready var battle: Battle = $Battle
@onready var battle_ui: BattleUI = $UI

var state := State.WAITING

var _restart_delay := RESTART_DELAY
var _restart_ready := false


func _ready() -> void:
	randomize()
	GameInput.ensure_actions()
	battle.player_died.connect(_on_player_died)
	battle.enemies_defeated.connect(_on_enemies_defeated)
	battle.status_changed.connect(_on_status_changed)
	battle_ui.show_start_screen()


func _process(delta: float) -> void:
	if state == State.ENDED and not _restart_ready:
		_restart_delay -= delta
		if _restart_delay <= 0.0:
			_restart_ready = true
			battle_ui.show_restart_hint()


func _unhandled_input(event: InputEvent) -> void:
	var pressed := false
	if event is InputEventKey:
		pressed = event.pressed and not event.echo
	elif event is InputEventMouseButton:
		pressed = event.pressed
	if not pressed:
		return

	# Any key or mouse button starts a match and later restarts it.
	if state == State.WAITING or (state == State.ENDED and _restart_ready):
		get_viewport().set_input_as_handled()
		_start_battle()


func _start_battle() -> void:
	state = State.PLAYING
	_restart_ready = false
	_restart_delay = RESTART_DELAY
	battle_ui.show_battle_screen()
	battle.start_battle()


func _finish_battle(victory: bool) -> void:
	if state != State.PLAYING:
		return
	state = State.ENDED
	_restart_ready = false
	_restart_delay = RESTART_DELAY
	battle.freeze()
	battle_ui.show_result(victory)


func _on_player_died() -> void:
	_finish_battle(false)


func _on_enemies_defeated() -> void:
	_finish_battle(true)


func _on_status_changed(
	hp: float, max_hp: int, living_enemies: int, total_enemies: int
) -> void:
	battle_ui.update_status(hp, max_hp, living_enemies, total_enemies)
