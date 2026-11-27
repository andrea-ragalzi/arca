---
name: arca-godot
description: Implement and verify small gameplay changes in the ARCA Godot 4.5.1 GDScript project. Use for mission, interaction, predator, HUD or scene changes and for diagnosing ARCA gameplay bugs. Exclude generic Godot advice and unrelated repositories.
---

# Work on ARCA

1. Read the repository's `AGENTS.md`, `README.md` and `docs/DESIGN.md`. Inspect Git status and preserve existing changes.
2. Establish one observable acceptance condition from the user's task. Inspect the real scene and script inheritance before editing; start at `arca/mission_room.tscn` and `arca/mission_room.gd`.
3. Keep the official TPS movement/camera/shooting foundation. Extend the ARCA scripts and reuse existing signals/components. Keep English content, typed GDScript, tabs and Compatibility-safe effects.
4. Preserve node paths and resource identifiers. When an editor has an open modified scene, save/reload it before external edits. Never replace unsaved scene work.
5. For any delayed action, account for pause, death, restart and completion. Check interaction range, occlusion and repeated input. Treat dormant predators as non-solid and immune to stray hits.
6. Batch edits and use the smallest relevant static or runtime check during iteration. Reuse the cache and evidence with unchanged inputs. Batch cosmetic edits for one rendered review. Add focused assertions for changed behavior.
7. Use the consolidated gate in `docs/VALIDATION.md` for handoff. Run the full suite and use the real game, existing automation, matched captures and the S2-12 benchmark for runtime acceptance. Count evidence already collected on the same inputs. Inspect logs and rerun affected checks after fixes.
8. Update affected docs and give concrete F5 playtest steps. Distinguish headless physics checks from rendered checks and user-PC performance measurements.
9. Inspect the final diff. Leave changes for review unless a commit was requested. Use the user's configured identity for requested commits; never push without authorization.

Use the plain prompts in `docs/PROMPTS.md` for bootstrap, implementation, debugging or review. Use the commands and Zed tasks in `docs/WORKFLOW.md`; no custom slash-command registry or extra service is required.
