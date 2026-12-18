# Current task handover

## Status

- **Task and acceptance criteria:**
  1. Remove `coconutTree.fbx` (palm tree), hide flat `Plane` base meshes under trees (bright-green squares), anchor floating fort/ridge blocks in the sky, and thicken `tall_grass` stealth clusters.
  2. Integrate `scenes/shared/NPCDatabase.gd` (`RANK_STATS` R0–R5, `CLASS_HP_MULT`, historical `TITLES` F/E/N, `get_npc_data(npc_id)`) and wire `npc_id` across `GuardAI`, `Villager`, `CombatComponent`, `HUD`, `Stage1CombatSetup`, and `Stage1Dressing` using the renamed `assets/characters/` IDs.
  3. Fix the 1 HP indestructible-enemy bug, block all `team_F` friendly fire against `team_F`/`team_N`, make `team_N` villagers invulnerable and ignored by `GuardAI`, and show real titles (`Chaukidar`, `Daffadar`, `Mavala`, `Sardar`, `Patil`, `Rayat`) on HUD instead of `@CharacterBody3D@69`.
  4. Fix NPC sliding and hand/arm/leg animation desync (`AutoSkinBinder` world-space shoulder A-pose FK aiming, zero velocity during `attack_*`/`impact`/`death_*`, `TimeScale` speed sync, non-spamming `AnimationTree.travel`).
- **Status:** verified and ready for commit/push
- **Branch, worktree, and base commit:** `main`, `7070905`
- **Pre-existing / user-owned files kept separate (untouched unless noted):**
  - Left in working tree (not part of this commit unless requested): `autoload/GameManager.gd`, `Download/`, `.vscode/settings.json`, `addons/godot_ai/`, `addons/guide/`, `guide_examples/`, `default_bus_layout.tres`, deleted `assets/environment/nature/Tree2.obj` & `Tree2.obj.import`.
  - User-renamed character folders wired and included: `EM_GRD_R1_V1`, `EM_GRD_R1_V2`, `EM_INF_R3_V1`, `FM_GRD_R1_V1`, `FM_GRD_R1_V2`, `FM_INF_R3_V1`, `MF_SPY_R3_01`, `NF_VIL_R0_01`, `NF_VIL_R0_02`, `NM_VIL_R0_01`, `NM_VIL_R0_02` (replacing legacy `soldier_*`, `high_rank_male_*`, `npc_*` folders) + user-deleted `assets/environment/nature/bananaTree.fbx*`.
- **Completed work and decisions:**
  - **`scenes/shared/NPCDatabase.gd` (new, 62 lines):** `RANK_STATS` (`R0`–`R5`), `CLASS_HP_MULT` (`INF`, `RNG`, `CAV`, `GRD`, `SPY`, `VIL`), `TITLES` (`F`, `E`, `N`), and `get_npc_data(npc_id)` returning exact titles, max HPs (`Mavala` 100, `Sardar` 250, `Chaukidar` 115, `Daffadar` 125, `Patil` 120, `Rayat` 60), and `troop_cap`.
  - **NPC wiring & HUD (`GuardAI.gd`, `Villager.gd`, `CombatComponent.gd`, `CombatDeathHandler.gd`, `HUD.gd`, `Guard.tscn`, `SoldierAllyW1.tscn`, `SoldierAllyW2.tscn`, `Villager.tscn`, `Stage1CombatSetup.gd`, `Stage1Dressing.gd`):**
    - Added `npc_id`, `display_name`, `allegiance`, `troop_cap`, `max_hp`, `current_hp`, and `"team_" + allegiance` grouping.
    - Fixed 1 HP stall (skipping `health <= 0.0`, sorting nearest live target, removing dead corpses from `"combatant"`, `< 0.5` health snap-to-zero, clean `defeated` + `death_1`/`death_2`).
    - Blocked `team_F` friendly fire against `team_F`/`team_N`, marked `team_N` (`VIL`) invulnerable, and locked `HUD/Root/TargetStatus` to `player_targeted` actors displaying `display_name`.
  - **Auto-skin hand/arm alignment & stride sync (`AutoSkinBinder.gd`, `PlayerAnimationDriver.gd`, `GuardAI.gd`, `Villager.gd`):**
    - Fixed `_compute_a_pose()` in `AutoSkinBinder.gd` to pivot `LeftArm`/`RightArm` and descendants in world skeleton space onto detected mesh arm tips so `LeftHand`/`RightHand` bind weights align cleanly to wrists/hands (`0 -> 5,800+` hand vertices).
    - Zeroed horizontal velocity during `attack_*`, `impact`, and `death_*`; clamped `AnimationNodeTimeScale` to `clampf(horiz_speed / base_walk_speed, 0.7, 1.6)`; guarded `StateMachinePlayback.travel()` against per-frame restarts.
  - **Stage 1 environment cleanup (`Stage1Dressing.gd`, `Stage1CombatSetup.gd`, `StageBase.gd`):**
    - Replaced `coconutTree.fbx` palm tree in `TREES`; hid `Plane` / flat horizontal base meshes under trees; grounded fort ridge & bastions in `_create_fort_silhouette()`; thickened `tall_grass` patches with 44 angled monsoon grass blades.
    - Stripped Blender-exported `Light3D` (`OmniLight3D 1000.0`, `DirectionalLight3D 20.0`) and `Camera3D` nodes from imported trees/models and tuned monsoon Forward+ lighting + `EMISSION_OP_MULTIPLY` character tinting.
- **Checks run after final edit and exact observed results:**
  - All 20 `.gd` scripts in `scenes/`, `autoload/`, `ui/`, `tests/`: verified `< 200` lines (`GuardAI.gd` and `CombatComponent.gd` at `199`).
  - `Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tests/verify_stage1_gameplay.gd`: exit code `0`; `PASS 1`..`PASS 5` passed (validating mouse pass-through, camera orbit, RMB dagger/weapons, movement/emotes, `NPCDatabase` IDs, `team_F`/`team_N` 0 friendly damage, `team_E` 0 HP kill, hidden tree `Plane`, and HUD title). *(Headless dummy storage emitted one `Parameter "material" is null` line during `PASS 3`; did not occur in Forward+ Vulkan.)*
  - `Godot_v4.8-stable_win64_console.exe --headless --path . --script C:\Users\kedar\.gemini\antigravity\brain\da0e5a7a-29fd-4dbb-b555-9406519b3029\scratch\verify_fixes.gd`: exit code `0`; all 11 scenes passed with zero `Skeleton3D` warnings.
  - `Godot_v4.8-stable_win64_console.exe --path . --script C:\Users\kedar\.gemini\antigravity\brain\da0e5a7a-29fd-4dbb-b555-9406519b3029\scratch\verify_render_v3.gd` (Vulkan Forward+): exit code `0`; `v3_default_cam.png` and `v3_ragho_front.png` inspected visually with zero green tree squares, no palm tree, grounded fort silhouette, thick grass tufts, natural lighting, and bent/aligned NPC arms.
  - **Not run in this session:** interactive user `F5` playtest in Godot editor; `godot-mcp-toolkit` MCP calls (not active in session).
- **Next action:** Playtest Stage 1 in Godot 4.8 (`F5`) to confirm combat titles, NPC teamwork/invulnerability, arm/leg motion, and updated environment in live gameplay.
