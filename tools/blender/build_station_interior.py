"""Bake the shared station interior kit with Blender 4.0.2 in background mode."""

from pathlib import Path

import bpy


OUTPUT = Path(__file__).resolve().parents[2] / "arca/assets/environment/station/interior"
bpy.ops.wm.read_factory_settings(use_empty=True)


def finish(name, rgb, metallic, roughness):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    shader = material.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = (*rgb, 1.0)
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Roughness"].default_value = roughness
    return material


enamel = finish("Slate enamel", (0.061, 0.106, 0.129), 0.31, 0.47)
steel = finish("Brushed flange steel", (0.23, 0.25, 0.24), 0.66, 0.34)
ivory = finish("Warm enamel", (0.36, 0.39, 0.34), 0.17, 0.59)
black = finish("Recessed gasket", (0.022, 0.029, 0.032), 0.0, 0.82)
yellow = finish("Safety enamel", (0.47, 0.31, 0.061), 0.12, 0.49)


def box(name, size, position, material, bevel=0.008):
    """Author in ARCA's X, height, depth axes and export with Godot's up axis."""
    x, y, z = position
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(x, -z, y))
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = (size[0], size[2], size[1])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(material)
    edges = obj.modifiers.new("Pressed edges", "BEVEL")
    edges.width = bevel
    edges.segments = 1
    bpy.ops.object.modifier_apply(modifier=edges.name)
    for face in obj.data.polygons:
        face.use_smooth = True
    obj.data.use_auto_smooth = True
    normals = obj.modifiers.new("Weighted normals", "WEIGHTED_NORMAL")
    bpy.ops.object.modifier_apply(modifier=normals.name)


def export(name):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.join()
    bpy.context.object.name = name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.export_scene.gltf(
        filepath=str(OUTPUT / f"{name}.glb"), export_format="GLB", export_extras=False
    )
    bpy.ops.object.delete(use_global=False)


# 4 m finished opening. Pair a deep steel lintel with cheek plates and keep
# its lowest edge at 2.35 m so the full-width assembly clears the TPS route.
box("Header", (4.00, 0.14, 0.28), (0, 2.43, 0), enamel, 0.018)
box("Splice", (3.96, 0.034, 0.036), (0, 2.385, 0.14), steel)
for x in (-1.96, 1.96):
    box("Jamb", (0.122, 2.40, 0.26), (x, 1.20, 0), enamel, 0.014)
    box("Base shoe", (0.16, 0.30, 0.29), (x, 0.15, 0), black)
    for y in (0.34, 1.11, 2.10):
        box("Inspection bolt", (0.04, 0.038, 0.018), (x, y, 0.135), steel, 0.005)
export("service_portal")

# Duct section joins on a 2 m grid. Put its lowest point above 2.30 m when
# used over the main player lane.
box("Galvanized duct", (1.95, 0.138, 0.49), (0, -0.07, 0), ivory, 0.018)
for x in (-0.947, 0, 0.947):
    box("Seam flange", (0.047, 0.17, 0.54), (x, -0.078, 0), steel)
box("Cable support", (1.94, 0.07, 0.15), (0, -0.075, 0.345), black)
for z in (0.315, 0.35, 0.387):
    box("Insulated run", (1.98, 0.028, 0.027), (0, -0.116, z), yellow, 0.006)
export("duct_bridge")

# Flush wall cassette with layered removable panels and captive fasteners.
box("Cassette bed", (1.78, 1.71, 0.075), (0, 0.855, 0.0), black, 0.014)
box("Wash panel", (1.73, 1.01, 0.055), (0, 0.56, 0.047), enamel, 0.017)
box("Inspection panel", (1.73, 0.58, 0.045), (0, 1.375, 0.035), ivory)
box("Impact rail", (1.77, 0.047, 0.064), (0, 0.62, 0.079), steel)
for x in (-0.77, 0.77):
    for y in (0.14, 0.95, 1.60):
        box("Captive bolt", (0.032, 0.032, 0.016), (x, y, 0.072), steel, 0.004)
export("wall_cassette")

box("Intake housing", (1.23, 0.46, 0.14), (0, 0, 0), enamel, 0.022)
box("Filter cavity", (1.11, 0.36, 0.038), (0, 0, 0.075), black)
for y in (-0.14, -0.084, -0.028, 0.028, 0.084, 0.14):
    box("Louver", (1.09, 0.029, 0.055), (0, y, 0.105), steel, 0.005)
box("Pull rail", (0.25, 0.035, 0.055), (0.32, -0.204, 0.103), yellow)
export("air_intake")

# Floor-level prop. Its open sides give the rear wall a different silhouette
# from the existing desks. The front controls face local +Z.
box("Pedestal", (1.40, 0.85, 0.42), (0, 0.43, -0.043), enamel, 0.031)
box("Panel surround", (1.47, 0.32, 0.46), (0, 1.03, 0.011), enamel, 0.029)
box("Display bed", (1.30, 0.24, 0.035), (0, 1.065, 0.263), black, 0.012)
for x in (-0.49, -0.38, 0.32, 0.43, 0.54):
    box("Selector", (0.062, 0.032, 0.032), (x, 1.045, 0.291), yellow if x > 0 else steel)
for y in (0.31, 0.38, 0.45, 0.52, 0.59):
    box("Exhaust grille", (0.97, 0.026, 0.038), (0, y, 0.175), black)
box("Kicker", (1.34, 0.064, 0.052), (0, 0.09, 0.213), steel)
export("service_console")
