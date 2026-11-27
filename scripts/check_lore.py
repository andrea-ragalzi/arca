#!/usr/bin/env python3
"""Check the structure and references of ARCA's narrative records."""

import argparse
from pathlib import Path
import re
import sys
from urllib.parse import urlsplit

try:
    import yaml
except ImportError:
    sys.exit("PyYAML is required. Install it in your Python environment (see docs/lore/README.md).")


LORE = Path(__file__).resolve().parents[1] / "docs" / "lore"
SOURCE_ID = r"SRC-[A-Z0-9]+(?:-[A-Z0-9]+)*"
PREFIXES = {"capcom": "CAP", "approved": "ARCA", "proposed": "PROP", "open": "Q"}
TOPICS = {"timeline", "geography", "characters", "ecology", "third_energy"}
WEB_KINDS = {"publisher", "game_capture", "transcript", "secondary"}
PROJECT_KINDS = {"user_brief", "project_repo", "project_reference"}
GUIDES = ("README.md", "CANON.md", "DECISIONS.md", "OPEN_QUESTIONS.md", "RECOVERED_SOURCES.md")


class UniqueKeyLoader(yaml.SafeLoader):
    def construct_mapping(self, node, deep=False):
        mapping = super().construct_mapping(node, deep=deep)
        if len(mapping) != len(node.value):
            raise ValueError(f"duplicate YAML key near line {node.start_mark.line + 1}")
        return mapping


def read_index(path):
    try:
        data = yaml.load(path.read_text(encoding="utf-8"), Loader=UniqueKeyLoader)
    except (OSError, ValueError, yaml.YAMLError) as exc:
        raise ValueError(f"{path.name}: {exc}") from exc
    if not isinstance(data, dict) or not data:
        raise ValueError(f"{path.name}: expected a nonempty mapping")
    for entry_id, entry in data.items():
        if not isinstance(entry_id, str) or not isinstance(entry, dict):
            raise ValueError(f"{path.name}: expected a string ID and mapping, got {entry_id!r}")
    return data


def has_text(entry, field):
    return isinstance(entry.get(field), str) and bool(entry[field].strip())


def valid_location(directory, kind, location):
    try:
        parts = urlsplit(location)
    except ValueError:
        return False
    if kind in WEB_KINDS:
        return parts.scheme == "https" and bool(parts.hostname)
    return (
        not parts.scheme and not parts.netloc and bool(parts.path)
        and not Path(parts.path).is_absolute() and (directory / parts.path).is_file()
    )


def check_refs(entry_id, entry, field, index, errors):
    values = entry.get(field, [] if field == "related" else None)
    if (
        not isinstance(values, list)
        or not all(isinstance(value, str) for value in values)
        or (field == "sources" and not values)
    ):
        errors.append(f"{entry_id}: {field} must be a list of IDs (sources cannot be empty)")
        return []
    if len(values) != len(set(values)):
        errors.append(f"{entry_id}: duplicate {field} reference")
    for value in values:
        if value not in index or value == entry_id:
            errors.append(f"{entry_id}: invalid {field} reference {value}")
    return [value for value in values if value in index]


def validate(directory):
    sources = read_index(directory / "sources.yaml")
    records = read_index(directory / "records.yaml")
    errors = []
    for source_id, source in sources.items():
        if not re.fullmatch(SOURCE_ID, source_id):
            errors.append(f"{source_id}: invalid source ID")
        kind = source.get("kind")
        if not isinstance(kind, str) or kind not in WEB_KINDS | PROJECT_KINDS:
            errors.append(f"{source_id}: invalid source kind")
        elif not has_text(source, "location") or not valid_location(directory, kind, source["location"]):
            errors.append(f"{source_id}: expected a valid HTTPS URL or an existing relative file")
        if not has_text(source, "title"):
            errors.append(f"{source_id}: missing title")

    for record_id, record in records.items():
        status = record.get("status")
        prefix = PREFIXES.get(status) if isinstance(status, str) else None
        if prefix is None or not re.fullmatch(rf"{prefix}-[0-9]{{3}}", record_id):
            errors.append(f"{record_id}: invalid status or mismatched ID prefix")
        topic = record.get("topic")
        if not isinstance(topic, str) or topic not in TOPICS:
            errors.append(f"{record_id}: invalid topic")
        if not has_text(record, "statement"):
            errors.append(f"{record_id}: missing statement")
        evidence = check_refs(record_id, record, "sources", sources, errors)
        check_refs(record_id, record, "related", records, errors)
        kinds = {sources[key]["kind"] for key in evidence if has_text(sources[key], "kind")}
        if status == "capcom" and not (
            "publisher" in kinds or {"game_capture", "transcript"} <= kinds
        ):
            errors.append(f"{record_id}: Capcom record requires a publisher source or capture and transcript")
        if status == "approved" and not ({"user_brief", "project_repo"} & kinds):
            errors.append(f"{record_id}: approved record requires a user brief or project record")

    record_pattern = rf"\b(?:{'|'.join(PREFIXES.values())})-[0-9]{{3}}\b"
    for filename in GUIDES:
        guide = (directory / filename).read_text(encoding="utf-8")
        for record_id in sorted(set(re.findall(record_pattern, guide)) - records.keys()):
            errors.append(f"{filename}: unknown record {record_id}")
    return errors, len(records), len(sources)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--lore-dir", type=Path, default=LORE, help="alternate lore directory")
    args = parser.parse_args()
    try:
        errors, record_count, source_count = validate(args.lore_dir)
    except (OSError, ValueError) as exc:
        print(exc, file=sys.stderr)
        return 1
    if errors:
        print("\n".join(errors), file=sys.stderr)
        return 1
    print(f"Lore check passed: {record_count} records, {source_count} sources.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
