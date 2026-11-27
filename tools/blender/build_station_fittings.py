"""Bake the Continuity Station service fittings with Blender 4.0.2 in background mode.

Sheet 08 of docs/design/ARCA_Continuity_Station_Map_and_Interior_Guide_EN.pdf asks
for reusable, real-scale service pieces with restrained bevels, UVs and simple
collision proxies. These fittings share the S2-14 systems finishes so they sit
on the same walls as the pumps, racks and readers.

    blender -b --python-exit-code 1 --python tools/blender/build_station_fittings.py

Axes follow the area builder: X across, Y up, Z out of the wall. Wall-mounted
pieces have their origin on the wall plane (Z = 0) at their lowest point.
"""

import math
from pathlib import Path

import bpy


OUTPUT = Path(__file__).resolve().parents[2] / "arca/assets/environment/station/fittings"
OUTPUT.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)


def finish(name, rgb, metallic, roughness):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    shader = material.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = (*rgb, 1.0)
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Roughness"].default_value = roughness
    return material


# Linear values shared with build_station_systems.py and the Sheet 08 palette.
enamel = finish("Slate enamel", (0.061, 0.106, 0.129), 0.31, 0.47)
steel = finish("Brushed flange steel", (0.23, 0.25, 0.24), 0.66, 0.34)
galvanised = finish("Galvanised steel", (0.36, 0.37, 0.36), 0.72, 0.42)
ivory = finish("Warm enamel", (0.36, 0.39, 0.34), 0.17, 0.59)
black = finish("Recessed gasket", (0.022, 0.029, 0.032), 0.0, 0.82)
yellow = finish("Safety enamel", (0.47, 0.31, 0.061), 0.12, 0.49)
red = finish("Emergency enamel", (0.38, 0.045, 0.035), 0.1, 0.45)
cable_grey = finish("Cable sheath", (0.09, 0.095, 0.1), 0.0, 0.7)
cable_orange = finish("Third Energy feeder sheath", (0.42, 0.12, 0.03), 0.0, 0.62)
rubber = finish("Wheel rubber", (0.015, 0.016, 0.017), 0.0, 0.85)
worn = finish("Rubbed guard steel", (0.30, 0.30, 0.28), 0.8, 0.38)


def _finish_object(obj, material, bevel):
    obj.data.materials.append(material)
    if bevel > 0.0:
        edges = obj.modifiers.new("Pressed edges", "BEVEL")
        edges.width = bevel
        edges.segments = 1
        edges.limit_method = "ANGLE"
        bpy.ops.object.modifier_apply(modifier=edges.name)
    for face in obj.data.polygons:
        face.use_smooth = True
    obj.data.use_auto_smooth = True
    normals = obj.modifiers.new("Weighted normals", "WEIGHTED_NORMAL")
    bpy.ops.object.modifier_apply(modifier=normals.name)


def box(name, size, position, material, bevel=0.006, rotation=(0.0, 0.0, 0.0)):
    """Author in ARCA's X, height, depth axes; rotation is (x, y, z) in ARCA axes."""
    x, y, z = position
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(x, -z, y))
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = (size[0], size[2], size[1])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if any(rotation):
        obj.rotation_euler = (rotation[0], -rotation[2], rotation[1])
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    _finish_object(obj, material, bevel)
    return obj


def cylinder(name, radius, length, position, axis, material, bevel=0.004, vertices=16):
    """Cylinder along ARCA axis 'x', 'y' (up) or 'z'."""
    x, y, z = position
    rotation = {"x": (0.0, math.pi * 0.5, 0.0), "y": (0.0, 0.0, 0.0), "z": (math.pi * 0.5, 0.0, 0.0)}[axis]
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=length,
        location=(x, -z, y), rotation=rotation)
    obj = bpy.context.object
    obj.name = name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    _finish_object(obj, material, bevel)
    return obj


def torus(name, major, minor, position, axis, material):
    x, y, z = position
    rotation = {"x": (0.0, math.pi * 0.5, 0.0), "y": (0.0, 0.0, 0.0), "z": (math.pi * 0.5, 0.0, 0.0)}[axis]
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=20,
        minor_segments=8, location=(x, -z, y), rotation=rotation)
    obj = bpy.context.object
    obj.name = name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    _finish_object(obj, material, 0.0)
    return obj


def export(name):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.data.uv_layers.new(name="UV2")
    obj.data.uv_layers.active_index = 1
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")
    obj.data.uv_layers.active_index = 0
    bpy.ops.export_scene.gltf(
        filepath=str(OUTPUT / f"{name}.glb"), export_format="GLB", export_extras=False
    )
    bpy.ops.object.delete(use_global=False)


# --- Ladder cable tray, one 2.0 m bay --------------------------------------------
# Underside at Y = 0, 0.36 m out from the wall. One bracket per bay at X = -0.9 so
# runs join without doubled brackets. The cable bundle carries a single orange
# Third Energy feeder among the grey sheaths.
for side_z in (0.03, 0.37):
    box("Side rail", (2.0, 0.09, 0.012), (0, 0.045, side_z), galvanised, 0.002)
    box("Rail lip", (2.0, 0.012, 0.03), (0, 0.084, side_z + (0.012 if side_z < 0.2 else -0.012)), galvanised, 0.0)
for index in range(8):
    box("Rung", (0.03, 0.016, 0.34), (-0.875 + index * 0.25, 0.008, 0.2), galvanised, 0.002)
for index, (z, y, material) in enumerate(((0.10, 0.035, cable_grey), (0.16, 0.035, cable_grey),
        (0.22, 0.033, cable_orange), (0.28, 0.035, cable_grey), (0.13, 0.075, cable_grey), (0.25, 0.072, cable_grey))):
    cylinder("Cable", 0.019 if material is cable_grey else 0.017, 2.0, (0, y, z), "x", material, 0.0, 10)
box("Bracket arm", (0.05, 0.04, 0.40), (-0.9, -0.02, 0.2), steel, 0.004)
box("Bracket plate", (0.10, 0.22, 0.012), (-0.9, -0.06, 0.006), steel, 0.003)
box("Bracket strut", (0.03, 0.03, 0.30), (-0.9, -0.12, 0.13), steel, 0.003, rotation=(-0.62, 0.0, 0.0))
export("cable_tray")


# --- Distribution board, closed and opened for service ----------------------------
def board_carcass():
    box("Board carcass", (0.80, 1.10, 0.20), (0, 0.55, 0.10), enamel, 0.012)
    box("Board plinth gland plate", (0.70, 0.05, 0.16), (0, 1.125, 0.09), steel, 0.004)
    for index in range(3):
        cylinder("Gland", 0.032, 0.06, (-0.22 + index * 0.22, 1.17, 0.09), "y", black, 0.003, 12)
    box("Label plate", (0.34, 0.07, 0.006), (0, 1.0, 0.252), ivory, 0.002)


board_carcass()
box("Door", (0.76, 1.04, 0.035), (0, 0.55, 0.218), enamel, 0.008)
for index in range(5):
    box("Louver", (0.30, 0.012, 0.012), (0, 0.18 + index * 0.03, 0.24), black, 0.0)
box("Handle", (0.03, 0.16, 0.035), (0.32, 0.55, 0.255), yellow, 0.004)
box("Window frame", (0.44, 0.26, 0.012), (0, 0.72, 0.24), steel, 0.002)
box("Window", (0.40, 0.22, 0.008), (0, 0.72, 0.244), black, 0.0)
export("distribution_board")

board_carcass()
box("Mounting plate", (0.70, 0.98, 0.012), (0, 0.55, 0.03), galvanised, 0.0)
for row in range(4):
    box("DIN rail", (0.66, 0.035, 0.02), (0, 0.24 + row * 0.22, 0.045), steel, 0.0)
    for slot in range(12):
        removed = row == 2 and slot in (4, 5)
        if removed:
            continue
        box("Breaker", (0.045, 0.09, 0.07), (-0.27 + slot * 0.049, 0.24 + row * 0.22, 0.09), ivory, 0.002)
        box("Toggle", (0.016, 0.025, 0.02), (-0.27 + slot * 0.049, 0.25 + row * 0.22, 0.13),
            black if slot % 5 else yellow, 0.0)
box("Lockout hasp", (0.05, 0.07, 0.015), (-0.05, 0.58, 0.14), red, 0.003)
box("Lockout tag", (0.06, 0.11, 0.004), (-0.05, 0.50, 0.15), yellow, 0.0)
cylinder("Loose lead", 0.008, 0.36, (0.05, 0.40, 0.14), "y", cable_orange, 0.0, 8)
# The door stands open by 105 degrees on its left hinge.
door_angle = math.radians(105.0)
hinge = (-0.40, 0.236)
centre = (hinge[0] + math.cos(door_angle) * 0.38, hinge[1] + math.sin(door_angle) * 0.38)
box("Open door", (0.76, 1.04, 0.035), (centre[0], 0.55, centre[1]), enamel, 0.008, rotation=(0.0, -door_angle, 0.0))
export("distribution_board_open")


# --- Fire point: hose reel cabinet with a separate extinguisher -------------------
box("Cabinet", (0.70, 0.86, 0.24), (0, 0.43, 0.12), red, 0.012)
box("Window frame", (0.60, 0.62, 0.015), (0, 0.48, 0.245), steel, 0.003)
box("Window", (0.54, 0.56, 0.006), (0, 0.48, 0.25), black, 0.0)
torus("Hose reel", 0.20, 0.035, (0, 0.48, 0.13), "z", red)
cylinder("Reel hub", 0.06, 0.12, (0, 0.48, 0.13), "z", steel, 0.003)
box("Header plate", (0.70, 0.12, 0.01), (0, 0.93, 0.01), ivory, 0.002)
cylinder("Extinguisher", 0.075, 0.48, (0.52, 0.52, 0.10), "y", red, 0.006)
cylinder("Valve head", 0.03, 0.10, (0.52, 0.81, 0.10), "y", black, 0.003, 10)
box("Wall hook", (0.06, 0.08, 0.06), (0.52, 0.70, 0.03), steel, 0.003)
export("fire_point")


# --- Freight guard rail, one 2.0 m section on two posts ---------------------------
# Paint is rubbed off the face where trolleys run along it (Sheet 05).
for x in (-0.95, 0.95):
    box("Post", (0.10, 1.05, 0.10), (x, 0.525, 0), yellow, 0.01)
    box("Base plate", (0.20, 0.012, 0.20), (x, 0.006, 0), steel, 0.003)
    for y in (0.25, 0.65):
        box("Hazard band", (0.104, 0.12, 0.104), (x, y, 0), black, 0.006)
for y, height in ((0.42, 0.16), (0.92, 0.10)):
    box("Rail", (1.90, height, 0.05), (0, y, 0.0), yellow, 0.008)
    box("Rubbed face", (1.60, height * 0.62, 0.006), (0.05, y - height * 0.08, 0.027), worn, 0.0)
export("guard_rail")


# --- Flatbed platform trolley ------------------------------------------------------
box("Deck", (1.20, 0.05, 0.62), (0, 0.20, 0), steel, 0.01)
box("Deck mat", (1.12, 0.008, 0.54), (0, 0.229, 0), rubber, 0.0)
for x in (-0.48, 0.48):
    for z in (-0.24, 0.24):
        box("Caster fork", (0.05, 0.10, 0.05), (x, 0.13, z), steel, 0.004)
        cylinder("Wheel", 0.065, 0.04, (x, 0.065, z), "z", rubber, 0.004, 16)
for z in (-0.27, 0.27):
    box("Handle upright", (0.03, 0.75, 0.03), (-0.60, 0.60, z), enamel, 0.004)
box("Handle bar", (0.035, 0.035, 0.60), (-0.60, 0.97, 0), enamel, 0.005)
box("Bumper", (0.04, 0.06, 0.62), (0.61, 0.19, 0), rubber, 0.006)
export("flatbed_cart")


# --- Gate valve with handwheel and tag ---------------------------------------------
# Inline on a pipe along X (centre at origin height 0); the stem rises along Y.
cylinder("Body", 0.075, 0.20, (0, 0, 0), "x", steel, 0.006, 16)
for x in (-0.11, 0.11):
    cylinder("Flange", 0.105, 0.025, (x, 0, 0), "x", steel, 0.004, 16)
box("Bonnet", (0.09, 0.16, 0.09), (0, 0.12, 0), steel, 0.008)
cylinder("Stem", 0.012, 0.14, (0, 0.26, 0), "y", galvanised, 0.0, 8)
torus("Handwheel", 0.11, 0.012, (0, 0.32, 0), "y", red)
for angle in (0.0, math.pi / 3.0, 2.0 * math.pi / 3.0):
    box("Spoke", (0.22, 0.012, 0.012), (0, 0.32, 0), red, 0.0, rotation=(0.0, angle, 0.0))
box("Valve tag", (0.07, 0.05, 0.003), (0.05, 0.24, 0.04), yellow, 0.0)
export("gate_valve")
