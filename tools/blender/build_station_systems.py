"""Bake the S2-14 Ark-project station systems with Blender 4.0.2 in background mode.

One equipment family for the whole Continuity Station: slate enamel carcasses,
replaceable ivory modules, black recessed beds, brushed steel fasteners and
safety-yellow handling points. The Godot area builder adds the live screens,
labels and Third Energy emission on top of these shells.

    blender -b --python-exit-code 1 --python tools/blender/build_station_systems.py
"""

import math
from pathlib import Path

import bpy


OUTPUT = Path(__file__).resolve().parents[2] / "arca/assets/environment/station/systems"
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


# Same linear values as the EXT-02 interior kit so both families match.
enamel = finish("Slate enamel", (0.061, 0.106, 0.129), 0.31, 0.47)
steel = finish("Brushed flange steel", (0.23, 0.25, 0.24), 0.66, 0.34)
ivory = finish("Warm enamel", (0.36, 0.39, 0.34), 0.17, 0.59)
black = finish("Recessed gasket", (0.022, 0.029, 0.032), 0.0, 0.82)
yellow = finish("Safety enamel", (0.47, 0.31, 0.061), 0.12, 0.49)
rust = finish("Oxidised steel", (0.13, 0.085, 0.06), 0.35, 0.86)
ceramic = finish("Insulator ceramic", (0.52, 0.53, 0.48), 0.0, 0.36)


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


def box(name, size, position, material, bevel=0.008, tilt=0.0):
    """Author in ARCA's X, height, depth axes. `tilt` leans the top toward -Z (radians)."""
    x, y, z = position
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(x, -z, y))
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = (size[0], size[2], size[1])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if tilt:
        obj.rotation_euler = (-tilt, 0.0, 0.0)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    _finish_object(obj, material, bevel)
    return obj


def cylinder(name, radius, length, position, axis, material, bevel=0.006, vertices=20):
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


def export(name):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    # Second UV channel so a later LightmapGI trial can reuse these shells.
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


# --- Habitat supervision rack --------------------------------------------------
# Floor-standing, 0.96 m wide, 2.12 m tall, controls face local +Z. Three
# raked display beds (habitat, reserve, portal link) over a row of replaceable
# telemetry modules. The builder mounts instrument displays on the beds.
box("Plinth", (0.92, 0.10, 0.58), (0, 0.05, -0.02), black, 0.01)
box("Carcass", (0.96, 1.90, 0.62), (0, 1.05, -0.03), enamel, 0.028)
box("Hood", (1.00, 0.12, 0.70), (0, 2.06, 0.0), enamel, 0.03)
box("Hood vent", (0.80, 0.03, 0.05), (0, 2.03, 0.352), black, 0.004)
for index, y in enumerate((1.80, 1.48)):
    box("Display bezel", (0.86, 0.29, 0.07), (0, y, 0.30), enamel, 0.018, tilt=0.20)
    box("Display bed", (0.78, 0.23, 0.02), (0, y, 0.335), black, 0.004, tilt=0.20)
box("Module shelf", (0.90, 0.035, 0.16), (0, 1.25, 0.33), steel, 0.006)
for index in range(6):
    x = -0.375 + index * 0.15
    box("Module", (0.13, 0.30, 0.04), (x, 1.07, 0.305), ivory, 0.007)
    box("Module pull", (0.06, 0.022, 0.025), (x, 0.94, 0.33), yellow if index in (1, 4) else steel, 0.004)
    box("Module window", (0.07, 0.05, 0.006), (x, 1.15, 0.327), black, 0.002)
box("Control ledge", (0.92, 0.06, 0.24), (0, 0.86, 0.36), enamel, 0.02, tilt=-0.25)
for x in (-0.33, -0.22, -0.11, 0.16, 0.27):
    box("Selector", (0.055, 0.03, 0.03), (x, 0.90, 0.43), yellow if x > 0 else steel, 0.004)
for y in (0.22, 0.30, 0.38, 0.46, 0.54, 0.62):
    box("Cooling louvre", (0.78, 0.024, 0.04), (0, y, 0.29), black, 0.004)
for x in (-0.44, 0.44):
    for y in (0.20, 1.00, 1.86):
        box("Captive bolt", (0.03, 0.03, 0.014), (x, y, 0.288), steel, 0.004)
cylinder("Cable gland", 0.05, 0.06, (0.34, 2.14, -0.14), "y", steel)
cylinder("Service conduit", 0.034, 0.48, (0.34, 2.40, -0.14), "y", black)
export("habitat_rack")

# --- Badge terminal ---------------------------------------------------------
# Wall-hung security reader of the same family. Root at the wall plane, card
# slot at 1.30 m, faces local +Z.
box("Backplate", (0.30, 0.52, 0.035), (0, 1.22, 0.018), enamel, 0.01)
box("Body", (0.24, 0.40, 0.11), (0, 1.24, 0.09), enamel, 0.02)
box("Visor", (0.26, 0.045, 0.06), (0, 1.47, 0.13), enamel, 0.012, tilt=-0.4)
box("Screen bed", (0.17, 0.10, 0.012), (0, 1.38, 0.148), black, 0.003)
box("Slot bezel", (0.18, 0.06, 0.03), (0, 1.27, 0.155), yellow, 0.006)
box("Card slot", (0.13, 0.012, 0.03), (0, 1.27, 0.165), black, 0.0)
for row in range(3):
    for col in range(3):
        box("Key", (0.032, 0.026, 0.012), (-0.045 + col * 0.045, 1.18 - row * 0.034, 0.149), steel, 0.003)
cylinder("Armoured conduit", 0.018, 0.70, (0.11, 0.62, 0.03), "y", steel)
box("Conduit clamp", (0.06, 0.03, 0.05), (0.11, 0.40, 0.03), black, 0.004)
export("badge_terminal")

# --- Transfer pump under service --------------------------------------------
# A Third Energy coolant transfer skid with its coupling guard removed. 2.1 m
# long along local X and 0.72 m deep, the service face toward local +Z. The builder adds the
# conductor emission ring and the guard lying on the floor.
box("Skid", (2.10, 0.16, 0.72), (0, 0.08, 0), steel, 0.012)
for x in (-0.95, 0.95):
    box("Lifting lug", (0.12, 0.10, 0.06), (x, 0.19, 0.34), yellow, 0.01)
box("Motor foot", (0.70, 0.18, 0.56), (-0.48, 0.25, 0), enamel, 0.02)
cylinder("Motor frame", 0.30, 0.82, (-0.48, 0.66, 0), "x", enamel, 0.012, 28)
for index in range(7):
    cylinder("Cooling fin", 0.315, 0.025, (-0.80 + index * 0.1, 0.66, 0), "x", enamel, 0.003, 28)
cylinder("Fan cowl", 0.31, 0.10, (-0.94, 0.66, 0), "x", black, 0.01, 28)
box("Terminal box", (0.26, 0.20, 0.22), (-0.48, 1.03, 0.04), enamel, 0.012)
cylinder("Shaft", 0.045, 0.40, (0.07, 0.66, 0), "x", steel, 0.003)
cylinder("Coupling hub", 0.11, 0.12, (0.07, 0.66, 0), "x", rust, 0.006)
box("Guard base", (0.40, 0.04, 0.46), (0.07, 0.36, 0), yellow, 0.006)
box("Volute foot", (0.56, 0.22, 0.5), (0.58, 0.27, 0), enamel, 0.02)
cylinder("Volute", 0.36, 0.34, (0.58, 0.66, 0), "x", enamel, 0.016, 28)
cylinder("Volute cover", 0.30, 0.06, (0.78, 0.66, 0), "x", steel, 0.008, 28)
cylinder("Suction neck", 0.11, 0.30, (0.92, 0.66, 0), "x", steel, 0.006)
cylinder("Suction flange", 0.17, 0.04, (1.03, 0.66, 0), "x", steel, 0.004)
cylinder("Discharge riser", 0.10, 0.92, (0.58, 1.36, 0), "y", steel, 0.006)
cylinder("Discharge flange", 0.16, 0.04, (0.58, 1.06, 0), "y", rust, 0.004)
cylinder("Top flange", 0.16, 0.04, (0.58, 1.80, 0), "y", steel, 0.004)
for angle in range(8):
    a = angle * math.pi / 4.0
    cylinder("Flange bolt", 0.014, 0.07, (0.58 + 0.13 * math.cos(a), 1.06, 0.13 * math.sin(a)), "y", steel, 0.0, 8)
# Diagnostic tap: a ceramic stand-off and a test lead block on the service face.
box("Test block", (0.22, 0.16, 0.08), (0.3, 1.02, 0.30), black, 0.008)
cylinder("Insulator", 0.05, 0.16, (0.58, 1.02, 0.12), "z", ceramic, 0.006)
export("transfer_pump")

# --- Freight transport portal -----------------------------------------------
# Heavy guide frame for a 3.0 m transport opening under a 2.65 m soffit. Root on
# the floor at the opening centre, gate face toward local +Z. The header
# underside matches the 2.40 m station door head. Protected rams stand in front
# of the columns so the frame fits a 4.0 m gallery.
for side in (-1, 1):
    x = side * 1.70
    box("Guide column", (0.38, 2.62, 0.40), (x, 1.31, 0), enamel, 0.03)
    box("Guide channel", (0.10, 2.40, 0.14), (x - side * 0.16, 1.20, 0.12), black, 0.008)
    box("Guide wear strip", (0.03, 2.30, 0.05), (x - side * 0.14, 1.18, 0.17), steel, 0.004)
    box("Column foot", (0.50, 0.14, 0.52), (x, 0.07, 0.02), steel, 0.012)
    for index, y in enumerate((0.10, 0.26, 0.42, 0.58)):
        box("Chevron", (0.36, 0.13, 0.02), (x, y + 0.06, 0.205), yellow if index % 2 == 0 else black, 0.004)
    # Protected actuator: a vertical ram inside a safety cage on the column face.
    rx = x + side * 0.02
    cylinder("Ram barrel", 0.065, 1.05, (rx, 1.35, 0.33), "y", steel, 0.006)
    cylinder("Ram rod", 0.03, 0.42, (rx, 2.08, 0.33), "y", steel, 0.003)
    cylinder("Ram gland", 0.082, 0.07, (rx, 1.87, 0.33), "y", rust, 0.004)
    box("Ram foot bracket", (0.22, 0.09, 0.20), (rx, 0.80, 0.27), enamel, 0.012)
    box("Ram head bracket", (0.22, 0.09, 0.20), (rx, 2.30, 0.27), enamel, 0.012)
    for y in (1.0, 1.45, 1.9):
        box("Cage hoop", (0.22, 0.026, 0.22), (rx, y, 0.33), yellow, 0.004)
    for dx in (-0.1, 0.1):
        box("Cage bar", (0.022, 1.05, 0.022), (rx + dx, 1.45, 0.43), yellow, 0.002)
    box("Access panel", (0.24, 0.44, 0.02), (x, 1.62, 0.205), ivory, 0.006)
box("Header beam", (3.78, 0.24, 0.44), (0, 2.52, 0), enamel, 0.025)
box("Header lip", (3.00, 0.05, 0.08), (0, 2.425, 0.20), steel, 0.006)
box("Drive housing", (1.10, 0.20, 0.16), (0, 2.52, 0.29), enamel, 0.02)
box("Drive vent", (0.80, 0.08, 0.02), (0, 2.52, 0.375), black, 0.003)
for x in (-1.45, -1.05, 1.05, 1.45):
    box("Hazard stripe", (0.16, 0.12, 0.02), (x, 2.52, 0.225), yellow, 0.003)
export("freight_portal")

# --- Transport status panel -------------------------------------------------
# Wall-mounted, 1.10 m wide. Root at the wall plane, centre at local origin.
box("Panel frame", (1.10, 0.62, 0.07), (0, 0, 0.035), enamel, 0.02)
box("Panel bed", (1.00, 0.44, 0.02), (0, 0.035, 0.075), black, 0.004)
box("Panel sill", (1.06, 0.05, 0.10), (0, -0.28, 0.06), steel, 0.008)
for x in (-0.35, -0.2, -0.05):
    box("Indicator cup", (0.08, 0.035, 0.04), (x, -0.21, 0.08), black, 0.004)
box("Call key", (0.10, 0.05, 0.035), (0.36, -0.21, 0.085), yellow, 0.006)
for x in (-0.52, 0.52):
    for y in (-0.27, 0.27):
        box("Panel bolt", (0.026, 0.026, 0.014), (x, y, 0.075), steel, 0.003)
export("status_panel")

# === Interrupted-evacuation set dressing (S2-14 second pass) =================

orange = finish("Load beam enamel", (0.52, 0.17, 0.035), 0.1, 0.52)
timber = finish("Pallet timber", (0.21, 0.13, 0.07), 0.0, 0.88)
plastic = finish("Feed drum plastic", (0.12, 0.2, 0.11), 0.0, 0.62)

# --- Service island -----------------------------------------------------------
# Shell that encloses the inherited 2.4 x 1.7 x 1.6 m cover blocks of the
# maintenance room. Drawer banks on both long faces, louvred ends, kick recess
# and steel corner guards. The inherited trim top stays the worktop.
box("Island carcass", (2.43, 1.62, 1.63), (0, 0.85, 0), enamel, 0.02)
box("Kick recess", (2.36, 0.10, 1.56), (0, 0.05, 0), black, 0.005)
for side in (-1, 1):
    z = side * 0.818
    for col in range(3):
        x = -0.78 + col * 0.78
        for row in range(4):
            y = 0.30 + row * 0.33
            box("Drawer", (0.72, 0.29, 0.02), (x, y, z), ivory if row % 2 == 0 else enamel, 0.006)
            box("Drawer pull", (0.22, 0.03, 0.03), (x, y + 0.09, z + side * 0.02), yellow if (row == 1 and col == 0) else steel, 0.004)
            box("Label slot", (0.12, 0.04, 0.006), (x - 0.22, y + 0.08, z + side * 0.012), black, 0.0)
    box("Bumper rail", (2.40, 0.05, 0.05), (0, 1.52, z + side * 0.01), steel, 0.006)
for side in (-1, 1):
    x = side * 1.218
    for y in (0.45, 0.56, 0.67, 0.78, 0.89, 1.00):
        box("End louvre", (0.02, 0.035, 1.20), (x, y, 0), black, 0.003)
    box("End plate", (0.012, 0.30, 1.30), (x, 1.32, 0), ivory, 0.004)
for x in (-1.21, 1.21):
    for z in (-0.81, 0.81):
        box("Corner guard", (0.06, 1.60, 0.06), (x, 0.84, z), steel, 0.008)
export("service_island")

# --- Wall service bench -----------------------------------------------------
# 1.30 m wall bench, 0.55 m deep, worktop at 0.92 m. Root at the wall plane,
# work face toward local +Z. Pegboard above the worktop.
box("Worktop", (1.30, 0.05, 0.55), (0, 0.895, 0.275), steel, 0.01)
box("Worktop lip", (1.30, 0.04, 0.03), (0, 0.935, 0.535), steel, 0.004)
box("Drawer pedestal", (0.46, 0.82, 0.50), (0.38, 0.43, 0.25), enamel, 0.015)
for y in (0.24, 0.48, 0.72):
    box("Pedestal drawer", (0.42, 0.20, 0.02), (0.38, y, 0.505), ivory, 0.005)
    box("Pedestal pull", (0.16, 0.025, 0.025), (0.38, y + 0.06, 0.52), steel, 0.004)
box("Leg", (0.05, 0.87, 0.05), (-0.60, 0.435, 0.49), steel, 0.006)
box("Shelf", (0.70, 0.03, 0.46), (-0.27, 0.22, 0.25), steel, 0.004)
box("Pegboard", (1.24, 0.70, 0.025), (0, 1.42, 0.013), ivory, 0.006)
for row in range(5):
    for col in range(12):
        box("Peg hole", (0.012, 0.012, 0.004), (-0.55 + col * 0.1, 1.15 + row * 0.13, 0.027), black, 0.0)
box("Hanging spanner", (0.03, 0.26, 0.012), (-0.40, 1.43, 0.035), steel, 0.003)
box("Hanging spanner", (0.03, 0.21, 0.012), (-0.33, 1.45, 0.035), steel, 0.003)
box("Hanging gauge", (0.11, 0.11, 0.03), (0.12, 1.50, 0.04), black, 0.008)
box("Empty tool outline", (0.05, 0.30, 0.004), (-0.20, 1.40, 0.027), yellow, 0.0)
box("Empty tool outline", (0.24, 0.05, 0.004), (0.40, 1.30, 0.027), yellow, 0.0)
export("service_bench")

# --- Access-control counter -------------------------------------------------
# Replaces a 1.5 x 1.0 x 1.0 m corridor crate envelope. Counter top at 1.02 m,
# officer side toward local -Z, the visitor side and inspection slot toward +Z.
box("Counter body", (1.48, 0.96, 0.92), (0, 0.48, -0.03), enamel, 0.02)
box("Counter top", (1.54, 0.05, 1.0), (0, 0.985, 0), steel, 0.012)
box("Visitor ledge", (1.40, 0.04, 0.18), (0, 0.84, 0.50), steel, 0.006)
box("Kick", (1.44, 0.09, 0.02), (0, 0.045, 0.43), black, 0.004)
box("Front panel", (1.30, 0.62, 0.02), (0, 0.48, 0.435), ivory, 0.008)
box("Inspection tray", (0.40, 0.05, 0.30), (0.35, 1.035, 0.22), black, 0.006)
for x in (-0.72, 0.72):
    box("Screen post", (0.05, 0.62, 0.05), (x, 1.32, 0.05), steel, 0.006)
box("Screen rail", (1.49, 0.04, 0.06), (0, 1.63, 0.05), steel, 0.006)
box("Pass slot frame", (0.42, 0.04, 0.07), (0.35, 1.08, 0.05), yellow, 0.004)
box("Officer kneehole", (0.60, 0.70, 0.30), (-0.35, 0.40, -0.36), black, 0.004)
export("checkpoint_counter")

# --- Pallet racking ---------------------------------------------------------
# 3.6 m run, 0.58 m deep, beams at 0.15 and 1.15 m. Root at the wall plane,
# aisle face toward local +Z.
for x in (-1.78, 0.0, 1.78):
    for z in (0.04, 0.54):
        box("Upright", (0.08, 2.05, 0.06), (x, 1.025, z), enamel, 0.008)
    for y in (0.4, 1.0, 1.6):
        box("Brace", (0.04, 0.03, 0.50), (x, y, 0.29), enamel, 0.003)
    box("Base plate", (0.16, 0.02, 0.62), (x, 0.01, 0.29), steel, 0.003)
for y in (0.15, 1.15):
    for z in (0.04, 0.54):
        box("Load beam", (3.60, 0.10, 0.05), (0, y, z), orange, 0.008)
    box("Wire deck", (3.52, 0.02, 0.50), (0, y + 0.06, 0.29), steel, 0.002)
box("Upright guard", (0.22, 0.40, 0.22), (1.78, 0.20, 0.58), yellow, 0.01)
export("pallet_rack")

# --- Pallet jack with pallet ------------------------------------------------
# Pallet 1.2 x 0.8 m on the forks, handle toward local +X. Root on the floor at
# the pallet centre.
for z in (-0.33, 0.0, 0.33):
    box("Pallet stringer", (1.20, 0.10, 0.10), (0, 0.14, z), timber, 0.006)
for x in (-0.52, -0.26, 0.0, 0.26, 0.52):
    box("Pallet deck board", (0.14, 0.022, 0.80), (x, 0.20, 0), timber, 0.004)
for x in (-0.5, 0.0, 0.5):
    box("Pallet bottom board", (0.14, 0.022, 0.80), (x, 0.08, 0), timber, 0.004)
for z in (-0.2, 0.2):
    box("Fork", (1.15, 0.05, 0.16), (0.02, 0.045, z), yellow, 0.008)
box("Pump housing", (0.22, 0.30, 0.50), (0.70, 0.22, 0), yellow, 0.02)
cylinder("Steer wheel", 0.09, 0.08, (0.70, 0.09, 0), "z", black, 0.004)
cylinder("Hydraulic ram", 0.04, 0.30, (0.70, 0.48, 0), "y", steel, 0.003)
box("Handle shaft", (0.04, 0.80, 0.04), (0.92, 0.80, 0), steel, 0.004)
box("Handle grip", (0.04, 0.04, 0.38), (1.06, 1.17, 0), black, 0.006)
export("pallet_jack")

# --- Live-feed container ----------------------------------------------------
# 1.00 x 0.80 x 0.60 m sealed feed tote with ribs and strap anchors.
box("Tote body", (1.00, 0.72, 0.60), (0, 0.40, 0), plastic, 0.03)
box("Tote lid", (1.04, 0.06, 0.64), (0, 0.79, 0), plastic, 0.02)
for x in (-0.36, 0.0, 0.36):
    box("Rib", (0.05, 0.62, 0.62), (x, 0.40, 0), plastic, 0.01)
box("Foot", (0.96, 0.05, 0.56), (0, 0.025, 0), black, 0.005)
for x in (-0.45, 0.45):
    box("Strap anchor", (0.06, 0.05, 0.06), (x, 0.70, 0.31), steel, 0.004)
box("Label plate", (0.24, 0.14, 0.006), (-0.18, 0.48, 0.303), ivory, 0.002)
export("feed_container")
