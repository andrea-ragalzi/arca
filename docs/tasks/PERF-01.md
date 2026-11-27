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
