# LORE-01 Narrative continuity knowledge base

## Brief

Recover ARCA's existing narrative direction and establish a permanent Markdown and YAML reference in the isolated `s2/narrative-lore` worktree. Record Capcom canon, approved ARCA facts, proposals and open decisions with stable identifiers and evidence. Add an offline Python validator and update contributor instructions. Scope includes narrative documents, validation tooling and documentation links.

## Record

Recovered the user's rescue and setting constraints (ARCA-001 and ARCA-002), the existing playable sector and predator incident (ARCA-003 and ARCA-004), the S2-14 packet, the station map and prior implementation plans. The record index captures Capcom material using publisher accounts and retail dialogue and memo transcriptions. It also includes capture links for playback verification. Proposed expansion, refuge, predator and power details remain pending approval. The full treatment and the review decisions are tracked in [the question register](../lore/OPEN_QUESTIONS.md).

On the final worktree state, `python3 scripts/check_lore.py` passes for 21 records and 15 sources. Temporary invalid-input fixtures exercise duplicate YAML keys, wrong status prefixes, insufficient approval evidence, missing source references, unknown Markdown IDs, missing local evidence and malformed entries. `git diff --check` passes. This work changes documentation and an offline tool, so the Godot gate and F5 playtest were not run.

### Integrated verification

The document set and validator are available on `s2/integration-station`.
The contributor instructions retain both the narrative and station validation
workflows. A fresh `python3 scripts/check_lore.py` run passed with 21 records
and 15 sources. The integration retains the existing IDs, approved facts and
pending decisions. See [the integration record](S2-INTEGRATION.md).
