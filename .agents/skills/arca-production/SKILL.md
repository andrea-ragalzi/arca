---
name: arca-production
description: Keep ARCA's roadmap, README progress section and task records in step with the real state of the game. Use at the start and end of every ARCA work session, after any task is completed, reviewed, blocked or started, and when asked where the project stands or what to do next.
---

# Track ARCA production

The owner reads the **Development progress** section at the top of `README.md` every day. It must say, within 30 seconds, where the project is, what is missing and what comes next. That section is generated; the only source of milestone status is `docs/roadmap.toml`.

## Start of a session

1. Read `AGENTS.md`, the progress section in `README.md` and `docs/roadmap.toml`. Inspect `git status` and preserve unrelated work.
2. Work on the active milestone. Do not start a later or frozen milestone unless a blocking dependency is documented in the task note.
3. Reconcile with the real code before building anything: if the work already exists and works, record it instead of redoing it.
4. Mark the task you take as `in_progress` (at most two at a time) and regenerate.

## Status rules

- `done` only when the acceptance criteria are verified, the work is integrated and the owner has approved anything that needs approval. Code that exists or headless tests that pass are not enough on their own.
- Areas: verify from the TPS camera with collisions, gameplay and the S2-12 benchmark. Playable milestones need a recorded continuous traversal.
- Work that needs the owner's visual or playtest approval stays `review`, with a note saying exactly what to look at. Only the owner's recorded approval moves it to `done`.
- Partially finished work stays `todo` (or `in_progress`) with a short note on what exists. Never tick it.
- `blocked` needs a note naming the blocker; add owner-side blockers to `blockers`.
- Every `done` task lists evidence: commit hash in backticks, test suite and result, report link, screenshot or video path. Keep it short; the detail belongs in `docs/tasks/<ID>.md` and `TASK.md`.
- Update `stable_build` only after a green final gate, launch check and owner acceptance, naming the commit.
- New ideas go to the existing backlog, not into active tasks. The out-of-scope list is in `parking`.
- Design before build: M2 specifies the slice perimeter, narrative path, puzzles, encounters, interactions, mechanics and Troodon spatial requirements as documents. Later milestones implement those specifications; do not implement them early.
- Record prerequisites in `depends`. A task may depend only on tasks listed before it in `docs/roadmap.toml`; the script rejects forward and circular dependencies. Task IDs are stable: add new IDs instead of renumbering.
- Work on slice spaces only. Spaces classified as future chapter or parked (M2.11) stay as they are.
- Keep the Compatibility renderer. A change needs a fresh matched A/B of the current build and the owner's approval (see M1.07).
- Keep Git backups (`refs/backup/*`, stashes, old worktrees) until the stable reference build is validated; remove them only with the owner's authorization.

## After every completed or changed task

1. Edit `docs/roadmap.toml`: status, note and evidence for the task; `stable_build` and `blockers` if they changed.
2. Run `python3 scripts/update_progress.py`. It validates the roadmap, derives the active milestone, in-progress list, review list and next three tasks, and stamps the date when the content changes.
3. Run `python3 scripts/update_progress.py --check` (also part of `bash scripts/check.sh`).
4. Update your `TASK.md` section and `docs/tasks/<ID>.md` record as `AGENTS.md` requires. Commit `docs/roadmap.toml`, `README.md` and `TASK.md` together with the work when a commit is requested.

Never edit the generated block in `README.md` by hand. In a parallel worktree, change only your own tasks in `docs/roadmap.toml`; if the README block conflicts during a rebase, resolve `docs/roadmap.toml` and rerun the script.

## End of a session

Make sure the roadmap reflects the real state, the README block is current, and the report to the owner names the tasks that changed, their evidence, and what waits for their review. Do not alter or delete local changes without authorization.
