# S2-CONSOLIDATION · One build with every Sprint 2 task

## Brief

Secure all tracked and untracked work, analyse every task branch and worktree,
and produce one verifiable integration branch that contains every compatible
Sprint 2 task before the final merge into `main`.

## Record

### Starting state (2026-11-27)

- `main` and `origin/main` pointed to `848522a`. The main checkout was on
  `s2/continuity-station` (also `848522a`) with 29 modified tracked files and
  24 untracked paths.
- 18 task worktrees under `../ARCA-wt/` and three detached review worktrees.
- `git branch --no-merged a0008e0` was empty: every task branch and detached
  head was already an ancestor of `s2/full-continuity-station` (`a0008e0`).
  That branch stacks `61f32d1` (S2-INTEGRATION: S2-12, S2-13, S2-14,
  S2-14-AUDIO, EXT-01, EXT-02, DOC-01, LORE-01, VIS-01), `4d5b17d` (S2-15),
  `e59966d`, `544ab6a` and `a0008e0` (S2-FULL).

### Uncommitted work

Each dirty working tree was compared file by file with the commit that later
integrated it.

| Working tree | Dirty paths | Result |
| --- | ---: | --- |
| Main checkout | 53 | Older copy of `61f32d1`. Every file was identical to `61f32d1` or an earlier draft of it, except `docs/media/` (README screenshots never committed) and a duplicate of the station guide PDF already tracked under `docs/design/`. |
| `station-interiors` | 68 | Identical to `4d5b17d`. |
| `s2-lore` | 15 | Earlier drafts of five documents integrated in `61f32d1`. |
| `vis-01` | 123 | Earlier drafts of five documents integrated in `61f32d1`. |
| `arca-asset-review` | 70 | Velociraptor review material outside this sprint, already archived in `docs/archive/velociraptor-review/`. Left untouched. |

Each dirty tree was captured, without touching its files or index, as a commit
under `refs/backup/2026-11-27/<name>`. The main checkout was additionally
stashed before switching branch. `docs/media/` was restored from the backup
and committed, so the README images resolve.

### Integration branch

`s2/consolidation` starts at `a0008e0`. VIS-01 is present as the laboratory
under `arca/sandbox/` and launches with `bash scripts/sandbox.sh`; no separate
VIS-01 branch commits exist outside that history. No conflicts remained to
resolve: the later integration commits already superseded the drafts.
The old task worktrees are unchanged and can be removed once `main` contains
this branch.

### Verification

`bash scripts/check.sh` passed 3,969 assertions with 0 failures, identical to
the S2-FULL count (areas 2,318, route 110, full station 36, audio assets 269).
`python3 scripts/check_lore.py` passed 21 records and 15 sources. Log:
`.artifacts/consolidation/gate-perf01.log` (the run also includes the PERF-01
warmup change, which is inert in headless runs).
