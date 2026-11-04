class_name Tank
extends CharacterBody2D

## Tank body: health, track movement, turret, gun and schematic drawing.
## Driving decisions come from a PlayerControl or TankAI child controller.

signal died(tank: Tank)
signal fired(muzzle_position: Vector2, direction: Vector2, shooter: Tank, weapon: Weapon)
signal health_changed(current: float)

const MUZZLE_DISTANCE := 40.0
const TRACK_HALF_LENGTH := 26.0
const TRACK_HALF_WIDTH := 20.0
const TURRET_SNAP_ANGLE := 0.006
const FRONT_MARKER_X := 24.0
## Pivot of the machine-gun turret in main-turret local space.
const MACHINE_GUN_MOUNT := Vector2(-3.0, -7.0)
const MACHINE_GUN_BARREL_LENGTH := 28.0

@export var is_player := false
@export var max_health := 2
@export var max_track_speed := 112.0
@export var track_acceleration := 900.0
@export var turn_rate := 1.15
@export var turret_max_speed := 2.0
@export var turret_response := 9.0
## The machine gun sits on its own small turret, so it can track twice as fast.
@export var machine_gun_turret_max_speed := 4.0
@export var machine_gun_turret_response := 16.0

var health := 2.0
var disabled := false
var active := false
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
		_controller = TankAI.new()
		_controller.name = "TankAI"
	add_child(_controller)


func activate() -> void:
	active = true


func deactivate() -> void:
	active = false
	velocity = Vector2.ZERO
	_throttle = 0.0
	_steer = 0.0
	_machine_gun_held = false


func set_drive_input(throttle: float, steer: float) -> void:
	_throttle = clampf(throttle, -1.0, 1.0)
	_steer = clampf(steer, -1.0, 1.0)


func set_turret_target(angle: float) -> void:
	_turret_target = wrapf(angle, -PI, PI)


func set_machine_gun_target(angle: float) -> void:
	_machine_gun_target = wrapf(angle, -PI, PI)


func request_fire() -> void:
	if disabled or not active:
		return
	# The guns are mutually exclusive: while the machine gun trigger is held,
	# the main gun is locked.
	if _machine_gun_held or not main_gun.ready_to_fire():
		return
	_fire_weapon(main_gun)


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
		# The turret keeps a world-space angle and _draw() subtracts the hull
		# rotation, so the cached draw commands must be rebuilt after every
		# turn. Without this the drawn turret follows the hull and snaps back
		# to the real aim on the next redraw.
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


func _rotate_angle(
	current: float, target: float, max_speed: float, response: float, delta: float
) -> float:
	var difference := wrapf(target - current, -PI, PI)
	if absf(difference) <= TURRET_SNAP_ANGLE:
		return target

	# Proportional speed gives smooth acceleration and deceleration.
	var speed := minf(absf(difference) * response, max_speed)
	return wrapf(current + signf(difference) * speed * delta, -PI, PI)


func machine_gun_pivot_position() -> Vector2:
	return global_position + MACHINE_GUN_MOUNT.rotated(turret_angle)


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
	if _hit_flash > 0.0:
		_hit_flash = maxf(_hit_flash - delta, 0.0)
		queue_redraw()
	if _main_muzzle_flash > 0.0:
		_main_muzzle_flash = maxf(_main_muzzle_flash - delta, 0.0)
		queue_redraw()
	if _machine_gun_muzzle_flash > 0.0:
		_machine_gun_muzzle_flash = maxf(_machine_gun_muzzle_flash - delta, 0.0)
		queue_redraw()


func take_damage(amount: float) -> void:
	if disabled:
		return
	health = maxf(health - amount, 0.0)
	_hit_flash = 0.12
	health_changed.emit(health)
	queue_redraw()
	if health <= 0.0:
		_die()


func _die() -> void:
	disabled = true
	deactivate()
	_left_track = 0.0
	_right_track = 0.0
	queue_redraw()
	died.emit(self)


func _draw() -> void:
	var body_color := Color("3f9f4b")
	var track_color := Color("1d4a24")
	var turret_color := Color("58c468")
	var barrel_color := Color("2a6b33")
	if not is_player:
		body_color = Color("a35a48")
		track_color = Color("4f2a24")
		turret_color = Color("c77762")
		barrel_color = Color("6e3a2e")
	if disabled:
		body_color = Color("252525")
		track_color = Color("151515")
		turret_color = Color("343434")
		barrel_color = Color("292929")
	elif _hit_flash > 0.0:
		body_color = body_color.lightened(0.45)
		turret_color = turret_color.lightened(0.45)

	draw_rect(Rect2(-TRACK_HALF_LENGTH, -20.0, TRACK_HALF_LENGTH * 2.0, 8.0), track_color)
	draw_rect(Rect2(-TRACK_HALF_LENGTH, 12.0, TRACK_HALF_LENGTH * 2.0, 8.0), track_color)

	draw_rect(Rect2(-23.0, -13.0, 46.0, 26.0), body_color)
	draw_rect(Rect2(-23.0, -13.0, 46.0, 26.0), body_color.darkened(0.35), false, 2.0)

	# Straight bar from track to track marks the front of the hull, so the
	# front and the rear look different even without a turret.
	draw_line(
		Vector2(FRONT_MARKER_X, -TRACK_HALF_WIDTH),
		Vector2(FRONT_MARKER_X, TRACK_HALF_WIDTH),
		body_color.lightened(0.55),
		3.0
	)

	draw_set_transform(Vector2.ZERO, turret_angle - rotation, Vector2.ONE)
	draw_rect(Rect2(-12.0, -11.0, 24.0, 22.0), turret_color)
	draw_rect(Rect2(-12.0, -11.0, 24.0, 22.0), turret_color.darkened(0.35), false, 2.0)
	draw_line(Vector2(8.0, 0.0), Vector2(MUZZLE_DISTANCE, 0.0), barrel_color, 4.0)
	if _main_muzzle_flash > 0.0:
		draw_circle(Vector2(MUZZLE_DISTANCE + 3.0, 0.0), 4.5, Color(1.0, 0.82, 0.35, 0.9))

	# Small machine-gun turret on top of the main turret. It keeps its own
	# faster world-space angle, so the pivot is placed in main-turret space
	# while the barrel itself is drawn with machine_gun_angle.
	var machine_gun_turret_color := turret_color.lightened(0.28)
	var machine_gun_barrel_color := barrel_color.lightened(0.35)
	var machine_gun_pivot := MACHINE_GUN_MOUNT.rotated(turret_angle - rotation)
	draw_set_transform(machine_gun_pivot, machine_gun_angle - rotation, Vector2.ONE)
	draw_rect(Rect2(-5.0, -4.0, 10.0, 8.0), machine_gun_turret_color)
	draw_rect(
		Rect2(-5.0, -4.0, 10.0, 8.0),
		machine_gun_turret_color.darkened(0.35),
		false,
		1.5
	)
	draw_line(
		Vector2(3.0, 0.0),
		Vector2(MACHINE_GUN_BARREL_LENGTH, 0.0),
		machine_gun_barrel_color,
		2.5
	)
	if _machine_gun_muzzle_flash > 0.0:
		draw_circle(
			Vector2(MACHINE_GUN_BARREL_LENGTH + 2.0, 0.0),
			3.0,
			Color(1.0, 0.92, 0.6, 0.95)
		)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var bar_width := 36.0
	var bar_bg := Rect2(-bar_width * 0.5, -31.0, bar_width, 4.0)
	draw_rect(bar_bg, Color(0.04, 0.04, 0.04, 0.8))
	var ratio := clampf(float(health) / float(max_health), 0.0, 1.0)
	var bar_color := Color("67d477") if is_player else Color("e47b60")
	if disabled:
		bar_color = Color("3a3a3a")
	draw_rect(Rect2(bar_bg.position, Vector2(bar_bg.size.x * ratio, bar_bg.size.y)), bar_color)
