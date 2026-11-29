class_name Tank
extends CharacterBody2D

## Tank body: health, track movement, both turrets, weapons and the controller
## that drives it. Drawing lives in TankArt, turret smoothing in TurretMount and
## differential steering in TrackDrive; this class owns the state they share.

signal died(tank: Tank)
signal fired(muzzle_position: Vector2, direction: Vector2, shooter: Tank, weapon: Weapon)
signal health_changed(current: float)

const HIT_FLASH_TIME := 0.12
## Size of the spark burst a destroyed tank throws. Larger than a bullet impact
## so the kill reads as an explosion.
const DESTRUCTION_SPARK_SCALE := 1.5

## The player hull drives and turns faster than the enemy one. Turret speeds
## and weapon reloads are deliberately left untouched.
const PLAYER_HULL_BONUS := 1.25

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
## drags the aim away from the mouse; drawing compensates for the hull rotation.
var turret_angle: float:
	get:
		return _main_turret.angle
	set(value):
		_main_turret.angle = value
## World-space direction of the machine-gun turret mounted on the main turret.
var machine_gun_angle: float:
	get:
		return _machine_gun_turret.angle
	set(value):
		_machine_gun_turret.angle = value
var main_gun := MainGun.new()
var machine_gun := MachineGun.new()

var _controller: TankController = null
var _tracks := TrackDrive.new()
var _main_turret := TurretMount.new()
var _machine_gun_turret := TurretMount.new()
## Sparks of this tank's destruction. Drawn between the hull and the turrets.
var _explosion := SparkSpray.new()
var _throttle := 0.0
var _steer := 0.0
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
	_main_turret.max_speed = turret_max_speed
	_main_turret.response = turret_response
	_machine_gun_turret.max_speed = machine_gun_turret_max_speed
	_machine_gun_turret.response = machine_gun_turret_response
	_main_turret.target = turret_angle
	_machine_gun_turret.target = machine_gun_angle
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
	_tracks.stop()
	_machine_gun_held = false


## Sets the requested throttle and track steering in the range [-1, 1].
func set_drive_input(throttle: float, steer: float) -> void:
	_throttle = clampf(throttle, -1.0, 1.0)
	_steer = clampf(steer, -1.0, 1.0)


## Points the main turret at a world-space angle.
func set_turret_target(angle: float) -> void:
	_main_turret.aim_at(angle)


## Points the machine-gun turret at a world-space angle.
func set_machine_gun_target(angle: float) -> void:
	_machine_gun_turret.aim_at(angle)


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
	_update_explosion(delta)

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
	_tracks.advance(_throttle, _steer, max_track_speed, track_acceleration, delta)

	var angular_step := _tracks.angular_velocity(max_track_speed, turn_rate) * delta
	if not is_zero_approx(angular_step):
		rotation += angular_step
		# Turret angles are world-space, so the cached draw commands must be
		# rebuilt after every hull turn. Otherwise the drawn turret follows the
		# hull until the next redraw and then snaps back to the real aim.
		queue_redraw()
	velocity = Vector2.RIGHT.rotated(rotation) * _tracks.linear_speed()
	move_and_slide()


func _update_turrets(delta: float) -> void:
	var main_moved := _main_turret.advance(delta)
	var machine_gun_moved := _machine_gun_turret.advance(delta)
	if main_moved or machine_gun_moved:
		queue_redraw()


## World-space pivot of the machine-gun turret on top of the main turret.
## The mount is a point fixed on the main turret, so drawing rotates it in the
## tank's local frame by `turret_angle - rotation`. Turning that local point
## into world space multiplies by R(rotation), and the two rotations cancel:
## R(rotation) * R(turret_angle - rotation) = R(turret_angle). Do not "fix" this
## to rotate by `turret_angle - rotation` here: that would cancel twice.
func machine_gun_pivot_position() -> Vector2:
	return global_position + TankArt.MACHINE_GUN_MOUNT.rotated(turret_angle)


## World-space muzzle position of the machine gun.
func machine_gun_muzzle_position() -> Vector2:
	var direction := Vector2.RIGHT.rotated(machine_gun_angle)
	return machine_gun_pivot_position() + direction * TankArt.MACHINE_GUN_BARREL_LENGTH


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
		muzzle_position = global_position + direction * TankArt.MUZZLE_DISTANCE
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
	# The burst starts at the hull centre, i.e. under the turret, and is drawn
	# by the tank itself so the turrets stay on top of the sparks.
	_explosion.setup(Vector2.ZERO, DESTRUCTION_SPARK_SCALE, SparkSpray.Spread.FULL_CIRCLE)
	queue_redraw()
	died.emit(self)


## Runs even for wrecks: physics stops for a disabled tank, but its explosion
## still has to play out. The expensive work is skipped once it has faded.
func _update_explosion(delta: float) -> void:
	if _explosion.advance(delta):
		queue_redraw()


func _draw() -> void:
	var palette := TankArt.palette_for(is_player, elite, disabled)
	if not disabled and _hit_flash > 0.0:
		TankArt.lighten_for_hit(palette)

	TankArt.draw_hull(self, palette)
	# Under the turrets: the explosion comes from the hull centre and must not
	# cover the tank's own silhouette.
	_explosion.draw_into(self)
	TankArt.draw_main_turret(self, palette, rotation, turret_angle, _main_muzzle_flash)
	TankArt.draw_machine_gun_turret(
		self, palette, rotation, turret_angle, machine_gun_angle, _machine_gun_muzzle_flash
	)
	TankArt.draw_health_bar(self, is_player, disabled, health, max_health)
