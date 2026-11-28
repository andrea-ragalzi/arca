# Task board

Workflow: [docs/PARALLEL_DEVELOPMENT.md](docs/PARALLEL_DEVELOPMENT.md). Briefs and detailed records: [docs/tasks/](docs/tasks/README.md). The Sprint 1 and Sprint 2 board is archived verbatim in [docs/archive/TASK_BOARD_SPRINTS_1_2.md](docs/archive/TASK_BOARD_SPRINTS_1_2.md); earlier history is in [docs/archive/TASK_HISTORY.md](docs/archive/TASK_HISTORY.md).

**Rule:** each branch edits only its own section below, in the same commit as its work. Keep each section to four lines. Put details in `docs/tasks/<ID>.md` under `## Record`.

**Milestones:** this board tracks technical execution tasks. Milestone (M) status lives only in [docs/roadmap.toml](docs/roadmap.toml), shown as the progress section at the top of [README.md](README.md#development-progress); see the `arca-production` skill.

## S2-CONSOLIDATION: One build with every Sprint 2 task

- Status: Integration branch `s2/consolidation` from `a0008e0`. Contains S2-12, S2-13, S2-14, S2-14-AUDIO, EXT-01, EXT-02, DOC-01, VIS-01, LORE-01, S2-15 and S2-FULL. Merged into `main` at `8fd05b2`.
- Validation: Final gate 4,038/0, Release S2-12 106/0 and Full Station 42/0, 1080p30 walkthrough with stereo audio. [M1 automated review](docs/tasks/S2-CONSOLIDATION.md#m1-automated-review-2026-11-28).
- Remaining: Owner art and lifecycle presentation reviews, tracked as M2.03, M2.04 and M3.05.

## PERF-01: Fuse-corridor and power-restore stalls

- Status: Fixed on `s2/consolidation`. Cause: OpenGL variant compiles that the loading warmup missed (powered lights, route perspectives, Regina under new lights).
- Validation: Warm mission and full-station legs have 0 frames > 16.7 ms (max 9.6 ms); cold power restore 1,953 → 7.5 ms. Warmup test 25/0. See [PERF-01](docs/tasks/PERF-01.md#cause-and-fix-s2-consolidation-2026-11-27).
- Remaining: Cold first launch holds the cover 9–13 s; one intermittent cold-only 66–94 ms frame at a scripted camera snap.

## S2-ART: Station detail and wing dressing

- Status: Sector B detail layer and 612 programme modules across all 30 wing rooms on `s2/consolidation`.
- Validation: Gate 4,028/0, detail test 34/0, full-station walkthrough 21/0, 62 matched before/after stills. See [S2-CONSOLIDATION](docs/tasks/S2-CONSOLIDATION.md#station-art-pass).
- Remaining: Human art acceptance; wing centres stay open; no trim sheets, decals or baked lighting yet.

## PROG-01: README development progress

- Status: Roadmap M1–M7 in `docs/roadmap.toml`, reconciled with the repository on 2026-11-28; `scripts/update_progress.py` generates the README section; `--check` runs in `scripts/check.sh`. Rules in AGENTS.md, CLAUDE.md and `.agents/skills/arca-production/`.
- Validation: gate 4,029/0 with the new progress check; validator rejects a stale block, done without evidence, a third in-progress task, broken links, unknown commits and frozen-milestone work. See [PROG-01](docs/tasks/PROG-01.md).
- Remaining: None for tracking. Roadmap revised on 2026-11-28: slice design tasks M2.01/M2.09–M2.11 before environment work, `depends` validation, renderer check M1.07, backups kept.

## M1.06

- Status: Stable reference merged locally into `main` at `8fd05b20152dfaddab6d12b9142b73a060167e1c`.
- Validation: Gate 4,038/0, S2-12 Release 106/0, Full Station 42/0, New Game 41/0, and standalone title on main. [M1 automated review](docs/tasks/S2-CONSOLIDATION.md#m1-automated-review-2026-11-28).
- Remaining: Owner visual review of M2.03, M2.04 and M3.05. Every Git backup was retained.

## Completed and integrated

S1-00 to S1-13, D-01 to D-05 and S2-01 to S2-11 are on `main`; S2-12 to S2-FULL are on `s2/consolidation`. Each has its record in `docs/tasks/`. Open human checks from those records are collected in [docs/PLAYTESTS.md](docs/PLAYTESTS.md).
