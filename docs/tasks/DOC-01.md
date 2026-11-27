# DOC-01: Public README and documentation

## Brief

Make the project documentation read as a serious public project page: a structured README with screenshots, features, setup, controls, structure, quality gate, documentation index, status and credits. Preserve every existing feature note and playtest checklist.

Files: `README.md`, `docs/PLAYTESTS.md`, `docs/media/`, `docs/WORKFLOW.md`, `docs/VALIDATION.md`, `docs/PARALLEL_DEVELOPMENT.md`, `TASK.md`.

## Record

- Rewrote `README.md` as a public overview with a hero image, a ten-image gallery, a feature list, requirements, launch commands, walkthrough, controls, project tree, quality gate, workflow summary, documentation index, status and credit summary.
- Moved the detailed feature notes and F5/F6 checklists verbatim into `docs/PLAYTESTS.md`, with links rebased. Moved the one-time `git init` steps into `docs/WORKFLOW.md`.
- Repointed the two live checklist references in `docs/VALIDATION.md`; the historical 2026-10-17 acceptance record is unchanged. `docs/PARALLEL_DEVELOPMENT.md` now routes branch subsections to `docs/PLAYTESTS.md` and reserves README feature/screenshot edits for the integration task.
- Screenshots in `docs/media/` (JPEG, ~0.9 MB total, `.gdignore` so Godot does not import them) come from `arca/tests/capture_mission.gd` (1920×1080 fullscreen), `arca/tools/capture_sprint_review.gd` (mission and `pack`), the S2-11 X11 walk captures and a one-off title capture. All ran under X11 / Compatibility on the RTX 3050 Laptop GPU with the Dummy audio driver.
- Not run: `bash scripts/check.sh` (no code changes). The 3,151-check figure quoted in the README is the last recorded full gate (S2-11).
