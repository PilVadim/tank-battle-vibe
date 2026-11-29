# AGENTS.md

Project guidance for AI agents working on this repository. Read it before editing.

## Project

"Schematic Tank Battle" — a top-down 2D tank battle in **Godot 4.5**, GDScript,
GL Compatibility renderer. One player tank vs `ENEMY_COUNT` (5) AI tanks on a
900×900 field inside a 1000×1000 canvas.

Everything is procedural: no sprites, textures, audio, fonts, themes, or
autoloads. Tanks, bullets, sparks, the field and the HUD are drawn in `_draw()`
or built from `Label` nodes.

Entry point: `scenes/main.tscn` (from `project.godot`). Flow: wait for any key →
one match → result screen → next key restarts.

## Run and verify

The Godot binary may not be on `PATH`; use the skill wrapper:

```bash
G=~/.config/opencode/skills/godot/scripts/godot.sh

bash "$G" --path .                              # play (interactive)
bash "$G" --headless --path . --editor --quit   # reimport + compile every script
bash "$G" --headless --path . --quit-after 3    # smoke-run 3 frames
bash "$G" --headless --path . --check-only --script res://scripts/tank.gd
```

`--editor --quit` is the primary parse gate: it compiles all scripts and
refreshes the global class cache. A run is green only when the exit code is 0
**and** the output contains no `SCRIPT ERROR`, `Parse Error`, `ERROR:`,
`Node not found`, or `Failed to load`.

Known Godot 4.5.1 quirk: `--check-only --script res://scripts/bullet.gd` (and
`machine_gun_bullet.gd`) reports `[ext_resource] referenced non-existent
resource` even though the game runs fine. Verify those two with the import and
smoke steps instead; do not "fix" the scene because of it.

## Architecture

Scene tree (`scenes/main.tscn`):

```text
Main (main.gd)                  game flow: waiting / playing / ended / restart
├── Arena (arena.gd)            procedural floor, grid, centre marker, border
├── Walls (StaticBody2D)        4 border CollisionShape2D
├── Battle (battle.gd)          match owner
│   ├── Tanks                   spawned Tank instances
│   ├── Projectiles             spawned Bullet instances
│   └── Effects                 SparkBurst instances
├── Camera2D                    static, centred on the field
└── UI (battle_ui.gd, CanvasLayer)  title, hint, HUD labels
```

| Script | Responsibility |
| --- | --- |
| `main.gd` | State machine, restart delay, wires `Battle` signals to `BattleUI`. |
| `battle.gd` | Spawns tanks, instantiates projectiles, owns impact effects, emits match results. |
| `tank.gd` | Tank state: health, firing, controller wiring, movement loop. Delegates drawing, aim smoothing and track steering. |
| `tank_art.gd` | Hull, track, turret and machine-gun geometry plus all palettes; draws them into the tank from `Tank._draw()`. |
| `turret_mount.gd` | One turret's aim: world-space angle easing toward a target (two instances per tank). |
| `track_drive.gd` | Differential drive: track speed easing, forward speed and hull turn rate. |
| `weapon.gd` | Base weapon data: cooldown, range, speed, damage (plain `RefCounted`). |
| `main_gun.gd`, `machine_gun.gd` | Set the numbers and projectile scene for each weapon. |
| `bullet.gd` | Projectile: deceleration, range limit, ray-cast hits, damage falloff. |
| `machine_gun_bullet.gd` | Bullet variant that draws a short white dash. |
| `spark_spray.gd` | Spark simulation and drawing in local space: cone along the shot or a full circle, optional colour and size. |
| `spark_burst.gd` | `SparkSpray` wrapped in a `Node2D` for free-floating effects, drawn above tanks and bullets. |
| `tank_controller.gd` | Interface (`update(tank, delta)`) for input sources. |
| `player_control.gd` | WASD + mouse control. |
| `tank_ai.gd` | Base enemy AI: target lookup, track steering, wall/crowd avoidance, lead aiming, fire discipline. Subclasses override `_think()`. |
| `ai_hunter.gd` | Closes to a standoff distance and duels; reverses when crowded. |
| `ai_orbiter.gd` | Circles the player at a fixed radius without stopping. |
| `ai_wanderer.gd` | The original random driving/aiming, kept as the easy behaviour. |
| `spawn_layout.gd` | Random enemy spawn points with clearance rules. |
| `game_input.gd` | Registers input actions at runtime. |
| `arena.gd`, `battle_ui.gd` | Field drawing, all text and HUD. |

Signal flow:

```text
Tank.fired(muzzle, dir, shooter, weapon) → Battle spawns weapon.projectile_scene
Bullet.impacted(pos, dir)                → Battle spawns SparkBurst
Tank.died / Tank.health_changed          → Battle → player_died / enemies_defeated / status_changed
player_died / enemies_defeated / status_changed → main.gd → BattleUI
```

## Conventions

- GDScript 2 with **tabs**. Match the typing of the file you edit.
- `class_name` for reusable types; `_` prefix for private members;
  `UPPER_SNAKE_CASE` for constants; `@export` only for per-instance tuning.
- Player-facing text is **Russian**; identifiers and comments are **English**.
- Nodes via typed `@onready var name: Type = $Path`.
- No autoloads. Input actions live in `game_input.gd`
  (`GameInput.ensure_actions()`); add bindings there, not in `project.godot`.
- Visuals are `_draw()` only. Call `queue_redraw()` when drawn state changes.
  Layering uses `z_index` (bullets 2, sparks 10).
- No external assets. If one is ever added, let Godot generate `.import` files
  and UIDs; never hand-write them.

## Invariants (change deliberately)

- Field 900 px; enemies spawn in the upper third of the field
  (`SpawnLayout.SPAWN_MIN_Y` = -410 to `SPAWN_MAX_Y` = -150, x within 360 px);
  player at `(0, 280)` facing up; `SpawnLayout` enforces player/enemy clearances.
- Player HP 3, enemy HP 2, `ENEMY_COUNT` 5.
- The player hull gets `Tank.PLAYER_HULL_BONUS` (1.25×) on `max_track_speed` and
  `turn_rate` only, applied in `Tank._ready`. Turret speeds and weapon reloads
  are identical for both sides.
- Main gun: 900 px range, 780 px/s start speed, 0.275 s cooldown, 1.0 damage.
- Machine gun: half range, 10× less damage, 4× faster cooldown; holding it
  blocks the main gun. `Weapon.impact_scale` sizes the impact sparks, so a
  machine-gun hit throws sparks 4× smaller than a cannon hit.
- Damage falloff: full damage inside half range, then linear down to ~0 at max
  range (`Bullet._damage_at`).
- Bullets use `COLLISION_MASK = 3` (layer 1 tanks, layer 2 walls), ignore the
  shooter's RID and pass through same-team tanks.
- Point-blank hits must register (see `_first_cast_origin` and
  `hit_from_inside` in `bullet.gd`). A ray that starts inside a hull must still
  report it, otherwise a shell fired while an enemy is ramming passes through.
- The tank collision box matches the drawn silhouette, tracks included:
  `RectangleShape2D` 52×40 in `tank.tscn`, which is
  `TRACK_HALF_LENGTH * 2` by `TRACK_HALF_WIDTH * 2`. Shrinking it lets shells
  visibly cross the tracks without registering.
- `Battle._clear_children` removes children before `queue_free` so a node queued
  for deletion cannot be picked up during the same frame.
- `Battle.freeze()` clears projectiles and free-floating effects. It does not
  hide the tank explosion: each tank owns its destruction spark spray and draws
  it itself, so the wreck keeps exploding on the result screen.
- The tank draws that spray between the hull and the turrets (`Tank._draw`).
  Do not spawn it through `Battle.effects_root`: `SparkBurst` sits at `z_index`
  10, above the whole tank, and would cover the turret.
- Restart delay is 0.7 s.
- Enemy squad is 2 smart archetypes (`ENEMY_BEHAVIOURS` in `battle.gd`) plus
  wanderers. Smart AI is deliberately paced: `TankAI.fire_interval` and
  `aim_jitter` keep the 0.275 s cannon from becoming a firing squad. Accurate,
  unlimited-rate AI kills a 3 HP player in seconds — tune these before
  tightening anything else.
- `TankAI._flight_time` is the closed form of the projectile's linear
  deceleration. `distance / speed` underestimates flight time by 17% at half
  range, which is more than a tank hull, so never replace it with a naive lead.

## Change checklist

1. Read this file, `README.md`, and every script/scene you will touch.
2. Make the smallest change; keep existing style and structure.
3. Run `--editor --quit`, then the `--quit-after 3` smoke run.
4. Run `--check-only` for each changed script that supports it.
5. If controls, rules, or tuning constants change, update the Russian
   `README.md` (controls table, rules, "Особенности", structure list).
6. Report the exact commands and their output. Never claim success without it.

## Do not

- Edit `.godot/`, `*.import`, or `*.gd.uid` by hand.
- Rename scripts or scenes without letting Godot update references.
- Refactor unrelated code or reformat whole files.
- Add dependencies, autoloads, or assets unless asked.
