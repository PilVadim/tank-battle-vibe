class_name GameInput
extends RefCounted

## Registers the gameplay actions at runtime, so the project stays
## self-contained even when opened for the first time.

## Physical key codes keep the track controls in the same place on different
## keyboard layouts.
static func ensure_actions() -> void:
	_ensure_key_action(&"move_forward", KEY_W)
	_ensure_key_action(&"move_back", KEY_S)
	# Each key drives its own track: A the right one, D the left one.
	_ensure_key_action(&"track_left", KEY_D)
	_ensure_key_action(&"track_right", KEY_A)
	_ensure_mouse_action(&"shoot", MOUSE_BUTTON_LEFT)
	_ensure_mouse_action(&"shoot_mg", MOUSE_BUTTON_RIGHT)


static func _ensure_key_action(action: StringName, key: Key) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var key_event := InputEventKey.new()
	key_event.physical_keycode = key
	InputMap.action_add_event(action, key_event)


static func _ensure_mouse_action(action: StringName, button: MouseButton) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var mouse_event := InputEventMouseButton.new()
	mouse_event.button_index = button
	InputMap.action_add_event(action, mouse_event)
