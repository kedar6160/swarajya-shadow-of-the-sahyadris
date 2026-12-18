# Swarajya: Shadow of the Sahyadris

A modular Godot 4 third-person open-world action-stealth RPG prototype.

## Project structure

- `autoload/` - global event bus and stage loader
- `scenes/player/` - player controller, animation driver, and combat component
- `scenes/enemies/` - guard scene and patrol/stealth AI
- `scenes/stages/` - four stage entry scenes with a shared stage foundation
- `ui/` - main menu and in-game HUD
- `assets/characters/` - stage-specific GLB character rigs
- `assets/environment/` - final fort, rock, foliage, and prop GLB assets
- `assets/textures/` - PBR terrain and surface textures

## Run

Open this directory with Godot 4.8 or newer and run the project. The stage select menu is the entry point.

## Assistant handovers

Claude Code and Antigravity can use the shared instructions in `AGENTS.md` and
record active work in `HANDOVER.md`. Before switching assistants, ask the
current assistant to update the handover and stop editing. Ask the next one
to read both files and inspect the working tree before continuing. Update the
checkpoint at milestones, not just at the end, in case a session stops early.

Chat histories are not shared, and handovers are not automatic locks or
automatic failover. Separate worktrees and machines do not share uncommitted
changes. Review handovers before committing or sharing them, and keep secrets
out of them.

### Continue a milestone

In Claude Code or Antigravity, invoke `/swarajya-continue`, optionally followed
by the task or module to work on. The skill reads the handover and Git state,
continues one manageable milestone, verifies it, and commits and pushes the
authorized work when safe. It asks when task priority, existing changes, or
the push destination are unclear. It records blockers rather than claiming
untested work is complete. Open a new assistant session if the skill is not
listed yet.

## Character asset contract

- `assets/characters/ragho.glb`
- `assets/characters/guard.glb`
- `assets/characters/horse.glb`

The player scene loads `ragho.glb`; it accepts the older `ragho_s1.glb` and `ragho_s3.glb` names as fallbacks. Guard visuals load `guard.glb` when present. Put terrain/rock texture maps in `assets/textures/` with `ground` or `basalt` and `albedo`, `normal`, or `roughness` in their filenames for automatic material assignment.

## Current foundation

- Third-person mouse-look and character movement
- Sprint, crouch, jump, and stamina feedback
- Shared stage loading and objective/HUD event system
- Four playable stage shells
- Character model hook for stage-specific GLB rigs
- World environment, ground, lighting, and collision scaffold
- Talwar combo, Dandpatta sweep, directional blocks, deflect parries, and posture breaks
- Stage 1 patrol guards, crouched tall-grass concealment, and silent takedowns

## Combat and stealth controls

- `LMB` - three-hit Talwar combo (or Dandpatta sweep after selecting weapon 2)
- `1` / `2` - select Talwar / Dandpatta
- `RMB` - directional block; time the press within 0.25 seconds of impact to deflect
- `E` - reclaim the anvil or silently takedown a guard from behind
- `C` - crouch; detection builds at 30% of its normal rate while inside tall grass

The current terrain and player collision are development scaffolding, not final visual assets. Replace them with PBR models and authored maps before release.
