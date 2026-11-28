# Task briefs

One self-contained brief per task. Paste the **Brief** section into the assigned agent. The owning branch fills in the **Record** section. Lanes, dependencies and integration order are in `../../SPRINT_01.md`; the workflow is in `../PARALLEL_DEVELOPMENT.md`.

| Task | Title | Agent | Branch | Worktree |
| --- | --- | --- | --- | --- |
| [S1-01](S1-01.md) | Interaction contract (removes the hard-coded list) | Claude Code | `s1/01-interactions` | ready |
| [S1-02](S1-02.md) | Raptor hit reaction (stagger) and alert roar | Codex | `s1/02-raptor-reactions` | ready |
| [S1-03](S1-03.md) | Multiple predators lifecycle | Codex | `s1/03-multi-predator` | after dependencies |
| [S1-04](S1-04.md) | Key items and locked door | Claude Code | `s1/04-key-items` | after dependencies |
| [S1-05](S1-05.md) | Area blockouts (new files only) | Codex | `s1/05-areas` | ready |
| [S1-06](S1-06.md) | Regina death and hit reactions | Claude Code | `s1/06-regina-reactions` | ready |
| [S1-07](S1-07.md) | Sleeping raptor encounter | Codex | `s1/07-sleeping-raptor` | after dependencies |
| [S1-08](S1-08.md) | In-memory checkpoint (stretch) | Claude Code | `s1/08-checkpoint` | after dependencies |
| [S1-09](S1-09.md) | Audio pass | Codex (hookup); user approves sources | `s1/09-audio` | after dependencies |
| [S1-10](S1-10.md) | Demo route integration (integrator) | Claude Code (integrator) | `s1/10-integration` | after dependencies |
| [S1-11](S1-11.md) | Title and end screens (stretch) | Codex or Claude Code | `s1/11-front-end` | after dependencies |
| [S1-12](S1-12.md) | Full-route playtest and tuning list | User plus Claude Code | `main` | main |
| [S1-13](S1-13.md) | Readable notes | Codex | `s1/13-notes` | after dependencies |
| [D-01](D-01.md) | Modular environment kit (Godot-generated) | Asset agent (Codex or Claude Code) | `s1/d01-environment-kit` | ready |
| [D-02](D-02.md) | Gameplay prop set | Asset agent | `s1/d02-props` | after dependencies |
| [D-03](D-03.md) | Audio preparation | Asset agent; user approves sources | `s1/d03-audio-prep` | ready |
| [D-04](D-04.md) | Optional Blender automation pipeline | Asset agent; user installs Blender first | `s1/d04-blender-pipeline` | after dependencies |
| [D-05](D-05.md) | Area dressing and atmosphere | Asset agent | `s1/d05-area-dressing` | after dependencies |
| [LORE-01](LORE-01.md) | Narrative continuity knowledge base | Codex | `s2/narrative-lore` | `../ARCA-wt/s2-lore` |
| [VIS-01](VIS-01.md) | Experimental visual technology sandbox | Codex | `vis/01-visual-sandbox` | `../ARCA-wt/vis-01` |
| [S2-INTEGRATION](S2-INTEGRATION.md) | Continuity Station, lore and VIS-01 | Codex | `s2/integration-station` | `../ARCA-wt/integration-station` |
| [S2-15](S2-15.md) | Continuity Station playable interiors | Codex | `s2/station-interiors` | `../ARCA-wt/station-interiors` |
| [S2-FULL](S2-FULL.md) | Full Continuity Station | Codex | `s2/full-continuity-station` | `../ARCA-wt/full-continuity-station` |
| [S2-CONSOLIDATION](S2-CONSOLIDATION.md) | One build, PERF-01 and the station art pass | Claude Code | `s2/consolidation` | main checkout |
| [PROG-01](PROG-01.md) | README development progress from a single roadmap | Claude Code | `s2/consolidation` | main checkout |
