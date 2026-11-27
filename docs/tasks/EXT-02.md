# EXT-02 — Connected security and habitat operations interiors

## Brief

Turn the EXT-01 reference audit into a playable art increment for B-02 and B-03. Author a shared construction kit, build both rooms together and compare three matched views per sector. Keep gameplay architecture, route and clearances. Finish with release verification and open the modified game for manual art acceptance.

## Record

### Scope and reference transfer

Work started on `main` at `848522a` plus the existing uncommitted work including EXT-01. Baseline copies of the two area scenes and builder are in `.artifacts/ext-02/`. The lead owns the two generated scenes, their builder blocks, the shared kit, its Blender source and this record. Mission, renderer, controller, navmesh, other area scenes and existing tests retain their incoming contents.

| Reference evidence | Application |
| --- | --- |
| DC1 publisher corridor still. At 800 × 450, the distant opening bay spans about 165 px by 131 px on screen. This is an apparent width-to-height ratio of about 1.25, with perspective and uncertain edges. The uninterrupted side runs of conduits and crosspieces repeat toward the threshold. The floor centre stays mostly open. | Add steel portals with a visual underside around 2.36 m below the established 2.50 m B-02 soffit. Keep the 4 m corridor shell and 3.00 × 2.40 m route bores. Distinguish side service bands from a clear central route. [Publisher still](https://shared.steamstatic.com/store_item_assets/steam/apps/4249130/62741f1a73bf27a5eb75467feeeae64e3aa8a681/ss_62741f1a73bf27a5eb75467feeeae64e3aa8a681.1920x1080.jpg) |
| DC2 publisher underwater operations still. Three banks of equipment wrap the platform around open operator floor. Repeating service grilles sit above a broad continuous perimeter ledge and broad control faces. | Use paired service consoles in the rear records cluster, distinguish overhead services from the standing envelope and retain central and east clearance behind the glass. [Publisher still](https://shared.fastly.steamstatic.com/store_item_assets/steam/apps/4249140/d64e1966e28518c867f7ab24985c067ece7f858c/ss_d64e1966e28518c867f7ab24985c067ece7f858c.jpg) |
| RAW shows passage silhouettes persisting through a shoulder-camera approach and changing foreground overlap as the camera rotates. The 3DD examples distinguish steel edge, floor highlight and background plane. | Give lintels and cassette edges actual profile depth. Use matched shoulder views from both sectors for review. The references contribute composition. [RAW at 0:06](https://youtu.be/xko4fbsJX-0?t=6) · [3DD at 1:10](https://youtu.be/DRv1VJzan00?t=70) |
| RE2 Remake producer framing highlights darkness and wetness. | Preserve the kit's aged mineral/enamel contrast and make the task-light pools expose wear. Extend the existing textured resin and enamel surface maps into B-02. [Capcom interview](https://www.capcom.co.jp/ir/english/interview/2018/vol02.html) |

RaptorScope's pinned source and public preview separate room vertex bounds, opening sections, camera and collision data. A local search found neither a confirmed authorized DC1 PC archive nor Wine. Extraction and direct source-scene measurement remain unexecuted. The public images provide proportions and composition only. ARCA dimensions come from its builder and live collision evidence. See the [pinned tool and source limits](EXT-01.md#wp1--external-sources-and-disposition).

### Shared kit and provenance

The Blender 4.0.2 background script `tools/blender/build_station_interior.py` exports five original GLBs and uses weighted normals and bevelled edges. Each GLB groups parts into a single mesh with a few PBR material surfaces. The wall and floor reuse existing maps at world scale, with zero new runtime textures. The asset roots are floor-level at the mounting centre except the inlet, which is centred on the grille, and the duct, which is centred on the top mounting plane.

| Asset | Where used | Reuse notes |
| --- | --- | --- |
| `service_portal.glb` | Five full-width B-02 portals and a narrower B-03 office-side surround | Reusable by clear-span width and soffit. At native scale the header bottom is 2.36 m. Fits around existing structural collision. |
| `duct_bridge.glb` | B-02 cross spans and B-03 perimeter service lanes | Reusable on a 2 m grid, with flanged duct, carrier and three cable runs. Lowest point is approximately 0.164 m below the mount. Keep main lanes above 2.30 m. |
| `wall_cassette.glb` | B-02 service walls and east wall of B-03 | Reusable on the kit's 2 m bay rhythm. Contains captive fasteners, dark base, wash panel, removable cover and impact rail. Faces local +Z. |
| `air_intake.glb` | B-02 drain alcove and east B-03 wall | Reusable filtered air intake. Brushed slats, removable pull rail and deep cavity. Faces local +Z. |
| `service_console.glb` | Two B-03 rear wall consoles | Reusable instrumentation, floor pivot and forward-facing controls. B-03 retains the collision dimensions and centres of its previous console hulls. |

The five authored GLBs are ARCA MIT. The CC0 atlas sources are the already licensed Concrete 034 maps by Lennart Demes and Painted Plaster Wall maps by Amal Kumar. The floor and upper panel inserts use the existing `resin.tres` and `paint.tres` resources. No new third-party geometry or detached game asset is used. [Attributions](../../ATTRIBUTIONS.md) · [Concrete 034](https://ambientcg.com/view?id=Concrete034) · [Painted Plaster Wall](https://polyhaven.com/a/painted_plaster_wall)

### Composition and implementation

- B-02 uses portal lintels and plated jambs to frame the long approach. New duct bridges cross the narrow soffit outside the raised predator bay. The service wall gets washable cassettes, raised enamel inserts, air intake, a condensate mark and local highlights from the resin maps. Floor markings and the shaped tread distinguish the detour into B-03. Security stays cool across the long route, with a warmer pool over the access recess and the existing fault colour at the lift.
- B-03 adds a deeper office-side surround after the EXT-01 continuous bore, twin service lanes framing the existing plenum, an equipment wall with two revised consoles, east-wall access cassettes and a shared air return. The desk pool is warmer and more local. The cooler telemetry side and the original card, glass, lighting state, furnishings and interaction approach retain their roles.
- Architectural proportions change through trim depth, frame repetition and ceiling services. Room footprints, navigable width, the clear height of the soffits and all physical openings stay at their tested dimensions.
- The area builder now accepts `-- interior` to regenerate exactly B-02 and B-03, or either scene name to generate one. Blender uses the local Python 3.12 NumPy path from S2-13 on this machine. No dependency installation was required.

```bash
blender -b --python-exit-code 1 --python tools/blender/build_station_interior.py
"$GODOT_BIN" --headless --path . -s res://arca/tools/build_areas.gd -- interior
```

Import changed GLBs once before generating the scenes. Preserve the source-side import descriptors. The uncommitted scene and builder baselines allow merging or reverting this increment without discarding EXT-01 or S2-13.

### Verification and known issues

The first end-of-increment gate stopped on two existing omni-light requirements when the lighting trial used spotlights. The final builder preserves the existing light types and budgets. Assertions were preserved. [Trial log](../../.artifacts/ext-02/light-trial-check.log)

The consolidated `bash scripts/check.sh` gate passed 3,253/0, including 1,839 area checks, 110 route checks, 24 physical-combat checks and 80 Pack Training checks. The area and route checks cover the existing collision and camera envelopes, the B-03 card, the lift gate and pursuit. The runtime mission, navigation, maintenance and lift source files compare byte-for-byte to the incoming snapshot. Inspect the visual fit in normal player movement during F5. [Consolidated test log](../../.artifacts/ext-02/final-check.log)

Capture helper runs saved 6/0 each, at native 1920 × 1080 under X11/Compatibility. The camera inputs, player coordinates, FOV and lighting state are fixed. Five reported eye poses match exactly. The scoped keycard aim has about 12 mm of eye-position variation after the TPS arm settles, with the same stated FOV and angles. Both capture fixtures logged the same resource cleanup warnings at exit. The clean consolidated gameplay gate and release route are separate. [B-02 comparison](../../.artifacts/ext-02/b02-before-after.jpg) · [B-03 comparison](../../.artifacts/ext-02/b03-before-after.jpg) · [Before poses](../../.artifacts/ext-02/before.log) · [After poses](../../.artifacts/ext-02/final.log)

The five source GLBs add 109,468 bytes. They contain 396 triangles (intake), 352 (duct), 616 (console), 528 (portal) and 440 (cassette) before engine LOD generation. Shared asset instances reuse mesh data and all texture assets. The candidate release PCK is 82,972 bytes larger than EXT-01.

The prior 689.80 ms first-process maintenance stall now has its own [PERF-01 record](PERF-01.md). Treat internal-panel 144 Hz acceptance separately from art production. The EXT-01 release benchmark is reused as the baseline. The new runtime content invalidates only the candidate measurements.

### Release benchmark

The existing S2-12 scene runner exercised the title, fuse and panel, B-02 and B-03, keycard and return path, active freight pursuit fixture, and lift completion. The EXT-02 build used Godot 4.5.1 Standard, Compatibility, native 1920 × 1080 at scale 1.0 over X11, RTX 3050 Laptop with NVIDIA 580.159.03, and uncapped VSync-off timing at the reported 144.04 Hz. Four routes passed 141/0. The runner uses frame intervals from `frame_post_draw`. Times below are milliseconds.

| Repeat | Route p99 | B-02 security p99 | B-03 office p99 / max | Worst stage p99 | Route max |
| --- | ---: | ---: | ---: | ---: | ---: |
| First process pass | 5.45 | 5.02 | 5.28 / 9.06 | 14.38 | 199.45 |
| Warm 1 | 6.42 | 5.96 | 6.27 / 10.70 | 8.53 | 43.67 |
| Warm 2 | 6.84 | 5.87 | 6.72 / 10.28 | 9.81 | 84.96 |
| Warm 3 | 7.30 | 5.97 | 6.49 / 10.61 | 9.69 | 75.78 |
| EXT-01 warm range | 6.73–7.21 | 5.28–6.79 | 6.73–7.00 / 11.59–12.35 | 8.17–10.61 | 70.74–85.98 |

The warm budgets passed. Every stage stayed below 16.67 ms p99, with B-03 below 12 ms p99 and 33 ms maximum. The comparison reused an earlier baseline and another ARCA window was present on the desktop. The run supports the budget check. Small differences between captures are sensitive to host load. The first pass peaked at 199.45 ms in maintenance. Analysis remains in [PERF-01](PERF-01.md). [Release route log](../../.artifacts/ext-02/route.log) · [Per-frame CSVs](../../.artifacts/ext-02/route/) · [Summary script](../../.artifacts/ext-02/timing.py)

The paced release passed **36/0** on the reported 144.04 Hz output with cap 60 and VSync. It averaged 59.94 FPS over 4,218 delivered intervals. Route p50/p95/p99 were 16.65/17.68/19.04 ms and the longest interval was 144.58 ms. This records engine delivery, with visual cadence and tearing still for manual review. [Paced log](../../.artifacts/ext-02/paced.log) · [Per-frame CSV](../../.artifacts/ext-02/paced/frames.csv)

### Manual review

The local review launcher opens the actual mission through New Game, takes the fuse and powers the panel through the normal interaction path, then stages and pauses the player at the B-02 entry. The launcher and log are ignored local artifacts. Press Escape to resume. Look up at the first crossing, traverse the steel portals, turn left down the signed B-03 recess and inspect the frame from both sides. Inside B-03 compare the two light pools, inspect the rear consoles and aim past the glass from the east aisle. Collect the card and return to the lift. Inspect subjective art and presentation on the internal panel. The art increment remains in review until approved. [Launch log](../../.artifacts/ext-02/play-review.log)
