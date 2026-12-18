# Current task handover

## Status

- **Task and acceptance criteria:** Fix Forward+ Stage 1 whiteout, backwards movement facing, and weapon switching (`1–5, 0`); keep scripts strictly typed and under 200 lines; validate in Vulkan Forward+ and headless Godot 4.8 across all 11 scenes; commit (with Git LFS) and push.
- **Status:** complete
- **Branch, worktree, and base commit:** `main`, `0ceae1a`
- **Pre-existing changes / ownership:** Working tree contained pre-existing uncommitted modifications and untracked assets/scenes (`assets/`, `Download/`, `scenes/enemies/SoldierAllyW1.tscn`, `SoldierAllyW2.tscn`, `scenes/shared/`, `scenes/stages/Stage1Dressing.gd`, `scenes/villagers/`, `.agents/`, `.claude/`, `AGENTS.md`, `CLAUDE.md`). Authorized to commit and push all verified changes.
- **Completed work and decisions:**
  - **Forward+ whiteout fix (`scenes/stages/StageBase.gd`, `scenes/stages/Stage1Dressing.gd`):** Switched Stage 1 `ambient_light_source` to `Environment.AMBIENT_SOURCE_COLOR` (`0.35` energy), tuned `DirectionalLight3D` (`0.45` for Stage 1, `0.9` otherwise), set `tonemap_exposure = 0.7` with `TONE_MAPPER_ACES`, removed `volumetric_fog_enabled` and `glow_enabled`, softened `muddy_ground` albedo/specular, and sanitized imported tree materials (`emission_enabled = false`, `metallic_specular = 0.2`, `roughness >= 0.85`).
  - **Facing fix (`scenes/player/PlayerController.gd`, `scenes/enemies/GuardAI.gd`, `scenes/villagers/Villager.gd`):** Changed movement/facing yaw from `atan2(dir.x, dir.z)` to `atan2(-dir.x, -dir.z)` so `-Z`-forward rigs face their travel direction.
  - **Weapon switching (`project.godot`, `scenes/shared/EquipmentComponent.gd`, `scenes/player/CombatComponent.gd`):** Rebound `weapon_0` to key `0` (`physical_keycode: 48`), added `weapon_3` (`51` → `axe`), `weapon_4` (`52` → `bow`), and `weapon_5` (`53` → `knife`), and kept `talwar` `RightHand` alignment and `0.35` scale.
  - **Temporary rigged character model & stability fixes:** Pointed soldiers, guards, and villagers to `res://assets/characters/npc_male_1/npcNormalMaleIdle.fbx`; added `CapsuleShape3D` to `scenes/villagers/Villager.tscn`; fixed `CombatComponent.receive_attack()` so `defeated` emits before the posture-recovery `await` with an `is_instance_valid(self) and health > 0.0` guard.
- **Relevant files changed:**
  - `project.godot`
  - `scenes/stages/StageBase.gd`
  - `scenes/stages/Stage1Dressing.gd`
  - `scenes/stages/Stage1CombatSetup.gd`
  - `scenes/player/PlayerController.gd`
  - `scenes/player/CombatComponent.gd`
  - `scenes/shared/EquipmentComponent.gd`
  - `scenes/enemies/Guard.tscn`
  - `scenes/enemies/GuardAI.gd`
  - `scenes/enemies/SoldierAllyW1.tscn`
  - `scenes/enemies/SoldierAllyW2.tscn`
  - `scenes/villagers/Villager.tscn`
  - `scenes/villagers/Villager.gd`
  - `HANDOVER.md`
- **Checks run and results:**
  - All 17 `.gd` scripts in `scenes/`, `autoload/`, and `ui/` verified `< 200` lines (max `199`).
  - Godot 4.8 headless validation (`verify_fixes.gd`): `PASS: Villager has CollisionShape3D`, `PASS: CombatComponent lethal posture-break emitted defeated immediately`, `PASS: All 11 scenes loaded and ran frames`, exit code 0, zero `Skeleton3D` warnings, zero GDScript errors.
  - Godot 4.8 Vulkan Forward+ render (`capture_shots_v2.gd`): verified whiteout resolved, Ragho/Talwar visible, and weapon keys `1–5, 0` (`talwar`, `dandpatta`, `axe`, `bow`, `knife`, unequip) working.
- **Blockers, risks, and pending approvals:**
  - **6 pending Mixamo "With Skin" `.fbx` character models** (currently reusing `npc_male_1/npcNormalMaleIdle.fbx`): `assets/characters/soldier_h1/`, `soldier_h2/`, `soldier_w1/`, `soldier_w2/`, `npc_female_1/`, `npc_old_male_1/`.
- **Exact next steps:**
  - Export/move Mixamo "With Skin" `.fbx` files into those 6 folders and update the model paths when ready.
