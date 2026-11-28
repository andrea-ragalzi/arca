# Task board

Workflow: [docs/PARALLEL_DEVELOPMENT.md](docs/PARALLEL_DEVELOPMENT.md). Briefs and detailed records: [docs/tasks/](docs/tasks/README.md). The Sprint 1 and Sprint 2 board is archived verbatim in [docs/archive/TASK_BOARD_SPRINTS_1_2.md](docs/archive/TASK_BOARD_SPRINTS_1_2.md); earlier history is in [docs/archive/TASK_HISTORY.md](docs/archive/TASK_HISTORY.md).

**Rule:** each branch edits only its own section below, in the same commit as its work. Keep each section to four lines. Put details in `docs/tasks/<ID>.md` under `## Record`.

## S2-CONSOLIDATION: One build with every Sprint 2 task

- Status: Integration branch `s2/consolidation` from `a0008e0`. Contains S2-12, S2-13, S2-14, S2-14-AUDIO, EXT-01, EXT-02, DOC-01, VIS-01, LORE-01, S2-15 and S2-FULL. Not yet merged into `main`.
- Validation: Full gate 3,969/0 and lore 21 records / 15 sources on the consolidated tree. See [S2-CONSOLIDATION](docs/tasks/S2-CONSOLIDATION.md).
- Remaining: Merge into `main` after the user's playtest of this branch.

## PERF-01: Fuse-corridor and power-restore stalls

- Status: Fixed on `s2/consolidation`. Cause: OpenGL variant compiles that the loading warmup missed (powered lights, route perspectives, Regina under new lights).
- Validation: Warm mission and full-station legs have 0 frames > 16.7 ms (max 9.6 ms); cold power restore 1,953 → 7.5 ms. Warmup test 25/0. See [PERF-01](docs/tasks/PERF-01.md#cause-and-fix-s2-consolidation-2026-11-27).
- Remaining: Cold first launch holds the cover 9–13 s; one intermittent cold-only 66–94 ms frame at a scripted camera snap.

## S2-ART: Station detail and wing dressing

- Status: Detail family, finish library and import remap added; Sector B and wing placement follow in the next commit.
- Validation: Blender 4.0.2 bake of 36 GLBs; 59 imports remapped to the shared finishes. See [S2-CONSOLIDATION](docs/tasks/S2-CONSOLIDATION.md#station-art-pass).
- Remaining: Placement, rendered review and human art acceptance.

## Completed and integrated

S1-00 to S1-13, D-01 to D-05 and S2-01 to S2-11 are on `main`; S2-12 to S2-FULL are on `s2/consolidation`. Each has its record in `docs/tasks/`. Open human checks from those records are collected in [docs/PLAYTESTS.md](docs/PLAYTESTS.md).
