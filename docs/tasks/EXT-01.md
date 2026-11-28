# EXT-01 — External reference audit and B-03 threshold pilot

## Brief

Evaluate external work for ARCA using the owner-supplied External Reference & Reuse packet. Use the current S2-13 office as the baseline. Make the B-03 entry read as a single station opening from both sides, with the existing route, camera clearance, interaction sightlines and S2-13 release budgets. Reserve the office builder block and generated office scene for the lead. Rollout to other rooms requires separate acceptance.

## Record

### WP0 — Checkout and ownership

Baseline is `main` at `848522ae88e0d6c7d9ccd5e8a53f00102481b843` **plus the initial working tree**, which already includes S2-12 lighting, S2-13 office work and public documentation. [Initial file inventory](../../.artifacts/ext-01/baseline-status.txt) and [tracked patch](../../.artifacts/ext-01/baseline.patch). The existing office asset folder, capture harness and current task briefs were untracked. The before/after diff uses the actual initial builder and generated scene. No live Godot editor was running when the scene was generated.

The requested `docs/external-reuse/` was absent. The lead read all nine originals supplied in Downloads, beginning with `PROMPT_MASTER.md`. The packet's implementation guidance is applied here in English. The standalone narrative treatment and October dossier were not found in the searched project, Documents or Downloads locations. The narrative continuity described in the packet is consistent with the current playable slice. The deeper plot remains outside this environment task. No standalone ADR directory was found. The architecture and renderer decisions are recorded in [Design](../DESIGN.md), [Upstream](../UPSTREAM.md), [station finish](S2-11.md) and the [S2-13 room benchmark](S2-13.md). [Sprint 01](../../SPRINT_01.md) and [Sprint 02 draft](../../SPRINT_02.md) reserve first-run pacing and presentation for human playtests.

| Area | Actual implementation | Owner and constraint |
| --- | --- | --- |
| Startup and inheritance | `project.godot` starts the title. New Game opens `mission_room.tscn`; its scene and script extend the raptor room, then the TPS test room. | Protected. Mission, navigation and suite registration stay with integration. |
| TPS and Regina | `player/player.gd`, `player/player_input.gd`, `arca/player/arca_player.gd`, `regina_model.tscn` and its `regina.glb` / `gameplay.tres`. | Protected. Accepted movement, camera, shooting, rig and gameplay resources. |
| Station | `arca/tools/build_areas.gd` authors B-01 maintenance, B-02 security, B-03 control office and B-04 lift. B-03 attaches to the side recess in B-02. | Lead writes only the B-03 liner in the builder and regenerates `arca/areas/control_office.tscn`. Shared station resources and other rooms are protected. |
| Baseline and QA | `scripts/check.sh`, `areas_test.gd`, `route_test.gd` and `arca/tools/review_station_lighting.gd`. | Read-only research and QA agents. GPU runs are serialized on the main machine. No parallel branch or integration operation because the current environment and harness exist in uncommitted work. |
| Records | `TASK.md` and this task record. | Lead appends only EXT-01. Evidence is local and ignored under `.artifacts/ext-01/`. |

S2-13 already did the room-scale work requested in the packet. Its 2.65 m soffit and 3.00 × 2.40 m bore supersede the packet's generic human-door hypotheses. S2-13 selected the existing Compatibility lighting and deferred the optional bake. The remaining production issue targeted here is the split finish seen below the joined head. Existing release first-pass outliers, manual 144 Hz presentation checks and route-pacing acceptance remain open. The initial full gate returned **3,235 checks / 0 failures**. The matched release entry view shows two dark rails separated by a bright band. [Initial full gate](../../.artifacts/ext-01/baseline-check.log) · [Entry baseline](../../.artifacts/ext-01/baseline-captures/office-entry.png) · [Four-sector comparison](../../.artifacts/ext-01/station-baseline.jpg)

### WP1 — External sources and disposition

Research used public author and publisher sources. Tool and content permissions were assessed separately. No external source files or game data entered the ARCA project.

| Resource | Disposition | Evidence and application |
| --- | --- | --- |
| RaptorScope source, Corey Nguyen | `TOOL_APPROVED` for the pinned code and its notices; external research use | Main and release tag resolve to `45ed5c44fdfbd7a416d2df85a1c39cdc0246b047`. Unlicense at the root, vendored PL_MPEG under MIT. Native Win32/OpenGL C++ viewer. Release `release_v1_0` is a Windows executable. The release metadata lists SHA-256 `cf495d54cc390e39fcb685793c42fe28b913ce37c21609942906665c0c68e0cc`. No compatible native release or Wine found. [Pinned code and license](https://github.com/coreynguyen/RaptorScope/tree/45ed5c44fdfbd7a416d2df85a1c39cdc0246b047) · [Vendored license](https://github.com/coreynguyen/RaptorScope/blob/45ed5c44fdfbd7a416d2df85a1c39cdc0246b047/include/ext/pl_mpeg.h) · [Release](https://github.com/coreynguyen/RaptorScope/releases/tag/release_v1_0) |
| RaptorScope room data and outputs | `REFERENCE_ONLY` | The preview selects an RDT room in `st806.dat`, with a camera box, eye/target and rectangular overlays. Source maps signed room coordinates as `(-x,-y,+z)`. OBJ is raw geometry with optional normals and face-color comments, without UVs or animation. The SMD exporter writes reference skeletal geometry. Collision export includes a floor estimate from 50-unit vertex Y buckets and separate elevated regions. Treat the viewer's mm-scale walking assumptions as a calibration hypothesis. A future authorized measurement can normalize wall bay, head, opening and ceiling measurements to the same opening width and validate camera and collision separately. No local verified DC1 input or compatible run for this audit. [Preview](https://github.com/coreynguyen/RaptorScope/blob/45ed5c44fdfbd7a416d2df85a1c39cdc0246b047/preview.jpg) |
| RAW / postraws | `REFERENCE_ONLY` footage; `PERMISSION_PENDING` independently authored kit or workflow files | The author rebuilt the original prerendered locations as 3D for an over-the-shoulder recomp. Frames at 0:06 show a gate silhouette from the moving view, 0:38 shows foreground fencing occluding the character, and 1:18 shows tanks and rails in a shoulder view. These support checking the continuous opening from both sides and at an oblique angle. They give no trustworthy scale or collision data. No transferable release/source license verified. [Author post](https://www.reddit.com/r/DinoCrisis/comments/1xj7rqy/dino_crisis_2_in_third_person_first_gameplay_full/) · [0:06](https://youtu.be/xko4fbsJX-0?t=6) · [0:38](https://youtu.be/xko4fbsJX-0?t=38) · [1:18](https://youtu.be/xko4fbsJX-0?t=78) |
| Dino Crisis 2 3DD Mod / Suneater101 | `REFERENCE_ONLY` presentation; published package `BLOCKED` for conversion; separable original source `PERMISSION_PENDING` | The author describes AI-redrawn HD background plates, masks for foreground objects, a Windows D3D9 patch and models fitted to the original skeletons and animations. The same frame and steel floor highlight hold at 0:05 and 0:10 while the figures move. At 1:10 a dark frame and overhead strip separate the aisle from the perimeter clutter. The indexed author permissions prohibit conversion of the package for another game and require prior permission before asset use. Direct Nexus access returned 403 during review. Give the ARCA head and jamb real depth for camera movement. [Author description and permissions](https://www.nexusmods.com/dinocrisis2/mods/14) · [Fixed composition](https://youtu.be/DRv1VJzan00?t=5) · [Cabin entry](https://youtu.be/DRv1VJzan00?t=70) |
| Dino Crisis and Dino Crisis 2 | `REFERENCE_ONLY` | A DC1 corridor still shows repeating rectangular service crossings and mullions above a solid waist-height wall. A DC2 control room still shows perimeter consoles and service bands around open operator floor. No absolute dimensions inferred from perspective views. Use continuous steel around the bore and keep operator circulation open between the existing work clusters. [DC1 corridor](https://shared.steamstatic.com/store_item_assets/steam/apps/4249130/62741f1a73bf27a5eb75467feeeae64e3aa8a681/ss_62741f1a73bf27a5eb75467feeeae64e3aa8a681.1920x1080.jpg) · [DC2 control room](https://shared.fastly.steamstatic.com/store_item_assets/steam/apps/4249140/d64e1966e28518c867f7ab24985c067ece7f858c/ss_d64e1966e28518c867f7ab24985c067ece7f858c.jpg) |
| Resident Evil 2 Remake | `REFERENCE_ONLY` | The producer describes darkness and wetness as central visual motifs. B-03 already uses a warm records pool, cooler telemetry, a local wet patch and readable fixtures. Use the existing paint response to make the metal reveal read continuously under both pools. [Capcom interview](https://www.capcom.co.jp/ir/english/interview/2018/vol02.html) |
| Stefano Cagnani's DC2 fan game | `REFERENCE_ONLY` build; separable original sources `PERMISSION_PENDING` | The creator offers a Windows game. Standalone kit, pipeline and rights remain unverified. [Creator page](https://stefano-cagnani-3.itch.io/dinocrisis2) |
| The Lost Wild, Paleophage, Dino Breach, Alien: Isolation | `REFERENCE_ONLY`, deferred | Atmosphere, sensory pursuit, route pacing and TPS silhouette references for later design work. Preserve the current encounter and camera contracts in B-03. [The Lost Wild](https://new.annapurnainteractive.com/en/games/the-lost-wild) · [Paleophage](https://www.paleophage.com/) · [Dino Breach](https://www.digitalyarts.com/time-breaking-dino-breach/) |
| Beehave and LimboAI | Deferred for this slice | Beehave is MIT. LimboAI's published compatibility table lists 1.6.x for Godot 4.5 as a GDExtension. ARCA already has working predator states and navigation. [Beehave](https://github.com/bitbrain/beehave) · [LimboAI](https://github.com/limbonaut/limboai) |
| Quaternius environment and dinosaur packs, Gobkit | Candidate packs deferred | Creator pages declare CC0. Individual file contents and clips were outside this audit. The existing S2-13 kit covers the pilot. [Quaternius modules](https://quaternius.com/packs/ultimatemodularscifi.html) · [Nature](https://quaternius.com/packs/ultimatenature.html) · [Dinosaurs](https://quaternius.itch.io/animated-lowpoly-dinosaurs) · [Gobkit](https://gobkit.itch.io/gobkit-free-dinosaur-pack) |
| dino2-unpacker, Dino Crisis Unity | Research only, deferred | The GPL-3.0 unpacker explicitly excludes enemy `E*.DAT`. The Unity project is outside the integration stack and its licensing was not verified for this task. [Unpacker](https://github.com/krzysztof6563/dino2-unpacker) · [Unity project](https://github.com/stefanvranjes/dino-crisis) |

The pinned RaptorScope README expects a DC1 PC `.DAT` containing an RDT entry for room viewing. It documents Win32 builds with MinGW, Code::Blocks or MSVC and OpenGL 1.1+. It lists OBJ and SMD for geometry and BMP for textures. This audit tested the source's suitability as a reference, with no game archive, Windows toolchain, install or port. [Pinned README](https://github.com/coreynguyen/RaptorScope/blob/45ed5c44fdfbd7a416d2df85a1c39cdc0246b047/README.md)

Keep the contact drafts with the supplied packet. Before any proposed asset use from RAW, Suneater101 or Stefano Cagnani, obtain a separate author response identifying the independently authored files, source format, dependencies, underlying rights, permitted uses and credits. No author contact or third-party build execution occurred.

### WP2 — B-03 measured architecture and art delta

ARCA uses one metre per world unit. The office floor slab is 13.00 × 10.50 m. The clear rectangular shell inside the finish is about 12 × 9.5 m before furniture. Regina's standing collision capsule measured 2.00 m tall with a 0.50 m radius and unit scale in the live mission. The opening sits at local `(0, 0, 0)` attachment, with +Z into B-03. From B-02 security follow the west recess into a central aisle. The records desk and station log are left in office-local coordinates, telemetry and the glass division right. Follow the aisle around the glass to the keycard, then return through the same opening and continue to B-04. The checkpoint is near the rear records side and the medkit near the entry.

| View | Observed in ARCA | Kit and pilot decision |
| --- | --- | --- |
| Architecture and entry | Shared 2.00 m station wall bay family, 0.10 m skirting, 0.10–1.10 m wash band and 0.60 m ceiling grid. B-01 and B-04 room soffits are 2.65 m. B-02 is 2.50 m except its raised bay. B-03 at 2.65 m has a visual plenum pocket over a continuous collider. Each shared head spans 0.667 m across the wall depth after scaling. At opposite centres 0.25 m from the join they overlap in the middle. | KEEP bays, frames, cove, clearances and colliders. ADAPT the existing blue liner along the entry axis at local Z = 0 to face both frames. |
| Materials and shoulder aim | Existing enamel, resin and worktop maps use the S2-13 2K / 2 m convention. The base kit's blue is `#304653` with 0.62 roughness. The two light pools and floor response already distinguish work areas. | KEEP the materials and fixture rig. The liner uses the same production blue. No new texture, material, light, shadow pass or global grade. |
| Furnishings and card approach | Existing bevelled desks, records shelf, rack, chair and cabinet, with localized wear and practical lights. Glass and interactions establish a clear central entry and east-side card approach. | KEEP all work clusters, collision and sightlines. CREATE no furniture or props. |

Camera checks cover entry, records, close card aim, plenum, reverse and the walk through the bore. Normalized measurements can be compared later using the opening width as the denominator. In ARCA the bore head is 0.80 opening widths high, with a 0.88-width room soffit. These are ARCA ratios. No source game geometry was measured.

### WP3 — Pilot and asset manifest

The B-03 builder gives `Shell/OfficeFinishes/HeadLiner` a continuous 3.00 × 0.008 × 1.18 m steel facing centred on the attach plane. It extends 6.7 mm past either original head and reaches approximately 2 mm into the visual jambs. The underside is at 2.398 m. The collider is still 2.40 m high and 3.00 m wide. This geometric cover uses the existing visual instance, preserving its material and eliminating the need for any added draw pass.

| ID | Origin | License and disposition | Target |
| --- | --- | --- | --- |
| `b03_head_liner` | Existing ARCA box mesh, dimensions and placement authored in `build_areas.gd`. Reuses ARCA station `industrial_blue.tres`. | MIT, `ASSET_APPROVED`. Covered by the existing station credits. | `arca/areas/control_office.tscn` |
| Existing B-03 furnishings and finish | ARCA Blender exports and S2-13 ambientCG / Poly Haven maps. | Existing MIT / CC0 records. | [Attributions](../../ATTRIBUTIONS.md) |

The scene was rebuilt through `godot --headless --path . -s res://arca/tools/build_areas.gd -- control_office`. Its diff against the initial scene is the liner mesh size and transform only. To roll back EXT-01, restore the two dimensions/placement lines and comment from the [initial builder](../../.artifacts/ext-01/build_areas.gd) and regenerate B-03 with the same command. Leave the earlier S2-12/S2-13 working-tree changes in place.

### WP6 — Verification method

Use Godot 4.5.1 Standard (`f62fdbde1`) and the existing Linux release template. Baseline and candidate are ignored snapshots of the actual checkout. Export each through the same temporary all-resource Linux preset. The benchmark uses the MSI Katana's RTX 3050 Laptop GPU, NVIDIA 580.159.03, AC and System76 Performance. Capture at native 1920 × 1080, scale 1.0, X11 and Compatibility. Run the release samples serially. Both begin with a new process, which reports its first route separately. The three following routes reopen the title in the same process. Cap and VSync are disabled for that block. A fresh process runs the paced comparison with cap 60 and VSync.

```bash
bash scripts/check.sh
# From each exported Linux release, use the same reviewed harness.
__NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia \
  ./ARCA.x86_64 --rendering-method gl_compatibility --display-driver x11 \
  --fullscreen --screen 0 --resolution 1920x1080 --audio-driver Dummy \
  -s res://arca/tools/review_station_lighting.gd -- /absolute/output/dir route 4
# Repeat with "paced" in place of "route 4".
```

The route samples `frame_post_draw` intervals. T3 includes office entry, the card and the return to the far gate. Freight includes a repeatable three-second pursuit. Use nearest-rank percentiles from the raw CSVs, including T0-spawn and T4-freight-setup in the worst-stage calculation. Interpret the first route separately. The counters measure engine frame delivery. Panel cadence, tearing and subjective presentation need human review.

The first candidate release captures ran successfully but desktop mouse events perturbed several camera poses. The paired office entry, worktop and overview comparisons must use the subsequent fixed-pose fixture. Its ignored script disables only mouse event handling for the camera, keeping scripted movement and aim active. It uses the same pose settings and rendered office snapshots, adds a reverse view and crosses the bore in both directions while aiming. The main project input is unaffected. [Bore fixture](../../.artifacts/ext-01/review-bore.gd) · [Runner](../../.artifacts/ext-01/run-bore.sh)

### Release measurements

Both four-run blocks returned 141/0 at 144.04 Hz. Each row is approximately 70 seconds. All times are milliseconds. Both builds used the same release template binary, and the export size changed from 104,929,024 to 104,928,992 bytes.

| Build / run | FPS mean | Route p50 | p95 | p99 | Max | Worst stage p99 | B-03 p99 | B-03 max |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Baseline / first | 435.5 | 1.97 | 4.38 | 6.14 | 98.49 | 18.16 | 5.42 | 10.86 |
| Baseline / warm 1 | 414.4 | 2.04 | 4.92 | 6.38 | 83.41 | 8.65 | 7.12 | 13.24 |
| Baseline / warm 2 | 403.5 | 2.08 | 5.25 | 6.72 | 116.67 | 9.52 | 6.69 | 9.36 |
| Baseline / warm 3 | 399.7 | 2.10 | 5.39 | 6.81 | 84.71 | 9.20 | 6.75 | 11.64 |
| Pilot / first | 426.7 | 2.01 | 4.39 | 5.62 | 689.80 | 81.17 | 5.80 | 9.15 |
| Pilot / warm 1 | 406.0 | 2.08 | 5.11 | 6.73 | 76.11 | 8.17 | 6.90 | 11.59 |
| Pilot / warm 2 | 387.6 | 2.16 | 5.54 | 7.21 | 70.74 | 10.61 | 7.00 | 11.69 |
| Pilot / warm 3 | 388.3 | 2.15 | 5.60 | 7.05 | 85.98 | 10.10 | 6.73 | 12.35 |

The pilot met the S2-13 warm budgets of 16.67 ms for every stage p99, 12 ms for B-03 p99 and 33 ms for the longest B-03 interval. Warm B-03 p99 ranged from 6.73 to 7.00 ms versus 6.69 to 7.12 ms at baseline. The pilot's highest whole-route warm p99 rose 0.40 ms. Its worst warm stage was the maintenance/security threshold. The builds ran in sequence and the GPU remained under sustained load. These samples support the warm budget and leave small whole-route differences within the limits of this A/B setup. [Baseline CSVs](../../.artifacts/ext-01/baseline-route/) · [Pilot CSVs](../../.artifacts/ext-01/candidate-route/) · [Analysis script](../../.artifacts/ext-01/timing.py)

The first pilot run had two intervals over the 16.67 ms budget, 689.80 ms in maintenance and 81.17 ms at spawn. The first baseline maximum was 98.49 ms in maintenance. The same isolated maintenance stage also contains the largest warm intervals in both builds. The sampler does not attribute the cause. Capture and export preceded the first route, so a first process run does not imply an empty driver cache.

The baseline and pilot paced passes both completed 36/0. The first pilot paced attempt exited early in maintenance and yielded no CSV. The single retry reached the lift at 60.0 FPS mean, with route p50/p95/p99 of 16.66/17.70/19.06 ms and a 108.14 ms maximum. B-03 p99 was 18.72 ms with a 20.19 ms maximum under the cap. The baseline ran at 59.8 FPS mean and 19.27 ms route p99. The compositor reported 59.96 Hz for the pilot retry and 144.04 Hz for the baseline. These runs verify paced route completion. The display difference leaves a matched presentation-cadence comparison pending. [Baseline paced run](../../.artifacts/ext-01/baseline-paced.log) · [Interrupted attempt](../../.artifacts/ext-01/candidate-paced.log) · [Completed retry](../../.artifacts/ext-01/candidate-paced-retry.log)

### Consolidated evidence

The final `bash scripts/check.sh` completed with **3,235 checks and zero failures**, including 1,821 area checks, 110 route checks, 24 physical-combat checks and 80 Pack Training checks. The existing suites cover the doorway, overlap and clearance, travel under the real controller, pursuit and combat, keycard range and line of sight, restart and checkpoint. The 141-check rendered route launches through New Game, reaches B-03 and exits the lift after a freight pursuit sample. [Final gate](../../.artifacts/ext-01/candidate-check.log) · [Rendered route](../../.artifacts/ext-01/candidate-route.log)

Independent QA executed the fixed-pose fixture with exit 0 and **18/0 per snapshot**, including aimed travel in both directions and four pitch clearance checks. Entry, worktop, return and adjacent camera poses match. The aimed keycard and plenum eye offsets differ by at most about 0.52 mm with equal angles and FOV. The return comparison shows the broken bright strip replaced by continuous blue steel and a single continuous fixture highlight. The closer entry and keycard views retain their sightlines. The entry samples report 670 draw calls and 145,819,618 texture bytes on both builds. Engine-reported video allocation rose from 168,925,612 to 171,055,804 bytes in those snapshots. The sample does not isolate that allocation difference. The scripted crossing emits the same camera-interpolation warning in both snapshots. [Contact sheet](../../.artifacts/ext-01/b03-comparison.jpg) · [Baseline fixture log](../../.artifacts/ext-01/baseline-bore.log) · [Pilot fixture log](../../.artifacts/ext-01/candidate-bore.log)

| Gate | Result and evidence |
| --- | --- |
| G0 Scope | PASS. The builder diff changes the liner and the generated scene diff changes two properties. No gameplay or global resource edits in this pilot. |
| G1 Import | PASS. Both snapshot imports and exports completed. The same two glTF specular/glossiness conversion warnings occurred on each snapshot. |
| G2 Tests | PASS. Final full gate 3,235/0. Checked independently from the logs. |
| G3 Route | PASS. Existing automated suites plus four real release traversals and the completed paced run. |
| G4 Camera | PASS for the scripted coverage. Source A/B crossings and four aim pitch/LOS checks pass, including the return. Human continuous control remains open. |
| G5 Art | PASS for the B-03 threshold comparison. Matched return shots show continuous steel, and the adjacent sector views retain the established finishes. Human F5 acceptance remains open. |
| G6 Performance | PASS for the release route and warm budgets on the RTX 3050 Laptop. First-process outlier cause and matching internal-panel cadence remain unverified. |
| G7 Provenance | PASS for the pilot delta. The original station material and mesh are covered by the existing MIT record. Existing unrelated character provenance is documented in [Attributions](../../ATTRIBUTIONS.md). |

**Decision: keep the pilot in review. NO-GO for rollout** until human F5 acceptance and internal-panel presentation review. WP4 and WP5 remain future design work.

### Verification workflow update

The owner requested a shorter iteration cycle during this task. The cadence now lives in [AGENTS.md](../../AGENTS.md) and [Validation](../VALIDATION.md#verification-workflow). The local skills, day-to-day workflow and integration guides follow the same policy. The final B-03 runtime was already checked before these prose edits. The final gate, release builds and valid uncapped runs were reused. Independent QA checked those logs and ran the missing fixed-pose comparison. Only the interrupted paced result needed another run.

### Human F5 acceptance

Start New Game, restore power in B-01 and turn down the B-02 security recess into B-03. Look up at the entry head, then turn back toward the recess while close to each jamb. Cross in and out while holding aim and pan up and down. Check that the blue head reads as one continuous surface. Read and close the records log, follow the open lane alongside the glass, collect the card, use the checkpoint and return through the bore to the far lift gate. Continue into the cabin. Use F3 and watch presentation during the return and freight chase on the internal display. Keep the dry service wall, task-light falloff and card readability in view during the art review.
