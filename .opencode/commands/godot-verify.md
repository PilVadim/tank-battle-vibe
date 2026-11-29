---
description: Godot gate — compile all scripts, then smoke-run 3 frames
---

Run the project gate, then report PASS or FAIL with the offending lines.

Import and compile every script:

!`bash "$HOME/.config/opencode/skills/godot/scripts/godot.sh" --headless --path . --editor --quit 2>&1 | tail -15`

Smoke-run the main scene for 3 frames:

!`bash "$HOME/.config/opencode/skills/godot/scripts/godot.sh" --headless --path . --quit-after 3 2>&1 | tail -15`

Verdict: FAIL if either block shows a non-zero exit, `SCRIPT ERROR`,
`Parse Error`, `ERROR:`, `Node not found`, or `Failed to load`; otherwise PASS.
Quote the exact lines you based the verdict on. The `bullet.gd` /
`machine_gun_bullet.gd` `--check-only` quirk does not apply here.
