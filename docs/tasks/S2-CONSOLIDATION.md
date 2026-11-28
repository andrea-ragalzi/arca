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

The [automated M1 review](#m1-automated-review-2026-11-28) records the follow-up to these items.

- Human checks in the [M1 review session](../PLAYTESTS.md#m1-review-session), which replaces the consolidated playtest as the gate.
- Art: open wing centres, no trim sheets, decals or baked lighting, and no reference footage reviewed.
- Pre-existing: lift door status labels sit at 2.39 m, in the TPS camera band, and fill the view at the L2 landing. N1 bedding and the lower EX-07 physical handoffs remain open (S2-FULL).
- Performance: the unattributed 140 ms first-run frame in B-01. B-02 threshold and S3 (7.7–8.3 ms p99) meet the 120 FPS target with little margin.
- Keep the old task worktrees under `../ARCA-wt/`, the `refs/backup/2026-11-27/*` refs and the pre-consolidation stash until the stable reference build (M1.06) is validated. Remove them only with the owner's authorization.

### M1 automated review (2026-11-28)

Owner authorizations:

> - I have not played the build. I delegate the M1 review session to you as an automated rendered
>   review. Your recorded evidence counts as my acceptance for M1.04 only.
> - M2.03, M2.04 (art) and M3.05 stay "review": do not move them to done. Attach the evidence you
>   gather for them to their notes.
> - You may create local commits and merge s2/consolidation into main locally. Do NOT push, change remotes,
>   upgrade Godot or switch renderer (Compatibility stays, see M1.07).
> - Keep every Git backup: refs/backup/2026-11-27/*, stash@{0}, every worktree under ../ARCA-wt and
>   ../worktrees. Do not delete or clean any of them.

**Build and setup.** The runtime diff against `52ac997` was empty at the
start. The checkpoint `22e20c9` contains PROG-01, including the Claude skill
symlink. The local Claude settings file remains ignored. The test apparatus
uses Godot 4.5.1 Standard / Linux Release on the RTX 3050 Laptop,
NVIDIA 580.159.03, X11 via XWayland, native 1920 × 1080 and Compatibility.
Timing runs are uncapped with VSync off and Dummy audio. Captures use
PulseAudio. The latest release PCK from the previous consolidation contains
the render-layer fix. The protected Git refs, stash and worktrees were
inventoried before review. The gameplay checks cover lore records
`ARCA-003` and `ARCA-004`, with the traversable wing layout from `PROP-001`.

**PERF-01.** Used the existing `profile_fuse_corridor.gd` on the Release
export for two routes per process and scene. For cold processes, moved
`~/.local/share/godot/app_userdata/ARCA/shader_cache` into the evidence
directory and set `__GL_SHADER_DISK_CACHE=0`. Kept both caches enabled for
warm processes. The first turn window runs from arrival at the mouth to one
metre north of it. Restore uses the last 25 recorded frames around the E
interaction. Each profiler process passed 22/0.

| Mode | First turn max (ms, runs 1 / 2) | Restore max (ms, runs 1 / 2) | Whole maintenance max (ms, runs 1 / 2) |
| --- | ---: | ---: | ---: |
| Mission, cold | 7.367 / 7.481 | 6.410 / 6.668 | 63.06 / 9.31 |
| Mission, warm | 7.479 / 6.546 | 6.326 / 7.067 | 8.92 / 10.08 |
| Full Station, cold | 3.405 / 3.688 | 3.329 / 3.047 | 4.46 / 4.87 |
| Full Station, warm | 3.745 / 4.106 | 4.184 / 3.713 | 5.07 / 8.22 |

The separate 63.06 ms cold-only sample occurred on the return at X=1.36,
Z=−9.51, yaw −1.53. Its 1.55 ms measured GPU work and 0.97 ms render CPU
time are consistent with the cold scripted snap residual in PERF-01. It was
outside the cover and absent in both warm modes. [Per-frame evidence and commands](../../.artifacts/m1-review/)

**Art references.** B-03 reads as the operations office through the desk,
consoles and keycard staging. H-01 reads as an infirmary through the beds
and clinical stock. H-06 reads as washrooms through the sinks. H-02 reads
more as storage than lived-in quarters on the captured approach. H-01 and
H-02 have open centres (A, M2.06). The L1/L2 status labels sit close to the
TPS camera path and loom in transition views (A, M2.07). Owner approval
remains pending for the sample office, the common finish and asset library,
and the damage/checkpoint/death presentation. [B-03, Sector B and wing stills](../../.artifacts/m1-review/video/) · [Lift sequence stills](../../.artifacts/m1-review/l1-baseline/)

**140 ms investigation.** The source CSV places the 140.327 ms interval at
4.404 s from the first recorded frame and 0.159 s after the first B-01 stage
marker, during the first northbound walk in Full Station. The original
process had a warm NVIDIA disk cache. The original sample has no markers
for GL, loading or host scheduling, so it cannot establish a cause. The
abbreviated walkthrough repeated that exact input prefix twice with both
caches enabled and twice after clearing Godot's cache and disabling
NVIDIA's cache. A GLX interposer timed shader compilation and linking,
first draws and swaps, and the driver sampled viewport, physics and
resource counters on slow gameplay frames. The cold trace recorded OpenGL
link calls over 100 ms during preparation. No instrumented B-01 interval
after the cover hit 17 ms. Warm maxima were 10.939 and 7.326 ms and cold
maxima were 7.520 and 8.516 ms. There is no reproduction tying the original
140 ms interval to a particular call. Treat it as an open attribution for
a single first-process sample, with no reproduced warm-play blocker.
[Trace harness and data](../../.artifacts/m1-review/)

**Release comparison.** The final Linux Release with the two camera fixes
repeated `review_station_lighting.gd -- OUTPUT route 3`, 106/0.
Worst playable stage p99 was 7.546 ms at T2-threshold
(`52ac997` reference 8.27 ms). The longest individual playable interval
was 10.653 ms. T0 includes scene loading and covered preparation.

The final export ran
`station_walkthrough.gd -- OUTPUT --arca-fps-limit=0 --arca-vsync=off --runs=2`
at 42/0 and 100 HP on both routes. L1 p99 was 7.502 / 7.556 ms
(reference 7.205 / 7.431), terrace/Surface p99 5.804 / 5.555 ms
(reference 5.245 / 5.366), and worst playable stage p99 7.611 / 8.228 ms
on S3 (reference 8.146 / 7.803). The longest warm playable interval was
11.238 ms in S3. Final B-01 maxima were 9.312 / 8.068 ms. Every playable
stage met 8.33 ms.
[Frame statistics](../../.artifacts/m1-review/stage-stats.txt)

**Blocking finding B — L1 camera occlusion, fixed.** The ordinary L1
walkthrough pose faces the entry from the command position
`(0.92, 0.02, 60.94)`. The TPS camera was clear of colliders, but the
rendered old B-04 static cabin covered Regina. Its `BackLiner` AABB
intersected the line from the camera at `(0.92, 2.125, 62.376)` to her
upper body. Hiding that part exposed a second obstruction mounted to it.
Added the obsolete `EvacuationCarriage` assembly to the existing Full
Station replacement list. The moving L1, its collision, and the static
cabin in New Game retain their existing behavior. The focused
`full_station_test.gd` check failed 37/1 before the fix and passed 37/0
after it. A matched render shows Regina and the approach again.
[Before](../../.artifacts/m1-review/lift-liner/L1-liner-visible.png) ·
[After](../../.artifacts/m1-review/lift-fixed/L1-liner-absent.png)

**Blocking finding B — B-02 overhead camera occlusion, fixed.** The
normal TPS turn toward V2 from the reader at Z=42.6 hid Regina's head
behind the east pipe. A mesh-triangle ray hit
`EastRunFar/Module3/overhead_services` with the spring arm past the
obstruction. The same sightline test failed along the near run.
Added two level-layer box shapes fitted to the existing east service
runs. The spring arm retracts against the pipe envelope, leaving the
floor lane and render meshes in place. The route suite went from 115/2
to 115/0, with station detail clearance 35/0. The generated resource and
its builder both carry the same collider dimensions.
[Before](../../.artifacts/m1-review/video-l1-only/V2.png) ·
[After](../../.artifacts/m1-review/video/V2.png)

**M1 checklist.** Timings are reported from uncapped Release data. Screen
readback, PNG compression and video capture contribute their own stalls,
so the FPS overlay in review images is unsuitable for benchmarking.

```text
M1 REVIEW SESSION   date: 2026-11-28   build: s2/consolidation
OK / B = blocking / A = art for M2   + note

[M1.04] B-01 camera turn: no clipping through service runs ......... OK, 180 camera collision and spring-arm samples and 12 stills at 30° intervals.
[M1.04] Fuse corridor first turn: no freeze ......................... OK, 7.479 ms worst warm turn, including both modes.
[M1.04] Power restore: no freeze .................................... OK, 7.067 ms worst warm restore, including both modes.
[M1.04] Ambush: nobody snags on props, lanes clear .................. OK, continuous emergence without wall contact, three pursuit routes reached range, at most 28 stationary physics ticks per pursuit.
[M1.04] B-02 camera at service runs and reader ..................... B fixed, spring arm retracts before the near and far pipes.
[M1.04] B-04: lane to lift and raptor run open ...................... OK, player waypoints and completion, freight detection and physical path through the west shutter.
[M1.04] L1 and terrace: no freeze or slow frames .................... B fixed, obsolete static lift dressing removed. Final L1 p99 7.502 / 7.556 ms and terrace 5.804 / 5.555 ms, both rides completed.
[M1.04] Three wing rooms passable from D1 ........................... OK, automated Infirmary, Staff Quarters and Washrooms traversal.
[M2.03] B-03 approved as the sample room (yes / no + why) ........... A, owner approval pending, see office still.
[M2.04] Sector B finish and props read as one family ................ A, shared finish visible, inspect detached-looking item and speckled diagnostics station lettering in B-01.
[M2.04] Three wing rooms read their purpose, same family ............ A, Infirmary and Washrooms read at TPS distance, Staff Quarters reads as storage from its approach.
[M2.04] Library approved (yes / no + why) ........................... A, owner approval pending.
[M3.05] Bite: health drops, red flash, Regina reacts ................ OK automated, actual bite 100 to 80 and red HUD flash, separate chest one-shot motion check.
[M3.05] Medkit raises health ........................................ OK automated, office medkit 20 to 60 before saving.
[M3.05] Checkpoint saves at the office terminal ..................... OK automated, real E and CHECKPOINT SAVED notice.
[M3.05] Death reaction, nothing moves after death ................... OK automated, falling and final poses, frozen body and combat, cancelled EX-07 cues and SIGNAL LOST summary.
[M3.05] Retry restores office, keycard, health, ammo ................ OK automated, office spawn, saved inventory fixture, 60 HP, 7/9 ammunition, removed medkit and settled hatch. The real keycard is collected and consumed by the completion traversal.
[M3.05] Restart resets the whole mission ............................ OK automated, Backspace from DEMO COMPLETE restores fuse, closed hatch and 12/12 ammunition.
Lowest FPS seen (warm run) and where: 89.0 instantaneous on S3, 121.5 FPS equivalent at the worst warm stage p99 (S3).
Other defects: A, L1/L2 status labels loom in the TPS view. No art changes in this pass.
```

**Consolidated gate and launch.** `bash scripts/check.sh` passed 4,038
assertions, 0 failures, including both camera regressions and the extended
bite, medkit and pursuit checks. Ran the rendered
`m1_rendered_review.gd -- OUTPUT --historic --arca-fps-limit=0 --arca-vsync=off`
through the title and the ordinary New Game route to DEMO COMPLETE, then
Backspace, 41/0 and 100 HP. Regina had at most ten stationary ticks in
a commanded walk sample. The rendered harness emitted Godot's camera
interpolation warnings during injected input. No script errors occurred
in the verified run. Reviewed its 12 yaw stills and the completion and
restart views. [Gate](../../.artifacts/m1-review/gate-final.log) · [New Game log and stills](../../.artifacts/m1-review/new-game-verified/)

**Video and inspection.** Ran the existing
`capture_station.gd -- OUTPUT --arca-fps-limit=120 --arca-vsync=off --capture`
on the same final Release, 21/0 and 100 HP. The full traversal includes
the real title, Sector B, the wings, terrace and L1 both ways. Reviewed
the 55 captured stills and motion samples around B-03 and the three wing
views. The label scale and speckling in the review notes remain for M2.
Logged the B-01 diagnostics piece as a possible art placement issue
from the yaw 270° still. The automated lifecycle checks leave the visual
quality of the reactions and the owner's art judgment open.
[Video, 6:51 at 1080p30 with stereo audio](../../.artifacts/m1-review/ARCA-M1-Full-Station.mp4) · [Stills](../../.artifacts/m1-review/video/)

`bash scripts/run.sh --nvidia` opened the ARCA / CONTINUITY STATION
title in the normal standalone window. The launcher was stopped after
the smoke capture. [Branch title](../../.artifacts/m1-review/branch-launch.png)

**Stable reference.** Candidate `8db84c2` was locally merged into
`main` as `8fd05b20152dfaddab6d12b9142b73a060167e1c`. The merge tree matches the candidate.
`python3 scripts/update_progress.py --check` passed on main, and
`bash scripts/run.sh --nvidia` opened the standalone title there.
All five backup refs, the pre-consolidation stash and every external
worktree match the starting inventories. Only the primary checkout
advanced to main. [Main title](../../.artifacts/m1-review/main-launch.png)
