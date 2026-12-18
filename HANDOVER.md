# Current task handover

## Status

- **Task and acceptance criteria:** Fix `drum.fbx` / `Download/` FBX import errors, set up Stage 1 (Gunjavne Monsoon Trail) as a training village with 1 main player (`ragho.fbx`), distinct male/female NPCs, `w1` friendly soldiers and `h1` enemy soldiers with swords, and add keyboard attack/move/dance/idle bindings.
- **Status:** complete
- **Branch, worktree, and base commit:** `main`, `89f7077`
- **Pre-existing changes / ownership:** Clean commit `89f7077` was on `main`; new changes committed and pushed on top.
- **Completed work and decisions:**
  - **FBX import fix:** Added `Download/.gdignore` so Godot does not import raw files in `Download/`, and removed broken `assets/environment/props/drum.fbx` (and `.import`) which referenced missing `tong_DefaultMaterial_*.jpg` textures (`drum_converted.glb` is used instead).
  - **Stage 1 training village & faction rules:**
    - Kept 1 main player (`ragho.fbx`).
    - Restored distinct NPC/soldier models (`npc_female_1/base.fbx`, `npc_male_1/npcNormalMaleIdle.fbx`, `npc_old_male_1/base.fbx`, `soldier_h1/base_basic_shaded.fbx`, `soldier_h2/base.fbx`, `soldier_w1/base.fbx`, `soldier_w2/base.fbx`) with `warn_missing_skeleton = false` on NPCs/soldiers (`true` on `Player.tscn`).
    - Enforced weapon & faction rules: `SoldierAllyW1` (`faction = 0`, friend) and `soldier_h1` (`faction = 1`, villain) carry `talwar` swords; `soldier_h2`, `SoldierAllyW2`, and villagers carry no weapons.
  - **Keyboard combat & emote bindings (`project.godot`, `CombatComponent.gd`, `PlayerAnimationDriver.gd`):**
    - `J` (in addition to `LMB`) = `attack_light`; `K` (in addition to `RMB`) = `parry_block`
    - `H` = `attack_heavy` (`heavy_combo`); `V` = `attack_punch` (`punch_combo`); `B` = `attack_knee` (`knee_fly`)
    - `G` = dance (keeps dancing while `G` is held); `I` = `emote_idle` (returns to `idle`).
- **Relevant files changed:**
  - `Download/.gdignore`
  - `assets/environment/props/drum.fbx` (removed), `assets/environment/props/drum.fbx.import` (removed)
  - `project.godot`
  - `scenes/player/Player.tscn`, `PlayerModelLoader.gd`, `PlayerAnimationDriver.gd`, `CombatComponent.gd`
  - `scenes/enemies/Guard.tscn`, `SoldierAllyW1.tscn`, `SoldierAllyW2.tscn`
  - `scenes/stages/Stage1CombatSetup.gd`, `Stage1Dressing.gd`
  - `HANDOVER.md`
- **Checks run and results:**
  - All 17 `.gd` scripts in `scenes/`, `autoload/`, and `ui/` verified `< 200` lines (max `199`).
  - Godot 4.8 headless validation (`verify_fixes.gd`): `PASS: Villager has CollisionShape3D`, `PASS: CombatComponent lethal posture-break emitted defeated immediately`, `PASS: All 11 scenes loaded and ran frames`, exit code 0, zero `Skeleton3D` warnings, zero `tong_DefaultMaterial` / `fbx_document` errors.
- **Blockers, risks, and pending approvals:**
  - 6 character models (`soldier_h1`, `soldier_h2`, `soldier_w1`, `soldier_w2`, `npc_female_1`, `npc_old_male_1`) still use unrigged `base*.fbx` meshes until Mixamo "With Skin" `.fbx` files are placed in their folders.
- **Exact next steps:**
  - Open in Godot 4.8 and playtest Stage 1 training village (`WASD`, `Shift`, `C`, `Space/X`, `1-5/0`, `J/K/H/V/B`, `G/I`).
