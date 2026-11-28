#!/usr/bin/env python3
"""Render the station builder's metre coordinates and the surveyed S2-15 joins."""
import html
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PLAN = json.loads((ROOT / "arca/station/layout.json").read_text())
OUT = ROOT / "docs/design/full-station"
COLORS = {
    "B": "#2a6677", "H": "#548064", "P": "#668d65",
    "Q": "#a17d46", "T": "#546a93", "S": "#64717d",
    "EXT": "#52675a", "SUP": "#52675a", "D1": "#567466", "L1": "#64717d", "L2": "#64717d",
}
SECTOR_B = {
    "B-01": [-11, 11, -14, 14.2],
    "B-02": [-2.5, 2.5, 14.2, 44.7],
    "B-03": [-15.5, -5.5, 19.2, 31.2],
    "B-03 JOIN": [-5.5, -2.5, 22.2, 28.2],
    "B-04": [-7.5, 7.5, 44.7, 59.2],
    "B-04-MERCI": [-13.0, -7.5, 54.2, 59.2],
    "L1": [-2.5, 2.5, 59.2, 62.7],
    "L2": [-37, -32, 57.5, 61.5],
}
SURFACE = {
    "EXT-TERRACE": [-5, 36, 68, 74],
    "L1 LOBBY": [-2.5, 2.5, 62.7, 68],
    "EXT-YARD": [-49, -16, 64, 74],
    "L2 LANDING": [-37, -32, 61.5, 64],
    "EXT-S3": [-28, -22, 21.5, 28],
    "SUP-02": [-49, -22, 28, 33],
}
STAIRS = {
    "S1": [(33, 55.5), (33, 68)],
    "S2": [(11.25, 49.5), (11.25, 62.5)],
    "S3": [(-25, 2), (-25, 21.5)],
    "SUP-01": [(-16, 71), (-5, 71)],
    "SUP-02": [(-46, 33), (-46, 64)],
}
DUCT = [(-9.4, -3.28), (-9.4, 11.5), (-1.4, 11.5), (-1.4, 42.44),
        (-3.45, 42.44), (-3.45, 51), (-6.38, 51), (-6.38, 52.9),
        (-18, 52.9), (-18, 51), (-18, 45.8), (-18, 44.82)]
DUCT_BRANCHES = [[(-1.4, 27.55), (-4.4, 27.55)], [(-1.4, 39), (8.2, 39)]]
ANCHORS = {
    "V1": (-8.85, -3.28, -5, -13), "V2": (-1.93, 42.44, -9, 39),
    "V3": (-5.83, 52.9, -2, 63), "V4": (8.2, 39, 7, 34),
    "N1": (-18, 51, -19, 61), "N2": (-4.4, 27.55, -10, 35),
    "D2": (-12.75, 56.7, -15, 63), "P-ACCESS": (36, 33, 43, 40),
    "B-01-FUSE": (8.35, 8.8, 14.25, -4),
    "B-01-B-02": (0, 14.2, 5.75, 18.5),
}


def draw(depth):
    scale = 10
    origin_x, origin_z = 575, 935
    elements = ['<svg xmlns="http://www.w3.org/2000/svg" width="1250" height="1140" viewBox="0 0 1250 1140">',
                '<rect width="1250" height="1140" fill="#111c22"/>',
                '<g font-family="sans-serif" fill="#e6eeea">']
    title = "Level −01  /  −5.40 m" if depth else "Level 00  /  +0.00 m and surface"
    elements.append(f'<text x="48" y="52" font-size="32" font-weight="700">ARCA · Continuity Station</text>')
    elements.append(f'<text x="48" y="82" font-size="19">{title} · XZ in world metres</text>')

    def point(x, z):
        return origin_x + x * scale, origin_z - z * scale

    def line(start, end, color, width=1, opacity=1, dash="", title=""):
        x1, y1 = point(*start)
        x2, y2 = point(*end)
        elements.append(f'<path d="M{x1} {y1}L{x2} {y2}" fill="none" stroke="{color}"'
                        f' stroke-width="{width}" opacity="{opacity}" stroke-dasharray="{dash}">'
                        f'<title>{html.escape(title)}</title></path>')

    def label(text, at, size=12, fill="#e6eeea"):
        x, y = point(*at)
        elements.append(f'<text x="{x}" y="{y}" font-size="{size}" text-anchor="middle"'
                        f' fill="{fill}">{html.escape(text)}</text>')

    def rect(id, bounds, outside=False):
        x0, x1, z0, z1 = bounds[:4]
        x, y = point(x0, z1)
        code = id.split("-", 1)[0]
        color = COLORS.get(code, "#526e69")
        elements.append(f'<rect x="{x}" y="{y}" width="{(x1-x0)*scale}" height="{(z1-z0)*scale}"'
                        f' fill="{color}" fill-opacity="{0.38 if outside else 0.54}" stroke="{color}" stroke-width="2"/>')
        if "JOIN" not in id:
            label(id, ((x0+x1)/2, (z0+z1)/2 - (0.95 if id == "Q-RETURN" else 0)),
                  9 if id in {"H-00", "T-SPINE", "Q-RETURN", "S2-LOW"} else 12)

    for x in range(-50, 56, 5):
        line((x, -15), (x, 79), "#9ab1ac", opacity=.16)
        if x % 10 == 0:
            label(str(x), (x, -17), 11, "#9ab1ac")
    for z in range(-15, 80, 5):
        line((-50, z), (55, z), "#9ab1ac", opacity=.16)
        if z % 10 == 0:
            label(str(z), (-52, z), 11, "#9ab1ac")
    for id, row in PLAN["rooms"].items():
        plant = id.startswith("T-") or id in {"S2-RETURN", "S2-LANDING", "S3-LOW"}
        if plant == depth:
            rect(id, row)
    if depth:
        rect("T-CAT DECK", [-18.8, 1, 47, 50.2], True)
    else:
        for id, bounds in (SECTOR_B | SURFACE).items():
            rect(id, bounds, id in SURFACE)
    for id, (start, end) in STAIRS.items():
        if depth and id not in {"S2", "S3"}:
            continue
        line(start, end, "#b9d8e6", 5, .75, "5 4")
        label(id, ((start[0]+end[0])/2 + 1.5, (start[1]+end[1])/2), 12)
    rooms = PLAN["rooms"]
    for id, (source, destination, axis, edge, cross, width) in PLAN["doors"].items():
        joined = [name for name in [source, destination] if name in rooms and
                  (name.startswith("T-") or name in {"S2-RETURN", "S2-LANDING", "S3-LOW"}) == depth]
        if not joined:
            continue
        a, b = cross - width/2, cross + width/2
        first, last = ((edge, a), (edge, b)) if axis == "x" else ((a, edge), (b, edge))
        line(first, last, "#c1e7d2", 3, title=f"{id} · {source} ↔ {destination}")
    if not depth:
        for route in [DUCT, *DUCT_BRANCHES]:
            for start, end in zip(route, route[1:]):
                line(start, end, "#efac69", 2, .65, "4 3")
        for id, (x, z, tag_x, tag_z) in ANCHORS.items():
            line((x, z), (tag_x, tag_z), "#d7a676", 1)
            label(id, (tag_x, tag_z + .4), fill="#f7c097")
        label("EX-07  +4.10 m", (-12, 8), fill="#f7c097")
    line((-49, -18.1), (-39, -18.1), "#c1e7d2", 3)
    label("10 m", (-44, -19.7), fill="#c1e7d2")
    elements.append('<text x="230" y="1132" font-size="13" fill="#a3b8ba">'
                    'North +Z ↑   ·   East +X →   ·   bright edges are human thresholds   ·   amber dashes are EX-07</text>')
    elements.append('</g></svg>')
    return "\n".join(elements) + "\n"


for name, plant in [("level-00", False), ("level-minus-01", True)]:
    (OUT / f"{name}.svg").write_text(draw(plant))
