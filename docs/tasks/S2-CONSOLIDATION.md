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
