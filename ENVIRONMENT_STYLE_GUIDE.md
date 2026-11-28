# ARCA interior style guide

Continuity Station is a scientific and industrial facility. Give each asset a job in habitat care, Third Energy monitoring, transfer operations, staff shelter or evacuation. Build original station equipment and markings around those functions.

## Architecture

Maintenance, security, the control office and the lift hall read as adjoining departments of one research station. They share the wall family, resin floor and luminaire. Soffit construction, furnishings, light and local wear follow each room’s function. Measure every height from the local finished floor.

| Element | Convention |
| --- | --- |
| Scale | One Godot unit is one metre. Model access panels, drawers and work surfaces for a standing operator. |
| Walls | Steel skirting 0.00-0.10 m, washable grey-green band 0.10-1.10 m and clinical white above, in 2.00 m bays with a 0.18 m nominal module. Fit the two end bays to the existing footprint. The module scales to the shell thickness; world triplanar finishes keep their texture density. |
| Clear height | Rooms 2.65 m. Security corridor 2.50 m, with services beside the passage. Keep the lowest point of fittings over the main path at 2.30 m or higher. |
| Raised bays | 3.10 m over the corridor crate leap and the maintenance diagnostic table. Close each change of height with a white soffit step and a steel edge. |
| Openings | Route openings stay 3.0 m wide for the predators' navigation (0.6 m agent radius) and the existing 3.2 m door leaves. The head is 2.40 m so the default TPS arm does not contract on each threshold. Frames use industrial blue. The inner jamb face projects 2 mm past the wall return on a standard opening to prevent coplanar faces. The live-cargo hatch head is 2.25 m to carry its sign. |
| Floor | One continuous opaque dark-steel resin per footprint, with mottled wear. Align finish elevation at thresholds. Use the shallow steel tread where doors divide circulation zones. |
| Ceiling | Painted concrete with shallow ribs in maintenance and freight, steel pans in security and the lift cabin, and a 0.60 m acoustic grid in the control office. World triplanar mapping keeps the texture scale consistent. Collision is a downward-facing plane at the soffit. |
| Services | Support exposed spans from the wall. End conduits at a cabinet, manifold, junction or penetration with a visible collar or flange. Put rust and damp under joints that can leak. |

## Material and signal palette

The shared material resources live in `arca/assets/environment/station/`. Colours are sRGB albedo under neutral light; textures are neutral so they do not shift the palette.

| Resource | HEX | Use | Roughness / metallic |
| --- | --- | --- | --- |
| `steel_painted` / `steel_bare` / `floor_resin` | #363E40 | Skirting, brackets, pipes, grilles; handled bare metal; floor tint | 0.65 / 0; 0.48 / 0.75; 0.78 / 0 |
| `wash_band` | #777D70 | Washable band, service cabinets | 0.58 / 0 |
| `clinical_wall` / `ceiling_panel` / `ceramic` | #C5C5B5 | Upper wall, ceiling, insulators | 0.78 / 0.85 / 0.40, all 0 |
| `industrial_blue` | #304653 | Door frames, panels and technical furniture | 0.62 / 0 |
| `safety` | #BE9C3C | Dangerous thresholds, handles, operating marks | 0.70 / 0 |
| `emergency` / `emergency_alarm` | #A43832 | Alarm hardware; the lit lens only while its alarm is active | 0.70 / 0 |
| `third_energy` | #4CA8B7 | Localised emission on the conductor or instrument that carries Third Energy | 0.45 / 0 |
| `oxidation` | #635345 | Bolts, exposed scratches, rust runs under fittings | 0.90 / 0 |

- Use muted blue for numbered enamel signs. Set labels in uppercase English using the built-in Godot font. The sign module uses pale lettering on a dark plate and a narrow yellow identification stripe. Keep a strong silhouette at TPS distance.
- Keep two or three wear zones per room, tied to a cause: under a leaking flange, at a sealed bulkhead, at the base of a panel or in front of consoles. In Compatibility use small offset meshes for stains and damp. Use the shared wet resin film only near a leak or a drain so moving highlights distinguish it from the dry resin. Existing interactable colours still communicate their gameplay roles.

## Lighting and sound

Place emitters in a readable housing. The connected areas share one low neutral ambient fill. Use warmer task light at the transfer pumps and records desks, cooler white in security and the evacuation cabin, and the unlit luminaire variant for inactive fittings. Keep red on the locked security gate, the freight fault and the live-cargo warning. Keep thresholds, the floor and interactions readable, with darker areas between light pools. Prefer one directional task shadow over a new shadowed fill light.

Put looped audio at equipment or leaks with a short audible radius. Distinguish the transfer pump and lift extractor from the condensate drip by source, range and timbre. Keep local cues beneath mission warnings and predator calls.

## Reuse

| Use | Source |
| --- | --- |
| Walls | `station/wall_bay.tscn` for a full bay, `wall_opening.tscn` for the frame and header infill of an opening, `wall_corner.tscn` for an external corner guard and `wall_corner_joint.tscn` for the internal corner cove |
| Floor and ceiling | `station/floor_resin.tres`, `station/ceiling_soffit.tres`, `station/ceiling_pan.tres` and `station/ceiling_panel.tres` |
| Lighting | `station/ceiling_luminaire.tscn` and `station/ceiling_luminaire_unlit.tscn` |
| Utilities and fittings | `kit/vent_grille.tscn`, `kit/pillar.tscn`; pipes, flanges and trunking from `build_areas.gd`, plus the shared `station/fittings/` trays, boards and guards |
| Controls | `kit/console.tscn` for a standing station, `kit/instrument_display.tscn` for mountable telemetry |
| Identification | `station_sign()` in `arca/tools/build_areas.gd` for the enamel plate, stencil and stripe |

The kit catalogue still describes the D-01 modules. The route no longer uses `wall_2m`, `wall_4m`, `floor_tile`, `ceiling_bay`, `bulkhead_trim`, `strip_luminaire`, `pipe_run` or `cable_tray`; they remain for the kit preview and other rooms. The area builder assembles scenes offline while keeping art and collision explicit: walls and lintels carry simple box collision, ceilings a one-sided plane. Do not override materials on instanced station modules. Keep wear meshes small and offset them slightly from the base surface. Use simple shapes for objects that need collision and keep the authored routes and approach space clear. [Environment kit catalogue](docs/assets/ENVIRONMENT_KIT.md)

## Environment review

Run the area builder with Godot 4.5.1 Standard. Group shell edits before checking area and route invariants such as soffit heights, shared finishes and 2.30 m overhead clearance. Review the finished changes in one X11/Compatibility pass. Inspect door openings, corners and soffits with the TPS spring arm in motion at both pitch limits and while aiming. Record the hardware, render resolution and sampling method with the frame timings. The screen and light loops use small local effects and require no GI or screen-space reflections. Follow the [consolidated verification procedure](docs/VALIDATION.md#verification-workflow).

The [interior task record](docs/tasks/S2-10.md) maps the mission areas to their operational roles. The [station finish record](docs/tasks/S2-11.md) holds the measured heights, captures and timings of the shared finish.

## S2-13 reference room

B-03 repeats the station wall band and ceiling grid, with separate enamel skins and fasteners on the working faces. Keep the structural bay, door opening and camera collision independent of that finish. Expose the plenum only where maintenance access or damage has displaced a tile. Back the opening with visible services and a dark enclosure.

| Element | B-03 convention |
| --- | --- |
| Texel density | Match floor, enamel and desk at 1,024 texels per metre. World-triplanar 2K maps repeat every 2 m and carry scale through inherited wall runs. |
| Material layering | Use photographic colour, GL normal and roughness first. Pack AO/roughness/metal for compatible materials. Keep normal relief shallow on painted surfaces. Gather damp film and debris below the damaged ceiling pocket. Put glass damage on a thin offset layer. |
| Texture limits | Use at most 2K per hero surface and 1K for props. Reuse maps between matching surfaces, enable mipmaps and import world maps with VRAM compression. Use shared flat finishes for small furniture parts. |
| Props | Keep one readable work cluster per station function. Chamfer hero silhouettes. Move paperwork, drawers and seating towards the sides of the route. Keep the card, log and terminal unobstructed from their gameplay approach. |
| Direct light | Keep the neutral station ambient at 0.27. B-03 uses a warm shadowed desk light (2.55 energy, 5.0 m range), cooler telemetry light (1.65, 6.2 m), soft entry fill (0.87, 5.0 m) and local rack spill (0.59, 3.2 m). Keep one shadowed task source, with practical fixtures above the light pools. Check threshold visibility in both directions. |
| Post | Use the shared station environment on Compatibility. B-03 uses the existing linear tonemapper and light fog baseline. |
| Performance | Benchmark native 1920 × 1080 at scale 1.0. Warm stage p99 ≤ 16.67 ms, B-03 p99 target ≤ 12 ms and no warm B-03 interval above 33 ms. Run the full route with a separate 60 FPS cap and VSync pass. |

Keep the 2.65 m soffit collision plane, 2.40 m door head and 3.0 m collision width. Check the actual TPS camera from the entry, beside the records desk, across the partition while aiming and from below the plenum. Use the matched S2-13 captures and release harness in the [task record](docs/tasks/S2-13.md).

## Shared B-02 and B-03 interior modules

Use the service portal to break long views at structural bays. Keep the service duct and cable runs on a 2 m rhythm and leave the raised predator bay clear. Repeat removable wall cassettes and louvred intakes where the systems need access. The B-02 / B-03 junction uses the same tread, steel surround and resin finish. The security recess's warm practical links to the records desk. Cooler task lighting distinguishes the telemetry side.

Modules in `arca/assets/environment/station/interior/` are Blender-authored visual shells. Size them against the existing physics envelope. Keep visible overhead services at or above the main route's 2.30 m clearance and preserve the established floor, wall and opening colliders. Availability for later rooms and the mounting dimensions are in the [EXT-02 kit inventory](docs/tasks/EXT-02.md#shared-kit-and-provenance).

## Station systems family (S2-14)

Continuity Station is a second Ark-project installation. Its primary reference is the habitat support complex at the end of Dino Crisis 2: integrated scientific systems, specialised automation, technical architecture and Third Energy. Edward City supplies industrial plant and inherited components; Ibis Island supplies tension and heavy service hardware. Resident Evil 2 (2019) sets the quality bar for material depth, light and readability from the play camera. Study the references for function and composition only, then build original ARCA forms.

Every department shows one recognisable apparatus from the shared systems family in `arca/assets/environment/station/systems/`. They share slate enamel carcasses, removable ivory modules, black recessed beds, brushed steel fasteners and safety-yellow handling points with the EXT-02 interior kit.

| Department | Function to read during play | Systems focal point |
| --- | --- | --- |
| B-01 Maintenance | Plant under service, point of intervention, exit | Transfer pump P-02 opened for service under the inspection light, wall bench with the removed guard and tools, service islands over the inherited cover blocks, reserve supervision rack, exit sign naming B-02 |
| B-02 Security | Gate, access state, link to the next room | Access-control counter left mid-shift, waiting line and steel inspection lane, surveillance cameras, badge reader whose `LOCKED` / `CLEARED` readout follows the gate |
| B-03 Habitat operations | Habitat supervision, records, badge access | Telemetry wall and consoles, keycard encoder terminal on the east aisle |
| B-04 Lift and freight | Destination, transport state, mission progress | Loading bays with pillar guards, loaded racking, weigh station, pallet and fallen tote left at the shaft, freight portal with a failing inspection light, lift status panel and cable-drive rack at the car |

Dress each department as one interrupted evacuation: show how staff worked, where the work stopped and what still runs. Wall-side furniture up to 0.6 m deep stays inside the baked navigation margin; open-floor props reuse existing collision envelopes (the maintenance cover blocks, the B-02 corridor crate).

- Use `supervision_rack()`, `status_panel()` and `system_screen()` in `arca/tools/build_areas.gd` to mount the shells with still phosphor traces and English captions. Keep readouts inside the panel bed (0.0017 pixel size for three lines).
- Shells are visual. Add one simple box collider only where the player can touch the object, against a wall and outside the baked predator paths. Do not exceed four omni lights per area; retune existing lights instead.
- Use cyan only on a Third Energy conductor, test lead or reserve display. Red stays on faults and access refusal; green on ready transport.
- Regenerate the shells with `blender -b --python-exit-code 1 --python tools/blender/build_station_systems.py` (the system Blender needs the NumPy path recorded in [S2-13](docs/tasks/S2-13.md#room-and-build)), import once, then run the area builder. The script is deterministic and exports UV2 for a later lightmap trial.

The reference study, area inventory and measurements are in the [S2-14 record](docs/tasks/S2-14.md).

## Disused extract chase

EX-07 uses a rectangular blue casing with dark steel joints, inspection collars and the same stencil wherever the run comes back into view. The round pipes at P-02 serve liquid transfer. V1 is above the maintenance bench, V2 bypasses the security gate, and V3 is beside the freight shutter. The damaged N2 and N1 access panels suggest a resting pocket above the security recess and a sheltered den above freight. Leave the central walking lane and the B-03 recess approach clear below the chase.

Keep the switched security entrance on Sector B power. Let the reader and header bar follow the keycard gate. Keep the torn shutter and the sealed freight bulkhead visibly distinct. EX-07 has no machinery hum. A short sequence of positional contacts travels between its fittings and moves the associated grille once per pass through the mission.

## Station detail layer and wing dressing

The detail family in `arca/assets/environment/station/detail/` holds the working furniture, equipment and consumables. Its world-triplanar finishes live in `station/finishes/`. Rebuild it in this order:

```sh
python3 -I tools/assets/write_station_finishes.py
PYTHONPATH=<numpy site-packages> blender -b --python-exit-code 1 --python-use-system-env --python tools/blender/build_station_detail.py
"$GODOT_BIN" --headless --editor --import --path .
python3 -I tools/assets/remap_glb_materials.py
"$GODOT_BIN" --headless --editor --import --path .
"$GODOT_BIN" --headless --path . -s res://arca/tools/build_station_detail.gd
"$GODOT_BIN" --headless --path . -s res://arca/tools/build_wing_detail.gd
"$GODOT_BIN" --headless --path . -s res://arca/tools/bake_mission_navigation.gd
```

- Name Blender materials after a key in `remap_glb_materials.py`, so the model receives the shared finish instead of a flat colour.
- Keep floor props off the walked routes and lanes. The camera rides at about 2.4 m, so nothing visual may hang from 1.9 m to the soffit within 0.9 m of a route. Put overhead runs within 0.45 m of a wall. `arca/tests/station_detail_test.gd` enforces these rules.
- Each Sector B area adds at most one narrative light (no shadow) and one positional ambience. Wing rooms add none and keep their existing light bays.
- Review with `arca/tools/review_station_interiors.gd` (Sector B poses) and `arca/tools/review_wing_rooms.gd [--bare]` (one still per wing room, with or without the layer).
