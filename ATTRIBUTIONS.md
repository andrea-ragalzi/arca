# Credits and licenses

## Official TPS foundation

**Godot Third Person Shooter Demo**, Godot Engine contributors.
Source: <https://github.com/godotengine/tps-demo/tree/4.5-90f2e38>.
The original code is MIT; its complete notice is preserved in `LICENSE.md`.

Models, textures, animations, effects and audio distributed upstream:
Copyright (c) 2018 Juan Linietsky, Fernando Miguel Calabró.
Creative Commons Attribution 3.0: <https://creativecommons.org/licenses/by/3.0/>.
The upstream notice credits original Substance Painter materials provided by GameTextures.com.

Upstream music is credited to Christian Fernando Perucchi under CC-BY 3.0. This compact project does not include the demonstration level's music file.

ARCA adaptations include the room and HUD, health component, offline integration, collision/laser/restart fixes, and renaming an unused player GLB animation clip. The player's remaining geometry, rig and animations are preserved. ARCA code and new scenes are MIT under `LICENSE_ARCA.md`; derived assets retain the attribution above.

## Gameplay predator

**"PBR Velociraptor (Animated)"** by **Ferocious Industries**.
Source: <https://skfb.ly/oHoUE> / <https://sketchfab.com/3d-models/pbr-velociraptor-animated-8f1744af7b0847a2aabe3df90be802f0>.
Author: <https://sketchfab.com/ferociousindustries.matthias>.
Licensed under **Creative Commons Attribution 4.0 International (CC BY 4.0)**: <http://creativecommons.org/licenses/by/4.0/>.
The original download notice is preserved in `arca/assets/raptor/ferocious/source/license.txt`.

The official user-supplied Sketchfab glTF, binary, textures, rig and source clips are unchanged. Godot converts its specular/glossiness materials for Compatibility rendering. ARCA's separate derived gameplay library selects eight real source clips (adding `Hurt_01` and `Roar_03` for the hit reaction and alert roar), retimes presentation, trims the bite's initial preparation and the two reaction windows and anchors root translation to preserve the existing physics/combat contract; see `arca/assets/raptor/ferocious/README.md`. The derived animation resource retains CC BY 4.0; it is not MIT-only because its baker is code.

## Retained Quaternius predator reference

Velociraptor by **Quaternius**, Dinosaur Animated Pack (December 2018).
CC0 1.0 Universal; the original license is in `arca/assets/raptor/LICENSE_QUATERNIUS.txt`.

Author source: <https://quaternius.itch.io/animated-lowpoly-dinosaurs>
Pack page: <https://quaternius.com/packs/animateddinosaurs.html>

The FBX was converted to GLB using Godot 4.5.1. ARCA adjusts scene scale and adds AI, collision and navigation; original clips and materials are preserved.

## Regina inspection asset

**"DinoCrisisCustom - Regina"** by **Otherspectre**.
Source: <https://skfb.ly/pCKMp>.
Licensed under **Creative Commons Attribution 4.0 International (CC BY 4.0)**: <http://creativecommons.org/licenses/by/4.0/>.

The supplied `arca/assets/characters/regina/regina.glb` retains its embedded creator/license metadata and is unchanged. Godot 4.5.1 extracts its embedded textures for import; the separate `arca/character_test.tscn` applies a 180-degree yaw and -0.0112332 m vertical offset to its instance, with no scale, geometry, rig or material edits. No local FBX conversion is claimed. See `docs/REGINA.md` for the imported inventory and limitations. This fan-character credit does not establish rights to underlying third-party characters/IP or verify whether the model was independently created; provenance beyond the supplied credit and metadata remains unverified.

## Regina locomotion experiment

**Universal Animation Library — Standard** by **Quaternius**, **CC0 1.0 Universal**.
Author/pack: <https://quaternius.com/packs/universalanimationlibrary.html>.
Original distribution: <https://quaternius.itch.io/universal-animation-library>.
License: <https://creativecommons.org/publicdomain/zero/1.0/>; full notice retained in `arca/assets/characters/regina/source/LICENSE_CC0.txt`.

Obtained from the free Standard glTF mirror at <https://github.com/J-Ponzo/gltf-universal-animation-library/tree/e24c23cf2a1323488a3faa226ea7ea21f644b73e>. `source/ual_locomotion.glb` retains only `Idle_Loop`, `Walk_Loop`, `Jog_Fwd_Loop` and their donor rig/mannequin, with unused data removed and files repacked. The mannequin is used only for offline generation, not displayed by ARCA. Pinned input/subset hashes and reproducible extraction are in `source/README.md` alongside the asset.

ARCA's derived `locomotion.tres` maps those clips onto the Regina reference rig, preserves its lengths/skin, closes small loop endpoint differences, calibrates constant foot-height offsets and -Z travel, and retimes the jog to 70% playback for the run. Source animation/mannequin data is CC0; the Regina rig/reference transforms retain the Otherspectre **CC BY 4.0** attribution and provenance limits above. The derived `locomotion.tres` asset is not covered by the MIT code license merely because the baker is code. The earlier TPS trial was not used for that isolated three-clip library.

## Regina gameplay animation bake

`arca/assets/characters/regina/gameplay.tres` is generated offline by `arca/assets/characters/regina/bake_gameplay.gd`. Its retargeted TPS poses derive from the already credited Godot Third Person Shooter Demo's CC BY 3.0 `player/model/player.glb`, including combat idle, armed run, directional strafe, jump/fall/landing and aim-center source clips. The baker documents the source mapping and emits derived animation data; the robot donor model is not instantiated at runtime. Gameplay-only modifications include root/pelvis travel separation, preserved gait loops, constant sole-height alignment and short-hop phase retiming. Original donor clips, Regina rig/skin and the separate locomotion proof remain unchanged. The library also includes Regina locomotion poses derived from the credited Quaternius CC0 Universal Animation Library source above. The Regina reference rig retains its separate CC BY 4.0 attribution. This combined derived animation library carries those underlying source attributions and is not made MIT-only by the baker's code license.

## AI development tooling

**hybridindie/godot-mcp** by John Doh / John D Studios, MIT.
Source: <https://github.com/hybridindie/godot-mcp/tree/ba5026d2a34073e8e4b68874cb8b03b691f04636>.
`addons/godot_mcp/` is the unchanged upstream addon at that pinned revision, with its original notice in `addons/godot_mcp/LICENSE`. The matching Python server is installed outside ARCA; see `docs/AI_ENVIRONMENT.md` for the Godot 4.5.1 compatibility decision.

Selected Godot architecture, animation and debugging skill topics adapted from **vl4dt/godot-skills**, copyright (c) 2026 RoboCat, MIT.
Source: <https://github.com/vl4dt/godot-skills/tree/1ae280d35f2cc3931d4d8eb63f4bac82d6acf4a0>.
The focused `.agents/skills/godot-3d-patterns`, `godot-animation-audit` and `godot-debug-regression` adaptations exclude incompatible/incorrect examples and preserve the full upstream notice in `.agents/skills/LICENSE_GODOT_SKILLS.txt`. The upstream package and its overlapping MCP bridge are not installed.

## Regina gameplay hand grip

`source/ual_pistol_grip.glb` is a separate, unchanged-pose subset of the same pinned **Quaternius Universal Animation Library — Standard (CC0)** source: `Pistol_Aim_Neutral`, `Pistol_Aim_Up`, `Pistol_Aim_Down` and their offline donor rig/mannequin. The existing CC0 notice remains in `source/LICENSE_CC0.txt`; hashes/extraction commands are in `source/README.md`. No additional asset service, paid pack or new license was introduced.

`arca/assets/characters/regina/bake_grip.gd` produces `grip.tres`: anatomical/rest-aware right-finger rotations from the neutral pistol pose and a separate additive wrist correction in Regina's reference frame. These are gameplay derivatives, not edits to original clips, rig rests or skin weights. Source animation is CC0; Regina reference transforms retain the Otherspectre **CC BY 4.0** attribution and provenance limits. The calibrated socket/weapon reference scene is original ARCA work and reuses the unchanged primitive handgun geometry.

The gameplay bake maps Quaternius up/down relative to neutral into constant additive right-arm and neck/head rotations. The CC0 source animation and the CC BY 4.0 target-rig attribution apply to these two derivative clips.

## ARCA additions

Fuse, panel, door, divider geometry, the Regina prototype handgun's simple box meshes, mission and ambush logic, documentation and project workflow files are ARCA additions under MIT, as stated in `LICENSE_ARCA.md`. The handgun is original placeholder geometry, not extracted from the TPS robot or represented as final weapon art.
The gameplay prop scenes in `arca/assets/props/` are original ARCA MIT assets that reuse the recorded modular kit materials.

The two short sounds `arca/audio/pickup.wav` and `arca/audio/power.wav` are original synthesized sounds distributed under the same MIT license; they are not extracted from games or third-party sound packs.

The playable mission retains its credited TPS foundation and uses the Ferocious Industries predator above. The Quaternius dinosaur source remains available as a retained reference, not a second gameplay enemy. The separate inspection scene includes the Regina fan model credited above; its underlying provenance has not been independently verified. Neither that model's stated CC license nor ARCA's broader fan-story concept grants rights to Capcom's names or characters.

## Regina gameplay lateral steps

`arca/assets/characters/regina/source/ual2_strafe.glb` contains `Walk_L_Loop` and `Walk_R_Loop` from Quaternius **Universal Animation Library 2** under **CC0 1.0**, with the original notice in `LICENSE_UAL2.txt`. The gameplay library retargets pelvis, spine and leg tracks onto the credited Regina target. The source subset retains the mannequin and original key values. Source pin and extraction steps are in the accompanying source README.

## Regina death and chest hit reactions

`arca/assets/characters/regina/source/ual_reactions.glb` retains `Death01` and `Hit_Chest` from the pinned Quaternius **Universal Animation Library — Standard (CC0 1.0)** glTF credited above. The subset retains the offline donor rig and mannequin and the original key values. Its SHA-256 is `9bf16e262643112b9b7cdd4f722ce3ba032eaec561b5d84ad2c63d4a0463eedb`. The original notice is preserved in `source/LICENSE_CC0.txt`. The separate `reactions.tres` derives from those clips and the credited Otherspectre **CC BY 4.0** Regina reference rig. Extraction and bake commands are in the source README.

## ARCA modular environment kit

The meshes, generated metal grain, materials and demonstration scene in `arca/assets/environment/kit/` are original ARCA assets generated by `arca/tools/assets/build_environment_kit.gd`. They are distributed under the ARCA MIT license in `LICENSE_ARCA.md`. The kit uses Godot's built-in font for preview stencils.

## Sprint audio cues

The following processed ARCA cues use CC0 1.0 Freesound recordings. The SHA-256 identifies the downloaded public HQ preview used as input. Freesound serves the uploader's original file through its signed-in download flow. All cues below live under `arca/audio/`.

| Files | Recording, author and license | Public input and SHA-256 |
| --- | --- | --- |
| `raptor/roar_01.wav`, `raptor/roar_02.wav`, `raptor/hurt_01.wav`, `raptor/hurt_02.wav`, `raptor/death_01.wav`, `raptor/breath_01.wav` | [Velociraptor_Growls.aif](https://freesound.org/people/crcavol/sounds/154637/) by crcavol, CC0 | [HQ preview](https://cdn.freesound.org/previews/154/154637_2592500-hq.mp3), `7a587c165006ba67daf5c01b1416d961d0917111be057992080e8453f66a7861` |
| `raptor/bite_01.wav` | [Bite 1.wav](https://freesound.org/people/HenKonen/sounds/682094/) by HenKonen, CC0 | [HQ preview](https://cdn.freesound.org/previews/682/682094_10938187-hq.mp3), `6372431696ee96aaeb54ddc8bbf52508c459cdb4dd7e8027a42fe07c280046b2` |
| `raptor/footstep_01.wav`, `raptor/footstep_02.wav`, `raptor/footstep_03.wav` | [Footsteps Concrete](https://freesound.org/people/LewisEmmott5/sounds/732571/) by LewisEmmott5, CC0 | [HQ preview](https://cdn.freesound.org/previews/732/732571_15889796-hq.mp3), `bec4d7b298d127de8b233fd3b36b152c08653c4bd56a5e5b00ff1292d54610df` |
| `env/ambience_01.wav` | [Industrial Machine Drone](https://freesound.org/people/kkenny101/sounds/854269/) by kkenny101, CC0. Its source is [Big Sine Squeeze](https://freesound.org/people/CAT-FOX_ALEX/sounds/854158/) by CAT-FOX_ALEX, CC0. | [HQ preview](https://cdn.freesound.org/previews/854/854269_17997500-hq.mp3), `234bb2bd49be6955a6b572a91acd52ac7d109565ccffc25343dcdbffaf43c08b` |

`env/alarm_01.wav`, `door/servo_open_01.wav`, `door/locked_deny_01.wav`, `ui/keycard_accept_01.wav` and `ui/note_open_01.wav` are ARCA original MIT audio generated by `arca/tools/assets/prepare_audio.py`.

The menu background `arca/ui/title_corridor.png` is an original ARCA render of the corridor and its modular environment kit, under the ARCA MIT license.

The maintenance machinery, signage, floor tracks and stains, office records and damaged freight fixtures produced by `arca/tools/build_areas.gd` are original ARCA MIT additions and reuse the credited ARCA modular kit.

The ARCA forelimb-strike prototype derives its Rush animation from Ferocious Industries' existing CC BY 4.0 Tackle clip, using the first 0.85 seconds retimed to 0.74 seconds with root travel held. The existing Leap_01 binding is reused for physics-driven jumps and pounces. Raptor shutter impacts reuse the credited sprint recordings with controlled pitch and gain changes.

## Pack Training and field outfit

`raptor/call_01.wav`, `raptor/call_02.wav`, `raptor/reply_01.wav`, `raptor/reply_02.wav` and `raptor/threat_01.wav` mix original ARCA synthesis with a pitch-shifted and filtered contribution from [Crow 1](https://freesound.org/people/MBPL/sounds/668802/) by MBPL, published under CC0 1.0. The source input is the [public HQ preview](https://cdn.freesound.org/previews/668/668802_14585550-hq.mp3), SHA-256 `2199bda1eaddb357371160265885008c5aebc5847e321657fecbe6c7ee62ad72`. Run `python3 arca/tools/assets/synthesize_pack_calls.py /path/to/crow-preview.mp3` with FFmpeg installed to regenerate all five cues. ARCA's original synthesis and processing code are MIT under `LICENSE_ARCA.md`.

Regina's field outfit uses the owner-supplied Proposal 3 reference and the previously credited Regina rig and skinned meshes. The gameplay suit recolor, fitted gear geometry and unit marking are original ARCA work under MIT.

## Pack communication repertoire

The sixteen `arca/audio/raptor/language/raptor_*.wav` files are the user-supplied ARCA Raptor Language cue set, copied as PCM without audio edits. The cue set's source notes credit the recordings below and describe excerpts that were cut, filtered, transposed, time-stretched and layered. Source permissions apply to the recordings independently of ARCA's code license.

- Common raven recordings by the US National Park Service. [Grand Teton](https://commons.wikimedia.org/wiki/File:Common_Raven_Grand_Teton_National_Park.ogg) and [Yellowstone / David Restivo](https://commons.wikimedia.org/wiki/File:Yellowstone_sound_library_-_Common_Raven_-_001.mp3) are marked public domain in the United States.
- American alligator recordings by the US Fish and Wildlife Service. The [hiss](https://commons.wikimedia.org/wiki/File:Alligatorhiss.ogg) and [bellow](https://commons.wikimedia.org/wiki/File:Alligatorbellow1.ogg) are marked public domain in the United States.
- [Barn owl](https://commons.wikimedia.org/wiki/File:Barn_Owl_(Tyto_alba)_(W_TYTO_ALBA_R1_C16).ogg), recorded by Victor C. Lewis, 2 August 1988, British Library, W1CDR0001419 BD20, licensed [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

## Regina effort and contact audio

`arca/audio/regina/effort.wav`, `hit.wav` and `fall.wav` are original, temporary synthesized performances. They use no speaker recordings, impersonation or external samples. The generator `arca/tools/assets/synthesize_regina_effort.py` and the rendered cues are ARCA MIT additions. Regina's boot step, jump, landing and weapon effects reuse the upstream TPS recordings already credited above.

The Regina impact sounds `impact_metal.wav`, `impact_wall.wav` and `impact_raptor.wav` are original synthesized ARCA cues under MIT. They are regenerated by `arca/tools/assets/synthesize_regina_effort.py`. The handgun uses original procedural flash, tracer and impact particles. Its positional gunshot still uses the credited upstream TPS recording.

## ARCA station interior kit and loops

The `ceiling_bay`, `bulkhead_trim`, `strip_luminaire`, and `instrument_display` modules, mineral liner material, telemetry shader, signage, and fitted area dressing are original ARCA assets under `LICENSE_ARCA.md` (MIT). They reuse the station kit and Godot's built-in font credited above.

`arca/audio/env/equipment_hum.wav` and `condensate.wav` are original synthesized mono loops under the same ARCA MIT license, generated by `arca/tools/assets/synthesize_interior_audio.py`.

The station finish family under `arca/assets/environment/station/` (wall bay, opening, corner, corner joint and ceiling luminaire scenes, palette materials, neutral grain and resin noise textures, and `ceiling_panel_grid.png`) is original ARCA work under `LICENSE_ARCA.md` (MIT). The panel tile is painted by `arca/tools/assets/build_station_textures.gd`. No external asset packs were imported; the reference galleries and kits named in the brief were used only as visual references.

The station threshold tread, unlit luminaire variant and wet resin shader are original ARCA assets under `LICENSE_ARCA.md` (MIT). The wet film uses the existing ARCA neutral grain texture.

### B-03 control office materials and furniture

| Asset | Author / source | License | Downloaded |
| --- | --- | --- | --- |
| Concrete 034, colour, OpenGL normal and roughness from the 2K JPG package | Lennart Demes / [ambientCG](https://ambientcg.com/view?id=Concrete034) | CC0 1.0 | 2026-11-25 |
| Painted Plaster Wall, diffuse, OpenGL normal and AO/roughness/metal from the 2K JPG set | Amal Kumar / [Poly Haven](https://polyhaven.com/a/painted_plaster_wall) | CC0 1.0 | 2026-11-25 |
| Operations desk, operator chair, telemetry rack, filing cabinet and records shelf | ARCA, generated with `tools/blender/build_office.py` | MIT | Created in ARCA |

The CC0 legal text accompanies the maps in `arca/assets/environment/office/`. The ambientCG ZIP and unused maps are local build artifacts.

### Shared B-02 and B-03 interior kit

The service portal, duct bridge, wall cassette, air intake and service console in `arca/assets/environment/station/interior/` are original ARCA models under `LICENSE_ARCA.md` (MIT), generated by `tools/blender/build_station_interior.py`. The corridor also reuses the already credited CC0 Concrete 034 and Painted Plaster Wall maps from the control office.

### Station systems family

The habitat supervision rack, badge terminal, transfer pump, freight portal, status panel, service island, service bench, checkpoint counter, pallet rack, pallet jack and feed container in `arca/assets/environment/station/systems/` are original ARCA models under `LICENSE_ARCA.md` (MIT), generated by `tools/blender/build_station_systems.py`. They use flat Blender finishes and no textures. The Dino Crisis 2, Dino Crisis and Resident Evil 2 (2019) footage listed in `docs/tasks/S2-14.md` was studied for function and composition only; no geometry, texture or image from those games was imported.

## Troodon station audio

The EX-07 pack under `arca/audio/troodon/` uses credited local ARCA recordings
and synthesis. The Freesound CDN declined new preview downloads in this pass.
Regenerate the 48 kHz mono PCM and randomizer resources with
`python3 -I arca/tools/assets/prepare_troodon_audio.py` and FFmpeg. Godot import
settings are stored alongside the generated clips. New processing code and
original synthesis are covered by `LICENSE_ARCA.md` (MIT). Recording derivatives
retain the source attributions listed below.

| EX-07 cues | Input provenance |
| --- | --- |
| Duct flex, claw scrape and grille rattle | Original ARCA Regina metal and wall impact synthesis (MIT), remixed with filtering, pitch shifts and delayed layers |
| Duct crawl | LewisEmmott5's [Footsteps Concrete](https://freesound.org/people/LewisEmmott5/sounds/732571/) (CC0 1.0), via the three sprint footstep cuts credited above, layered with ARCA impact synthesis |
| Close breath | crcavol's [Velociraptor_Growls.aif](https://freesound.org/people/crcavol/sounds/154637/) (CC0 1.0), via the sprint breath cue credited above |
| Distant call | MBPL's [Crow 1](https://freesound.org/people/MBPL/sounds/668802/) (CC0 1.0) and original ARCA synthesis, via the existing pack calls credited above |
| Electrical hum and drips | Original ARCA interior loops (MIT), retimed and filtered. The hum wraps through a crossfade and the drips are extracted as separate one-shots. |

The Freesound HQ preview links and source hashes are in the sprint audio and
pack repertoire credits above. Exact SHA-256 inputs to this bake follow.

| Input under `arca/audio/` | SHA-256 |
| --- | --- |
| `regina/impact_metal.wav` | `a2573a80e1bc876924c4541a374064427060e40d28c5e854cf7f17846e570452` |
| `regina/impact_wall.wav` | `30120791db519f0ba425b4b090a1da6ebc8c5f0e7d44427408db61a48c63ebce` |
| `env/condensate.wav` | `a15f2676eb7fa8444f97d1e344491a6f3870906db24e7bb227a8681895fc2ff7` |
| `env/equipment_hum.wav` | `057326d079bc2e5ed3dcc47866f3ab134f880b0ff4fb873a6e3f22416c4703db` |
| `raptor/breath_01.wav` | `61fad296243c955f111358ed645e0d5193d2ae7d3809834e37b70a0877e9faef` |
| `raptor/call_01.wav` | `c9c3b437391f1f18ee4a6c25f6b335269036d264ecbc9f27ae5cb02de7303ba9` |
| `raptor/call_02.wav` | `d397a421b09faebd9fdf63807c667536dfb01edc015003aa53529be48ea895b0` |
| `raptor/footstep_01.wav` | `40cbbfbe0e4c6fafe80c7810c0f5d11e48ae63479dd1997aabf83c986af0d725` |
| `raptor/footstep_02.wav` | `67f41f9c7367855189c36281ec67a1a1bdccca5a59c887673f57791629a44354` |
| `raptor/footstep_03.wav` | `ebab3d238b62939adbd00dde34e8d05a0b2d0b15174a54cf2db2291e8a278cf7` |

## VIS-01 laboratory materials

The laboratory geometry, lighting bake and preview shader are original ARCA work under `LICENSE_ARCA.md` (MIT).

Derived CC0 maps. ARCA resizes textures, packs ORM and merges grating alpha. The hazard stripe is generated by ARCA. [ambientCG license](https://docs.ambientcg.com/license/) · [Poly Haven license](https://polyhaven.com/license/)

| Set | Source | Size |
| --- | --- | --- |
| `lab_floor` | [floor_tiles_06](https://polyhaven.com/a/floor_tiles_06) | 2K |
| `lab_wall_tiles` | [long_white_tiles](https://polyhaven.com/a/long_white_tiles) | 2K |
| `lab_plaster` | [Plaster001](https://ambientcg.com/a/Plaster001) | 1K |
| `panel_blue` | [blue_metal_plate](https://polyhaven.com/a/blue_metal_plate) | 1K |
| `ceiling_concrete` | [concrete_wall_008](https://polyhaven.com/a/concrete_wall_008) | 1K |
| `rust` | [Rust009](https://ambientcg.com/a/Rust009) | 1K |
| `corridor_floor` | [DiamondPlate008A](https://ambientcg.com/a/DiamondPlate008A) | 2K |
| `grating` | [MetalWalkway010](https://ambientcg.com/a/MetalWalkway010) | 1K |
| `corridor_wall` | [dirty_concrete](https://polyhaven.com/a/dirty_concrete) | 1K |
| `leak_streaks` | [Leaking012A](https://ambientcg.com/a/Leaking012A) | 1K |
| `imperfections` | [SurfaceImperfections017](https://ambientcg.com/a/SurfaceImperfections017) | 1K |

## Continuity Station interiors (S2-15)

The station kit reuses three VIS-01 texture sets, copied unchanged from `arca/sandbox/lab/textures/` into `arca/assets/environment/station/textures/` and imported with VRAM compression. They keep the sources and licenses listed under [VIS-01 laboratory materials](#vis-01-laboratory-materials).

| Set | Source | License | Used by |
| --- | --- | --- | --- |
| `panel_blue` | [blue_metal_plate](https://polyhaven.com/a/blue_metal_plate), Poly Haven | CC0 1.0 | `steel_painted`, `industrial_blue`, `ceiling_pan` |
| `rust` | [Rust009](https://ambientcg.com/a/Rust009), ambientCG | CC0 1.0 | `oxidation` |
| `ceiling_concrete` | [concrete_wall_008](https://polyhaven.com/a/concrete_wall_008), Poly Haven | CC0 1.0 | `ceiling_soffit` |

The floor, washable band and upper wall materials now sample the B-03 Concrete 034 and Painted Plaster Wall maps credited under [B-03 control office materials and furniture](#b-03-control-office-materials-and-furniture). The service fittings under `arca/assets/environment/station/fittings/` (cable tray, distribution boards, fire point, guard rail, flatbed cart and gate valve) are original ARCA work generated by `tools/blender/build_station_fittings.py`, under `LICENSE_ARCA.md` (MIT). The station materials, render warm-up and performance overlay are original ARCA work under the same license.

## Continuity Station full build

The models in `arca/assets/environment/station/expansion/` are original ARCA
geometry under [LICENSE_ARCA.md](LICENSE_ARCA.md). The Blender 4.0.2 source
`tools/blender/build_full_station_assets.py` exports metre-scale GLBs with
applied transforms, bevels, weighted normals and a secondary UV set. It uses
authored enamel, textile, gasket and metal materials. The scene reuses the
licensed S2-15 wall, resin, ceiling, sound and fitting resources credited above.

The ward layout uses the support relationships and care-room equipment groupings
in the VA design guide. The sump uses separate suction, discharge, isolation
and collection elements inspired by the DOE sourcebook. Those references
informed the layout. The GLBs contain original geometry and materials.
[VA Inpatient Design Guide](https://www.cfm.va.gov/til/dguide/dginpatientnu.pdf)
[DOE Pumping System Sourcebook](https://www.energy.gov/sites/prod/files/2014/05/f16/pump.pdf)

## Station detail family and wing dressing (S2-CONSOLIDATION)

The 36 models in `arca/assets/environment/station/detail/` are original ARCA
geometry under [LICENSE_ARCA.md](LICENSE_ARCA.md), generated by Blender 4.0.2
from `tools/blender/build_station_detail.py`. They cover the maintenance,
security, logistics and shared service furniture and equipment. The finish
library in `arca/assets/environment/station/finishes/`, the surveillance feed
shader and the generated detail scenes (`arca/areas/detail/`,
`arca/station/wing_detail.tscn`) are original ARCA work under the same license.

The finishes reuse CC0 maps already credited above: `panel_blue` (Poly Haven
blue_metal_plate), `rust` (ambientCG Rust009), the B-03 Painted Plaster Wall
(Poly Haven painted_plaster_wall) and `imperfections` (ambientCG
SurfaceImperfections017). The `imperfections` colour, normal and ORM maps were
copied unchanged from `arca/sandbox/lab/textures/` into
`arca/assets/environment/station/textures/imperfections/`. The positional
ambience reuses the credited `arca/audio/env/equipment_hum.wav`. The layout
follows the station guide (`docs/design/ARCA_Continuity_Station_Map_and_Interior_Guide_EN.pdf`).
No geometry, texture, image or sound from Dino Crisis, Dino Crisis 2 or
Resident Evil 2 (2019) was used, and no reference footage was viewed in this pass.
