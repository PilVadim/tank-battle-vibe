class_name Battle
extends Node2D

## Battle world: spawns tanks, owns projectiles and impact effects, routes
## combat signals and reports status to the game-flow layer.

signal player_died
signal enemies_defeated
signal status_changed(hp: float, max_hp: int, living_enemies: int, total_enemies: int)

const TANK_SCENE: PackedScene = preload("res://scenes/tank.tscn")

## Match tuning. Change ENEMY_COUNT to make the battle longer or shorter.
const ENEMY_COUNT := 5
const PLAYER_HEALTH := 3
const ENEMY_HEALTH := 2
const PLAYER_SPAWN_POSITION := Vector2(0.0, 280.0)

## Enemy archetypes in spawn order. The first two are the thinking tanks; the
## rest wander randomly, so a match never turns into a firing squad. Append
## more scripts here to add archetypes to the squad.
const ENEMY_BEHAVIOURS: Array[Script] = [
	preload("res://scripts/ai_hunter.gd"),
	preload("res://scripts/ai_orbiter.gd"),
]

@onready var tanks_root: Node2D = $Tanks
@onready var projectiles_root: Node2D = $Projectiles
@onready var effects_root: Node2D = $Effects

var player: Tank = null
var enemies: Array[Tank] = []


## Clears the previous match and spawns the player plus ENEMY_COUNT enemies.
func start_battle() -> void:
	clear()
	player = _spawn_tank(true, PLAYER_SPAWN_POSITION, -PI * 0.5)
	var taken: Array[Vector2] = [player.position]
	for index in ENEMY_COUNT:
		var spawn_position := SpawnLayout.find_enemy_spawn(player.position, taken)
		taken.append(spawn_position)
		enemies.append(
			_spawn_tank(false, spawn_position, randf_range(-PI, PI), _enemy_ai(index))
		)
	_emit_status()


## Picks the behaviour for enemy number `index`. Archetypes come from
## ENEMY_BEHAVIOURS in order and the rest of the squad wanders randomly, which
## also means the default controller in Tank. Non-null also marks the tank as
## elite, so the thinking tanks are drawn in the violet palette.
func _enemy_ai(index: int) -> TankController:
	if index >= ENEMY_BEHAVIOURS.size():
		return null
	return ENEMY_BEHAVIOURS[index].new() as TankController


## Removes every tank, projectile and effect. Used before starting a new match.
func clear() -> void:
	_clear_children(tanks_root)
	_clear_children(projectiles_root)
	_clear_children(effects_root)
	enemies.clear()
	player = null


## Stops the battle without removing tanks: wrecks stay visible, and the tank
## that ended the match keeps playing its destruction burst, which it draws
## itself. Projectiles and free-floating effects are cleaned up.
func freeze() -> void:
	for tank in _all_tanks():
		tank.deactivate()
	_clear_children(projectiles_root)
	_clear_children(effects_root)


## Number of enemies that are still alive.
func living_enemies() -> int:
	var count := 0
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.disabled:
			count += 1
	return count


func _clear_children(root: Node) -> void:
	for child in root.get_children():
		# Remove immediately so a node queued for deletion cannot be picked up
		# by the next bullet or spawn during the same frame.
		root.remove_child(child)
		child.queue_free()


func _spawn_tank(
	player_controlled: bool, spawn_position: Vector2, facing: float, ai: TankController = null
) -> Tank:
	var tank := TANK_SCENE.instantiate() as Tank
	tank.is_player = player_controlled
	tank.max_health = PLAYER_HEALTH if player_controlled else ENEMY_HEALTH
	tank.ai_controller = ai
	tank.elite = ai != null
	tank.position = spawn_position
	tank.rotation = facing
	tank.turret_angle = facing
	tank.machine_gun_angle = facing
	tanks_root.add_child(tank)
	tank.died.connect(_on_tank_died)
	tank.fired.connect(_on_tank_fired)
	tank.health_changed.connect(_on_tank_health_changed)
	tank.activate()
	return tank


func _on_tank_fired(
	muzzle_position: Vector2, direction: Vector2, shooter: Tank, weapon: Weapon
) -> void:
	if not is_instance_valid(shooter) or shooter.disabled:
		return
	if weapon == null or weapon.projectile_scene == null:
		return
	var bullet := weapon.projectile_scene.instantiate() as Bullet
	bullet.impacted.connect(_on_bullet_impacted)
	bullet.setup(direction, shooter, weapon, muzzle_position)
	projectiles_root.add_child(bullet)
	bullet.global_position = muzzle_position


## The projectile only reports the hit; the battle owns the visual effect.
func _on_bullet_impacted(
	hit_position: Vector2, hit_direction: Vector2, impact_scale: float
) -> void:
	var burst := SparkBurst.new()
	effects_root.add_child(burst)
	burst.setup(hit_position, hit_direction, impact_scale)


func _on_tank_health_changed(_current: float) -> void:
	_emit_status()


func _on_tank_died(tank: Tank) -> void:
	if tank == player:
		player_died.emit()
		return
	_emit_status()
	if living_enemies() == 0:
		enemies_defeated.emit()


func _all_tanks() -> Array[Tank]:
	var result: Array[Tank] = []
	if is_instance_valid(player):
		result.append(player)
	for enemy in enemies:
		if is_instance_valid(enemy):
			result.append(enemy)
	return result


func _emit_status() -> void:
	var hp := 0.0
	if is_instance_valid(player):
		hp = player.health
	status_changed.emit(hp, PLAYER_HEALTH, living_enemies(), ENEMY_COUNT)
