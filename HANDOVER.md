# Current task handover

## Status

- **Task and acceptance criteria:** Add GTA-style mouse-look/aimed combat and right-click dagger switch, restore distinct NPC/soldier models so they no longer look like Ragho clones, fix the glowing white drum prop, fix `CombatComponent` attack facing direction, validate all 11 scenes, commit, and push.
- **Status:** complete
- **Branch, worktree, and base commit:** `main`, `bc89b09`
- **Pre-existing changes / ownership:** Clean commit `bc89b09` was on `main`; new changes committed and pushed on top.
- **Completed work and decisions:**
  - **GTA mouse-look combat & right-click dagger (`PlayerController.gd`, `EquipmentComponent.gd`, `CombatComponent.gd`, `HUD.tscn`):**
    - Clicking LMB/RMB re-captures mouse cursor if released; LMB/RMB aligns `Visual` (`model_root`) to `camera_pivot.rotation.y` and holding RMB (`PARRY`) smoothly tracks mouse camera yaw.
    - Pressing `parry_block` (`RMB`) equips `&"knife"` (`Copper_Dagger.fbx`) via `EquipmentComponent` and keeps parry/block active.
    - Fixed `CombatComponent.attack()` directional dot-product to use `Visual`'s forward (`-Visual.global_transform.basis.z`) rather than unrotated `Player` root.
    - Updated `HUD` `ControlsBar` to `[RMB] Dagger / Parry`.
  - **Distinct NPC & soldier models (`Stage1Dressing.gd`, `Stage1CombatSetup.gd`, `Guard.tscn`, `SoldierAllyW1.tscn`, `SoldierAllyW2.tscn`, `PlayerModelLoader.gd`, `Villager.gd`, `GuardAI.gd`):**
    - Mapped `npc_female_1`, `npc_old_male_1`, `npc_sadhu`, `soldier_h1`, `soldier_h2`, `soldier_w1`, `soldier_w2`, and `high_rank_male_w1` to their distinct `base_basic_pbr.fbx` meshes (`emission_enabled = false`, `roughness >= 0.78`), keeping `npc_male_1` on rigged `npcNormalMaleIdle.fbx` with olive tint (`Color(0.58, 0.74, 0.52)`).
    - Added subtle procedural walk bobbing in `Villager.gd` and `GuardAI.gd` when `animation_player` is null (for static `base_basic_pbr.fbx` models pending Mixamo With Skin exports).
    - Fixed untextured `drum_converted.glb` material to warm wood/leather brown (`Color(0.32, 0.20, 0.12)`).
- **Relevant files changed:**
  - `scenes/player/PlayerController.gd`, `CombatComponent.gd`, `PlayerModelLoader.gd`
  - `scenes/shared/EquipmentComponent.gd`
  - `scenes/enemies/Guard.tscn`, `GuardAI.gd`, `SoldierAllyW1.tscn`, `SoldierAllyW2.tscn`
  - `scenes/villagers/Villager.gd`
  - `scenes/stages/Stage1CombatSetup.gd`, `Stage1Dressing.gd`
  - `ui/HUD.tscn`
  - `HANDOVER.md`
- **Checks run and results:**
  - All 17 `.gd` scripts verified `< 200` lines (max `198`).
  - Godot 4.8 headless validation (`verify_fixes.gd`) passed all 11 scenes with exit code `0`, zero `Skeleton3D` warnings, and zero GDScript errors.
  - Godot 4.8 Vulkan Forward+ render (`verify_render_v3.gd`) visually confirmed distinct female/elder/sadhu/soldier/commander models, brown drum prop, Ragho forward facing, and `[RMB] Dagger / Parry` controls bar.
- **Blockers, risks, and pending approvals:**
  - Same 6 character folders (`soldier_h1`, `soldier_h2`, `soldier_w1`, `soldier_w2`, `npc_female_1`, `npc_old_male_1`, plus `npc_sadhu`/`high_rank_male_w1`) still await Mixamo "With Skin" `.fbx` files (both `Skeleton3D` and `MeshInstance3D` in one FBX) for full skeletal animations; currently they render their distinct `base_basic_pbr.fbx` meshes with procedural walk bobbing.
- **Exact next steps:**
  - Playtest Stage 1 in Godot 4.8 (`F5`) with mouse-look, LMB attack, and RMB dagger switch.
