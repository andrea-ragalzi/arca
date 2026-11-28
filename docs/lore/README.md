# ARCA narrative continuity

Start with [Capcom canon](CANON.md), the [ARCA decision log](DECISIONS.md) and the [proposal and question register](OPEN_QUESTIONS.md). The [record index](records.yaml) owns statements and stable IDs. The [source index](sources.yaml) and [recovered source notes](RECOVERED_SOURCES.md) preserve provenance. These files supersede agent summaries. Approval comes from the project owner.

| Prefix | Status | Use |
| --- | --- | --- |
| `CAP-` | `capcom` | Retail game evidence or Capcom publication. |
| `ARCA-` | `approved` | User-approved direction or established project behavior. |
| `PROP-` | `proposed` | Design material awaiting confirmation. |
| `Q-` | `open` | Unresolved fact, missing evidence or pending decision. |
| `SRC-` | Source | Evidence with a local location or public link. |

Before changing story, dialogue, environment, creatures, missions, cinematics, documents or mechanics, read the relevant records and check the timeline, geography, characters, ecology and Third Energy. Use a location's purpose, history and current condition to guide environmental storytelling. Flag contradictions and obtain approval before changing affected lore. Record new proposals and questions, then update the decision log and affected files after approval. Cite the relevant IDs in implementation reports.

Keep IDs stable. When a proposal is approved, add an approved record linked to the original and record the decision in the log. Keep the original ID for existing references. Add source provenance and a specific scene, file, sheet or section when registering evidence.

## Check

Install PyYAML 6 in your Python environment, for example with `python3 -m pip install 'PyYAML>=6,<7'` in an active virtual environment. Run from the project root:

```sh
python3 scripts/check_lore.py
```

The check validates YAML structure, unique keys, ID formats, status and evidence requirements, related records, source locations and Markdown record references. It runs offline. Review still establishes whether a source supports a statement and whether proposed content contradicts the story.
