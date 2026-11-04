extends Node2D

const FIELD_SIZE := 900.0
const HALF_SIZE := FIELD_SIZE * 0.5
const GRID_STEP := 60.0


func _draw() -> void:
	draw_rect(Rect2(-HALF_SIZE, -HALF_SIZE, FIELD_SIZE, FIELD_SIZE), Color("2a2d29"))

	var grid_color := Color(1.0, 1.0, 1.0, 0.045)
	var offset := -HALF_SIZE + GRID_STEP
	while offset < HALF_SIZE:
		draw_line(Vector2(offset, -HALF_SIZE), Vector2(offset, HALF_SIZE), grid_color, 1.0)
		draw_line(Vector2(-HALF_SIZE, offset), Vector2(HALF_SIZE, offset), grid_color, 1.0)
		offset += GRID_STEP

	var marker_color := Color(1.0, 1.0, 1.0, 0.08)
	draw_line(Vector2(-18.0, 0.0), Vector2(18.0, 0.0), marker_color, 2.0)
	draw_line(Vector2(0.0, -18.0), Vector2(0.0, 18.0), marker_color, 2.0)

	draw_rect(Rect2(-HALF_SIZE, -HALF_SIZE, FIELD_SIZE, FIELD_SIZE), Color("747c70"), false, 4.0)
