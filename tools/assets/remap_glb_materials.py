"""Bind Blender material names in station GLBs to the shared finish library.

Writes `_subresources` material entries into each `.glb.import` so Godot uses
the world-triplanar PBR finishes in arca/assets/environment/station/finishes/
instead of the flat colours authored in Blender. Run after a first import has
created the .import files, then import again.

    python3 -I tools/assets/remap_glb_materials.py
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
STATION = ROOT / "arca/assets/environment/station"
FAMILIES = ["detail", "systems", "fittings", "interior"]
F = "res://arca/assets/environment/station/finishes/"
S = "res://arca/assets/environment/station/"
REMAP = {
    "Slate enamel": F + "slate_enamel.tres",
    "Warm enamel": F + "warm_enamel.tres",
    "Brushed flange steel": F + "brushed_steel.tres",
    "Galvanised steel": F + "galvanised_steel.tres",
    "Recessed gasket": F + "rubber.tres",
    "Wheel rubber": F + "rubber.tres",
    "Safety enamel": F + "safety_enamel.tres",
    "Rubbed guard steel": F + "safety_enamel.tres",
    "Load beam enamel": F + "orange_enamel.tres",
    "Emergency enamel": F + "red_enamel.tres",
    "Pallet timber": F + "timber.tres",
    "Corrugated board": F + "cardboard.tres",
    "Shrink wrap": F + "shrink_wrap.tres",
    "Drum polyethylene": F + "drum_blue.tres",
    "Pipe enamel water": F + "pipe_green.tres",
    "Pipe enamel air": F + "pipe_blue.tres",
    "Copper line": F + "copper.tres",
    "Brass fitting": F + "brass.tres",
    "Office paper": F + "paper.tres",
    "High-visibility textile": F + "fabric_orange.tres",
    "Workwear textile": F + "fabric_navy.tres",
    "Cabinet glass": F + "glass.tres",
    "Dead screen": F + "screen_dark.tres",
    "Live screen": F + "screen_live.tres",
    "Amber screen": F + "screen_amber.tres",
    "Red lamp": F + "lamp_red.tres",
    "Green lamp": F + "lamp_green.tres",
    "Amber lamp": F + "lamp_amber.tres",
    "Moulded polymer": F + "plastic_grey.tres",
    "Feed drum plastic": F + "plastic_green.tres",
    "Oxidised steel": S + "oxidation.tres",
    "Insulator ceramic": S + "ceramic.tres",
}


def subresources(names):
    entries = []
    for name in names:
        entries.append('"%s": {\n"use_external/enabled": true,\n"use_external/path": "%s"\n}' % (name, REMAP[name]))
    return '_subresources={\n"materials": {\n' + ",\n".join(entries) + "\n}\n}"


def glb_materials(path):
    import json
    import struct
    data = path.read_bytes()
    length = struct.unpack("<I", data[12:16])[0]
    return [m.get("name") for m in json.loads(data[20:20 + length]).get("materials", [])]


changed = 0
for family in FAMILIES:
    for glb in sorted((STATION / family).glob("*.glb")):
        importer = glb.with_suffix(".glb.import")
        if not importer.exists():
            print("Missing import file, import first:", importer.relative_to(ROOT))
            continue
        names = [name for name in glb_materials(glb) if name in REMAP]
        text = importer.read_text()
        start = text.index("_subresources=")
        depth, end = 0, start
        for end in range(start, len(text)):
            depth += {"{": 1, "}": -1}.get(text[end], 0)
            if depth == 0 and text[end] == "}":
                break
        updated = text[:start] + (subresources(names) if names else "_subresources={}") + text[end + 1:]
        if updated != text:
            importer.write_text(updated)
            changed += 1
print("Remapped", changed, "import files")
