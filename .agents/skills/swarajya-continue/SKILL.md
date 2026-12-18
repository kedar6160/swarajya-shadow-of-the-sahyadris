---
name: swarajya-continue
description: Continues Swarajya work from the shared handover in a manageable module, verifies it, and prepares an authorized commit and push. Use only when the user explicitly invokes swarajya-continue.
---

# Continue Swarajya work

Use this workflow only when the user explicitly invokes `swarajya-continue`
or asks for this specific workflow. If merely discovered automatically, do not
perform it or commit or push without the user's explicit request. Follow
`AGENTS.md` and the user's current instructions; never bypass tool permissions.

## 1. Recover and choose the work

Read `HANDOVER.md`, relevant project instructions, and any task supplied with
the invocation. Check the current worktree, branch, HEAD, upstream, Git status
including staged and untracked files, and relevant diffs. Review previous
commits or available chat history if needed to reconcile a stale checkpoint.
Do not treat a handover as proof that changes exist or checks passed.

Continue the explicitly requested task or the unfinished handover. Choose one
manageable module or milestone and state the intended scope. If there is no
actionable task, multiple plausible priorities, conflicting changes, or
unclear ownership, ask the user rather than guessing. Do not treat every
untracked file or unrelated diagnostic as part of the task.

## 2. Implement, verify, and checkpoint

Preserve unrelated changes, including staged changes. Checkpoint the chosen
task and current state in `HANDOVER.md` when work begins and after meaningful
milestones, with exact next steps and verified facts. Resolve relevant errors
within the chosen module; record other errors for later instead of claiming the
whole project is error-free. Do not expand the scope solely to fix unrelated
issues.

Run the smallest meaningful checks for the changes and, when possible,
validate the actual Godot behavior affected. Record commands and results,
including failures and checks not run. If a necessary check cannot pass or
cannot be run, record the blocker and stop before committing or pushing unless
the user explicitly approves proceeding with that limitation.

Before publication, update `HANDOVER.md` with completed work, remaining work,
test results, relevant files, known pre-existing changes, branch and base
commit, and the next action. Describe publication as pending or refer to Git
for its status; do not claim a commit or push has succeeded before it does.

## 3. Commit and push safely

An explicit invocation requests a commit and push of the verified work for the
selected milestone, subject to these safeguards:

- Stage only reviewed task changes and the relevant handover. Never use
  `git add -A` or include unrelated changes, existing staged changes, secrets,
  generated output, or large assets without explicit approval. If a file
  mixes unrelated and task changes, stage only reviewed task hunks or ask.
- Pre-existing changes are not automatically authorized for inclusion. If
  they are needed for the milestone and ownership or scope is unclear, ask the
  user before staging or committing them. If unrelated changes are staged,
  stop and ask; do not unstage or commit them.
- Review the staged diff and confirm it contains only authorized changes.
  Commit with a descriptive message. If there is nothing to commit, do not
  create an empty commit.
- Check the branch's upstream and commits that would be pushed. Push only the
  intended branch to its existing upstream if it contains no unexpected
  commits. Ask before setting an upstream, pushing other commits, or pushing
  to a different destination. Never force-push or bypass branch protection.
- If commit or push fails, report the error, update the local handover with
  the actual state and next step, and stop. Never claim a push succeeded when
  it did not. After a successful push, report the commit and destination; use
  Git to determine publication status rather than creating a follow-up
  handover-only commit merely to record the commit's own hash.

Finish by summarizing what was verified, what remains, and whether the commit
and push succeeded. A later invocation can continue the next module.
