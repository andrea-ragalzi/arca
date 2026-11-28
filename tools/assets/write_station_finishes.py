"""Write the shared station finish library (Godot .tres) used by the GLB material remap.

Each finish is a world-triplanar PBR material built from CC0 maps already in the
project, so Blender assets need no per-asset UV unwrap to receive surface detail.

    python3 -I tools/assets/write_station_finishes.py
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "arca/assets/environment/station/finishes"
T = "res://arca/assets/environment/station/textures/"
O = "res://arca/assets/environment/office/"

PANEL = {"albedo": T + "panel_blue/albedo.jpg", "normal": T + "panel_blue/normal.png", "orm": T + "panel_blue/orm.png"}
PAINT = {"albedo": O + "paint_color.jpg", "normal": O + "paint_normal.jpg", "orm": O + "paint_arm.jpg"}
IMPERFECT = {"albedo": T + "imperfections/albedo.jpg", "normal": T + "imperfections/normal.png", "orm": T + "imperfections/orm.png"}
RUST = {"albedo": T + "rust/albedo.jpg", "normal": T + "rust/normal.png", "orm": T + "rust/orm.png"}


def finish(name, title, color, metallic=0.0, roughness=0.6, maps=None, scale=1.0, normal=0.5, extra=""):
    color = tuple(color) + ((1.0,) if len(color) == 3 else ())
    resources, body = [], []
    for index, key in enumerate(("albedo", "normal", "orm"), start=1):
        if not maps or key not in maps:
            continue
        resources.append(f'[ext_resource type="Texture2D" path="{maps[key]}" id="{index}"]')
        if key == "albedo":
            body.append(f'albedo_texture = ExtResource("{index}")')
        elif key == "normal":
            body += ["normal_enabled = true", f"normal_scale = {normal}", f'normal_texture = ExtResource("{index}")']
        else:
            body.append(f'orm_texture = ExtResource("{index}")')
    kind = "ORMMaterial3D" if maps else "StandardMaterial3D"
    lines = [f'resource_name = "{title}"', "albedo_color = Color(%g, %g, %g, %g)" % color,
        f"metallic = {metallic}", f"roughness = {roughness}"] + body
    if maps:
        lines += [f"uv1_scale = Vector3({scale}, {scale}, {scale})", "uv1_triplanar = true", "uv1_world_triplanar = true"]
    if extra:
        lines.append(extra)
    head = f'[gd_resource type="{kind}" load_steps={len(resources) + 1} format=3]\n\n'
    head += "\n".join(resources) + ("\n\n" if resources else "")
    (OUT / f"{name}.tres").write_text(head + "[resource]\n" + "\n".join(lines) + "\n")


def emissive(color, energy):
    return f"emission_enabled = true\nemission = Color({color[0]}, {color[1]}, {color[2]}, 1)\nemission_energy_multiplier = {energy}"


OUT.mkdir(parents=True, exist_ok=True)
finish("slate_enamel", "Slate enamel, worn", (0.30, 0.38, 0.42), 0.3, 0.55, PANEL, 1.3, 0.45)
finish("warm_enamel", "Warm enamel, handled", (0.66, 0.67, 0.60), 0.1, 0.6, PAINT, 1.4, 0.35)
finish("brushed_steel", "Brushed steel, handled", (0.50, 0.52, 0.50), 0.75, 0.42, IMPERFECT, 1.6, 0.3)
finish("galvanised_steel", "Galvanised steel", (0.58, 0.60, 0.58), 0.7, 0.5, IMPERFECT, 1.1, 0.25)
finish("rubber", "Black rubber and gasket", (0.035, 0.04, 0.045), 0.0, 0.86, IMPERFECT, 1.8, 0.2)
finish("safety_enamel", "Safety enamel, chipped", (0.86, 0.62, 0.13), 0.1, 0.55, PAINT, 1.5, 0.4)
finish("orange_enamel", "Load beam enamel", (0.82, 0.30, 0.07), 0.1, 0.55, PAINT, 1.5, 0.4)
finish("red_enamel", "Emergency enamel", (0.62, 0.08, 0.06), 0.1, 0.5, PAINT, 1.5, 0.35)
finish("timber", "Pallet timber", (0.52, 0.38, 0.24), 0.0, 0.88, RUST, 1.0, 0.25)
finish("cardboard", "Corrugated board", (0.52, 0.40, 0.26), 0.0, 0.92, PAINT, 2.0, 0.2)
finish("shrink_wrap", "Shrink wrap", (0.80, 0.84, 0.86, 0.42), 0.0, 0.18, None, extra="transparency = 1\ncull_mode = 2")
finish("drum_blue", "Drum polyethylene", (0.08, 0.20, 0.44), 0.0, 0.5, IMPERFECT, 1.3, 0.2)
finish("pipe_green", "Pipe enamel, water", (0.20, 0.36, 0.24), 0.25, 0.5, PANEL, 1.6, 0.35)
finish("pipe_blue", "Pipe enamel, air", (0.26, 0.40, 0.56), 0.25, 0.5, PANEL, 1.6, 0.35)
finish("copper", "Copper line", (0.72, 0.40, 0.26), 0.85, 0.38, IMPERFECT, 2.0, 0.2)
finish("brass", "Brass fitting", (0.70, 0.55, 0.25), 0.85, 0.35)
finish("paper", "Office paper", (0.80, 0.79, 0.73), 0.0, 0.9)
finish("fabric_orange", "High-visibility textile", (0.85, 0.32, 0.06), 0.0, 0.92, PAINT, 3.0, 0.5)
finish("fabric_navy", "Workwear textile", (0.10, 0.13, 0.20), 0.0, 0.95, PAINT, 3.0, 0.5)
finish("glass", "Cabinet glass", (0.55, 0.64, 0.66, 0.22), 0.2, 0.06, extra="transparency = 1")
finish("screen_dark", "Dead screen glass", (0.015, 0.02, 0.022), 0.2, 0.12)
# screen_live.tres is a ShaderMaterial (surveillance_feed.gdshader) kept by hand.
finish("screen_amber", "Amber monitor phosphor", (0.09, 0.06, 0.02), 0.0, 0.25, extra=emissive((0.85, 0.55, 0.16), 0.8))
finish("lamp_red", "Red status lamp", (0.5, 0.06, 0.04), 0.0, 0.3, extra=emissive((0.95, 0.12, 0.08), 1.6))
finish("lamp_green", "Green status lamp", (0.05, 0.4, 0.15), 0.0, 0.3, extra=emissive((0.15, 0.95, 0.38), 1.4))
finish("lamp_amber", "Amber beacon", (0.5, 0.3, 0.05), 0.0, 0.3, extra=emissive((1.0, 0.62, 0.12), 1.2))
finish("plastic_grey", "Moulded polymer", (0.34, 0.36, 0.36), 0.0, 0.62, IMPERFECT, 2.0, 0.2)
finish("plastic_green", "Feed drum plastic", (0.20, 0.32, 0.18), 0.0, 0.62, IMPERFECT, 1.6, 0.2)
print("Wrote", len(list(OUT.glob("*.tres"))), "finishes to", OUT.relative_to(ROOT))
