class_name MachineGunBullet
extends Bullet

## White dash tracer fired by the machine gun. Movement, range and damage are
## inherited from Bullet; only the visual is different.

const DASH_LENGTH := 9.0
const DASH_WIDTH := 2.0
const DASH_COLOR := Color(1.0, 1.0, 1.0, 0.9)


func _draw() -> void:
	draw_line(Vector2(-DASH_LENGTH, 0.0), Vector2(1.0, 0.0), DASH_COLOR, DASH_WIDTH)
