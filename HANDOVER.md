# Current task handover

## Status

- **Task and acceptance criteria:** Fix 5 Stage 1 live-playtesting bugs (attack Hips root-motion snap-back + 0.18s crossfade, 180° movement flip + NPC animation `speed_scale`, Stage 1 lighting/tree materials, bottom keyboard controls bar in HUD, and NPC model audit), keep all scripts strictly typed and `< 200` lines, validate, commit, and push.
- **Status:** complete
- **Branch, worktree, and base commit:** `main`, `16b496c`
- **Pre-existing changes / ownership:** Clean commit `16b496c` was on `main`; new changes committed and pushed on top.
- **Completed work and decisions:**
  - **Attack snap-back & 0.18s crossfade (`HumanoidAnimBinder.gd`, `PlayerAnimationDriver.gd`, `Player.tscn`, `Guard.tscn`, `Villager.tscn`):** Zeroed horizontal `X`/`Z` keys (preserving `Y`) on `Hips` `TYPE_POSITION_3D` tracks in `HumanoidAnimBinder._remap_tracks()`, and set `crossfade_seconds = 0.18`.
  - **180° flip & NPC `speed_scale` (`Player.tscn`, `Guard.tscn`, `Villager.tscn`, `PlayerController.gd`, `GuardAI.gd`, `Villager.gd`, `PlayerAnimationDriver.gd`):** Set `model_y_rotation_degrees = 180.0` so Mixamo `+Z` rigs face `-Z` forward at spawn and during movement; gated facing updates on horizontal move length `> 0.1` using `lerp_angle()`; wrapped `AnimationNodeStateMachine` in an `AnimationNodeBlendTree` with `TimeScale` (`set_speed_scale()`) matched to NPC ground velocity.
  - **Stage 1 monsoon lighting & tree materials (`StageBase.gd`, `Stage1Dressing.gd`):** Added `ProceduralSkyMaterial` overcast monsoon sky (`BG_SKY`, `ambient_light_energy = 0.32`), `sun.light_energy = 0.45`, `tonemap_exposure = 0.65`, `fog_density = 0.007`, softened `muddy_ground` / `mossy_rock` tints via `_make_pbr_box()`, and upgraded untextured trees (`bananaTree`, `coconutTree`, `mediumTree`, `smallTree`, `tallPineTree`) with bark (`roughness = 0.9`) and varied deep monsoon foliage greens (`roughness = 0.75`) plus `NoiseTexture2D` normal maps.
  - **HUD controls bar (`ui/HUD.tscn`, `ui/HUD.gd`):** Added semi-transparent `ControlsBar` along the bottom listing `[WASD] Move | [Shift] Sprint | [C] Crouch | [Space] Jump / Climb | [LMB] Attack | [RMB] Parry | [E] Interact / Takedown | [1-5 / 0] Weapons | [G] Dance | [Esc] Menu`.
  - **NPC model audit:** No newly exported Mixamo "With Skin" `.fbx` files (having both `Skeleton3D` and `MeshInstance3D`) are present yet in the 6 pending folders; kept tinted `npcNormalMaleIdle.fbx` so all NPCs animate cleanly.
- **Relevant files changed:**
  - `scenes/shared/HumanoidAnimBinder.gd`
  - `scenes/player/PlayerAnimationDriver.gd`, `PlayerController.gd`, `Player.tscn`
  - `scenes/enemies/GuardAI.gd`, `Guard.tscn`
  - `scenes/villagers/Villager.gd`, `Villager.tscn`
  - `scenes/stages/StageBase.gd`, `Stage1Dressing.gd`
  - `ui/HUD.tscn`, `ui/HUD.gd`
  - `HANDOVER.md`
- **Checks run and results:**
  - All 17 `.gd` scripts in `scenes/`, `autoload/`, and `ui/` verified `< 200` lines (max `199`).
  - Godot 4.8 headless validation (`verify_fixes.gd`) passed all assertions (`Villager` `CollisionShape3D`, immediate `CombatComponent.defeated`, `Hips` `X`/`Z` zeroed & `crossfade_seconds = 0.18`, `HUD` `ControlsBar`, and all 11 scenes) with exit code `0`, zero `Skeleton3D` warnings, and zero GDScript errors.
  - Godot 4.8 Vulkan Forward+ render (`verify_render_v3.gd`) visually confirmed `-Z` forward facing at spawn, monsoon sky/ground/tree contrast, and bottom `ControlsBar`.
  - Note: `godot-mcp-toolkit` MCP client tools are configured in `C:\Users\kedar\.gemini\config\mcp_config.json` but are not active in this already-running conversation until a new session starts; validation ran directly via Godot 4.8 CLI.
- **Blockers, risks, and pending approvals:**
  - **Unrigged / meshless files in the 6 pending character folders** (awaiting Mixamo "With Skin" `.fbx` exports):
    - `assets/characters/soldier_h1/`: `base_basic_pbr.fbx`, `base_basic_shaded.fbx` (`skels:0, meshes:1`); `soliderH1Idle.fbx` (`skels:1, meshes:0`)
    - `assets/characters/soldier_h2/`: `base.fbx`, `base_basic_pbr.fbx`, `base_basic_shaded.fbx` (`skels:0, meshes:1`); `soliderH2Idle.fbx` (`skels:1, meshes:0`)
    - `assets/characters/soldier_w1/`: `base.fbx`, `base_basic_pbr.fbx`, `base_basic_shaded.fbx` (`skels:0, meshes:1`); `soliderW1Idle.fbx` (`skels:1, meshes:0`)
    - `assets/characters/soldier_w2/`: `base.fbx`, `base_basic_pbr.fbx`, `base_basic_shaded.fbx` (`skels:0, meshes:1`; no idle `.fbx`)
    - `assets/characters/npc_female_1/`: `base.fbx`, `base_basic_pbr.fbx`, `base_basic_shaded.fbx` (`skels:0, meshes:1`); `npcNormalFemale1Standing.fbx` (`skels:1, meshes:0`)
    - `assets/characters/npc_old_male_1/`: `base.fbx`, `base_basic_pbr.fbx`, `base_basic_shaded.fbx` (`skels:0, meshes:1`); `npcOldNormalMaleIdle.fbx` (`skels:1, meshes:0`)
- **Exact next steps:**
  - Start a new conversation with Godot 4.8 open to use `godot-mcp-toolkit` tools directly, and drop Mixamo "With Skin" `.fbx` exports into the 6 character folders when ready.
