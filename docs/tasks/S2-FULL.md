# S2-FULL · Full Continuity Station

## Brief

Connect the playable S2-15 Sector B to the operations, quarantine and plant wings on
Sheets 01–07, including immediate surface connections. Keep the Sector B ending
available from the normal title. Deliver runtime, visual and Release performance evidence.

## Record

### Source and runtime

`s2/station-interiors` pointed to `61f32d1` with the S2-15 implementation in
tracked modifications and untracked sources. An alternate Git index captured both
in `4d5b17d` without switching branches or updating the original index or files.
The original worktree's status and diff hash were checked against their initial values.

- **New Game** opens the original mission. **New Game / Full Station** opens
  `arca/full_station.tscn`, which inherits that mission on the same TPS controller.
  L1 runs between its existing B-04 entry at +0.00 m and the terrace at +5.40 m.
- D1 and both lifts require the fuse, presented badge and the original three
  EX-07 cues. D1 opens from either side after clearance. D2 is sealed. The
  alternate freight route uses the protected surface walk and L2 from +2.70 m.
- H-01 has a marked quiet-care release for P-01. This implements the access
  proposed in PROP-002 through a local service interface, with independent
  capsule supply. The Paula and Elena discovery scene remains a narrative proposal.
- T-05 energizes auxiliary feeders and the late approach fixtures. T-02 then
  releases the two entrances to T-04. The inspection loop crosses the +0.72 m
  return catwalk. The destination link stays isolated, consistent with PROP-004.
- The late V4 cue follows the EX-07 branch outside the ward. Both its grille
  motion and the actor stop on death and pause with the scene. A checkpoint
  stores the branch access, auxiliary feed, refuge release, pen releases, lift
  stops and cue history alongside the original mission snapshot.
- The three raptors retain the S2-15 roster, controller and B navigation. The
  new Troodon uses its own duct physics body and the EX-07 route, consistent
  with ARCA-004 and PROP-003. The new human rooms have no raptor navigation region.

### Rebuild

Use Blender 4.0.2 with NumPy visible to its glTF exporter. The command used the
existing S2-15 NumPy environment with `--python-use-system-env`.

```sh
blender -b --python-exit-code 1 --python tools/blender/build_full_station_assets.py
"$GODOT_BIN" --headless --editor --import --path .
"$GODOT_BIN" --headless --path . -s res://arca/tools/build_full_station.gd
python3 tools/render_full_station_plan.py
```

The offline Godot builder uses `arca/station/layout.json` for the two interior
plans and emits `arca/station/station.tscn` in room, exterior and services groups.
The scene adds real structural colliders and parametric stair flights over a
stable sloped collider. Elevators move the whole cab on an animatable body
with threshold checks before and during door closure. The old cabin, ceiling
and Sector B east wall are exchanged only by the full mission.

### Localized plan

[Level 00 and surface](../design/full-station/level-00.svg) ·
[Level −01](../design/full-station/level-minus-01.svg) ·
[Access and evidence register](../design/full-station/coverage.csv)

| ID | Plate anchor X/Z m | Built world anchor X/Z m | Delta X/Z m and reason |
| --- | --- | --- | --- |
| D1 | Midpoint sketched at about 8.4 / 40.7 | Outer 2.25 / 40.8, inner 13.00 / 40.8 | Outer −6.15 / +0.1. Moves the opening to the real B-02 wall and retains the intermediate airlock. |
| D2 | Estimated −12.75 / 57.0 | −12.75 / 56.7 | 0 / −0.3. Retains the existing structural fault and aligns the rear control. |
| P-ACCESS | Ward/refuge interface at about 36 / 33 | 36 / 33 | 0 / 0. The clearance panel sits to the north of the moving leaf. |
| L1 | 0 / 61 | 0 / 60.95 | 0 / −0.05. The cab reuses the S2-15 shaft footprint. |
| L2 | −34.5 / 57 | −34.5 / 59.5 | 0 / +2.5. Leaves the receiving bay clear and puts the high recall on the yard-facing end. |
| S1 | 33 / 55.5 | 33 / 55.5 | 0 / 0. Ends on the pedestrian terrace at Z 68. |
| S2 | 11.5 / 48 | 11.25 / 49.5 | −0.25 / +1.5. The lower landing and return spur avoid intersecting the operations floor or plant roof. |
| S3 | −24 / 1 | −25 / 2 | −1 / +1. The protected stair lines up with the sump exit. Lands at +2.70 m, Z 21.5. |
| V1 | −3.55 / −11.65 | −8.85 / −3.28 | −5.30 / +8.37. Existing S2-15 pump-wall inspection grille retained. |
| V2 | −1.1 / 22.9 | −1.93 / 42.44 | −0.83 / +19.54. Existing reader grille retained. The elevated trunk offsets west 2.05 m around the raised gate. |
| V3 | −8.7 / 55 | −5.83 / 52.90 | +2.87 / −2.10. Existing bent grille retained. |
| N1 | −18 / 51 | −18 / 51 | 0 / 0. Elevated dry plenum. The staff opening is near Z 45.2 and its ledge ends at Z 44.82, Y +3.44 m. |
| V4 | 8.2 / 39 | 8.2 / 39 | 0 / 0. Grille is at +3.05 m over the public vestibule. |

### Visual and technical evidence

The assemblies use Compatibility lighting and the S2-15 F1 palette. Ward
equipment is off the stretcher aisle, freight has yellow handling lanes and
caged pen doors, and the plant has elevated feeder runs and a guarded sump. The
plates describe the full site. The surface here is the immediate terrace,
freight yard and protected stair connection within physical limits.

Run full walkthroughs with `arca/tools/station_walkthrough.gd`. The driver sends
keyboard and mouse input through the title, drives the TPS movement, and records
frame intervals with the render hook. A separate headless test places the
player for access-state assertions and moves the actual duct actor out and back
on each branch. A frame-rate result from headless Godot has no GPU meaning.

```sh
bash scripts/check.sh
python3 scripts/check_lore.py
"$GODOT_BIN" --headless --fixed-fps 60 --path . -s res://arca/tests/full_station_test.gd
"$GODOT_BIN" --headless --fixed-fps 60 --path . -s res://arca/tools/station_walkthrough.gd -- "$PWD/.artifacts/headless"
```

The Release evidence directory is `.artifacts/handoff/`. The render tests use
1920 × 1080, X11, Compatibility, NVIDIA RTX 3050 Laptop and driver 580.159.03.
The built-in panel reports 144.04 Hz. Video uses PulseAudio and a 120 FPS game
cap. Benchmark passes use Dummy audio, VSync off and no capture. Results
report whether each run was the first route or a repeat inside the process.

### Manual review path

Start **New Game / Full Station**. Restore B, take the badge and follow the
freight cue before returning to the east D1 reader. Find the quiet-care control
at the east wall of the ward. Take S2 down to the plant and locate T-05, then
operate isolation in T-02. Leave by S3, enter L2 from the freight yard and use the
two staff pen releases. Return via L2 and the terrace or take S1 back to the
quarters. Use L1 in both directions. Save at switchgear or quarantine, retry
after a death and check the resulting doors, cab locations and cue state.

### Render cost investigation

The first unoptimized Release traversal measured a worst gameplay p99 of
11.55 ms. The next traversal in the same process reached 13.15 ms in P-01.
Those are pre-optimization measurements and are retained under
`.artifacts/pre-occlusion/uncapped/`.

At matched player poses, conservative shell occluders reduced the mean
draw count in the fuse passage from about 5,528 to 571 and reduced the p99
from 16.25–16.39 ms to 3.33–3.49 ms. The generated scene now combines
conservative meshes inside opaque walls and slabs into a render-only
occluder. The underlying collision shapes remain authoritative for play.
The experimental trial and the baked-resource follow-up are in
`.artifacts/handoff/verification/occlusion-ab.log` and `occlusion-baked.log`.
[Godot 4.5 occlusion culling](https://docs.godotengine.org/en/4.5/tutorials/3d/occlusion_culling.html)

The exterior trial then isolated room dressing on a reserved render layer
and excluded it from the player camera above the building shell. It retained
the outer shell, covered paths, lift hardware, terrain and actors. The A/B
yard pose went from 8.95–9.22 ms p99 to 5.28–6.27 ms, and the terrace pose
went from 9.33–10.46 ms to 6.11–6.39 ms. Those are controlled pose samples.
The continuous Release route has its own frame interval data.

### Consolidated source gate

`bash scripts/check.sh` passed 3,967 assertions, including 34 in the full
station suite. The new suite checks a blocked cold bypass, the D2 barrier
from both sides, P-01, T-02 isolation denial and release, late V4 pause and
replay, physical lift travel, lift obstruction, checkpoint restore and four
bidirectional Troodon sweeps. The N1 staff branch drops through its open
return onto a separate ledge at +3.44 m. `python3 scripts/check_lore.py` passed
21 records and 15 sources. The gate and lore logs are in
`.artifacts/handoff/verification/`.

### L1 return profiling

The uncapped runs on `e59966d` completed all three circuits with live predators.
The two warm passes reached 9.09 and 9.62 ms p99 on L1. Every other timed
section was at or below 6.56 ms p99 on those two passes. The slow intervals were
concentrated in the return approach and descent. The exterior mask had been
restored to its indoor state as Regina crossed into the upper cab.

The matched A/B descent measured 9.17–11.11 ms p99 with the old mask change
and 7.14–7.19 ms when the mask followed the passenger into the enclosed shaft.
The final renderer keeps that mask inside the upper L1 cab and during travel.
It restores interior dressing on the low arrival before the doors open.
No collision, control, shutter, navigation or room geometry changed in this pass.
The direct repeat on the final Release measured 5.56–6.08 ms p99 for the two
warm uncapped descents and 2.76–2.85 ms for the ascents. Raw per-trip intervals,
clips and A/B output are under `.artifacts/handoff/`.

Two rows retain open content work. The N1 plenum has a tested actor route and
staff outlet, while the feather and bedding pass remains open. EX-07 has tested
upper volumes and preserves the historical V1–V3 inspection throats and cues.
The physical handoff from the upper actor route into those lower throats
remains unverified.

### Final Release results

The Linux binary and PCK use runtime commit `544ab6a`. The manifest and hash
list are beside the executable in the local Release archive. The final
consolidated gate passed 3,969 assertions and the rendered threshold runner
passed seven, including four aim directions. The two additional L1 tests
check the mask in the upper cab and on arrival back at level 00. Both
continuous routes played the normal input actions on this same Release.
The complete route finished with 100 HP, all three raptors active in the
simulation and no deaths or kills. The historical route ended in DEMO COMPLETE.

| Continuous uncapped run | Intervals after T0 | Mean FPS | Route p99 ms | Worst stage p99 ms | Route max ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| First route, existing driver cache | 162,599 | 454.12 | 4.984 | 7.556 (L1) | 11.328 |
| Warm 1 | 155,866 | 435.34 | 5.303 | 7.417 (L1) | 13.212 |
| Warm 2 | 154,312 | 430.97 | 5.440 | 8.181 (L1) | 11.778 |

All 15 timed gameplay sections met 8.33 ms p99 in each warm pass. The
uncapped full-circuit checks passed 63 assertions across three runs.
T0 p99 was 8.841 ms on the first route and 3.574–3.739 ms on repeats.
T0 maxima were 1,019.613 ms on the first route and 574.206–612.707 ms
on repeats. T0 includes drawing and settling the newly loaded scene.
The sampler omits the interval before its first render hook. The raw and
summary CSVs include the first sampled second for each stage and the p50,
p95, p99, maximum, sample counts and counts above each frame budget.

| Continuous cap 120 run | Mean FPS | p99 ms | Max ms | Above 8.33 ms | Above 12.5 ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| First | 120.004 | 10.403 | 14.697 | 22,134 | 4 |
| Warm | 120.004 | 10.463 | 14.617 | 21,926 | 7 |

The S2-12 harness passed 106 uncapped checks and 71 capped checks on the
same Release. Its warm worst stage p99 was 5.96 ms versus 5.66 ms in the
S2-15 reference. The measured first fuse entry peaked at 4.74 ms in the
first pass and 4.84–6.02 ms on repeats. The S2-12 120 FPS repeat remained
at about 120 FPS and measured p99 10.53–10.64 ms versus the reference
10.12–10.32 ms. This is a repeat on the same hardware and route, with the
ordinary variation of the current desktop and driver state.

The machine used an Intel Core i7-12700H and the NVIDIA RTX 3050 Laptop,
driver 580.159.03, Godot 4.5.1 Standard and Compatibility. Fullscreen X11
used the native 1920 × 1080 viewport at scale 1.0 and VSync off. The eDP
output reported 144.04 Hz. The HDMI output remained attached at 59.96 Hz.
Physical display cadence and VRR were not observed. Capture was off for
benchmarking and the audio driver was Dummy. Raw intervals measure time
between render hooks, including CPU scheduling.

### Evidence handoff

- [Linux Release archive](../../.artifacts/handoff/ARCA-Linux-Release.zip)
- [Full circuit and chapter markers](../../.artifacts/handoff/ARCA-Full-Continuity-Station.mp4)
- [Sector B from the real title to DEMO COMPLETE](../../.artifacts/handoff/ARCA-Sector-B.mp4)
- [Lead-in and action stills with source scene and video references](../design/full-station/coverage.csv)
- [Thirty-two matched Sector B poses per mode](../../.artifacts/handoff/Sector-B-matched-contact-sheet.jpg)
- [Equipment and threshold inspection poses](../../.artifacts/handoff/Station-detail-contact-sheet.jpg)
- [Final uncapped per-stage CSV](../../.artifacts/handoff/uncapped-final/summary.csv)
- [Final cap 120 per-stage CSV](../../.artifacts/handoff/capped/summary.csv)
- [Runtime verification status](../../.artifacts/handoff/run-status.txt)

The coverage ledger has 92 verified rows out of 94, including 54 of the 56
original rows. All listed human spaces have a playing route or a declared
inspection position. Two rows remain integrated and open for the N1 dressing
and the lower EX-07 handoffs. The V4 grille route and lower N1 staff ramp use
the real Troodon collision shape. Some auxiliary header plates partially
overlap the adjacent frame in Q. The held/released status and prompts remain
visible. Staged fixture photographs carry their own paths in the ledger and
complement the continuous gameplay evidence.

The delivered full video is 6:06.866 at 1920 × 1080 and 30 recorded FPS with
stereo AAC, a 120 FPS game cap and the real telemetry overlay. The historical
video is about 1:09 with the same presentation and the historical ending.
FFmpeg decoded both delivered files. The full-film freeze detector identified
the title hold and the wait for the L2 recall. Both were inspected as intended
pauses. The first capture had a 2.27-second acquisition stall inside L2. The
delivered continuous take removed simultaneous PNG writes, and the native
stills from the first take remain linked as evidence from the same Release.
The second take supplied the final video timestamps.

[Evidence archive](../../.artifacts/handoff/ARCA-Evidence.zip)
