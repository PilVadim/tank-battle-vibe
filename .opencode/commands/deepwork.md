---
description: Deep-work loop — plan, implement, verify until the Godot checks pass
---

$ARGUMENTS

You are in **deep work** mode: finish the job, do not stop at a plan or a
half-done edit. Work on this Godot 4.5 project only.

If the request above is a question or a code review, answer it and stop; the
loop below is for changes.

## 0. Goal and proof

- Restate the goal in one sentence.
- Write the acceptance checks that prove it is done. Prefer checks you can run:
  parse/compile output, a 3-frame smoke run, specific node/constant values, a
  concrete gameplay behavior, a diff that contains exactly the intended files.
- If the request is subjective ("feel better", "look nicer"), turn it into
  observable outcomes (values, timing, draw calls) before coding.

## 1. Recon before writing

- Read `AGENTS.md`, `README.md`, and every script/scene you plan to touch.
- Grep for the constants, signals, and node paths involved; map the data flow
  (`main.gd` → `battle.gd` → `tank.gd` → `weapon.gd` → `bullet.gd`).
- Check `git status`/`git diff` first so you do not overwrite unrelated work.

## 2. Plan in verifiable slices

- Split the job into the smallest slices that each leave the project runnable.
- Keep a todo list and update it as you go. One slice in progress at a time.

## 3. Execute

- Smallest diff that satisfies the slice; follow existing style (tabs, typed
  GDScript, Russian player-facing text, English comments).
- Do not touch `.godot/`, `.import`, or `.gd.uid` files.
- After each slice run the gate:

```bash
G=~/.config/opencode/skills/godot/scripts/godot.sh
bash "$G" --headless --path . --editor --quit
bash "$G" --headless --path . --quit-after 3
```

- Also `--check-only` every changed script. Known false failure:
  `bullet.gd` and `machine_gun_bullet.gd` report
  `[ext_resource] referenced non-existent resource` on Godot 4.5.1; ignore that
  one and rely on the import + smoke run.

## 4. Definition of done

All of these must be true:

- Every acceptance check from step 0 passes.
- Exit code 0 and no `SCRIPT ERROR`, `Parse Error`, `ERROR:`, `Node not found`,
  or `Failed to load` in the output.
- `README.md` updated if controls, rules, or tuning constants changed.
- `git status` shows only the files you meant to change.

## 5. Loop discipline

- Never report success without pasting the command output that proves it.
- A failing check means keep working. Fix the cause, rerun the gate.
- If the same fix fails twice, stop and report: hypothesis, evidence, and the
  smallest experiment that would confirm or kill it.
- Do not expand scope, do not refactor unrelated code, do not "clean up" files
  you were not asked about.
- Do not invent assets, dependencies, or autoloads.

## 6. Report

- What changed, file by file, and why.
- Commands run with their results (copy the relevant lines).
- Anything still unverified, and the next check you would run.
