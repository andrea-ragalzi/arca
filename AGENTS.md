# ARCA project instructions

## Scope and language

- Work in this repository with Godot **4.5.1 Standard**, GDScript, Linux and the **Compatibility** renderer.
- Keep all project content in English: identifiers, comments, UI, logs, documentation and commit messages. User conversation may follow the user's language.
- Call the project and working folder **ARCA**. Use Git commits for history; do not add release numbers to titles, filenames or directories. Preserve technical engine versions and upstream tags.
- Read `README.md`, `docs/DESIGN.md` and the applicable code before changing behavior. Use `.agents/skills/arca-godot/SKILL.md` for gameplay work.

## Narrative continuity

- Before changing story, dialogue, environments, creatures, missions, cinematics, documents or mechanics, read the relevant [lore records](docs/lore/README.md). Check continuity across timeline, geography, characters, ecology and Third Energy.
- Use the recorded history, purpose and condition of each location when telling its story through the environment. Treat the lore records as authoritative over agent conversations and generated concepts.
- Report contradictions and obtain project owner approval before changing affected lore. Log proposals in `docs/lore/OPEN_QUESTIONS.md`. After approval, update `docs/lore/DECISIONS.md`, the records and affected documentation.
- Cite the applicable lore IDs in implementation reports. Run `python3 scripts/check_lore.py` after lore changes.

## Production tracking

- The **Development progress** section at the top of `README.md` is the owner's daily view. It is generated from `docs/roadmap.toml`, the single source of truth for milestone (M) task status. Never edit the generated block by hand.
- Follow `.agents/skills/arca-production/SKILL.md` at the start and end of every session. Work in the active milestone only, with at most two tasks `in_progress`.
- After every completed, reviewed, blocked or started task, update `docs/roadmap.toml` with its status, a short note and evidence (commit, test, report, screenshot or video), then run `python3 scripts/update_progress.py`. `bash scripts/check.sh` fails while the README block is stale.
- Mark a task `done` only when it is verified, integrated and approved where approval is needed. Partial work stays unticked with a note; work waiting for the owner's visual or playtest approval stays `review`.

## Protect working code

- Inspect `git status` first. Preserve unrelated and uncommitted work. Do not reset, clean or overwrite it.
- Implement one bounded feature with visible acceptance conditions. Keep the tested upstream TPS movement, camera and shooting unless the task explicitly changes them.
- Prefer small scripts, explicit state and signals over new frameworks. Use tabs and typed GDScript where it improves clarity.
- Prefer modular composed scenes and Resources for new configuration; preserve established inheritance. Keep models, controllers and gameplay logic separate. Do not introduce ECS, generic state frameworks or new autoloads without a scoped requirement.
- Check scene inheritance and node/resource paths when editing `.tscn` or `.tres`. Save/reload editor work before external scene edits. Never overwrite unsaved Godot scene changes.
- Keep `.uid`, source-side `.import`, licenses and attributions tracked. Do not track `.godot/`, exports, logs, credentials or local artifacts.
- Add assets only with a known source and license; update `ATTRIBUTIONS.md`. Preserve original license notices.

## Runtime and checks

- Main scene: `arca/mission_room.tscn`; mission script: `arca/mission_room.gd`.
- The mission inherits the raptor room, which inherits the robot test room. The scripts follow the same inheritance chain. Do not duplicate the base controller to add a feature.
- Pause, player death, restart and completion must cancel or freeze delayed actions correctly. Interactions must respect distance, line of sight and one action per input press.
- Add focused regression checks for meaningful behavior changes; do not write tests solely to mirror cosmetic edits. Fix errors instead of hiding them or relaxing assertions.

## Verification cadence

- During development, batch related edits and use static checks or targeted suites for the affected behavior. For purely cosmetic edits, review the scene/resource diff and batch rendered checks. Skip unrelated gameplay tests and individual game launches during iteration.
- Reuse the existing Godot import and build caches and prior evidence whose inputs still match. Repeat an import, full build, benchmark or test only when an input changed, evidence is missing, or a specific failure needs investigation. Wait for active imports to finish. Set `GODOT_BIN` if discovery fails.
- At the end of implementation, run one consolidated verification on the final runtime inputs. Use the full `bash scripts/check.sh` gate and launch the real game for the changed route. Cover movement, camera, collision, combat, interactions and relevant combinations with existing automation. Compare matched screenshots and the S2-12 release benchmark against a comparable baseline. Reuse already valid results for these checks. Fix regressions and rerun the checks affected by each fix.
- Follow [the validation procedure](docs/VALIDATION.md#verification-workflow). Record commands, tested state, actual outcomes and any remaining checks. Headless checks establish logic and physics coverage. Rendered evidence and manual F5 steps cover visual and player-facing acceptance.

## AI agents and parallel worktrees

- Supported agents: **Codex**, **Claude Code** and the built-in **Zed Agent**. All follow this file and the specialized `.agents/skills/`. Claude Code also loads `CLAUDE.md`, which imports this file.
- Parallel work uses **one Git worktree and one branch per task** under `../ARCA-wt/<id>`, created from `main`. Follow `docs/PARALLEL_DEVELOPMENT.md` and the task brief in `docs/tasks/<ID>.md`. Edit only the files your brief lists, plus your own tasks in `docs/roadmap.toml` and the regenerated README block. Only the integration task edits `arca/mission_room.tscn`, navigation meshes, the suite list in `scripts/check.sh` or the main scene.
- Worktrees run headless checks only. Import a new worktree once before focused tests, or use the import included in the full final gate. Keep the Godot editor and MCP on the main checkout.
- The Godot editor and MCP stay bound to the main checkout; see `docs/AI_ENVIRONMENT.md` for the pinned MCP, profile safety and validation status. Do not upgrade the engine or add an overlapping Godot MCP.
- MCP connectivity checks are read-only. Verify project identity and bridge connection before acting; scene mutation requires an authorized development task and saved editor work. Use `bash scripts/ai_check.sh [--mcp]` for isolated checks while the editor is open.

## Handoff and Git

- Update affected documentation. Summarize resulting behavior, changed paths, checks and remaining limits; teach one useful concept when helpful.
- Keep `TASK.md` updated with the current task, implementation status and remaining validation. `TASK.md` is a board with one `## <ID>` section per task: edit only your own section, and record details below `## Record` in `docs/tasks/<ID>.md`. Whenever task changes are committed, include the corresponding `TASK.md` update, and the `docs/roadmap.toml` and regenerated `README.md` changes when milestone status changed, in the same commit; do not ignore it or commit it separately from the work it describes. Historical records live verbatim in `docs/archive/`; do not rewrite them.
- Leave reviewable changes. Commit only when the user asks or the task explicitly includes a checkpoint. Use configured Git identity; never invent the user's name/email.
- Do not push, publish, change remotes or upgrade the engine as a side effect of a gameplay task. Merge task branches into `main` only in the order given by the current sprint plan, after a rebase and a green gate in the worktree.
