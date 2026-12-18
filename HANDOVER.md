# Current task handover

## Status

- **Task and acceptance criteria:** Fix sliding NPCs/soldiers so all distinct `base_basic_pbr.fbx` characters move their hands, legs, torso, and weapons with the 21 shared Mixamo animations, validate all 11 scenes, update `HANDOVER.md`, commit, and push.
- **Status:** complete
- **Branch, worktree, and base commit:** `main`, `d738784`
- **Pre-existing changes / ownership:** Clean commit `d738784` was on `main`; new changes committed and pushed on top.
- **Completed work and decisions:**
  - **Runtime auto-skinning (`scenes/shared/AutoSkinBinder.gd`, `scenes/player/PlayerModelLoader.gd`):**
    - Added `AutoSkinBinder.rig_from_companion()` to bind each unrigged `base_basic_pbr.fbx` mesh (`soldier_h1`, `soldier_h2`, `soldier_w1`, `soldier_w2`, `high_rank_male_w1`, `high_rank_male_h1`, `npc_female_1`, `npc_female_2`, `npc_old_male_1`, `npc_sadhu`) onto its companion `*Idle.fbx`/`*Standing.fbx` `Skeleton3D` by detecting the A-pose arm angle, computing `Skin` bind poses in A-pose, and assigning smooth bone-segment skin weights (`ARRAY_BONES`/`ARRAY_WEIGHTS`).
  - **Shared animation compatibility (`scenes/shared/HumanoidAnimBinder.gd`):**
    - Updated `_remap_tracks()` to strip missing optional bone tracks (such as extra finger bones on 33-bone/57-bone Mixamo skeletons when loading 65-bone shared clips) instead of discarding the entire animation.
- **Relevant files changed:**
  - `scenes/shared/AutoSkinBinder.gd` (new, 183 lines)
  - `scenes/player/PlayerModelLoader.gd`
  - `scenes/shared/HumanoidAnimBinder.gd`
  - `HANDOVER.md`
- **Checks run and results:**
  - All 18 `.gd` scripts in `scenes/`, `autoload/`, and `ui/` verified `< 200` lines (max `198`).
  - Godot 4.8 headless validation (`verify_fixes.gd`) passed all assertions and all 11 scenes with exit code `0`, zero `Skeleton3D` warnings, zero missing-track warnings, and zero GDScript errors.
  - Godot 4.8 Vulkan Forward+ render (`verify_render_v3.gd`) visually confirmed all distinct NPCs, villagers, guards, allies, and commander deform their arms/legs cleanly mid-walk/mid-combat with swords attached to `RightHand`.
- **Blockers, risks, and pending approvals:**
  - Auto-skinning uses geometric bone-segment proximity from each character's A-pose mesh to its companion `*Idle.fbx` skeleton; replacing any `base_basic_pbr.fbx` with a native Mixamo "With Skin" `.fbx` export later will automatically use the native skin instead.
- **Exact next steps:**
  - Playtest Stage 1 in Godot 4.8 (`F5`) to confirm smooth limb animations on all NPCs, guards, allies, and Ragho.
