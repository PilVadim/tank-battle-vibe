class_name Battle
extends Node2D

## Battle world: spawns tanks, owns projectiles, routes combat signals
## and reports status to the game-flow layer.

signal player_died
signal enemies_defeated
signal status_changed(hp: float, max_hp: int, living_enemies: int, total_enemies: int)

const TANK_SCENE: PackedScene = preload("res://scenes/tank.tscn")

const ENEMY_COUNT := 8
const PLAYER_HEALTH := 3
const ENEMY_HEALTH := 2
const PLAYER_SPAWN_POSITION := Vector2(0.0, 280.0)

@onready var tanks_root: Node2D = $Tanks
@onready var projectiles_root: Node2D = $Projectiles

var player: Tank = null
var enemies: Array[Tank] = []


func start_battle() -> void:
	clear()
	player = _spawn_tank(true, PLAYER_SPAWN_POSITION, -PI * 0.5)
	var taken: Array[Vector2] = [player.position]
	for i in ENEMY_COUNT:
		var spawn_position := SpawnLayout.find_enemy_spawn(player.position, taken)
		taken.append(spawn_position)
		enemies.append(_spawn_tank(false, spawn_position, randf_range(-PI, PI)))
	_emit_status()


func clear() -> void:
	for child in tanks_root.get_children():
		tanks_root.remove_child(child)
		child.queue_free()
	for child in projectiles_root.get_children():
		projectiles_root.remove_child(child)
		child.queue_free()
	enemies.clear()
	player = null


func freeze() -> void:
	for tank in _all_tanks():
		tank.deactivate()
	for projectile in projectiles_root.get_children():
		projectile.queue_free()


func living_enemies() -> int:
	var count := 0
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.disabled:
			count += 1
	return count


func _spawn_tank(player_controlled: bool, spawn_position: Vector2, facing: float) -> Tank:
	var tank := TANK_SCENE.instantiate() as Tank
	tank.is_player = player_controlled
	tank.max_health = PLAYER_HEALTH if player_controlled else ENEMY_HEALTH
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
	bullet.setup(direction, shooter, weapon, muzzle_position)
	projectiles_root.add_child(bullet)
	bullet.global_position = muzzle_position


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
