# Swarajya agent workflow

These instructions apply to assistants working in this repository, including
Claude Code and Antigravity.

## Before implementation

1. Read `HANDOVER.md`, the user's current request, and relevant project files.
   The current request takes precedence over a stale handover.
2. Check `git branch --show-current`, `git rev-parse --short HEAD`, and
   `git status --short`. Inspect relevant diffs before editing. A handover is
   a checkpoint, not proof of what is currently in the working tree.
3. Preserve existing changes and untracked files. Do not assume they belong to
   you, revert them, stage them, or commit them without authorization.
4. If the handover describes another unfinished task, or the branch, worktree,
   or changes conflict with the requested work, ask the user before replacing
   the handover or disturbing those changes.

## During implementation

- Only one assistant should write to a given task or working tree at a time.
  Stop the other assistant and resolve its pending edits before taking over.
- Update `HANDOVER.md` after meaningful milestones and before stopping,
  switching assistants, or approaching a usage or context limit. Save it to
  disk. Record only verified facts; label unknowns and unrun tests explicitly.
- Record the task and acceptance criteria, branch and base commit, progress,
  relevant changed files, decisions, tests and results, blockers, and the
  exact next action. Identify any changes that predate the task if known.
- Do not put credentials, private data, or sensitive logs in shared files.
  Do not claim a task or test passed without verification.
- Follow existing Godot project conventions, keep changes focused, and run
  appropriate checks when available. Report checks that could not be run.

## Resuming or finishing

- Read the checkpoint and inspect the actual working tree and relevant diffs.
  Reconcile differences instead of blindly repeating work or discarding edits.
- If an assistant stopped before updating the checkpoint, inspect available
  chat history, Git status, and relevant files; record uncertainty and ask the
  user when the intended behavior or ownership cannot be established.
- Separate Git worktrees and machines do not automatically share uncommitted
  files or handovers. Confirm the correct worktree and transfer changes
  deliberately with the user's approval.
- On completion, update `HANDOVER.md` with the final status, verification,
  remaining issues, and any follow-up. Never treat this file as an automatic
  lock or a substitute for checking the working tree.
