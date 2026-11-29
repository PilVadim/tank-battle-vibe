class_name Tank
extends CharacterBody2D

## Tank body: health, track movement, two turrets, weapons and schematic
## drawing. Driving decisions come from a PlayerControl or TankAI child
## controller; the tank itself owns movement and combat state.

signal died(tank: Tank)
signal fired(muzzle_position: Vector2, direction: Vector2, shooter: Tank, weapon: Weapon)
signal health_changed(current: float)

const MUZZLE_DISTANCE := 40.0
const FRONT_MARKER_X := 24.0
const TURRET_SNAP_ANGLE := 0.006
const HIT_FLASH_TIME := 0.12

## The player hull drives and turns faster than the enemy one. Turret speeds
## and weapon reloads are deliberately left untouched.
const PLAYER_HULL_BONUS := 1.25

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

@export var is_player := false
@export var max_health := 2
## Top speed of a single track in pixels per second.
@export var max_track_speed := 112.0
## How quickly each track reaches its requested speed.
@export var track_acceleration := 900.0
## Hull turn rate at the maximum difference between track speeds.
@export var turn_rate := 1.15
## Main turret smoothing: maximum angular speed and proportional response.
@export var turret_max_speed := 2.0
@export var turret_response := 9.0
## The machine-gun turret is lighter, so it tracks twice as fast.
@export var machine_gun_turret_max_speed := 4.0
@export var machine_gun_turret_response := 16.0

## Current durability. Fractional because damage falls off with distance.
var health := 2.0
## A disabled tank is a wreck: it no longer moves, aims or fires.
var disabled := false
## Only active tanks react to controller input. The battle toggles this.
var active := false
## Enemy behaviour to install instead of the default wanderer. The battle sets
## this before the tank enters the tree, so each spawn gets its own archetype.
var ai_controller: TankController = null
## Thinking enemies draw in the violet elite palette. Behaviour is unaffected;
## this is only a visual marker so the player can tell who will hunt them.
var elite := false
## Turret direction in world space. Kept global so that turning the hull never
## drags the aim away from the mouse; _draw() compensates for the hull rotation.
var turret_angle := 0.0
## World-space direction of the machine-gun turret mounted on the main turret.
var machine_gun_angle := 0.0
var main_gun := MainGun.new()
var machine_gun := MachineGun.new()

var _controller: TankController = null
var _throttle := 0.0
var _steer := 0.0
var _turret_target := 0.0
var _machine_gun_target := 0.0
var _left_track := 0.0
var _right_track := 0.0
var _machine_gun_held := false
var _hit_flash := 0.0
var _main_muzzle_flash := 0.0
var _machine_gun_muzzle_flash := 0.0


func _ready() -> void:
	add_to_group(&"tanks")
	# Only the hull gets the player bonus: max_track_speed feeds the tracks and
	# turn_rate the hull rotation, while turret speeds and reloads keep theirs.
	if is_player:
		max_track_speed *= PLAYER_HULL_BONUS
		turn_rate *= PLAYER_HULL_BONUS
	health = max_health
	_turret_target = turret_angle
	_machine_gun_target = machine_gun_angle
	_install_controller()
	queue_redraw()


func _install_controller() -> void:
	if is_player:
		_controller = PlayerControl.new()
		_controller.name = "PlayerControl"
	else:
		_controller = ai_controller if ai_controller != null else AIWanderer.new()
		_controller.name = "TankAI"
	add_child(_controller)


## Allows the tank to be driven and fired. Newly spawned tanks start active.
func activate() -> void:
	active = true


## Stops input processing and all movement. Used for wrecks and at match end.
func deactivate() -> void:
	active = false
	velocity = Vector2.ZERO
	_throttle = 0.0
	_steer = 0.0
	_left_track = 0.0
	_right_track = 0.0
	_machine_gun_held = false


## Sets the requested throttle and track steering in the range [-1, 1].
func set_drive_input(throttle: float, steer: float) -> void:
	_throttle = clampf(throttle, -1.0, 1.0)
	_steer = clampf(steer, -1.0, 1.0)


## Points the main turret at a world-space angle.
func set_turret_target(angle: float) -> void:
	_turret_target = wrapf(angle, -PI, PI)


## Points the machine-gun turret at a world-space angle.
func set_machine_gun_target(angle: float) -> void:
	_machine_gun_target = wrapf(angle, -PI, PI)


## Fires the main gun if it is loaded and the machine-gun trigger is released.
func request_fire() -> void:
	if disabled or not active:
		return
	# The guns are mutually exclusive: while the machine gun trigger is held,
	# the main gun is locked.
	if _machine_gun_held or not main_gun.ready_to_fire():
		return
	_fire_weapon(main_gun)


## Holds or releases the machine-gun trigger. Holding it fires automatically
## on every physics frame once the reload timer has elapsed.
func set_machine_gun_trigger(held: bool) -> void:
	if disabled or not active:
		_machine_gun_held = false
		return
	_machine_gun_held = held
	if held and machine_gun.ready_to_fire():
		_fire_weapon(machine_gun)


func _physics_process(delta: float) -> void:
	_update_flash_timers(delta)

	if disabled or not active:
		velocity = Vector2.ZERO
		return

	main_gun.tick(delta)
	machine_gun.tick(delta)
	if _controller != null:
		_controller.update(self, delta)

	_apply_track_movement(delta)
	_update_turrets(delta)


func _apply_track_movement(delta: float) -> void:
	var left_target := clampf(_throttle + _steer, -1.0, 1.0) * max_track_speed
	var right_target := clampf(_throttle - _steer, -1.0, 1.0) * max_track_speed
	_left_track = move_toward(_left_track, left_target, track_acceleration * delta)
	_right_track = move_toward(_right_track, right_target, track_acceleration * delta)

	var linear_speed := (_left_track + _right_track) * 0.5
	# Each track pulls its own side: a faster left track turns the hull right,
	# a faster right track turns it left.
	var angular_speed := (_left_track - _right_track) / max_track_speed * turn_rate
	var angular_step := angular_speed * delta
	if not is_zero_approx(angular_step):
		rotation += angular_step
		# Turret angles are world-space, so the cached draw commands must be
		# rebuilt after every hull turn. Otherwise the drawn turret follows the
		# hull until the next redraw and then snaps back to the real aim.
		queue_redraw()
	velocity = Vector2.RIGHT.rotated(rotation) * linear_speed
	move_and_slide()


func _update_turrets(delta: float) -> void:
	var next_turret := _rotate_angle(
		turret_angle, _turret_target, turret_max_speed, turret_response, delta
	)
	var next_machine_gun := _rotate_angle(
		machine_gun_angle,
		_machine_gun_target,
		machine_gun_turret_max_speed,
		machine_gun_turret_response,
		delta
	)
	if (
		not is_equal_approx(next_turret, turret_angle)
		or not is_equal_approx(next_machine_gun, machine_gun_angle)
	):
		queue_redraw()
	turret_angle = next_turret
	machine_gun_angle = next_machine_gun


## Moves one turret angle toward its target. The proportional term makes both
## turrets accelerate smoothly and slow down near the target.
func _rotate_angle(
	current: float, target: float, max_speed: float, response: float, delta: float
) -> float:
	var difference := wrapf(target - current, -PI, PI)
	if absf(difference) <= TURRET_SNAP_ANGLE:
		return target

	var speed := minf(absf(difference) * response, max_speed)
	return wrapf(current + signf(difference) * speed * delta, -PI, PI)


## World-space pivot of the machine-gun turret on top of the main turret.
## The mount is a point fixed on the main turret, so _draw() rotates it in the
## tank's local frame by `turret_angle - rotation`. Turning that local point
## into world space multiplies by R(rotation), and the two rotations cancel:
## R(rotation) * R(turret_angle - rotation) = R(turret_angle). Do not "fix" this
## to rotate by `turret_angle - rotation` here: that would cancel twice.
func machine_gun_pivot_position() -> Vector2:
	return global_position + MACHINE_GUN_MOUNT.rotated(turret_angle)


## World-space muzzle position of the machine gun.
func machine_gun_muzzle_position() -> Vector2:
	var direction := Vector2.RIGHT.rotated(machine_gun_angle)
	return machine_gun_pivot_position() + direction * MACHINE_GUN_BARREL_LENGTH


func _fire_weapon(weapon: Weapon) -> void:
	weapon.consume()
	var direction: Vector2
	var muzzle_position: Vector2
	if weapon is MachineGun:
		_machine_gun_muzzle_flash = weapon.muzzle_flash_time
		direction = Vector2.RIGHT.rotated(machine_gun_angle)
		muzzle_position = machine_gun_muzzle_position()
	else:
		_main_muzzle_flash = weapon.muzzle_flash_time
		direction = Vector2.RIGHT.rotated(turret_angle)
		muzzle_position = global_position + direction * MUZZLE_DISTANCE
	fired.emit(muzzle_position, direction, self, weapon)
	queue_redraw()


func _update_flash_timers(delta: float) -> void:
	var needs_redraw := false
	if _hit_flash > 0.0:
		_hit_flash = maxf(_hit_flash - delta, 0.0)
		needs_redraw = true
	if _main_muzzle_flash > 0.0:
		_main_muzzle_flash = maxf(_main_muzzle_flash - delta, 0.0)
		needs_redraw = true
	if _machine_gun_muzzle_flash > 0.0:
		_machine_gun_muzzle_flash = maxf(_machine_gun_muzzle_flash - delta, 0.0)
		needs_redraw = true
	if needs_redraw:
		queue_redraw()


## Applies damage. Fractional values are expected because ranged damage falls
## off, and the HUD formats the remaining health accordingly.
func take_damage(amount: float) -> void:
	if disabled:
		return
	health = maxf(health - amount, 0.0)
	_hit_flash = HIT_FLASH_TIME
	health_changed.emit(health)
	queue_redraw()
	if health <= 0.0:
		_die()


func _die() -> void:
	disabled = true
	deactivate()
	queue_redraw()
	died.emit(self)


func _draw() -> void:
	var body_color := PLAYER_BODY_COLOR
	var track_color := PLAYER_TRACK_COLOR
	var turret_color := PLAYER_TURRET_COLOR
	var barrel_color := PLAYER_BARREL_COLOR
	if not is_player:
		body_color = ELITE_BODY_COLOR if elite else ENEMY_BODY_COLOR
		track_color = ELITE_TRACK_COLOR if elite else ENEMY_TRACK_COLOR
		turret_color = ELITE_TURRET_COLOR if elite else ENEMY_TURRET_COLOR
		barrel_color = ELITE_BARREL_COLOR if elite else ENEMY_BARREL_COLOR
	if disabled:
		body_color = WRECK_BODY_COLOR
		track_color = WRECK_TRACK_COLOR
		turret_color = WRECK_TURRET_COLOR
		barrel_color = WRECK_BARREL_COLOR
	elif _hit_flash > 0.0:
		body_color = body_color.lightened(HIT_FLASH_LIGHTEN)
		turret_color = turret_color.lightened(HIT_FLASH_LIGHTEN)

	_draw_hull(body_color, track_color)
	_draw_main_turret(turret_color, barrel_color)
	_draw_machine_gun_turret(turret_color, barrel_color)
	_draw_health_bar()


func _draw_hull(body_color: Color, track_color: Color) -> void:
	var track_size := Vector2(TRACK_HALF_LENGTH * 2.0, TRACK_HALF_THICKNESS * 2.0)
	draw_rect(
		Rect2(Vector2(-TRACK_HALF_LENGTH, -TRACK_OFFSET_Y - TRACK_HALF_THICKNESS), track_size),
		track_color
	)
	draw_rect(
		Rect2(Vector2(-TRACK_HALF_LENGTH, TRACK_OFFSET_Y - TRACK_HALF_THICKNESS), track_size),
		track_color
	)

	var hull_size := Vector2(HULL_HALF_WIDTH * 2.0, HULL_HALF_HEIGHT * 2.0)
	var hull_rect := Rect2(Vector2(-HULL_HALF_WIDTH, -HULL_HALF_HEIGHT), hull_size)
	draw_rect(hull_rect, body_color)
	draw_rect(hull_rect, body_color.darkened(0.35), false, 2.0)

	# A light bar across the nose tells the front from the rear even when the
	# turret points in a different direction.
	draw_line(
		Vector2(FRONT_MARKER_X, -TRACK_HALF_WIDTH),
		Vector2(FRONT_MARKER_X, TRACK_HALF_WIDTH),
		body_color.lightened(0.55),
		3.0
	)


func _draw_main_turret(turret_color: Color, barrel_color: Color) -> void:
	draw_set_transform(Vector2.ZERO, turret_angle - rotation, Vector2.ONE)
	var turret_size := Vector2(TURRET_HALF_WIDTH * 2.0, TURRET_HALF_HEIGHT * 2.0)
	var turret_rect := Rect2(Vector2(-TURRET_HALF_WIDTH, -TURRET_HALF_HEIGHT), turret_size)
	draw_rect(turret_rect, turret_color)
	draw_rect(turret_rect, turret_color.darkened(0.35), false, 2.0)
	draw_line(
		Vector2(BARREL_START, 0.0),
		Vector2(MUZZLE_DISTANCE, 0.0),
		barrel_color,
		BARREL_WIDTH
	)
	if _main_muzzle_flash > 0.0:
		draw_circle(
			Vector2(MUZZLE_DISTANCE + 3.0, 0.0),
			4.5,
			MAIN_MUZZLE_FLASH_COLOR
		)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_machine_gun_turret(turret_color: Color, barrel_color: Color) -> void:
	var machine_gun_turret_color := turret_color.lightened(0.28)
	var machine_gun_barrel_color := barrel_color.lightened(0.35)
	var pivot := MACHINE_GUN_MOUNT.rotated(turret_angle - rotation)
	draw_set_transform(pivot, machine_gun_angle - rotation, Vector2.ONE)

	var turret_size := Vector2(
		MACHINE_GUN_TURRET_HALF_WIDTH * 2.0, MACHINE_GUN_TURRET_HALF_HEIGHT * 2.0
	)
	var turret_rect := Rect2(
		Vector2(-MACHINE_GUN_TURRET_HALF_WIDTH, -MACHINE_GUN_TURRET_HALF_HEIGHT),
		turret_size
	)
	draw_rect(turret_rect, machine_gun_turret_color)
	draw_rect(turret_rect, machine_gun_turret_color.darkened(0.35), false, 1.5)
	draw_line(
		Vector2(MACHINE_GUN_BARREL_START, 0.0),
		Vector2(MACHINE_GUN_BARREL_LENGTH, 0.0),
		machine_gun_barrel_color,
		MACHINE_GUN_BARREL_WIDTH
	)
	if _machine_gun_muzzle_flash > 0.0:
		draw_circle(
			Vector2(MACHINE_GUN_BARREL_LENGTH + 2.0, 0.0),
			3.0,
			MACHINE_GUN_MUZZLE_FLASH_COLOR
		)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_health_bar() -> void:
	var bar_background := Rect2(
		Vector2(-HEALTH_BAR_WIDTH * 0.5, HEALTH_BAR_Y),
		Vector2(HEALTH_BAR_WIDTH, HEALTH_BAR_HEIGHT)
	)
	draw_rect(bar_background, HEALTH_BAR_BACKGROUND)

	var ratio := 0.0
	if max_health > 0:
		ratio = clampf(health / float(max_health), 0.0, 1.0)
	var bar_color := PLAYER_HEALTH_COLOR if is_player else ENEMY_HEALTH_COLOR
	if disabled:
		bar_color = WRECK_HEALTH_COLOR
	draw_rect(
		Rect2(bar_background.position, Vector2(bar_background.size.x * ratio, bar_background.size.y)),
		bar_color
	)
