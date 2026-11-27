# PERF-01 — First-process maintenance stall

## Brief

Use a targeted startup trace to isolate the intermittent long frame in maintenance, before B-02. Treat this separately from interior art production.

## Record

EXT-01 recorded a 689.80 ms first-process frame during T1-maintenance and an 81.17 ms frame during spawn. The matched baseline peaked at 98.49 ms in T1-maintenance. S2-13 also recorded intermittent first-process stalls. The frame-interval sampler cannot distinguish render initialization, shader work, loading, simulation or competing host activity. Warm B-03 remained within budget. [Original frame data](../../.artifacts/ext-01/candidate-route/run-1/frames.csv) · [EXT-01 measurements](EXT-01.md#release-measurements)

Reproduce on the same Godot 4.5.1 Compatibility release and capture a short first-process trace through maintenance. Record hardware, driver, asset and shader-cache state. Compare to a warm run and isolate the long interval before changing runtime content. Keep the 144 Hz manual cadence check as a separate acceptance item. Investigation has not started.

EXT-02 recorded a further 199.45 ms first-process interval in T1-maintenance. The full route completed, and its warm stages met the established p99 targets. This adds an occurrence to the record without isolating the cause. [EXT-02 release measurements](EXT-02.md#release-benchmark)

S2-14 recorded a 102.84 ms first-process interval in T1-maintenance and a 21.33 ms spawn p99. The warm maintenance maxima were 46.69–67.15 ms. All warm stages met their p99 targets. [S2-14 release benchmark](S2-14.md#release-benchmark)

The S2-14 second pass recorded 79.00 ms in first-process T1-maintenance, and the paced first process had a 250.47 ms spawn frame. Warm stages stayed within budget. [S2-14 second pass](S2-14.md#second-pass-one-interrupted-evacuation)

### Continuity acceptance trace

The instrumented 1080p Compatibility release ran the S2-12 maintenance leg before the acceptance art edits. The same event reproduced on the first and second routes. At `(9.42631, 0, -9.501758)`, the first camera turn into the fuse corridor produced a 97.64 ms interval on the first route and 54.98 ms on the second. The draw hook intervals were 97.51 and 54.84 ms, with 4,062 and 4,065 reported draw calls. The fuse had not been collected and EX-07 was idle. The 119 ms S2-14 sample lacked equivalent event markers, so this is a reproduction of the maintenance stall at a located event. The GL hooks produced no attributable driver timing. No performance-driven asset or lighting changes were made in the fuse corridor. [Trace](../../.artifacts/continuity-acceptance/profile.log) · [Instrumentation](../../.artifacts/continuity-acceptance/profile.gd)

### Integration comparison

The first S2-INTEGRATION Linux Release pass on the same RTX 3050 Laptop,
at 1080p under X11/Compatibility, recorded 147.40 ms near the first fuse
corridor turn (145.53 ms between draw hooks). The previous trace had a
97.64 ms interval. The existing driver disk cache was in use. Variability
across runs and driver attribution remain open. See the
[integration benchmark](S2-INTEGRATION.md#release-performance).

### Cause and fix (S2-CONSOLIDATION, 2026-11-27)

**Cause: synchronous OpenGL shader compilation of material variants that the
S2-15 loading warmup never drew.** Other candidates were ruled out with
per-frame telemetry: viewport GPU time stayed at 0.8–1.5 ms and render CPU time
at 0.4–3 ms through every stall, script process time was below 7 ms, and the
resource, object, texture and buffer counters did not move. Draw calls at the
stall frames (300–2,500) matched neighbouring smooth frames. No resource loads
or visibility changes occur at the fuse turn, and the mission has no duplicated
runtime materials at that point.

`arca/tools/profile_fuse_corridor.gd` walks the maintenance leg in a rendered
process and writes every frame: interval, viewport CPU/GPU time, draws,
objects, primitives, process/physics time, resource and memory counters,
position, yaw and a warmup flag. **Cold** runs disable the NVIDIA disk cache
(`__GL_SHADER_DISK_CACHE=0`) and remove Godot's `user://shader_cache`;
**warm** runs keep both. Same hardware and settings as S2-12: RTX 3050 Laptop,
driver 580.159.03, X11, Compatibility, 1920 × 1080, VSync off, Dummy audio,
editor binary.

| Mission, first route in a cold process | No warmup | S2-15 warmup | Final warmup |
| --- | ---: | ---: | ---: |
| First turn north into the fuse corridor | 410 + 1,460 ms | none | none |
| Turn west after taking the fuse | 186 ms | 211 ms | none |
| Power restored at the panel | 2,253 ms | 1,953 ms | 7.5 ms |

1. The S2-15 overhead pass drew only the arrival lighting. The powered Sector B
   fixtures, alarm and entry light switch on at the panel and need their own
   light passes.
2. Some variants appear only from route perspectives, not from overhead.
3. With the powered set warmed, the panel still cost 376 ms. A step-by-step
   split (HUD notice 7 ms, door 8 ms, alarm sound 7 ms, powered fixtures 376 ms)
   isolated it to **Regina's skinned materials under the newly powered lights**.

`ArcaRenderWarmup` now draws the overhead view, perspective sweeps from probe
points at eye height with the TPS camera's projection and environment, and
both again for each alternate render state: powered Sector B, plus the late
plant and clinic circuits in the full station. Regina and the live predators
stand in front of each probe and return to their exact transforms. The tree
stays paused under a "PREPARING STATION" cover, so clocks, timers, predators
and input do not advance. Sector B uses 8 directions per probe. The 57 wing
probes use 4, because the 107° horizontal field of view covers the horizon in
four steps. No asset, light, shadow or material quality was reduced.

| Maintenance leg after the fix | Cover time | Play p99 | Play max | Frames > 16.7 ms |
| --- | ---: | ---: | ---: | ---: |
| Mission, warm, run 1 / 2 | 0.65 / 0.70 s | 6.01 / 6.19 ms | 9.63 / 9.42 ms | 0 / 0 |
| Mission, cold, run 1 / 2 | 11.7 / 2.5 s | 5.57 / 5.93 ms | 8.63 / 93.69 ms | 0 / 1 |
| Full station, warm, run 1 / 2 | 1.83 / 1.58 s | 3.41 / 3.58 ms | 5.19 / 4.99 ms | 0 / 0 |
| Full station, cold, run 1 / 2 | 13.3 / 3.6 s | 3.30 / 3.51 ms | 4.24 / 5.17 ms | 0 / 0 |

Before the fix, the warm mission leg had one frame above 16.7 ms (21.7 ms at
the panel) after a 4-frame cover.

**Residual.** With the driver cache disabled, one intermittent 66–94 ms frame
remains where the scripted walk snaps the camera at waypoint `(1, −9.5)`. It
appeared in one of the two cold processes and never in warm runs. A cold
first launch, after installing or after a driver update, now holds the cover
for 9–13 s instead of stalling during play.

Regression: `arca/tests/render_warmup_test.gd` (25 checks, in the gate) runs the
real view sequence headless. It checks the probe constants, the actor list,
the powered and late-plant restore, the frozen mission clock, the actor
transforms, the camera, and a pause requested under the cover. Mutations that
skip the pause or the actor restore fail six checks.
Raw data: `.artifacts/perf01/` (`cold2-*` baseline, `final2-*` result, `split*` attribution).
