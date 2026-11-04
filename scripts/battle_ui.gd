class_name BattleUI
extends CanvasLayer

## Owns every on-screen label: start screen, battle HUD and results.

const TITLE_COLOR := Color("d9e3d5")
const VICTORY_COLOR := Color("78d98a")
const DEFEAT_COLOR := Color("e0735c")

@onready var title_label: Label = $TitleLabel
@onready var hint_label: Label = $HintLabel
@onready var instructions_label: Label = $InstructionsLabel
@onready var hud_label: Label = $HudLabel


func show_start_screen() -> void:
	title_label.visible = true
	title_label.text = "ТАНКОВЫЙ БОЙ"
	title_label.add_theme_color_override("font_color", TITLE_COLOR)
	hint_label.visible = true
	hint_label.text = "Нажмите любую клавишу, чтобы начать"
	instructions_label.visible = true
	hud_label.visible = false


func show_battle_screen() -> void:
	title_label.visible = false
	hint_label.visible = false
	instructions_label.visible = false
	hud_label.visible = true


func show_result(victory: bool) -> void:
	title_label.visible = true
	title_label.text = "ПОБЕДА" if victory else "ПОРАЖЕНИЕ"
	title_label.add_theme_color_override(
		"font_color", VICTORY_COLOR if victory else DEFEAT_COLOR
	)
	hint_label.visible = false
	hint_label.text = ""
	instructions_label.visible = false
	hud_label.visible = false


func show_restart_hint() -> void:
	hint_label.text = "Нажмите любую клавишу, чтобы начать заново"
	hint_label.visible = true


## Updates the top bar. Health is fractional because ranged damage falls off.
func update_status(hp: float, max_hp: int, living_enemies: int, total_enemies: int) -> void:
	hud_label.text = "ПРОЧНОСТЬ: %s / %d        ПРОТИВНИКИ: %d / %d" % [
		_format_health(hp), max_hp, living_enemies, total_enemies
	]


func _format_health(value: float) -> String:
	if is_equal_approx(value, roundf(value)):
		return str(int(roundf(value)))
	return "%.1f" % value
