# ARCA visual technology report

## VIS-01 laboratory

The playable baseline combines an industrial service corridor, a furnished research laboratory and the existing TPS player and raptor. Its current comparison enables Cycles indirect diffuse on the opaque shell and intact dressing. It keeps direct lighting live and uses the GLB's second UV channel to address the bake. F1 restores the baseline and F2 enables the preview.

| Change | Evidence | Decision |
| --- | --- | --- |
| Scanned PBR for laboratory floors, tiles, walls and metal | Eleven channel-verified ORM packs. 1080p Compatibility captures confirm material assignment, cutout grating and normal detail in the rendered room. | Retain for sandbox iteration. |
| Cycles indirect diffuse | Nonempty UV2 bake and Godot preview. 14/14 focused checks include material restoration and exact transform preservation during toggles. The first stills show subtle fill changes. | Experimental. Evaluate strength, bake noise and motion readability before promotion. |

The current preview uses 32 Cycles samples on CPU. The local Blender build requires denoising to stay disabled. The renderer-specific benchmarks measure the combined effect of swapping the material and sampling the bake. A zero GPU timer reads as unavailable in the summary CSV.

## First release comparison

Godot 4.5.1 Linux Release at native 1920×1080 on the RTX 3050 Laptop. X11, uncapped, VSync off. One process per renderer, with two warm measured laps per variant in ABAB order. Samples cover the service corridor, the lab threshold and a five-second camera sweep. Each process passed 15 checks and wrote three matched capture pairs.

| Renderer | Baseline p99 by stage (ms) | Indirect p99 by stage (ms) | Indirect minus baseline GPU p50 by stage (ms) | Evidence |
| --- | --- | --- | --- | --- |
| Compatibility | 3.416–4.032 | 3.282–3.982 | -0.032 to -0.016 | [CSV](.artifacts/vis-01/release-gl_compatibility/summary.csv) |
| Mobile | 3.362–4.155 | 3.493–4.226 | +0.098 to +0.110 | [CSV](.artifacts/vis-01/release-mobile/summary.csv) |
| Forward+ | 2.466–3.096 | 2.496–3.100 | +0.006 to +0.022 | [CSV](.artifacts/vis-01/release-forward_plus/summary.csv) |

All logged warm intervals stayed below 16.67 ms in these trials. The GPU medians remained within 0.110 ms of baseline. The small negative Compatibility differences are within the scope of a single process per renderer and do not establish a speedup. This is a preliminary comparison against the sandbox baseline, with no predator combat or paced session in the route.

In the Compatibility captures, the center of the corridor frame shows the strongest difference. After excluding the upper and lower HUD bands, 7.94% of corridor pixels changed by more than five 8-bit levels in at least one RGB channel, compared with 4.02% at the island and 0.86% at the bay. The improvement is subtle. Keep this experiment available while refining the lighting and checking motion, and defer adoption in the main game.

## Motion review

A 7.33-second [TPS recording](.artifacts/vis-01/lab-motion.mp4) covers the corridor-to-lab transition and a camera turn with indirect lighting enabled. Sampled frames show consistent material assignment through the doorway. The low corridor beams occupy much of the top of the image during traversal, and the lab benches briefly occlude Regina during the camera turn. Keep these compositions in the camera and collision review before the laboratory gate.

## Remaining scope

The independent technique panel, complete presets, live profiler, reactive lab effects, procedural animation, repeated paced and combat runs, and outdoor scenes remain open. Laboratory acceptance precedes forest and shore development.

## Mission adoption (S2-15)

The mission adopts the VIS-01 material work with **F1 (baseline) lighting**. The scanned PBR sets replace the procedural station finishes on walls, floors, soffits, frames, painted steel and oxidation, using world triplanar mapping so every generated room shares one texel density.

F2 stays a sandbox technique. A matched TPS motion pass recorded both modes on the same input timeline (`.artifacts/s2-15/vis/lab-F1-vs-F2.mp4` in the S2-15 worktree). In motion, F2 only adds a faint warm bounce on the corridor walls; doors, props and the predator read the same in both modes. A UV2 diffuse bake also conflicts with the mission: Sheet 07 power states turn fixtures on and off at the fuse and the keycard gate, and a static bake would keep their bounce light in the wrong state. The mission instead adapts direct light to room function and to its power state (see [S2-15](docs/tasks/S2-15.md)).
