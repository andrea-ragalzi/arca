# ARCA sprint audio manifest

The source-file links and hashes are recorded in `ATTRIBUTIONS.md`. Loop points span the whole file.

| Cue | File | Duration (s) | Loop | Peak (dBFS) |
| --- | --- | ---: | --- | ---: |
| raptor/roar_01 | arca/audio/raptor/roar_01.wav | 0.730 | No | -1.06 |
| raptor/roar_02 | arca/audio/raptor/roar_02.wav | 0.710 | No | -1.06 |
| raptor/hurt_01 | arca/audio/raptor/hurt_01.wav | 0.240 | No | -1.06 |
| raptor/hurt_02 | arca/audio/raptor/hurt_02.wav | 0.340 | No | -1.06 |
| raptor/death_01 | arca/audio/raptor/death_01.wav | 0.550 | No | -1.06 |
| raptor/breath_01 | arca/audio/raptor/breath_01.wav | 2.660 | Forward | -1.06 |
| raptor/bite_01 | arca/audio/raptor/bite_01.wav | 0.300 | No | -1.06 |
| raptor/footstep_01 | arca/audio/raptor/footstep_01.wav | 0.220 | No | -1.06 |
| raptor/footstep_02 | arca/audio/raptor/footstep_02.wav | 0.320 | No | -1.06 |
| raptor/footstep_03 | arca/audio/raptor/footstep_03.wav | 0.310 | No | -1.06 |
| env/ambience_01 | arca/audio/env/ambience_01.wav | 7.615 | Forward | -1.06 |
| env/alarm_01 | arca/audio/env/alarm_01.wav | 2.400 | Forward | -1.06 |
| door/servo_open_01 | arca/audio/door/servo_open_01.wav | 0.980 | No | -1.06 |
| door/locked_deny_01 | arca/audio/door/locked_deny_01.wav | 0.250 | No | -1.06 |
| ui/keycard_accept_01 | arca/audio/ui/keycard_accept_01.wav | 0.300 | No | -1.06 |
| ui/note_open_01 | arca/audio/ui/note_open_01.wav | 0.320 | No | -1.06 |

## EX-07 station cues

| Cue | File | Duration (s) | Loop | Peak (dBFS) |
| --- | --- | ---: | --- | ---: |
| troodon/duct_flex_01 | arca/audio/troodon/duct_flex_01.wav | 0.310 | No | -1.06 |
| troodon/duct_flex_02 | arca/audio/troodon/duct_flex_02.wav | 0.310 | No | -1.06 |
| troodon/duct_flex_03 | arca/audio/troodon/duct_flex_03.wav | 0.310 | No | -1.06 |
| troodon/claw_scrape_01 | arca/audio/troodon/claw_scrape_01.wav | 0.400 | No | -1.06 |
| troodon/claw_scrape_02 | arca/audio/troodon/claw_scrape_02.wav | 0.400 | No | -1.06 |
| troodon/claw_scrape_03 | arca/audio/troodon/claw_scrape_03.wav | 0.400 | No | -1.06 |
| troodon/duct_crawl_01 | arca/audio/troodon/duct_crawl_01.wav | 0.380 | No | -1.06 |
| troodon/duct_crawl_02 | arca/audio/troodon/duct_crawl_02.wav | 0.380 | No | -1.06 |
| troodon/duct_crawl_03 | arca/audio/troodon/duct_crawl_03.wav | 0.380 | No | -1.06 |
| troodon/grille_rattle_01 | arca/audio/troodon/grille_rattle_01.wav | 0.320 | No | -1.06 |
| troodon/grille_rattle_02 | arca/audio/troodon/grille_rattle_02.wav | 0.320 | No | -1.06 |
| troodon/grille_rattle_03 | arca/audio/troodon/grille_rattle_03.wav | 0.320 | No | -1.06 |
| troodon/breath_close_01 | arca/audio/troodon/breath_close_01.wav | 1.240 | No | -1.06 |
| troodon/breath_close_02 | arca/audio/troodon/breath_close_02.wav | 1.240 | No | -1.06 |
| troodon/call_distant_01 | arca/audio/troodon/call_distant_01.wav | 1.050 | No | -1.06 |
| troodon/call_distant_02 | arca/audio/troodon/call_distant_02.wav | 1.050 | No | -1.06 |
| troodon/drip_01 | arca/audio/troodon/drip_01.wav | 0.200 | No | -1.06 |
| troodon/drip_02 | arca/audio/troodon/drip_02.wav | 0.200 | No | -1.06 |
| troodon/drip_03 | arca/audio/troodon/drip_03.wav | 0.200 | No | -1.06 |
| troodon/electric_hum_01 | arca/audio/troodon/electric_hum_01.wav | 3.270 | Forward | -1.06 |

### Troodon cue catalogue

Resources are under `res://arca/audio/troodon/`. Each one-shot pool uses random
pitch (1.08 range), gain (2 dB range) and no consecutive repeat within the same pool.
Use the existing EX-07 world positions. These are starting values for the live mix.

| Resource | Placement and sequence | Unit size / reach | Starting gain |
| --- | --- | --- | ---: |
| `claw_scrape.tres` | B-01 V1 above the bench, first sound as Regina nears P-02 | 4 / 14 m | −7 dB |
| `duct_flex.tres` | B-01 intermediate duct, after V1 | 4 / 14 m | −9 dB |
| `duct_crawl.tres` | B-01 handoff to Security, two receding beats at B-02 V2, first two points toward B-04 V3 | 4–8 / 14 m | −7 to −3 dB |
| `grille_rattle.tres` | Final B-04 contact at the V3 grille, timed to its vibration | 6 / 14 m | −6 dB |
| `breath_close.tres` | Optional short presence cue behind N1 or N2 | 2 / 7 m | −17 dB |
| `call_distant.tres` | Optional distant call along the shaft during a quiet encounter beat | 3 / 12 m | −18 dB |
| `electric_hum_01.wav` | Continuous local loop at an energized cabinet | 2 / 7 m | −22 dB |
| `drip.tres` | Intermittent cue at a visible condensate outlet or P-02 drain | 1 / 5 m | −15 dB |

For duct contacts, start with a distance filter at 1.8 kHz and −10 dB. The
existing stagger of roughly 0.34–0.46 s keeps the short chase cues directional.
Leave longer gaps around stand-alone details, and stagger drip events so they
do not establish a regular beat. Schedule those gaps in the encounter or ambient
player. Randomizers vary clip, pitch and level at each play.
