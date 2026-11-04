extends Node2D

## Draws the square arena: floor, grid, centre marker and border.

const FIELD_SIZE := 900.0
const HALF_SIZE := FIELD_SIZE * 0.5
const GRID_STEP := 60.0
const CENTER_MARKER_SIZE := 18.0
const BORDER_WIDTH := 4.0

const FLOOR_COLOR := Color("2a2d29")
const GRID_COLOR := Color(1.0, 1.0, 1.0, 0.045)
const CENTER_MARKER_COLOR := Color(1.0, 1.0, 1.0, 0.08)
const BORDER_COLOR := Color("747c70")


func _draw() -> void:
	_draw_floor()
	_draw_grid()
	_draw_center_marker()
	draw_rect(
		Rect2(-HALF_SIZE, -HALF_SIZE, FIELD_SIZE, FIELD_SIZE),
		BORDER_COLOR,
		false,
		BORDER_WIDTH
	)


func _draw_floor() -> void:
	draw_rect(Rect2(-HALF_SIZE, -HALF_SIZE, FIELD_SIZE, FIELD_SIZE), FLOOR_COLOR)


func _draw_grid() -> void:
	var offset := -HALF_SIZE + GRID_STEP
	while offset < HALF_SIZE:
		draw_line(Vector2(offset, -HALF_SIZE), Vector2(offset, HALF_SIZE), GRID_COLOR, 1.0)
		draw_line(Vector2(-HALF_SIZE, offset), Vector2(HALF_SIZE, offset), GRID_COLOR, 1.0)
		offset += GRID_STEP


func _draw_center_marker() -> void:
	draw_line(
		Vector2(-CENTER_MARKER_SIZE, 0.0),
		Vector2(CENTER_MARKER_SIZE, 0.0),
		CENTER_MARKER_COLOR,
		2.0
	)
	draw_line(
		Vector2(0.0, -CENTER_MARKER_SIZE),
		Vector2(0.0, CENTER_MARKER_SIZE),
		CENTER_MARKER_COLOR,
		2.0
	)
