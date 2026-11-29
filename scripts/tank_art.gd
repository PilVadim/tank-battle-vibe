class_name TankArt
extends RefCounted

## Schematic drawing for Tank: hull, both turrets, health bar and the geometry
## they are built from.
##
## The tank owns all state; this class only turns that state into draw commands.
## It is static because Godot allows drawing only while Tank._draw() has its
## command list open, and these helpers run from inside that callback.

const MUZZLE_DISTANCE := 40.0
const FRONT_MARKER_X := 24.0

# Hull and track geometry in tank-local coordinates.
const HULL_HALF_WIDTH := 23.0
const HULL_HALF_HEIGHT := 13.0
const TRACK_HALF_LENGTH := 26.0
const TRACK_HALF_THICKNESS := 4.0
const TRACK_OFFSET_Y := 16.0
const TRACK_HALF_WIDTH := TRACK_OFFSET_Y + TRACK_HALF_THICKNESS

# Main turret and barrel geometry.
const TURRET_HALF_WIDTH := 12.0
const TURRET_HALF_HEIGHT := 11.0
const BARREL_START := 8.0
const BARREL_WIDTH := 4.0

# The machine gun sits on its own small turret mounted on the main turret.
## Pivot of the machine-gun turret, in tank-local coordinates.
const MACHINE_GUN_MOUNT := Vector2(-3.0, -7.0)
const MACHINE_GUN_TURRET_HALF_WIDTH := 5.0
const MACHINE_GUN_TURRET_HALF_HEIGHT := 4.0
const MACHINE_GUN_BARREL_START := 3.0
const MACHINE_GUN_BARREL_LENGTH := 28.0
const MACHINE_GUN_BARREL_WIDTH := 2.5

# Health bar drawn above the hull.
const HEALTH_BAR_WIDTH := 36.0
const HEALTH_BAR_HEIGHT := 4.0
const HEALTH_BAR_Y := -31.0

# Player, enemy, elite and wreck palettes. Elite tanks are the thinking
# archetypes; their violet hull makes them readable at a glance.
const PLAYER_BODY_COLOR := Color("3f9f4b")
const PLAYER_TRACK_COLOR := Color("1d4a24")
const PLAYER_TURRET_COLOR := Color("58c468")
const PLAYER_BARREL_COLOR := Color("2a6b33")
const ENEMY_BODY_COLOR := Color("a35a48")
const ENEMY_TRACK_COLOR := Color("4f2a24")
const ENEMY_TURRET_COLOR := Color("c77762")
const ENEMY_BARREL_COLOR := Color("6e3a2e")
const ELITE_BODY_COLOR := Color("9b42a9")
const ELITE_TRACK_COLOR := Color("49224f")
const ELITE_TURRET_COLOR := Color("ba5bc8")
const ELITE_BARREL_COLOR := Color("662a6f")
const WRECK_BODY_COLOR := Color("252525")
const WRECK_TRACK_COLOR := Color("151515")
const WRECK_TURRET_COLOR := Color("343434")
const WRECK_BARREL_COLOR := Color("292929")
const HEALTH_BAR_BACKGROUND := Color(0.04, 0.04, 0.04, 0.8)
const PLAYER_HEALTH_COLOR := Color("67d477")
const ENEMY_HEALTH_COLOR := Color("e47b60")
const WRECK_HEALTH_COLOR := Color("3a3a3a")
const HIT_FLASH_LIGHTEN := 0.45
const MAIN_MUZZLE_FLASH_COLOR := Color(1.0, 0.82, 0.35, 0.9)
const MACHINE_GUN_MUZZLE_FLASH_COLOR := Color(1.0, 0.92, 0.6, 0.95)


## The four colours one tank is drawn with.
class Palette:
	var body := Color.WHITE
	var track := Color.WHITE
	var turret := Color.WHITE
	var barrel := Color.WHITE


## Picks the palette for a tank. A wreck overrides everything and is drawn grey.
static func palette_for(is_player: bool, elite: bool, wreck: bool) -> Palette:
	var palette := Palette.new()
	if is_player:
		palette.body = PLAYER_BODY_COLOR
		palette.track = PLAYER_TRACK_COLOR
		palette.turret = PLAYER_TURRET_COLOR
		palette.barrel = PLAYER_BARREL_COLOR
	elif elite:
		palette.body = ELITE_BODY_COLOR
		palette.track = ELITE_TRACK_COLOR
		palette.turret = ELITE_TURRET_COLOR
		palette.barrel = ELITE_BARREL_COLOR
	else:
		palette.body = ENEMY_BODY_COLOR
		palette.track = ENEMY_TRACK_COLOR
		palette.turret = ENEMY_TURRET_COLOR
		palette.barrel = ENEMY_BARREL_COLOR
	if wreck:
		palette.body = WRECK_BODY_COLOR
		palette.track = WRECK_TRACK_COLOR
		palette.turret = WRECK_TURRET_COLOR
		palette.barrel = WRECK_BARREL_COLOR
	return palette


## Brightens the parts that flash when the tank takes a hit. The tracks and the
## barrel keep their colour, matching the original hit feedback.
static func lighten_for_hit(palette: Palette) -> void:
	palette.body = palette.body.lightened(HIT_FLASH_LIGHTEN)
	palette.turret = palette.turret.lightened(HIT_FLASH_LIGHTEN)


static func draw_hull(canvas: CanvasItem, palette: Palette) -> void:
	var track_size := Vector2(TRACK_HALF_LENGTH * 2.0, TRACK_HALF_THICKNESS * 2.0)
	canvas.draw_rect(
		Rect2(Vector2(-TRACK_HALF_LENGTH, -TRACK_OFFSET_Y - TRACK_HALF_THICKNESS), track_size),
		palette.track
	)
	canvas.draw_rect(
		Rect2(Vector2(-TRACK_HALF_LENGTH, TRACK_OFFSET_Y - TRACK_HALF_THICKNESS), track_size),
		palette.track
	)

	var hull_size := Vector2(HULL_HALF_WIDTH * 2.0, HULL_HALF_HEIGHT * 2.0)
	var hull_rect := Rect2(Vector2(-HULL_HALF_WIDTH, -HULL_HALF_HEIGHT), hull_size)
	canvas.draw_rect(hull_rect, palette.body)
	canvas.draw_rect(hull_rect, palette.body.darkened(0.35), false, 2.0)

	# A light bar across the nose tells the front from the rear even when the
	# turret points in a different direction.
	canvas.draw_line(
		Vector2(FRONT_MARKER_X, -TRACK_HALF_WIDTH),
		Vector2(FRONT_MARKER_X, TRACK_HALF_WIDTH),
		palette.body.lightened(0.55),
		3.0
	)


## The turret angle is world-space, so the hull rotation is subtracted to get
## the local angle _draw() needs.
static func draw_main_turret(
	canvas: CanvasItem,
	palette: Palette,
	hull_rotation: float,
	turret_angle: float,
	muzzle_flash: float
) -> void:
	canvas.draw_set_transform(Vector2.ZERO, turret_angle - hull_rotation, Vector2.ONE)
	var turret_size := Vector2(TURRET_HALF_WIDTH * 2.0, TURRET_HALF_HEIGHT * 2.0)
	var turret_rect := Rect2(Vector2(-TURRET_HALF_WIDTH, -TURRET_HALF_HEIGHT), turret_size)
	canvas.draw_rect(turret_rect, palette.turret)
	canvas.draw_rect(turret_rect, palette.turret.darkened(0.35), false, 2.0)
	canvas.draw_line(
		Vector2(BARREL_START, 0.0),
		Vector2(MUZZLE_DISTANCE, 0.0),
		palette.barrel,
		BARREL_WIDTH
	)
	if muzzle_flash > 0.0:
		canvas.draw_circle(
			Vector2(MUZZLE_DISTANCE + 3.0, 0.0), 4.5, MAIN_MUZZLE_FLASH_COLOR
		)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func draw_machine_gun_turret(
	canvas: CanvasItem,
	palette: Palette,
	hull_rotation: float,
	turret_angle: float,
	machine_gun_angle: float,
	muzzle_flash: float
) -> void:
	var turret_color := palette.turret.lightened(0.28)
	var barrel_color := palette.barrel.lightened(0.35)
	var pivot := MACHINE_GUN_MOUNT.rotated(turret_angle - hull_rotation)
	canvas.draw_set_transform(pivot, machine_gun_angle - hull_rotation, Vector2.ONE)

	var turret_size := Vector2(
		MACHINE_GUN_TURRET_HALF_WIDTH * 2.0, MACHINE_GUN_TURRET_HALF_HEIGHT * 2.0
	)
	var turret_rect := Rect2(
		Vector2(-MACHINE_GUN_TURRET_HALF_WIDTH, -MACHINE_GUN_TURRET_HALF_HEIGHT),
		turret_size
	)
	canvas.draw_rect(turret_rect, turret_color)
	canvas.draw_rect(turret_rect, turret_color.darkened(0.35), false, 1.5)
	canvas.draw_line(
		Vector2(MACHINE_GUN_BARREL_START, 0.0),
		Vector2(MACHINE_GUN_BARREL_LENGTH, 0.0),
		barrel_color,
		MACHINE_GUN_BARREL_WIDTH
	)
	if muzzle_flash > 0.0:
		canvas.draw_circle(
			Vector2(MACHINE_GUN_BARREL_LENGTH + 2.0, 0.0), 3.0, MACHINE_GUN_MUZZLE_FLASH_COLOR
		)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func draw_health_bar(
	canvas: CanvasItem, is_player: bool, wreck: bool, health: float, max_health: int
) -> void:
	var bar_background := Rect2(
		Vector2(-HEALTH_BAR_WIDTH * 0.5, HEALTH_BAR_Y),
		Vector2(HEALTH_BAR_WIDTH, HEALTH_BAR_HEIGHT)
	)
	canvas.draw_rect(bar_background, HEALTH_BAR_BACKGROUND)

	var ratio := 0.0
	if max_health > 0:
		ratio = clampf(health / float(max_health), 0.0, 1.0)
	var bar_color := PLAYER_HEALTH_COLOR if is_player else ENEMY_HEALTH_COLOR
	if wreck:
		bar_color = WRECK_HEALTH_COLOR
	canvas.draw_rect(
		Rect2(bar_background.position, Vector2(bar_background.size.x * ratio, bar_background.size.y)),
		bar_color
	)
