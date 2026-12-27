# Current task handover

## Status

- **Task and acceptance criteria:**
  1. Enable the installed `Terrain3D` (`v1.1.0`) plugin in `project.godot`.
  2. Add a `Terrain3D` node to `Stage1_MonsoonTrail.tscn` with `data_directory = "res://assets/terrain/stage1"` and physics collision enabled (`collision_mode = 3` FullGame).
  3. Configure `Terrain3DAssets` (`assets.tres`) with Slot 0 = `muddy_ground` and Slot 1 = `mossy_rock` (channel-packed from existing PBR textures into uniform `RGBA8` BPTC textures).
  4. Keep the center village area flat (`y = 0.0`) across a 512m x 512m (`[-256, +256)`) 4-region block so Ragho, NPCs, props, and structures stand solidly without falling through, and disable/skip the old flat ground box mesh & collider where `Terrain3D` takes over.
- **Status:** verified in working tree (uncommitted; awaiting user editor sculpt/playtest and commit authorization).
- **Branch, worktree, and base commit:** `main`, `69bfcd2`
- **Pre-existing / user-owned files kept separate (untouched):**
  - `autoload/GameManager.gd`, `Download/`, `.vscode/settings.json`, `addons/godot_ai/`, `addons/guide/`, `addons/terrain_3d/`, `demo/`, `guide_examples/`, `default_bus_layout.tres`, deleted `assets/environment/nature/Tree2.obj*`.
- **Completed work and decisions:**
  - **`project.godot`:** Enabled `"res://addons/terrain_3d/plugin.cfg"` alongside `godot_mcp_toolkit` under `[editor_plugins]`.
  - **`assets/terrain/stage1/` (new assets & 4 saved regions):**
    - `textures/muddy_ground_alb_ht.png` & `muddy_ground_nrm_rgh.png` packed via `Terrain3DUtil` (`1024x1024` `RGBA8`, height + roughness channels, `.import` S3TC_BPTC + mipmaps matching `channel_packer_import_template.txt`) to ensure uniform GPU texture array format across Slot 0 and Slot 1 (`brown_mud_03_diff_2k.png` was `RGBA8` while `mossy_rock_diff_2k.jpg` was `RGB8`).
    - `textures/mossy_rock_alb_ht.png` & `mossy_rock_nrm_rgh.png` packed from `mossy_rock_*_2k` (`Albedo+Height+AO` and `Normal+Roughness`).
    - `assets.tres`: Slot 0 = `muddy_ground`, Slot 1 = `mossy_rock`.
    - `material.tres`: `auto_shader_enabled = true`, `auto_base_texture = 1` (`mossy_rock` on steep slopes), `auto_overlay_texture = 0` (`muddy_ground` on flat ground), `auto_slope = 0.45`, `dual_scaling_enabled = true`, `macro_variation_enabled = true`, `world_background = 0` (`NONE`).
    - Saved flat `y = 0.0` region tiles `terrain3d-01-01.res`, `terrain3d_00-01.res`, `terrain3d-01_00.res`, `terrain3d_00_00.res` covering `x = -256..+256, z = -256..+256` (`256`m regions), with flat village trail using Slot 0 and distant cliff/fort apron (`z < -36`) using Slot 1.
  - **`scenes/stages/Stage1_MonsoonTrail.tscn` & `scenes/stages/StageBase.gd`:**
    - Added `Terrain3D` node (`data_directory = "res://assets/terrain/stage1"`, `material`, `assets`, `collision_mode = 3`, `top_level = true`; omitting `region_size` from `.tscn` since `256` is default and Terrain3D 1.1.0 crashes on pre-`_enter_tree` `set_region_size()`).
    - Updated `StageBase.gd` (`196` lines) to skip creating the old flat `BoxMesh`/`BoxShape3D` ground body when `Terrain3D` exists on the stage, and bind `light_target = sun`, `collision_target = player`, and `clipmap_target = player`.
  - **`tests/verify_stage1_gameplay.gd` (`148` lines):** Extended `PASS 1` to validate `Terrain3D` presence, `data_directory`, `collision_mode = 3`, `assets.tres` Slot 0 (`muddy_ground`) / Slot 1 (`mossy_rock`), `4` loaded regions, flat `y = 0.0` center height, and `player` standing on terrain without falling through.
- **Checks run after final edit and exact observed results:**
  - GDScript line counts (`scenes/`, `autoload/`, `ui/`, `tests/`): all 20 `.gd` files `< 200` lines (`GuardAI.gd` and `CombatComponent.gd` at `199`, `StageBase.gd` at `196`, `verify_stage1_gameplay.gd` at `148`).
  - `Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tests/verify_stage1_gameplay.gd`: exit code `0`, `PASS 1`..`PASS 5` passed. *(Headless dummy storage logged one `Parameter "material" is null` line during `PASS 3`; did not occur in Forward+ Vulkan.)*
  - `Godot_v4.8-stable_win64_console.exe --headless --path . --script C:\Users\kedar\.gemini\antigravity\brain\da0e5a7a-29fd-4dbb-b555-9406519b3029\scratch\verify_fixes.gd`: exit code `0`, all assertions + all 11 scenes passed with zero `Skeleton3D` warnings.
  - `Godot_v4.8-stable_win64_console.exe --path . --script C:\Users\kedar\.gemini\antigravity\brain\da0e5a7a-29fd-4dbb-b555-9406519b3029\scratch\verify_render_v3.gd` (Vulkan 1.3.260 Forward+): exit code `0`; `v3_default_cam.png` and `v3_ragho_front.png` inspected visually confirming wet `muddy_ground` across the village/trail, `mossy_rock` at the cliff/fort backdrop, natural shadows/reflections, and grounded NPCs/props.
  - **Not run in this session:** Live sculpting/painting inside the interactive Godot Editor UI (Note: `Godot --headless --editor --import` hit a pre-existing DLL copy lock on `~libterrain.windows.debug.x86_64.dll` in `--editor` mode while `--headless --script` and Forward+ runtime loaded `libterrain` cleanly).
- **Next action:** Open `res://scenes/stages/Stage1_MonsoonTrail.tscn` in Godot 4.8 Editor, select `Terrain3D`, sculpt Sahyadri hills around the flat village center, paint `mossy_rock` cliffs, hit `F5` to test, and confirm when ready to commit & push.

## Additional task: import the new PBR texture sets

- **Status:** Complete; the texture maps are imported into the Godot project but are not assigned to Terrain3D texture slots.
- The `dark_rock_2k`, `rock_face_03_2k`, and `rocky_trail_2k` folders each contain four PNG maps (`arm`, `diff`, `nor_gl`, `rough`) under `assets/textures/`.
- Godot's asset index verified all 12 maps as `CompressedTexture2D`. The `dark_rock_diff_2k.png.import` sidecar had been set to `importer="keep"`; it was regenerated with the texture importer by refreshing the project filesystem.
- **Remaining issue observed during refresh:** `assets/textures/new_terrain_3d_texture_asset.tres` reports a parse error at line 3. It was left untouched because it is outside this import task.

## Terrain3D texture compatibility follow-up

- **Task and acceptance criteria:** Make muddy ground, mossy rock, dark rock, rock face, and rocky trail usable as Terrain3D paint textures without changing the saved terrain regions.
- **Branch/base:** `main`, `69bfcd2`. The texture folders, terrain resources, terrain edits, and changes above predated this follow-up.
- The open editor had seven unsaved texture slots, including mismatched demo and raw textures. The user authorized replacing those slots with the five requested materials.
- `assets/terrain/stage1/assets.tres` now has slots 0-4: `muddy_ground`, `mossy_rock`, `dark_rock`, `rock_face_03`, `rocky_trail`. The replacement changes which materials existing painted slot IDs represent. Terrain region files were not edited by this follow-up.
- Packed three new albedo/height and normal/roughness pairs in `assets/terrain/stage1/textures/`, using 1024 x 1024 dimensions and the existing VRAM-compressed, mipmapped Terrain3D import settings. The existing mud and moss packed pairs were reused.
- The live editor resource was refreshed; Terrain3D's texture-list update produced no new mismatch errors, and an editor screenshot showed the textures rendered on the terrain.
- **Verification:** `Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tests/verify_terrain_textures.gd` passed, checking all five saved slots and all ten texture maps for dimensions, matching formats, and mipmaps. Updated the existing gameplay test's texture slot count to five. That gameplay test failed its existing region/flat-center assertion; 16 saved terrain region files currently exist, while the assertion still expects four. The rest of the gameplay test was not verified.
- The editor scene was not saved by this follow-up; any other unsaved scene or sculpting changes remain the user's responsibility.
- **Next action:** In the open editor, paint with the five slots and save the user's scene/terrain changes. Reconcile the gameplay test's region and flat-center expectations with the current terrain before relying on that test.

## Stage 1 terrain integration follow-up

- **Task and acceptance criteria:** Make the user's saved terrain playable in Stage 1, with the player and existing stage content on the terrain.
- **Branch/base:** `main`, `69bfcd2`. The saved terrain and previous worktree changes above predated this follow-up.
- The saved map has 17 Terrain3D regions; the former spawn at `(0, 1, 8)` was below terrain and several characters were outside the map. The user approved using a sampled flat plateau near `(672, 110, 576)`.
- Changed the saved `scenes/stages/Stage1_MonsoonTrail.tscn` root position to `(672, 110, 576)` while its top-level Terrain3D stays at the world origin. Changed `Stage1CombatSetup.gd` to transform guard patrol points to world coordinates. Terrain region files were not edited.
- Updated `tests/verify_stage1_gameplay.gd` to check the actual terrain height rather than expecting four regions and height zero. Added `tests/verify_stage1_terrain_placement.gd`.
- **Verification:** Both Stage 1 gameplay and terrain-placement scripts passed headlessly. Gameplay emitted the previously observed dummy-renderer `Parameter "material" is null` error; the process exited 0.
- **Blocker:** The live Godot editor has a conflicting unsaved scene root position: it changed from `(2, 110, 833)` to `(5, 110, 833)` during verification, whereas the on-disk scene is `(672, 110, 576)`. The cause/ownership of the live changes is unknown. The editor scene was not saved or reloaded by this follow-up. Saving the live scene may overwrite the tested on-disk position.
- **Next action:** Ask the user to pause scene edits and choose whether to retain the live editor changes or synchronize to the tested on-disk position. Reconcile before saving or reloading the scene.
- **User decision:** Keep the current unsaved editor placement. The live root subsequently reached `(5, 110, 767)`; terrain at the player offset `(5, 0, 775)` is approximately `1.62`, and some stage content extends past the terrain's western edge. Do not overwrite or save the editor scene without reconciling its final placement. Ask the user to finish and save their chosen placement before adjusting and retesting it.
- **Update:** User said they would stop changing the scene. The scene was subsequently saved from the editor with root position `(5, 110, 767)`, replacing the tested on-disk plateau position. The original plateau test results therefore do not verify the currently saved scene. A nearby area around `(64, 0, 800)` samples much flatter and is within terrain bounds; get explicit approval before moving the chosen root there.
- **Final status:** The user approved the nearby location and requested that the player spawn at ground level and be stopped at the map edge. The live editor scene was moved to `(64, 0, 800)` and saved; Terrain3D remains at the world origin and the terrain region files were not edited.
- `Stage1MapBoundary.gd` positions the Stage 1 player just above the actual terrain surface, checks movement against terrain coverage, and stops movement at missing terrain or gaps. `StageBase.gd` attaches it only to the Stage 1 player. `Stage1CombatSetup.gd` converts patrol points to world coordinates for the relocated stage.
- **Final verification:** `tests/verify_stage1_terrain_placement.gd` passed, starting Stage 1 through the main menu and checking ground-level spawn, player landing, nearby characters, patrols, the map edge, and a gap between terrain regions. `tests/verify_stage1_gameplay.gd` passed all five checks; the headless dummy renderer still logged its known `Parameter "material" is null` message. A separate Vulkan Forward+ runtime capture showed the player and characters on the textured terrain. Interactive movement across the entire map was not playtested.
- **Next action:** Run the project and choose Stage 1 for an interactive playtest, especially around map boundaries and any further terrain edits.

## Requested Stage 1 world upgrade

- **Task and acceptance criteria:** Replace the Stage 1 test layout with terrain-based village, trail, plateau and fort zones; add region titles, spawn anchors, fall and cliff safety, twelve terrain-snapped NPCs, village buildings, ruins, water, and paintable tree/grass meshes. Keep scripts strictly typed and under 200 lines, validate all 11 scenes and a Vulkan render, then commit and push.
- **Branch/base:** `main`, `69bfcd2`. Existing worktree changes and untracked Terrain3D plugin, map, texture assets, and prior Stage 1 work predate this request.
- **Inspection:** Stage 1 currently uses the Terrain3D map and a temporary procedurally generated trail, cliff and fort in `StageBase.gd`; `Stage1CombatSetup.gd` also contains the existing anvil, stealth and combat prototype. The terrain plugin and `assets/terrain/stage1/` are currently untracked and are needed by the requested stage.
- **User decisions:** Remove the old test terrain and its anvil/stealth prototype. Use the required pre-existing Stage 1 assets and dependencies. Villagers should stand in male, female and mixed talking groups, with some walking; friendly soldiers watch the village and its forest edge. Enemy soldiers in part of the village should argue and fight after 10 seconds of sight and stop chasing after 5 seconds without sight.
- **Progress:** Added a 45-degree floor limit and `PlayerFallSafety.gd`, which tracks airborne peak height and uses the existing defeat signal above 10 metres. Added four region triggers and fading HUD titles, terrain-snapped anchors, and a cliff kill zone. Removed the old generated trail, cliff, fort and anvil/stealth setup. Added eight villagers in standing groups or wandering, two stationary friendly soldiers, two enemy soldiers, a basic village, temple ruin and fort gate, all initially placed using terrain heights.
- **Enemy behavior:** `Stage1VillageGuard.gd` implements a greater-than-10-second continuous sight threshold, a visible brief argument, combat, and return to post after five seconds out of sight. Its timing has a focused headless test; real line-of-sight and movement need further validation.
- **Terrain inspection:** A four-metre elevation grid found a candidate village-to-plateau route with sampled slopes below 0.6 and a reachable high plateau near `(640, 576)`; this is sampling, not an interactive traversal test. The FortGate anchor was moved there. Building and region placement remain provisional until visual and gameplay verification.
- **Checks:** `tests/verify_player_fall_safety.gd`, `tests/verify_stage1_zones.gd`, and `tests/verify_stage1_guard_detection.gd` passed headlessly in Godot 4.8. The latter tests timing directly, not actual occlusion or full combat.
- **Vegetation and water:** The user chose to preserve the five saved brush slots. Grass was appended as slot 5 without renumbering, and forest placement finds assets by name. `tests/verify_stage1_vegetation.gd` passed: small tree 32,722 triangles, medium tree 115,052, pine 11,685, grass 8. Vulkan captures showed the terrain, forest, lake and corrected village roofs; actual instance-brush painting and dense-forest performance remain unverified.
- **Checks:** Godot 4.8 headless passed `verify_player_fall_safety.gd`, `verify_stage1_zones.gd`, `verify_stage1_guard_detection.gd` (including line-of-sight occlusion and timing), `verify_stage1_vegetation.gd`, `verify_stage1_terrain_placement.gd`, and `verify_terrain_textures.gd`. `verify_stage1_gameplay.gd` passed all five checks. All 11 scenes loaded and ran a frame using the prior `verify_fixes.gd` check. Stage 1 and forest/lake viewpoints rendered on Vulkan Forward+.
- **Editor coordination:** The user confirmed no unsaved changes and closed the project editor before the final terrain checks. The final placement and texture tests passed.
- **Remaining limitations:** Actual Terrain3D instance-brush painting, sustained dense-forest performance, and interactive traversal of the complete village-to-fort route have not been tested. Landmark and water placement are based on sampled terrain and may need artistic refinement.
- **Git:** Stage 1 implementation and authorized terrain/plugin and texture dependencies were committed as `36b5e60` and pushed to `origin/main`. Unrelated pre-existing changes remain in the worktree.
- **Next action:** Playtest the village-to-fort route and Terrain3D instance brush in the editor; refine the settlement, forest and water based on that playtest.

## Stage 1 compass, GTA/IGI map, tasks, weapon progression & stamina-free sprint

- **Task and acceptance criteria:**
  1. Audit existing Stage 1 implementation vs missing UI/gameplay systems.
  2. Add a top compass bar showing N/NE/E/SE/S/SW/W/NW heading and active task direction.
  3. Add a corner GTA/IGI-style rotating minimap radar and a `[Tab]` / `[M]` full tactical map & task list covering every Stage 1 section (`Sahyadri Base Village`, `Lohar Ironsmith Forge`, `Forest Trail`, `Sahyadri Plateau`, `Lake & Stream`, `Old Temple Ruin`, `Fort Ridge`, `Fort Gate`), buildings, trail route, villagers, friendly troops, and enemy patrol cones.
  4. Lock default weapons so Ragho starts unarmed and unlocks weapons via tasks (`Lohar` -> `knife`, 1st defeated soldier -> `talwar`, 2nd defeated soldier -> `dandpatta`, `Old Temple Ruin` cache -> `axe`, `Fort Gate` armory -> `bow`).
  5. Allow continuous `[Shift]` sprinting without stamina drain.
  6. Keep every GDScript strictly typed and `< 200` lines; verify with automated tests and Vulkan Forward+ visual captures.
- **Branch and base commit:** `main`, `f1b235a`.
- **Pre-existing untouched user files preserved:** `Download/.gdignore`, `Download/*`, deleted `assets/environment/nature/Tree2.obj*`, `autoload/GameManager.gd`, `.vscode/settings.json`, `addons/godot_ai/`, `addons/guide/`, `assets/terrain/heightmap3-1024-16bit.png*`, `assets/textures/new_terrain_3d_texture_asset.tres`, `default_bus_layout.tres`, `demo/`, `guide_examples/`.
- **Changed & added files:**
  - `autoload/Events.gd` (`14` lines): Added `tasks_updated`, `map_markers_updated`, `weapon_unlocked`, `enemy_defeated` signals.
  - `project.godot`: Added `toggle_map_tasks` action bound to `Tab` (`4194306`) and `M` (`77`).
  - `scenes/player/Player.tscn` & `scenes/shared/EquipmentComponent.gd` (`132` lines): Set `initial_weapon = &""`, added `unlocked_weapons`, `is_unlocked()`, `unlock_weapon()`, locked weapon prompt, and `CombatComponent` drawn-state sync.
  - `scenes/player/PlayerController.gd` (`181` lines): Removed stamina requirement and drain while holding `sprint` (`Shift`) and kept sprinting stamina positive.
  - `scenes/player/CombatComponent.gd` (`190` lines) & `scenes/enemies/GuardAI.gd` (`190` lines): Unarmed `weapon_drawn = false` start, RMB parry gating until a weapon is unlocked, and `Events.enemy_defeated` emission on both lethal combat hits and stealth takedowns.
  - `scenes/stages/Stage1TaskManager.gd` (`163` lines) & `scenes/stages/Stage1_MonsoonTrail.tscn`: Added `TaskManager` spawning `Ironsmith_Lohar` (`NM_VIL_R0_01` with forge anvil/ember), `TempleWeaponCache`, and `FortArmoryCache`, `[E]` (`interact_takedown`) handling, and live 5-task/objective tracking.
  - `ui/CompassHUD.gd` (`90` lines), `ui/StageMapData.gd` (`33` lines), `ui/TacticalMapHUD.gd` (`148` lines), `ui/HUD.tscn`, `ui/HUD.gd` (`82` lines): Top compass bar, rotating GTA/IGI radar minimap, `[Tab]`/`[M]` tactical map & tasks panel, and updated bottom `[Tab/M] Map & Tasks` legend.
  - `tests/verify_stage1_gameplay.gd` (`164` lines): Updated assertions to verify unarmed start, locked weapons before tasks, CompassHUD, `Tab` overlay toggle, Lohar `[E]` Knife unlock, stamina-free `Shift` sprint, 1st soldier Talwar unlock, 0-HP kills, friendly-fire immunity, and HUD titles.
- **Verification run after final edits:**
  - GDScript line audit across `autoload/`, `scenes/`, `ui/`, `tests/`: every `.gd` file `< 200` lines (max `190` lines in `GuardAI.gd` and `CombatComponent.gd`).
  - `Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tests/verify_stage1_gameplay.gd`: exit `0`, `PASS 1`..`PASS 5` passed. *(Logs known dummy-renderer `Parameter "material" is null` warning during `PASS 3`.)*
  - Sequential headless post-edit suite (`exit 0`, zero failures): `tests/verify_terrain_textures.gd`, `tests/verify_player_fall_safety.gd`, `tests/verify_stage1_zones.gd`, `tests/verify_stage1_guard_detection.gd`, `tests/verify_stage1_terrain_placement.gd`, `tests/verify_stage1_vegetation.gd`, and `scratch/verify_fixes.gd` (validated all 11 scenes cleanly).
  - Vulkan 1.3.260 Forward+ capture (`scratch/verify_render_ui.gd`): exit `0`, `RENDER_UI_OK`; visual inspection of `hud_compass_minimap.png`, `hud_tab_tactical_map.png`, and `lohar_knife_unlocked.png` verified top compass alignment, corner radar minimap with patrol cones, `[Tab]` task/map overlay without label collisions, relaxed Lohar posture, and equipped forged knife after `[E]` interaction.
- **Known limits / unverified interactively:** Automated gameplay tests directly verified unarmed start, locked weapon refusal, Lohar `knife` unlock, 1st soldier `talwar` unlock, and stamina-free sprint; full interactive walk-through across the 2nd soldier (`dandpatta`), Old Temple Ruin (`axe`), and Fort Gate (`bow`) unlock triggers should be playtested in Godot 4.8 (`F5`).
- **Next action:** Superseded by Sprint 1 milestone below.

## Sprint 1: Open-world Stage 1 camera, gravity, zone streaming, HUD & NPC village behavior

- **Task and acceptance criteria:**
  1. Tighten GTA / Prince of Persia over-the-shoulder camera (`spring_length = 3.0`, offset `x = 0.45`, `y = 1.65`, `fov = 64.0`) in `Player.tscn` and `PlayerController.gd`.
  2. Enforce crisp `20.0` downward gravity, `floor_max_angle = deg_to_rad(45.0)`, zero leftover invisible flat ground collider under Terrain3D, `10.0m` fall defeat (`PlayerFallSafety.gd`), and `CliffKillZone`.
  3. Create 4 Stage 1 regions with `Area3D` triggers, `Marker3D` anchors, and streamable zone sub-scenes (`Zone_Village`, `Zone_DenseForest`, `Zone_TempleTraining`, `Zone_Fort`) managed by `ZoneStreamer.gd` using `ResourceLoader.load_threaded_request()` / `load_threaded_get_status()`.
  4. Upgrade `ui/HUD.tscn` & `ui/HUD.gd` with high-contrast Health/Stamina/Posture bars, Weapon readout, persistent `ZoneBadge`, `ObjectiveBar`, and `PromptBar` while keeping CompassBar, Corner Minimap, `[Tab/M]` Tactical Map & Tasks, and ControlsBar.
  5. Fix dummy/T-pose NPC idle arms (`CombatComponent` `weapon_drawn = false` for villagers & calm guards + `"look"` clip in `HumanoidAnimBinder`), make villagers actively roam village market stalls/tasks, and make enemy soldiers enter the village and harass villagers non-lethally so villagers react and move away.
  6. Keep all `.gd` scripts strictly typed and `< 200` lines; validate headlessly, render check Vulkan Forward+, update `HANDOVER.md`, commit, and push.
- **Branch and base commit:** `main`, `f1b235a`.
- **Changed & added files in commit scope:**
  - Camera & Gravity: `scenes/player/Player.tscn`, `scenes/player/PlayerController.gd` (`192` lines).
  - Zone Streaming & Regions: `scenes/stages/ZoneStreamer.gd` (`85` lines), `scenes/stages/StageZoneManager.gd` (`32` lines), `scenes/stages/Stage1_MonsoonTrail.tscn`, `scenes/stages/zones/{VillageZone,DenseForestZone,TempleTrainingZone,FortZone}.tscn`.
  - NPC/Soldier Village Behavior & Unlocks: `scenes/shared/HumanoidAnimBinder.gd` (`107` lines), `scenes/player/PlayerAnimationDriver.gd` (`135` lines), `scenes/player/CombatComponent.gd` (`191` lines), `scenes/shared/EquipmentComponent.gd` (`138` lines), `scenes/enemies/GuardAI.gd` (`190` lines), `scenes/villagers/Villager.gd` (`113` lines), `scenes/stages/Stage1Villager.gd` (`35` lines), `scenes/stages/Stage1Dressing.gd` (`46` lines), `scenes/stages/Stage1CombatSetup.gd` (`35` lines), `scenes/stages/Stage1VillageGuard.gd` (`167` lines), `scenes/stages/Stage1TaskManager.gd` (`163` lines).
  - Compass, Radar/Tactical Map & Upgraded HUD: `autoload/Events.gd` (`15` lines), `project.godot`, `ui/CompassHUD.gd` (`90` lines), `ui/StageMapData.gd` (`33` lines), `ui/TacticalMapHUD.gd` (`148` lines), `ui/HUD.tscn`, `ui/HUD.gd` (`113` lines).
  - Tests & Handover: `tests/verify_stage1_gameplay.gd` (`175` lines), `tests/verify_stage1_zones.gd` (`62` lines), `HANDOVER.md`.
- **Pre-existing untouched user files excluded from commit:** `Download/.gdignore`, `Download/*`, deleted `assets/environment/nature/Tree2.obj*`, `autoload/GameManager.gd`, `.vscode/settings.json`, `addons/godot_ai/`, `addons/guide/`, `assets/terrain/heightmap3-1024-16bit.png*`, `assets/textures/new_terrain_3d_texture_asset.tres`, `default_bus_layout.tres`, `demo/`, `guide_examples/`.
- **Verification & exact observed results:**
  - GDScript line-count audit (`autoload/`, `scenes/`, `ui/`, `tests/`): every `.gd` file `< 200` lines (`192` max in `PlayerController.gd`).
  - Run after all gameplay/NPC/camera/HUD edits: `tests/verify_terrain_textures.gd`, `tests/verify_player_fall_safety.gd`, `tests/verify_stage1_guard_detection.gd`, `tests/verify_stage1_terrain_placement.gd`, and `tests/verify_stage1_vegetation.gd` all exited `0` (`ALL_REMAINING_6_PASSED`).
  - Run after final `TacticalMapHUD.gd` polish edit (`exit 0`, zero failures):
    - `tests/verify_stage1_gameplay.gd`: `PASS 1`..`PASS 5` (PoP camera/gravity `20.0`, CompassHUD, `[Tab]` overlay, unarmed start, Lohar `[E]` Knife unlock + HUD weapon readout, free Shift sprint, villager relaxed idle + non-lethal harassment flee, friendly-fire block, 0-HP enemy kill + Talwar unlock).
    - `tests/verify_stage1_zones.gd`: `PASS: four region titles, ZoneStreamer threaded load/unload, and cliff kill zone` (verified `Village`, `Dense Forest`, `Temple Ruins — Training`, `Fort`, threaded zone load, and distant unload).
    - `scratch/verify_fixes.gd`: all 11 scenes loaded and ran frames with zero `Skeleton3D` warnings.
    - Vulkan 1.3.260 Forward+ capture (`scratch/verify_render_ui.gd` -> `RENDER_UI_OK`): inspected `hud_compass_minimap.png`, `hud_tab_tactical_map.png`, and `lohar_knife_unlocked.png` confirming over-the-shoulder PoP framing, relaxed villager/soldier arms & looking/walking animations, high-contrast HUD bars/badges, clean `[Tab]` map labels, and Knife unlock.
- **Unverified interactively:** Live manual keyboard/mouse walk-through of timed `> 2.0s` soldier-to-villager harassment cycles and `Zone_TempleTraining` / `Zone_Fort` unlock caches in the running app.
- **Next action:** Superseded by Sprint 2 milestone below.

## Sprint 2: Stage 1 Sahyadri village huts, shops, animals & Guru Sardar GuideNPC

- **Task and acceptance criteria:**
  1. Upgrade village architecture around the main dirt lane (`VillageZone.tscn`, `VillageBuilder.gd`, `Stage1VillageBuilder.gd`): Patil's Wada (deep stone plinth, veranda wooden pillars, courtyard), 6 mud-and-thatch huts (`Cottage1..6`) with pitched thatch roofs & doorways, wooden fences, `VillageWell`, and `BullockCart`—all snapped to Terrain3D with `StaticBody3D` colliders.
  2. Build 2 distinct shops in `VillageZone.tscn`: `LoharForgeShop` (stone hearth, glowing ember `OmniLight3D`, anvil, weapon rack paired with `Ironsmith_Lohar` `[E]` Hunting Knife task) and `BhajiwaliStall` (bamboo canopy, table, colored produce baskets & terracotta pot with stationary `Bhajiwali (Vendor)` villager in `Stage1Dressing.gd`).
  3. Add lightweight `VillageAnimal.gd` actors (`res://assets/characters/animals/` drop-in folder + `.gitkeep` with articulated animated placeholders) spawned via `Stage1Animals.gd`: 2 dogs near huts, 1 cat near stalls, and 2 cows/bulls grazing near fence & bullock cart.
  4. Add friendly `GuideNPC.tscn` / `GuideNPC.gd` (`FM_INF_R4_01`, rigged `FM_INF_R3_V1`) greeting Ragho, walking/waiting along key waypoints, publishing directives to `ObjectiveBar`/`PromptBar`, and repeating/advancing guidance steps on `[E]`.
  5. Keep all `.gd` scripts strictly typed and `< 200` lines; validate headlessly, render check Vulkan Forward+, update `HANDOVER.md`, commit, and push.
- **Branch and base commit:** `main`, `8c3a377`.
- **Changed & added files in commit scope:**
  - Village Builders & Shops: `scenes/stages/VillageBuilder.gd` (`78` lines), `scenes/stages/Stage1VillageBuilder.gd` (`52` lines), `scenes/stages/zones/VillageZone.tscn`, `scenes/stages/Stage1Dressing.gd` (`53` lines), `scenes/stages/Stage1CombatSetup.gd` (`35` lines), `scenes/stages/Stage1TaskManager.gd` (`166` lines), `ui/StageMapData.gd` (`37` lines).
  - Animals: `assets/characters/animals/.gitkeep`, `scenes/villagers/VillageAnimal.gd` (`108` lines), `scenes/stages/Stage1Animals.gd` (`23` lines).
  - Guide NPC: `scenes/npcs/GuideNPC.tscn`, `scenes/npcs/GuideNPC.gd` (`104` lines), `scenes/stages/Stage1_MonsoonTrail.tscn`.
  - Tests & Handover: `tests/verify_stage1_terrain_placement.gd` (`131` lines), `tests/verify_stage1_gameplay.gd` (`186` lines), `HANDOVER.md`.
- **User / editor changes preserved outside commit scope:** `assets/terrain/stage1/terrain3d_*.res` (user-sculpted terrain tiles), `addons/terrain_3d/bin/~libterrain.windows.debug.x86_64.dll`, generated `.uid` sidecars, `Download/`, `autoload/GameManager.gd`, deleted `Tree2.obj*`, `.vscode/settings.json`, `addons/godot_ai/`, `addons/guide/`, `assets/terrain/heightmap3-1024-16bit.png*`, `assets/textures/new_terrain_3d_texture_asset.tres`, `default_bus_layout.tres`, `demo/`, `guide_examples/`.
- **Verification & exact observed results:**
  - GDScript line-count audit: all `.gd` files in `autoload/`, `scenes/`, `ui/`, `tests/` strictly `< 200` lines (`192` max in `PlayerController.gd`, `186` in `verify_stage1_gameplay.gd`, `167` in `Stage1VillageGuard.gd`, `166` in `Stage1TaskManager.gd`).
  - Run after all Sprint 2 gameplay/NPC/animal/shop edits (`exit 0`, prior to the final `VillageBuilder.gd` plinth-depth tweak): `tests/verify_terrain_textures.gd`, `tests/verify_player_fall_safety.gd`, `tests/verify_stage1_guard_detection.gd`, `tests/verify_stage1_vegetation.gd` (`ALL_5_FINAL_PASSED`).
  - Run after the final `VillageBuilder.gd` retaining-plinth edit (`exit 0`, zero failures):
    - `tests/verify_stage1_terrain_placement.gd`: `PASS: Stage 1 spawn, characters, landmarks and map boundary` (including `PatilsWada`, `Cottage1..6`, `VillageWell`, `BullockCart`, `OldTempleRuin`, `FortBoundary`).
    - `tests/verify_stage1_gameplay.gd`: `PASS 1`..`PASS 5` (PoP camera/gravity, CompassHUD, `Tab` overlay, streamed `LoharForgeShop` & `BhajiwaliStall`, `5` village animals, `GuideNPC` `FM_INF_R4_01` `[E]` directive & ObjectiveBar, Lohar Knife unlock, free Shift sprint, harassment flee, Talwar unlock).
    - `tests/verify_stage1_zones.gd`: `PASS: four region titles, ZoneStreamer threaded load/unload, and cliff kill zone`.
    - `scratch/verify_fixes.gd`: all 11 scenes loaded and ran frames with zero `Skeleton3D` warnings.
    - Vulkan 1.3.260 Forward+ capture (`scratch/verify_render_ui.gd` -> `RENDER_SPRINT2_OK`): inspected `sprint2_village_lane.png`, `sprint2_guide_directive.png`, and `sprint2_shops_and_animals.png` confirming deep hillside foundation under sloped huts (`Cottage4`), `PatilsWada`, glowing `LoharForgeShop`, `BhajiwaliStall` & produce, `VillageWell`, `BullockCart`, 2 cows, 2 dogs, cat, and `Guru Sardar` directives.
- **Known limits / unverified interactively:** Drop-in `.fbx`/`.glb` external animal meshes inside `res://assets/characters/animals/` were not supplied yet (articulated placeholder actors are verified active); interactive long-range `GuideNPC` walk-through from Village to `TempleTrainingAnchor` has not been manually played through live.
- **Next action:** Superseded by Sprint 3 milestone below.

## Sprint 3: Real-time Day/Night cycle, night torches & 3D proximity spatial audio

- **Task and acceptance criteria:**
  1. Add `DayNightCycle.gd` to `Stage1_MonsoonTrail.tscn`: smoothly cycle `time_of_day` (`0.0–24.0`, starting at `8.5` with `day_duration_seconds = 360.0` and `[T]` `toggle_day_night` preview cycling `8.5 -> 14.0 -> 18.2 -> 22.5`), rotate `DirectionalLight3D`, blend `ProceduralSkyMaterial` (`sky_top_color`, `sky_horizon_color`, `ground_horizon_color`, `ground_bottom_color`, `energy_multiplier`), ambient light, and fog for readable Forward+ Day/Night, spawn 5 flickering warm `OmniLight3D` torches/braziers (`PatilsWadaTorch`, `LoharForgeTorch`, `BhajiwaliStallTorch`, `OldTempleRuinTorch`, `FortGateTorch`) turning ON at dusk/night (`>= 18.0` or `< 6.0`) and OFF during daytime, and emit `Events.time_phase_changed(is_night: bool)`.
  2. Add `res://assets/audio/{ambience,village,animals,combat}/.gitkeep` and `scenes/shared/AudioBank.gd` (`AudioStreamPlayer3D` loader checking `.ogg`/`.wav` safely without failing when audio files have not been dropped in yet).
  3. Wire 3D spatial audio emitters with distance attenuation: villagers (`VillagerVoiceAudio`, `max_distance = 10.0`), village shops in `VillageZone.tscn` (`ForgeAudio` `18.0`, `BhajiwaliAudio` `15.0`), animals (`AnimalAudio` `15.0`), environment (`SpatialAudioSetup.gd`: `WaterStreamAudio` `25.0`, `ForestWindAudio` `35.0`, day/night `VillageAmbienceAudio` `45.0` reacting to `Events.time_phase_changed`), and Player footsteps (`FootstepAudio` `14.0`) plus combat SFX (`CombatSlashAudio`, `CombatParryAudio`, `CombatHitAudio` `18.0`).
  4. Update `ui/HUD.tscn` bottom controls bar (`[T] Time`), keep all `.gd` scripts strictly typed and `< 200` lines, run headless validation + Vulkan Forward+ Day/Night renders, update `HANDOVER.md`, commit, and push.
- **Branch and base commit:** `main`, `6d15241`.
- **Changed & added files in commit scope:**
  - Day/Night & Stage lighting: `autoload/Events.gd` (`17` lines), `project.godot`, `scenes/stages/StageBase.gd` (`102` lines), `scenes/stages/DayNightCycle.gd` (`147` lines, `.uid`), `scenes/stages/Stage1_MonsoonTrail.tscn`, `ui/HUD.tscn`.
  - Spatial Audio & SFX: `assets/audio/{ambience,animals,combat,village}/.gitkeep`, `scenes/shared/AudioBank.gd` (`56` lines, `.uid`), `scenes/stages/SpatialAudioSetup.gd` (`74` lines, `.uid`), `scenes/stages/zones/VillageZone.tscn`, `scenes/villagers/Villager.gd` (`130` lines), `scenes/villagers/VillageAnimal.gd` (`137` lines), `scenes/player/PlayerController.gd` (`159` lines), `scenes/player/CombatComponent.gd` (`188` lines).
  - Tests & Handover: `tests/verify_stage3_daynight_audio.gd` (`112` lines, `.uid`), `HANDOVER.md`.
- **Pre-existing untouched user/editor files excluded from commit:** `assets/terrain/stage1/terrain3d_*.res`, `addons/terrain_3d/bin/~libterrain.windows.debug.x86_64.dll`, `Download/*`, `autoload/GameManager.gd`, deleted `assets/environment/nature/Tree2.obj*`, `.vscode/settings.json`, `addons/godot_ai/`, `addons/guide/`, `assets/terrain/heightmap3-1024-16bit.png*`, `assets/textures/new_terrain_3d_texture_asset.tres`, `default_bus_layout.tres`, `demo/`, `guide_examples/`, and prior `.uid` sidecars.
- **Verification & exact observed results (all executed after final code edit):**
  - GDScript line-count audit (`autoload/`, `scenes/`, `ui/`, `tests/`): every `.gd` file `< 200` lines (`198` max in `verify_stage1_gameplay.gd`, `197` `AutoSkinBinder.gd`, `196` `GuardAI.gd`, `191` `Stage1VillageGuard.gd`, `188` `CombatComponent.gd`).
  - `tests/verify_stage3_daynight_audio.gd`: `PASS: Sprint 3 Day/Night cycle, 5 torches, Events.time_phase_changed, and 3D spatial audio verified`.
  - `tests/verify_stage1_gameplay.gd`: `PASS 1`..`PASS 5` (PoP camera/gravity, CompassHUD, Tab Map, Shops/Animals/GuideNPC, Lohar Knife unlock, stamina-free Shift sprint, harassment flee, NPCDatabase, friendly-fire block, 0-HP kill + Talwar unlock). *(Headless dummy renderer logged its known `Parameter "material" is null` line during `PASS 3`.)*
  - `tests/verify_stage1_zones.gd`: `PASS: four region titles, ZoneStreamer threaded load/unload, and cliff kill zone`.
  - `tests/verify_stage1_terrain_placement.gd`: `PASS: Stage 1 spawn, characters, landmarks and map boundary`.
  - `tests/verify_terrain_textures.gd`: `PASS: five Terrain3D slots have compatible packed texture maps`.
  - `tests/verify_player_fall_safety.gd`: `PASS: player slope limit and fall defeat`.
  - `tests/verify_stage1_guard_detection.gd`: `PASS: guard line of sight, argument, combat and disengagement timing`.
  - `tests/verify_stage1_vegetation.gd`: `PASS: terrain tree and grass brush assets`.
  - `scratch/verify_fixes.gd`: all assertions + all 11 project `.tscn` scenes loaded and ran frames with zero `Skeleton3D` warnings.
  - Vulkan 1.3.260 Forward+ capture (`scratch/verify_render_ui.gd` -> `RENDER_SPRINT3_OK time=22.5 night=true`): visually inspected `sprint3_day.png` (`08:30`, torches OFF, crisp HUD + `[T] Time`), `sprint3_night.png`, and `sprint3_night_overview.png` (`22:30`, dark Sahyadri sky-horizon blend, readable blue moonlight, and flickering warm torches lighting `PatilsWada`, `LoharForgeShop`, and `BhajiwaliStall`).
- **Known limits / unverified interactively:** `.ogg`/`.wav` audio files are not yet added inside `res://assets/audio/` (`AudioBank` fails silently with zero runtime errors until audio clips are placed); live audible speaker playback of the spatial falloff distances has not been manually tested yet.
- **Next action:** Superseded by Sprint 4 milestone below.

## Sprint 4: Soundza SFX, NPC TalkKit, village kids, real bullcart/cattle/wildlife, night Moon, Ironsmith replacement & sprint camera fix

- **Task and acceptance criteria:**
  1. Wire installed `Soundza` starter SFX pack (`addons/soundza_game_sfx_starter/`) into `AudioBank.gd` & `SpatialAudioSetup.gd` (`LOOP_FORWARD` enabled on `WaterStreamAudio`, `ForestWindAudio`, and `VillageAmbienceAudio`), and enable + integrate `NPC TalkKit` (`addons/npc_talkkit/`) via `TalkKitHelper.gd` (`request_lock_on_start = false`, non-blocking `LMB` input) for `Villager.gd`, `Bhajiwali`, `Ironsmith_Lohar`, and `GuideNPC.gd`.
  2. Copy new NPC kid models (`NF_CHD_R0_01`, `NM_CHD_R0_01`) and extra Mixamo clips (`talking`, `talking_2`, `telling_secret`, `praying`, `terrified`, `child_walk`, `happy_walk`, `silly_dance`, `sitting_pose`) from `Download/npc/` into `assets/characters/` & `assets/animations/shared/`, bind via `AutoSkinBinder.gd` + `HumanoidAnimBinder.gd` (stripping horizontal Hips X/Z), and spawn `4` invulnerable `team_N` village children (`VillageKidsSpawner.gd` in `VillageZone.tscn`) with synced `AnimationNodeTimeScale`.
  3. Replace placeholder `BullockCart`, cattle (`COW`, `BULL`), and add wildlife (`Horse`, `Peacock`, `Boar`, `Fox`) from `Download/npc/` into `assets/environment/props/bullock_cart/` and `assets/characters/animals/`, keeping unrigged `COW`/`BULL` procedural breathing/sway/grazing in `VillageAnimal.gd` and grounding `BullockCart` with a `StaticBody3D` collider in `VillageBuilder.gd`.
  4. Add glowing night `Moon` + lunar halo opposite the sun arc and cool-silver moonlight (`DirectionalLight3D`) in `DayNightCycle.gd` for readable night ridges and fort silhouettes alongside the 5 flickering torches.
  5. Replace `Ironsmith_Lohar`'s auto-skinned `NM_VIL_R0_01/base_basic_pbr.fbx` rig cleanly in `Stage1TaskManager.gd` & `Stage1Dressing.gd` with verified 65-bone With-Skin `NM_VIL_R0_01/npcNormalMaleIdle.fbx` clear of `Anvil` collision at `LoharForgeShop`.
  6. Polish villager/guard movement smoothing & varied idle pauses (`Villager.gd`, `GuardAI.gd`, `Stage1VillageGuard.gd`, `PlayerAnimationDriver.gd`), and fix player sprint body/camera clipping (`Player.tscn` `Camera3D.near = 0.08`, `SpringArm3D.margin = 0.24`, `radius = 0.12`, `PlayerController.gd` `spring.add_excluded_object(get_rid())`, and layer-2 separation on `Villager.tscn`/`Guard.tscn`/`GuideNPC.tscn`).
  7. Keep every `.gd` script strictly typed and `< 200` lines; verify all scenes headlessly, inspect Vulkan Forward+ renders (day, night with moon, sprinting, TalkKit, kids, cattle/bullcart, fox/peacock), update `HANDOVER.md`, commit (with Git LFS), and push.
- **Branch and base commit:** `main`, `45e3289`.
- **Changed & added files in commit scope:**
  - Addons & Project config: `addons/npc_talkkit/`, `addons/soundza_game_sfx_starter/`, `project.godot`.
  - Copied & imported 3D assets / anims (`assets/`): `assets/animations/shared/{child_walk,happy_walk,praying,silly_dance,sitting_pose,talking,talking_2,telling_secret,terrified}.fbx*`, `assets/characters/{NF_CHD_R0_01,NM_CHD_R0_01}/`, `assets/characters/animals/{boar,bull,cow,fox,horse,peacock}/`, `assets/environment/props/bullock_cart/`.
  - Gameplay, AI, SFX, Moon & Camera: `scenes/shared/{AudioBank.gd,TalkKitHelper.gd,AutoSkinBinder.gd,HumanoidAnimBinder.gd}`, `scenes/stages/{DayNightCycle.gd,SpatialAudioSetup.gd,VillageBuilder.gd,VillageKidsSpawner.gd,Stage1Animals.gd,Stage1Dressing.gd,Stage1TaskManager.gd,Stage1VillageGuard.gd,Stage1Villager.gd}`, `scenes/stages/zones/VillageZone.tscn`, `scenes/villagers/{Villager.gd,Villager.tscn,VillageAnimal.gd}`, `scenes/npcs/{GuideNPC.gd,GuideNPC.tscn}`, `scenes/enemies/{Guard.tscn,GuardAI.gd}`, `scenes/player/{Player.tscn,PlayerController.gd,PlayerAnimationDriver.gd}`.
  - Tests & Handover: `tests/verify_stage4_world_upgrades.gd` (`.uid`), `HANDOVER.md`.
- **Pre-existing untouched user/editor files excluded from commit:** `assets/terrain/stage1/terrain3d_*.res`, `addons/terrain_3d/bin/~libterrain.windows.debug.x86_64.dll`, `Download/*`, `autoload/GameManager.gd`, deleted `assets/environment/nature/Tree2.obj*`, `.vscode/settings.json`, `addons/godot_ai/`, `addons/guide/`, `assets/terrain/heightmap3-1024-16bit.png*`, `assets/textures/new_terrain_3d_texture_asset.tres`, `default_bus_layout.tres`, `CHANGELOG.md`, `DOCUMENTATION.md`, `LICENSE`, `demo/`, `guide_examples/`, and prior `.uid` sidecars.
- **Verification & exact observed results (all executed after final edit):**
  - GDScript line-count audit (`autoload/`, `scenes/`, `ui/`, `tests/`): all `.gd` files `< 200` lines (`198` max in `verify_stage1_gameplay.gd`, `197` `GuardAI.gd`, `195` `Stage1VillageGuard.gd`, `193` `AutoSkinBinder.gd`, `192` `Stage1TaskManager.gd`, `188` `CombatComponent.gd`, `170` `VillageAnimal.gd`, `169` `DayNightCycle.gd` & `PlayerAnimationDriver.gd`, `161` `PlayerController.gd`, `157` `Villager.gd`, `134` `GuideNPC.gd`, `93` `AudioBank.gd`, `79` `TalkKitHelper.gd`, `76` `SpatialAudioSetup.gd`, `63` `Stage1Dressing.gd`, `50` `VillageKidsSpawner.gd`, `41` `Stage1Animals.gd`).
  - `tests/verify_stage4_world_upgrades.gd`: `PASS: Soundza SFX/loops, TalkKit, kids, bullcart/cattle/wildlife, Moon, Lohar rig & sprint camera fix verified`.
  - `tests/verify_stage3_daynight_audio.gd`: `PASS: Sprint 3 Day/Night cycle, 5 torches, Events.time_phase_changed, and 3D spatial audio verified`.
  - `tests/verify_stage1_gameplay.gd`: `PASS 1`..`PASS 5` (headless dummy renderer logged its known `Parameter "material" is null` line during `PASS 3`).
  - `tests/verify_stage1_zones.gd`: `PASS: four region titles, ZoneStreamer threaded load/unload, and cliff kill zone`.
  - `tests/verify_stage1_terrain_placement.gd`: `PASS: Stage 1 spawn, characters, landmarks and map boundary`.
  - `tests/verify_terrain_textures.gd`, `tests/verify_player_fall_safety.gd`, `tests/verify_stage1_guard_detection.gd`, `tests/verify_stage1_vegetation.gd`: all exited `0`.
  - `scratch/verify_fixes.gd`: all assertions + all 11 project `.tscn` scenes loaded and ran frames with zero `Skeleton3D` warnings.
  - Vulkan 1.3.260 Forward+ renders (`RENDER_SPRINT4_FINAL_OK` + prior bullcart/cattle shot): visually inspected `sprint4_player_sprint.png` (clean sprinting stride, zero body/camera clipping), `sprint4_lohar_talkkit.png` (verified `npcNormalMaleIdle.fbx` Lohar rig + compact `NPCTalkKit` speech bubble clearing top CompassBar), `sprint4_bullcart_cattle.png` (real PBR `BullockCart`, `Cow`, twin grazing `Bulls`, Bhajiwali stall), `sprint4_village_kids.png` (grounded running `Village Girl`/`Village Boy`), `sprint4_night_moon.png` (glowing haloed `Moon`, cool-silver moonlight revealing fort/hill silhouettes + warm torches), `sprint4_fox_boar.png`, and `sprint4_peacock.png`.
- **Known limits / unverified interactively:** Ambient wind/water/bird sounds reuse adapted `Soundza` `.wav` loops until dedicated nature `.ogg`/`.wav` stems are dropped into `res://assets/audio/{ambience,animals}/`; interactive mouse/speaker playtest of spatial audio levels inside the running game awaits user F5 review.
- **Next action:** Press `F5` on Stage 1 in Godot 4.8 to playtest Ragho's sprint camera, walk through the village hearing spatial SFX and TalkKit chatter, watch the children and unrigged cattle, talk to the new `Lohar` rig, and tap `[T]` to admire the Moon and moonlight.
