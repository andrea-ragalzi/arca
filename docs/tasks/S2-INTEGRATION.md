# S2-INTEGRATION · Continuity Station, lore and VIS-01

## Brief

Consolidate the accepted station route and EX-07 cue package, the narrative
records and the visual laboratory on one local branch. Verify the combined
working tree with Godot 4.5.1 Standard and record the checkpoint.

## Record

### Source acquisition

The station (`s2/continuity-station`), lore (`s2/narrative-lore`) and VIS-01
(`vis/01-visual-sandbox`) worktrees all pointed to `848522a` with empty staged
diffs and local tracked and untracked work. File lists and SHA-256 digests
matched before and after selective acquisition. All tracked integration
changes are in `s2/integration-station` at `../ARCA-wt/integration-station`.
The source worktrees retain their working state and historical evidence.

- Station scenes, scene builder, mission logic and attributed assets were
  acquired together. The packed scene references resolve to the single
  Troodon package. V1 uses scrape, flex and crawl. V2 uses two crawl beats.
  V3 uses two crawl beats and a grille rattle. See the
  [cue catalogue](../assets/AUDIO_MANIFEST.md#troodon-cue-catalogue).
- The lore workflow was merged into both contributor files alongside the
  station validation rules. ARCA-001 through ARCA-004 retain their status.
  Proposed changes and open decisions remain in the [lore index](../lore/README.md).
- VIS-01 uses the shared raptor room and TPS controller. The generated GLB,
  layout and two EXR diffuse bakes were acquired together with their input
  textures, import settings and generator. The station remains the New Game
  route from the title screen. Compatibility remains the project renderer,
  and the laboratory launcher selects Compatibility by default.

### Launch and validate

Run from the integration worktree. The mission launcher imports the project
and opens the title screen. Choose **New Game**. Use the laboratory launcher
after the first project import, walk through the corridor with **W**, then
compare **F1** and **F2** while stationary.

```sh
bash scripts/run.sh --nvidia
bash scripts/sandbox.sh --nvidia
python3 scripts/check_lore.py
bash scripts/check.sh
git diff --check
```

### Automated verification

- The lore validator passed with 21 records and 15 sources.
- The full gate passed 3,775 checks. It includes the EX-07 lifecycle checks in
  the checkpoint suite (27), runtime audio (22), audio assets (269), the
  laboratory suite (14), route (110) and area checks (2,163). The added
  lifecycle cases verify that death stops audible and queued cues and that
  restart clears the scheduled sequence and its one-shot flags.
- Import and the Linux release export completed with zero errors. The importer
  logged two glTF specular/glossiness conversion warnings. The release pack
  includes `arca/sandbox/lab/lab_layout.json` alongside the imported resources.

### Release performance

Exported Linux Release with Godot 4.5.1 and the existing official Linux
template, then ran the S2-12 route through
`res://arca/tools/review_station_lighting.gd` with a local timing wrapper.
The desktop used X11, Compatibility, RTX 3050 Laptop with driver 580.159.03,
1920 × 1080 at scale 1.0, and the internal 144.04 Hz display. The four-run
batch used Dummy audio, VSync off and an uncapped frame rate. The route
passed 141 checks and reached completion in every run.

| Release run | Mean FPS | Route p99 | Max frame | Fuse entry peak |
| --- | ---: | ---: | ---: | ---: |
| First process pass | 392.7 | 6.12 ms | 147.42 ms | 147.40 ms |
| Warm 1 | 373.0 | 7.12 ms | 50.32 ms | 50.30 ms |
| Warm 2 | 365.4 | 7.32 ms | 62.50 ms | 62.48 ms |
| Warm 3 | 357.5 | 7.58 ms | 53.80 ms | 53.78 ms |

The S2-12 final warm route p99 was 6.95–7.32 ms. The S2-14 continuity
baseline on the same display and workload was 7.05–7.56 ms. The integrated
warm route spans 7.12–7.58 ms. The worst warm stage p99 was 11.06 ms.
B-03 peaked at 6.73 ms p99 and 11.05 ms maximum, inside the S2-13 budgets
of 12 ms p99 and 33 ms maximum.

On the first process pass, the local wrapper sampled 147.40 ms near the
first fuse turn at `(9.52, 0.00, -9.42)`, before clearing the fuse objective.
The draw hooks spanned 145.53 ms. The existing driver cache was in use.
The earlier trace reported 97.64 ms at the same turn. See
[PERF-01](PERF-01.md#continuity-acceptance-trace) for the driver investigation.
Raw data is in `.artifacts/integration/benchmark/`.

The separate 60 FPS cap with VSync passed 36 checks. It averaged 59.5 FPS
with a 19.09 ms route p99. The sampler recorded a 517.23 ms spawn outlier
and 141.34 ms in maintenance. The paced run measures engine intervals.
Internal-panel cadence and tearing perception still need a human check.

### Matched station captures

The capture runner passed 16 checks, including both threshold crossings
and four aim angles. The threshold, office, lift and pumps use identical
reported player and camera poses and FOV to the S2-12 release captures.
The side-by-side images are in `.artifacts/integration/station-comparison.jpg`.

### Live mission and audio

On the integrated Linux Release, the input replay selected New Game and
drove the ordinary TPS controls through the mission with the predators and
normal mix active. It passed 12 checks and reached `DEMO COMPLETE` at
100 HP. The physical B-02 airlock stopped Regina before the fuse. Installing
the fuse opened the route and powered the lights. The badge reader was
`LOCKED` without the card and `CLEARED` after using it. The game logged all
eight cue steps. The freight panel still read `GATE SEALED` and crossing into
the separate evacuation cabin completed the run. The log, five frames and
stereo Master-bus recording are under `.artifacts/integration/`.

The isolated playback fixture passed six checks and made a 9.60 s stereo
clip at `.artifacts/integration/isolated/troodon-cues.mp4`. Both channels
carry different nonzero signals. A separate rendered fixture played V2
with station ambience active, first from the security side and then from
the lift side of the open gate. Both position checks passed and produced
`V2-security.wav` and `V2-lift.wav` under
`.artifacts/integration/listening/`. The live run captures the full mix
with ordinary movement and predator activity. Human review is still needed
to judge whether the V2 contacts read as receding from both sides and
whether V1–V3 remain intelligible under ambience, footsteps and predators.

### Rendered VIS-01

The dedicated launcher opened the laboratory on X11/Compatibility.
The integrated Release test walked the corridor via W with the normal
controller, then captured a matched pair after the camera settled.
The harness held the actors still for the captures. Real F2 and F1 key
events selected baked indirect and baseline respectively, with the same
camera and player transforms. All seven rendered checks passed.
See `.artifacts/integration/lab-comparison.jpg` and `lab.log`.
The early capture across a settling camera was superseded by the matched
pair. Human review of lighting readability during free play remains open.

Blender 4.0.2 regenerated VIS-01 geometry in scratch space with
`--no-bake`. The layout excluding bake metadata, vertex positions,
UV1 and UV2 matched. The two original EXR bakes were carried with the
matching mesh and loaded in the integrated release. This preserves the
bake and limits the preview shader to VIS-01.

### Checkpoint scope

The final worktree passed `git diff --check` for both staged and unstaged
content. Logs, captures, export and local harnesses are all in ignored
artifact folders.
