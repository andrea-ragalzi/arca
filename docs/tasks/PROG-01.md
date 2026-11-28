# PROG-01 · README development progress from a single roadmap

## Brief

Give the owner a daily view of development at the top of `README.md`:
overall progress, active milestone, tasks in progress, next three tasks, last
stable build, blockers and last update, then every milestone (M1–M7) as a
checklist with counts and percentages. Keep one source of truth for status,
generate the README section with a small Python script, reconcile the
checklist with the real repository, and make Claude Code and Codex update it
after every task. No external apps, dashboards or services.

## Record

### Design

- `docs/roadmap.toml` holds every milestone task with `status`, `note` and
  `evidence`. TOML is read with the standard library (`tomllib`), so the gate
  gains no dependency.
- `scripts/update_progress.py` validates the roadmap and rewrites the block
  between the `PROGRESS:START` and `PROGRESS:END` markers in `README.md`.
  Active milestone, in-progress list, review list and the next three tasks are
  derived from the statuses, so they cannot drift. The date changes only when
  the generated content changes. Frozen milestones are excluded from the
  overall percentage.
- Validation: `done` needs evidence; `review` and `blocked` need a note; at
  most two `in_progress`; no work in frozen milestones; linked files must
  exist; backticked hashes must be commits when Git is available.
- `--check` runs at the start of `scripts/check.sh`, before the engine import.
- Rules: AGENTS.md (Production tracking), CLAUDE.md, and the new
  `.agents/skills/arca-production/` skill. `.claude/skills/arca-production`
  links to it so Claude Code discovers it natively; Codex and Zed read
  `.agents/skills/`.
- Titles follow the owner's roadmap, translated into English as AGENTS.md
  requires for project content.

### Reconciliation (2026-11-28, `s2/consolidation` @ `52ac997`)

- `git branch -a --no-merged s2/consolidation` is empty; every task worktree
  is an ancestor of the branch. The one new dirty file since the
  S2-CONSOLIDATION inventory is `project.godot` in
  `../ARCA-wt/full-continuity-station`, an import-time reordering of the
  input actions with no content change.
- Done with evidence: M1.01, M1.02, M1.03, M1.05 (S2-CONSOLIDATION record,
  final gate 4,029/0, release route 106/0, walkthrough 42/0, video).
- Review: M1.04 (consolidated playtest), M2.03 (B-03 art approval), M2.04
  (library art acceptance), M3.05 (F5 death reaction and checkpoint retry).
- Everything else is unticked with a note on what already exists. Recorded
  owner acceptances used: 2026-10-17 corridor and hatch, 2026-11-22 vertical
  aim and raptor model, 2026-11-24 lateral movement, economy and endings.
  The S1-12 full-route F5 table has never been filled in.
- No Troodon model, animation or AI exists: only a primitive silhouette on a
  scripted duct capsule (S2-FULL) and EX-07 audio cues (S2-14-AUDIO). Its
  role is open lore (PROP-003, Q-005), recorded as a blocker for M4 and M5.

### Verification

- `python3 scripts/update_progress.py` generated the block;
  `--check` returned 0 and a second run reported no change.
- With a deliberately edited roadmap, `--check` returned 1 (stale block).
- Validator cases rejected: `done` without evidence, three tasks in progress,
  a broken link, an unknown commit and a `review` task in a frozen milestone.
- `bash scripts/check.sh` on this tree: progress check passed first, then
  4,029 assertions, 0 failures, identical to the S2-CONSOLIDATION final gate
  (`.artifacts/prog-01/gate.log`). No game runtime input changed, so no
  rendered or benchmark rerun was needed.

### Dependency revision (2026-11-28)

The owner approved the tracking system and asked for production dependencies
to be fixed before M2.

- Circular dependencies found. Under the one-active-milestone rule each of
  these could never be satisfied:
  - M2.01 and M2.05 (environments) needed the narrative sequence, puzzles and
    encounters from M5.01, M5.02 and M5.04.
  - M2.05 (architecture) needed the Troodon size and routes from M4.01 and
    M4.04.
  - M2.02 validated encounter spaces designed only in M5.04.
  - M3.06 and M3.07 needed the item and HUD lists from M5.02.
  - M2.08 waited for the complete slice, which is M5.
- Fix: design-only tasks at the start of M2. M2.01 now defines the slice
  perimeter and narrative path; new M2.09 specifies puzzles, encounters,
  interactions and mechanics; new M2.10 specifies the Troodon spatial
  requirements; new M2.11 classifies each space as slice, future chapter or
  parked. M2.05 is the explicit freeze point after them. M3, M4 and M5 tasks
  now implement those specifications, and M2.08 verifies the slice
  environments only. Task IDs were kept stable; file order is the execution
  order.
- `depends` was added to `docs/roadmap.toml`. `scripts/update_progress.py`
  rejects unknown dependencies, dependencies on later tasks (forward or
  circular) and `done` tasks with unfinished dependencies, and shows *Needs*
  in the README.
- New M1.07: the renderer decision was checked against the recorded Forward+
  benchmarks without changing settings. Result in
  [S2-CONSOLIDATION](S2-CONSOLIDATION.md#renderer-coherence-check-2026-11-28).
- M1.06 and the S2-CONSOLIDATION record now keep the backup refs, the
  pre-consolidation stash and the old worktrees until the stable build is
  validated.
- The [M1 review session](../PLAYTESTS.md#m1-review-session) replaces the
  consolidated playtest as the one F5 gate for M1.04, M2.03, M2.04 and M3.05.

### Owner decisions (2026-11-28)

- Roadmap revision approved.
- Performance target: 120 FPS at 1920 × 1080 (8.33 ms p99 per stage) on
  Compatibility. Recorded in
  [S2-CONSOLIDATION](S2-CONSOLIDATION.md#renderer-coherence-check-2026-11-28).
- All Git backups are kept; removal needs explicit authorization.
- The Troodon decision (PROP-003, Q-005) is taken during M2.10, so it is no
  longer listed as a current blocker.
- M1 closes on blocking defects only. The M1 review session now classifies
  each finding as blocking (fixed in M1) or art (recorded for M2).
