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

### Station art pass

The guide's room direction (Sheets 05–07) drives a generated detail layer.

- **Asset family.** `tools/blender/build_station_detail.py` bakes 36 GLBs. Maintenance: switchboard, pipe manifold, parts shelving, lockers, tool chest, diagnostic cart, drum station, cylinder cage, eyewash, notice board, spares crate. Security: surveillance console, monitor wall, equipment locker, archive shelving, key press, cameras, procedure boards, water cooler. Logistics: forklift, roll cage, three differentiated pallet loads, inventory station, charging point, impact rail, sack truck, PPE station. Shared: wall-hugging overhead services, conduit drops, clocks, phones, bins, cartons.
- **Finishes.** `tools/assets/write_station_finishes.py` writes 28 world-triplanar PBR finishes from CC0 maps already in the project. `tools/assets/remap_glb_materials.py` binds Blender material names to them in the `.glb.import` files. This also upgrades the existing fittings, interior and systems families. Live monitors use `surveillance_feed.gdshader`, a procedural CCTV image that varies per screen through vertex colour.
- **Sector B.** `arca/tools/build_station_detail.gd` writes `arca/areas/detail/b0*_detail.tscn`, instanced under each area in `arca/mission_room.tscn`.
  - B-01: a coolant manifold feeding the pumps, the interrupted pump job, the MCC and spares wall, lockers and permits board, hazmat corner, the fuse-corridor auxiliary board and stores, and south-east stores.
  - B-02: a security control post in the office recess, procedure boards, a monitor wall, cameras and the checkpoint header.
  - B-03: small wall additions only, because it is the reference room.
  - B-04: a goods-in weigh station as the working focal point, a forklift charging bay, staging bays A1–A4 with floor markings, roll cages, PPE and impact rails.
- **Wings.** `arca/tools/build_wing_detail.gd` gives all 30 rooms in `layout.json` a programme: clinical, laboratory, quarters, washroom, corridor, air handling, plant, freight, pens or stairs. It measures the built station and fills free wall segments, clear of doors, existing equipment and the walkthrough routes (`arca/station/wing_routes.gd`). It writes `arca/station/wing_detail.tscn` (612 modules), instanced by `arca/full_station.tscn`.
- **Constraints found in review.** The TPS camera rides at about 2.4 m under a 2.65 m soffit and passes through visual meshes. Overhead runs therefore stay within 0.45 m of a wall, and the test keeps the band from 1.9 m to the soffit clear near routes. The first pass placed props on the scripted x = −8.8 return, floated fittings past the end of a partition, and blocked a narrow freight lane with props that pulled the camera in. All three were fixed. The mission navigation was rebaked from the new colliders.

Evidence: matched TPS stills under `.artifacts/art/before`, `pass1`–`pass3`, `wings-bare` and `wings2`, plus 62 before/after pairs in `.artifacts/consolidation/evidence/before-after/`.

Verification: `station_detail_test.gd` (34 checks) covers route and lane clearance, the camera band, the light, shadow and ambience budget, finish use, coverage of every wing room and door approaches. The full gate passed 4,028/0. The headless full-station walkthrough passed 21/0 and finished at 100 HP.

**Honest assessment.** The rooms now carry structure-level services, functional furniture, instruments, consumables, signage and positional hum. Central floors in the large wing rooms remain open. Surfaces rely on triplanar CC0 finishes rather than authored trim sheets, decals or baked lighting. No reference footage was viewed in this session. This is a substantial density pass, not Resident Evil 2 (2019) parity, which still needs human art review.

### Release verification

Final gate on the committed tree: 4,029 assertions, 0 failures (`.artifacts/consolidation/gate-final.log`).

Linux Release export of this tree (official 4.5.1 template, temporary preset,
`.artifacts/consolidation/final/release/`). RTX 3050 Laptop, driver
580.159.03, X11, Compatibility, fullscreen 1920 × 1080, VSync off. Benchmarks
use Dummy audio and no capture. *Cold* means the NVIDIA disk cache is disabled
and Godot's `shader_cache` is removed before the process.

| PERF-01 maintenance leg (Release) | Cover | Play p99 | Play max | > 16.7 ms |
| --- | ---: | ---: | ---: | ---: |
| Mission cold, run 1 / 2 | 10.1 / 2.2 s | 5.32 / 5.18 ms | 61.9 / 8.1 ms | 1 / 0 |
| Mission warm, run 1 / 2 | 1.4 / 0.7 s | 5.63 / 5.80 ms | 8.7 / 9.9 ms | 0 / 0 |
| Full station cold, run 1 / 2 | 13.4 / 4.0 s | 3.46 / 3.49 ms | 5.0 / 5.2 ms | 0 / 0 |
| Full station warm, run 1 / 2 | 2.0 / 1.9 s | 3.59 / 3.67 ms | 5.4 / 4.7 ms | 0 / 0 |

The single cold 61.9 ms frame is at the fuse pickup.

**S2-12 release route** (`review_station_lighting.gd route 3`, New Game,
106/0): route p99 6.39–6.46 ms, max 10.6–11.1 ms, no frame above 16.7 ms.
The worst stage is T2-threshold at 7.74–8.27 ms p99. The S2-FULL release
measured 5.96 ms, so the Sector B detail layer costs about 2 ms at the
heaviest stage while staying inside the 8.33 ms budget.

**Full-station walkthrough, uncapped** (`station_walkthrough.gd --runs=2`,
42/0, 100 HP both runs). The first measurement exposed L1, L2 and S3
stages at 9.9–10.2 ms p99, because the new layers were not on the interior
dressing render layer that S2-FULL masks in exterior and lift views.
`full_station.gd` now tags them, and the detail test checks it (795
untagged meshes fail the check without the fix). After the fix:

| Run | Mean FPS | Route p99 | Worst stage p99 | Max | > 16.7 ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| First (driver cache warm) | 454 | 5.54 ms | 8.15 ms (S3) | 140.3 ms | 1 |
| Warm | 426 | 5.75 ms | 7.80 ms (S3) | 13.4 ms | 0 |

S2-FULL measured route p99 4.98–5.44 ms on the same route. Every stage now
meets 8.33 ms p99. The isolated 140 ms frame falls about 3.7 s into B-01 on
the first run of the process only. It is unattributed and recorded as open.

**Targets.** 60 FPS is met everywhere with large margin. 144 FPS (6.94 ms)
is met by the route p99 on both benchmarks, but not by every stage: B-02
threshold and S3 reach 7.7–8.3 ms p99. First-traversal stutter is removed for
warm caches. A cold first launch moves compilation behind the cover.

**Video.** `.artifacts/consolidation/final/ARCA-Consolidated-Full-Station.mp4`:
6:51 at 1920 × 1080 and 30 fps, stereo AAC, PulseAudio master-bus recording,
120 FPS cap, real title-to-surface input route (21/0, 100 HP). The 64
chapter stills from the same run are beside it in `final/video/`. This run
used the export before the render-layer fix; the fix affects lift and
surface frame time only.

### Renderer coherence check (2026-11-28)

Question: is keeping Compatibility consistent with the Forward+ results
already recorded? No renderer setting was changed and no new benchmark was
run; this compares the existing evidence.

| Evidence | Compatibility | Forward+ | Source |
| --- | ---: | ---: | --- |
| S2-12 route, warm p99 (four runs) | 5.80–6.37 ms | 3.07–4.51 ms | [S2-13](S2-13.md#renderer-decision) |
| S2-12 route, first-run max | 28.33 ms | 8.89 ms | [S2-13](S2-13.md#renderer-decision) |
| B-03 art sweep, engine video memory | 163.8 MiB | 331.7 MiB | [S2-13](S2-13.md#renderer-decision) |
| VIS-01 sandbox, baseline p99 by stage | 3.42–4.03 ms | 2.47–3.10 ms | [VIS-01 report](../../VISUAL_TECHNOLOGY_REPORT.md) |
| Current build (Compatibility only), route / worst stage p99 | 5.5–6.5 / 7.7–8.3 ms | not measured | [release verification](#release-verification) |

Findings:

- The decision is consistent with the evidence. Forward+ needed 25–45% less
  frame time, but Compatibility meets the 8.33 ms per-stage budget used by the S2-12
  benchmark on every stage of the current build, with half the video memory
  on the 4 GiB RTX 3050 Laptop. The higher Compatibility first-run maximum is
  consistent with the OpenGL shader-variant stalls diagnosed in PERF-01,
  which the warmup now removes for warm caches.
- No slice feature needs Forward+. SSAO gave only a subtle contact benefit in
  B-03; SSR, SSIL and volumetric fog are not used. Lightmap playback works on
  Compatibility; only baking needs a RenderingDevice editor, which S2-13
  already handles with a temporary Forward+ copy.
- Two limits: the Forward+ numbers predate the Sector B detail layer (about
  +2 ms at the heaviest stage), so there is no A/B on the current build; and
  B-02 threshold and S3 miss the 144 FPS (6.94 ms) figure that the release
  notes call a goal. The budget that the benchmark enforces is 8.33 ms.

**Owner decision (2026-11-28):** the binding performance target is **120 FPS
at 1920 × 1080**, an 8.33 ms p99 per benchmark stage, on Compatibility. The
144 FPS figure is not a target. Every stage of the current build meets it.

Revisit the renderer only if the slice needs a Forward+-only effect that the
owner approves, or if a slice stage stays above its frame budget on
Compatibility after optimization. Either case needs a fresh matched A/B of
the current build in both renderers before any change.

### Open after this pass

- Human checks in the [M1 review session](../PLAYTESTS.md#m1-review-session), which replaces the consolidated playtest as the gate.
- Art: open wing centres, no trim sheets, decals or baked lighting, and no reference footage reviewed.
- Pre-existing: lift door status labels sit at 2.39 m, in the TPS camera band, and fill the view at the L2 landing. N1 bedding and the lower EX-07 physical handoffs remain open (S2-FULL).
- Performance: the unattributed 140 ms first-run frame in B-01. B-02 threshold and S3 (7.7–8.3 ms p99) meet the 120 FPS target with little margin.
- Keep the old task worktrees under `../ARCA-wt/`, the `refs/backup/2026-11-27/*` refs and the pre-consolidation stash until the stable reference build (M1.06) is validated. Remove them only with the owner's authorization.
