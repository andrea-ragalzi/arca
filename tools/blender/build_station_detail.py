"""Bake the S2-CONSOLIDATION station detail family with Blender 4.0.2 in background mode.

Furniture, equipment, consumables and infrastructure that make the Continuity
Station read as a workplace used every day before the incident: maintenance
storage and electrical sections, the security operators' post, the B-04
logistics floor, and shared overhead and wall services.

Material names match the import remap in tools/assets/remap_glb_materials.py,
which binds them to the world-triplanar finishes in
arca/assets/environment/station/finishes/. Geometry only carries flat
placeholder colours.

    blender -b --python-exit-code 1 --python tools/blender/build_station_detail.py

ARCA axes: X width, Y up, Z depth. Wall-mounted assets have their root on the
wall plane and face local +Z. Floor assets have their root on the floor at the
footprint centre.
"""

import math
import random
from pathlib import Path

import bpy


OUTPUT = Path(__file__).resolve().parents[2] / "arca/assets/environment/station/detail"
OUTPUT.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
rng = random.Random(1999)


def finish(name, rgb, metallic=0.0, roughness=0.6):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    shader = material.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = (*rgb, 1.0)
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Roughness"].default_value = roughness
    return material


enamel = finish("Slate enamel", (0.061, 0.106, 0.129), 0.31, 0.47)
ivory = finish("Warm enamel", (0.36, 0.39, 0.34), 0.17, 0.59)
steel = finish("Brushed flange steel", (0.23, 0.25, 0.24), 0.66, 0.34)
galv = finish("Galvanised steel", (0.32, 0.34, 0.33), 0.7, 0.45)
black = finish("Recessed gasket", (0.022, 0.029, 0.032), 0.0, 0.82)
yellow = finish("Safety enamel", (0.47, 0.31, 0.061), 0.12, 0.49)
orange = finish("Load beam enamel", (0.52, 0.17, 0.035), 0.1, 0.52)
red = finish("Emergency enamel", (0.45, 0.04, 0.03), 0.1, 0.5)
timber = finish("Pallet timber", (0.21, 0.13, 0.07), 0.0, 0.88)
board = finish("Corrugated board", (0.27, 0.18, 0.09), 0.0, 0.92)
wrap = finish("Shrink wrap", (0.6, 0.65, 0.68), 0.0, 0.2)
drum = finish("Drum polyethylene", (0.02, 0.06, 0.2), 0.0, 0.5)
pipe_water = finish("Pipe enamel water", (0.05, 0.14, 0.07), 0.25, 0.5)
pipe_air = finish("Pipe enamel air", (0.06, 0.15, 0.3), 0.25, 0.5)
copper = finish("Copper line", (0.5, 0.2, 0.1), 0.85, 0.38)
brass = finish("Brass fitting", (0.45, 0.3, 0.08), 0.85, 0.35)
paper = finish("Office paper", (0.62, 0.6, 0.53), 0.0, 0.9)
hivis = finish("High-visibility textile", (0.7, 0.12, 0.01), 0.0, 0.92)
navy = finish("Workwear textile", (0.02, 0.025, 0.05), 0.0, 0.95)
glass = finish("Cabinet glass", (0.3, 0.4, 0.42), 0.2, 0.06)
dead = finish("Dead screen", (0.004, 0.006, 0.007), 0.2, 0.12)
live = finish("Live screen", (0.05, 0.3, 0.27), 0.0, 0.25)
amber = finish("Amber screen", (0.6, 0.3, 0.04), 0.0, 0.25)
lamp_r = finish("Red lamp", (0.8, 0.02, 0.01), 0.0, 0.3)
lamp_g = finish("Green lamp", (0.02, 0.8, 0.12), 0.0, 0.3)
lamp_a = finish("Amber lamp", (0.9, 0.4, 0.02), 0.0, 0.3)
polymer = finish("Moulded polymer", (0.1, 0.11, 0.11), 0.0, 0.62)
feed = finish("Feed drum plastic", (0.12, 0.2, 0.11), 0.0, 0.62)
rust = finish("Oxidised steel", (0.13, 0.085, 0.06), 0.35, 0.86)
ceramic = finish("Insulator ceramic", (0.52, 0.53, 0.48), 0.0, 0.36)


SCREENS = {"Live screen"}


def _screen_face(obj):
    """Full 0-1 UVs on every face and a per-screen channel in vertex colour R
    for the surveillance feed shader."""
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.reset()
    bpy.ops.object.mode_set(mode="OBJECT")
    layer = obj.data.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    channel = rng.random()
    for value in layer.data:
        value.color = (channel, 0.0, 0.0, 1.0)


def _finish_object(obj, material, bevel):
    obj.data.materials.append(material)
    if material.name in SCREENS:
        _screen_face(obj)
        return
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


def _place(obj, position, yaw=0.0, tilt=0.0, roll=0.0):
    x, y, z = position
    obj.rotation_euler = (-tilt, roll, math.radians(yaw))
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    obj.location = (x, -z, y)


def box(name, size, position, material, bevel=0.006, yaw=0.0, tilt=0.0, roll=0.0):
    """Box in ARCA axes. `yaw` turns about +Y in degrees, `tilt` leans the top toward -Z (radians)."""
    bpy.ops.mesh.primitive_cube_add(size=1.0)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = (size[0], size[2], size[1])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    _place(obj, position, yaw, tilt, roll)
    _finish_object(obj, material, bevel)
    return obj


def cylinder(name, radius, length, position, axis, material, bevel=0.004, vertices=16, yaw=0.0):
    """Cylinder along ARCA axis 'x', 'y' (up) or 'z', then turned by `yaw` degrees."""
    rotation = {"x": (0.0, math.pi * 0.5, 0.0), "y": (0.0, 0.0, 0.0), "z": (math.pi * 0.5, 0.0, 0.0)}[axis]
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=length, rotation=rotation)
    obj = bpy.context.object
    obj.name = name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    _place(obj, position, yaw)
    _finish_object(obj, material, bevel)
    return obj


def torus(name, major, minor, position, axis, material, segments=20):
    rotation = {"x": (0.0, math.pi * 0.5, 0.0), "y": (0.0, 0.0, 0.0), "z": (math.pi * 0.5, 0.0, 0.0)}[axis]
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=segments,
        minor_segments=8, rotation=rotation)
    obj = bpy.context.object
    obj.name = name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    _place(obj, position)
    _finish_object(obj, material, 0.0)
    return obj


def sphere(name, radius, position, material, scale=(1.0, 1.0, 1.0), segments=14):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=radius, segments=segments, ring_count=segments // 2)
    obj = bpy.context.object
    obj.name = name
    obj.scale = (scale[0], scale[2], scale[1])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    _place(obj, position)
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
    bpy.ops.export_scene.gltf(filepath=str(OUTPUT / f"{name}.glb"), export_format="GLB", export_extras=False,
        export_colors=True)
    bpy.ops.object.delete(use_global=False)


def caster(x, z, height=0.1):
    box("Caster fork", (0.04, height * 0.6, 0.05), (x, height * 0.7, z), galv, 0.004)
    cylinder("Caster wheel", height * 0.38, 0.03, (x, height * 0.38, z), "x", black, 0.003, 12)


def pallet(y=0.0):
    """EUR pallet 1.2 x 0.8 m, deck at y + 0.144."""
    for z in (-0.35, 0.0, 0.35):
        box("Pallet block row", (1.2, 0.078, 0.1), (0, y + 0.083, z), timber, 0.004)
    for x in (-0.53, -0.35, -0.17, 0.0, 0.17, 0.35, 0.53):
        box("Pallet top board", (0.12, 0.022, 0.8), (x, y + 0.133, 0), timber, 0.003)
    for x in (-0.5, 0.0, 0.5):
        box("Pallet bottom board", (0.14, 0.022, 0.8), (x, y + 0.011, 0), timber, 0.003)
    for x in (-0.55, 0.0, 0.55):
        for z in (-0.35, 0.0, 0.35):
            box("Pallet block", (0.1, 0.078, 0.1), (x, y + 0.061, z), timber, 0.004)
    return y + 0.144


def carton(size, position, yaw=0.0, label=True):
    box("Carton", size, position, board, 0.006, yaw)
    box("Carton tape", (size[0] + 0.004, 0.004, 0.05), (position[0], position[1] + size[1] * 0.5, position[2]), wrap, 0.0, yaw)
    if label:
        c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
        offset = size[2] * 0.5 + 0.002
        box("Carton label", (min(0.12, size[0] * 0.5), 0.07, 0.002),
            (position[0] + s * offset, position[1] + 0.02, position[2] + c * offset), paper, 0.0, yaw)


def binder(x, y, z, depth, color, yaw=0.0, width=0.055):
    box("Binder", (width, 0.31, depth), (x, y + 0.155, z), color, 0.004, yaw)
    box("Binder label", (width * 0.6, 0.08, 0.002), (x, y + 0.2, z + depth * 0.5 + 0.001), paper, 0.0, yaw)


# =============================================================================
# B-01 maintenance
# =============================================================================

# --- Roller tool chest --------------------------------------------------------
# 0.72 m wide roller cabinet with a top chest whose lid is propped open. Work
# face toward +Z. The top carries the tools of the interrupted job.
for x in (-0.31, 0.31):
    for z in (-0.18, 0.18):
        caster(x, z)
box("Cabinet", (0.72, 0.84, 0.46), (0, 0.53, 0), red, 0.012)
for index in range(7):
    y = 0.19 + index * 0.105
    box("Drawer front", (0.66, 0.088, 0.012), (0, y, 0.236), red, 0.006)
    box("Drawer pull", (0.5, 0.016, 0.02), (0, y + 0.03, 0.25), steel, 0.004)
box("Worktop mat", (0.70, 0.012, 0.44), (0, 0.956, 0), black, 0.003)
box("Side handle", (0.03, 0.03, 0.4), (0.39, 0.86, 0), steel, 0.006)
for z in (-0.17, 0.17):
    box("Handle post", (0.05, 0.03, 0.03), (0.37, 0.86, z), steel, 0.004)
box("Top chest", (0.70, 0.26, 0.42), (0, 1.09, -0.01), red, 0.01)
box("Chest drawer", (0.64, 0.07, 0.012), (0, 1.05, 0.205), red, 0.005)
box("Chest drawer", (0.64, 0.07, 0.012), (0, 1.13, 0.205), red, 0.005)
box("Chest lid", (0.70, 0.04, 0.42), (0, 1.42, -0.20), red, 0.008, tilt=1.25)
box("Lid stay", (0.012, 0.3, 0.012), (0.33, 1.32, -0.12), steel, 0.0, tilt=0.4)
box("Socket tray", (0.40, 0.03, 0.14), (-0.1, 1.235, 0.0), black, 0.004)
for index in range(8):
    cylinder("Socket", 0.012 + index * 0.0012, 0.03, (-0.27 + index * 0.045, 1.26, 0.0), "y", steel, 0.002, 10)
box("Combination spanner", (0.26, 0.008, 0.03), (0.18, 0.97, 0.12), steel, 0.002, yaw=20)
cylinder("Torque wrench", 0.012, 0.46, (-0.05, 0.975, 0.14), "x", steel, 0.002, 10, yaw=-8)
box("Torque head", (0.05, 0.03, 0.04), (0.19, 0.975, 0.10), black, 0.004)
box("Shop rag", (0.20, 0.015, 0.16), (-0.22, 0.97, -0.08), hivis, 0.006, yaw=35)
export("tool_chest")

# --- Parts shelving --------------------------------------------------------
# 1.20 m galvanised shelving, 0.50 m deep, with picking bins, spares cartons,
# filter cartridges and a cable coil. Root at the wall plane.
for x in (-0.58, 0.58):
    for z in (0.03, 0.47):
        box("Angle upright", (0.035, 2.0, 0.035), (x, 1.0, z), galv, 0.003)
shelves = (0.10, 0.52, 0.94, 1.36, 1.78)
for y in shelves:
    box("Shelf deck", (1.20, 0.025, 0.50), (0, y, 0.25), galv, 0.003)
    box("Shelf lip", (1.20, 0.04, 0.012), (0, y + 0.01, 0.497), galv, 0.002)
for x in (-0.58, 0.58):
    box("Cross brace", (0.012, 1.7, 0.012), (x, 1.0, 0.25), galv, 0.0, roll=0.6)
for index in range(5):
    x = -0.46 + index * 0.23
    for row, y in enumerate((0.95, 1.37)):
        material = polymer if (index + row) % 3 else pipe_air
        box("Bin back", (0.2, 0.18, 0.30), (x, y + 0.1, 0.2), material, 0.008)
        box("Bin lip", (0.2, 0.08, 0.04), (x, y + 0.05, 0.38), material, 0.006)
        box("Bin label", (0.09, 0.04, 0.003), (x, y + 0.06, 0.402), paper, 0.0)
        box("Bin parts", (0.16, 0.05, 0.12), (x, y + 0.13, 0.30), steel if index % 2 else brass, 0.004)
carton((0.38, 0.26, 0.34), (-0.36, 0.665, 0.22), 2)
carton((0.32, 0.30, 0.30), (0.05, 0.685, 0.24), -3)
carton((0.30, 0.18, 0.28), (0.05, 0.92, 0.24), 6, False)
for index in range(4):
    cylinder("Filter cartridge", 0.065, 0.28, (0.30 + (index % 2) * 0.14, 0.66, 0.15 + (index // 2) * 0.17), "y", ivory, 0.006)
torus("Cable coil", 0.17, 0.035, (-0.25, 1.83, 0.24), "y", black)
torus("Cable coil", 0.15, 0.03, (-0.25, 1.89, 0.24), "y", copper)
carton((0.44, 0.30, 0.40), (0.28, 0.255, 0.24), -4)
carton((0.40, 0.22, 0.38), (-0.32, 0.215, 0.25), 3)
export("parts_shelving")

# --- Personal locker bank ------------------------------------------------
# Three 0.30 m lockers on a plinth. The middle door stands open on a coverall
# and a hard hat; the third is padlocked. Root at the wall plane.
box("Plinth", (0.92, 0.10, 0.44), (0, 0.05, 0.22), black, 0.006)
box("Carcass", (0.92, 1.80, 0.48), (0, 1.0, 0.24), enamel, 0.01)
box("Sloped top", (0.92, 0.04, 0.48), (0, 1.93, 0.22), enamel, 0.008, tilt=-0.18)
for index in range(3):
    x = -0.30 + index * 0.30
    if index == 1:
        box("Interior", (0.27, 1.74, 0.02), (x, 1.0, 0.03), black, 0.0)
        box("Hat shelf", (0.27, 0.02, 0.42), (x, 1.62, 0.25), enamel, 0.003)
        sphere("Hard hat", 0.12, (x, 1.70, 0.24), yellow, (1.0, 0.62, 1.15))
        box("Hat brim", (0.24, 0.012, 0.28), (x, 1.66, 0.25), yellow, 0.004)
        box("Coverall body", (0.24, 0.62, 0.10), (x, 1.17, 0.20), navy, 0.03)
        box("Coverall leg", (0.10, 0.52, 0.08), (x - 0.05, 0.62, 0.21), navy, 0.025)
        box("Coverall leg", (0.10, 0.50, 0.08), (x + 0.06, 0.63, 0.19), navy, 0.025)
        box("Reflective band", (0.245, 0.03, 0.105), (x, 1.05, 0.20), paper, 0.004)
        box("Boots", (0.22, 0.14, 0.26), (x, 0.17, 0.30), black, 0.02)
        box("Door open", (0.28, 1.70, 0.02), (x + 0.15 + 0.13, 1.0, 0.48 + 0.12), enamel, 0.005, yaw=-62)
        continue
    box("Door", (0.28, 1.70, 0.02), (x, 1.0, 0.485), enamel, 0.005)
    for slot in range(6):
        box("Louvre", (0.16, 0.012, 0.012), (x, 1.68 - slot * 0.03, 0.497), black, 0.0)
    box("Name card", (0.10, 0.04, 0.004), (x, 1.48, 0.498), paper, 0.0)
    box("Handle", (0.03, 0.12, 0.03), (x + 0.10, 1.05, 0.505), steel, 0.004)
    if index == 2:
        box("Padlock body", (0.04, 0.045, 0.02), (x + 0.10, 0.98, 0.52), brass, 0.004)
        torus("Padlock shackle", 0.015, 0.004, (x + 0.10, 1.01, 0.52), "z", steel, 12)
export("locker_bank")

# --- Motor control switchboard -----------------------------------------
# Three 0.60 m sections, 2.10 m high, 0.45 m deep. Meter heads, breaker doors,
# indicator rows and a cable gland box with conduits up to the soffit.
box("Plinth", (1.80, 0.10, 0.45), (0, 0.05, 0.225), black, 0.006)
box("Carcass", (1.80, 2.0, 0.45), (0, 1.10, 0.225), ivory, 0.012)
for section in range(3):
    x = -0.60 + section * 0.60
    box("Meter panel", (0.56, 0.40, 0.012), (x, 1.82, 0.456), ivory, 0.005)
    for offset in (-0.13, 0.13):
        cylinder("Meter bezel", 0.075, 0.03, (x + offset, 1.86, 0.465), "z", black, 0.004, 20)
        cylinder("Meter face", 0.064, 0.006, (x + offset, 1.86, 0.481), "z", paper, 0.0, 20)
        box("Needle", (0.004, 0.055, 0.002), (x + offset, 1.88, 0.486), black, 0.0, roll=0.5 - section * 0.4)
    for lamp, material in enumerate((lamp_g, lamp_a, lamp_r)):
        cylinder("Indicator", 0.016, 0.03, (x - 0.12 + lamp * 0.12, 1.68, 0.468), "z", material if (section + lamp) % 2 == 0 else black, 0.003, 12)
    box("Breaker door", (0.56, 0.95, 0.014), (x, 1.10, 0.457), ivory, 0.006)
    cylinder("Rotary isolator", 0.07, 0.04, (x, 1.25, 0.47), "z", black, 0.006, 18)
    box("Isolator handle", (0.035, 0.15, 0.03), (x, 1.25, 0.495), red if section != 1 else black, 0.006, roll=0.0 if section != 1 else 1.57)
    box("Door latch", (0.03, 0.10, 0.025), (x + 0.24, 1.0, 0.47), steel, 0.004)
    box("Circuit card", (0.18, 0.12, 0.003), (x - 0.14, 0.86, 0.465), paper, 0.0)
    box("Warning plate", (0.14, 0.12, 0.003), (x + 0.14, 0.86, 0.465), yellow, 0.0)
    for slot in range(5):
        box("Louvre", (0.40, 0.014, 0.012), (x, 0.24 + slot * 0.05, 0.458), black, 0.0)
    box("Section seam", (0.012, 2.0, 0.012), (x + 0.30, 1.10, 0.455), black, 0.0)
box("Gland box", (1.60, 0.14, 0.32), (0, 2.17, 0.19), ivory, 0.008)
for index in range(5):
    cylinder("Conduit", 0.025, 0.42, (-0.6 + index * 0.3, 2.45, 0.12 + (index % 2) * 0.1), "y", galv, 0.003, 12)
export("switchboard")

# --- Pipe manifold module ---------------------------------------------
# 2.00 m wall module of the B-01 coolant services: a water header and an air
# header on U-brackets, one valved drop toward the pump bed and gauges.
for x in (-0.6, 0.6):
    box("Bracket rail", (0.06, 0.56, 0.04), (x, 2.08, 0.02), galv, 0.004)
    box("Bracket arm", (0.05, 0.04, 0.34), (x, 2.26, 0.17), galv, 0.003)
    box("Bracket arm", (0.05, 0.04, 0.24), (x, 1.92, 0.12), galv, 0.003)
cylinder("Water header", 0.075, 2.0, (0, 2.34, 0.24), "x", pipe_water, 0.004, 20)
cylinder("Air header", 0.045, 2.0, (0, 1.98, 0.14), "x", pipe_air, 0.003, 16)
for x in (-0.98, 0.98):
    cylinder("Header flange", 0.11, 0.035, (x, 2.34, 0.24), "x", steel, 0.003, 20)
for x in (-0.25, 0.32):
    cylinder("Flow band", 0.079, 0.08, (x, 2.34, 0.24), "x", yellow, 0.002, 20)
cylinder("Drop tee", 0.085, 0.16, (0.6, 2.34, 0.24), "y", pipe_water, 0.004, 20)
cylinder("Drop", 0.05, 1.18, (0.6, 1.70, 0.24), "y", pipe_water, 0.003, 16)
cylinder("Valve body", 0.075, 0.18, (0.6, 1.45, 0.24), "y", steel, 0.006, 16)
cylinder("Valve bonnet", 0.03, 0.18, (0.6, 1.45, 0.38), "z", steel, 0.003, 12)
torus("Handwheel", 0.10, 0.012, (0.6, 1.45, 0.47), "z", red)
for angle in (0, 60, 120):
    box("Handwheel spoke", (0.2, 0.012, 0.012), (0.6, 1.45, 0.47), red, 0.0, roll=math.radians(angle))
box("Valve tag", (0.07, 0.05, 0.003), (0.66, 1.33, 0.30), yellow, 0.0)
cylinder("Drop elbow", 0.06, 0.24, (0.6, 1.08, 0.33), "z", pipe_water, 0.004, 16)
cylinder("Gauge stem", 0.012, 0.1, (-0.2, 2.18, 0.30), "y", brass, 0.0, 10)
cylinder("Gauge case", 0.065, 0.04, (-0.2, 2.10, 0.33), "z", black, 0.004, 20)
cylinder("Gauge dial", 0.056, 0.005, (-0.2, 2.10, 0.352), "z", paper, 0.0, 20)
box("Gauge needle", (0.004, 0.045, 0.002), (-0.2, 2.115, 0.356), red, 0.0, roll=-0.7)
cylinder("Insulation sleeve", 0.105, 0.45, (-0.62, 2.34, 0.24), "x", ivory, 0.01, 20)
for x in (-0.82, -0.42):
    cylinder("Sleeve band", 0.108, 0.025, (x, 2.34, 0.24), "x", galv, 0.002, 20)
cylinder("Air drop", 0.022, 0.75, (-0.75, 1.60, 0.14), "y", pipe_air, 0.002, 12)
box("Air coupler", (0.06, 0.08, 0.06), (-0.75, 1.20, 0.14), brass, 0.004)
torus("Air hose", 0.11, 0.014, (-0.75, 1.02, 0.17), "z", black, 16)
export("pipe_manifold")

# --- Diagnostic instrument cart ---------------------------------------
# Wheeled two-shelf cart with a vibration analyser, probes and a checklist.
for x in (-0.33, 0.33):
    for z in (-0.2, 0.2):
        caster(x, z, 0.09)
        box("Post", (0.03, 0.80, 0.03), (x, 0.50, z), galv, 0.003)
for y in (0.20, 0.82):
    box("Shelf tray", (0.72, 0.03, 0.46), (0, y, 0), galv, 0.004)
    box("Tray rim", (0.72, 0.04, 0.012), (0, y + 0.03, 0.23), galv, 0.002)
box("Push bar", (0.03, 0.03, 0.46), (0.37, 0.93, 0), black, 0.006)
box("Analyser", (0.40, 0.22, 0.30), (-0.08, 0.95, -0.02), polymer, 0.02)
box("Analyser screen", (0.20, 0.12, 0.004), (-0.10, 0.98, 0.132), amber, 0.0)
for index in range(4):
    cylinder("Knob", 0.012, 0.015, (0.07 + (index % 2) * 0.04, 0.95 + (index // 2) * 0.05, 0.135), "z", black, 0.002, 10)
cylinder("Probe lead", 0.006, 0.6, (0.10, 0.88, 0.20), "x", lamp_r, 0.0, 8, yaw=-25)
cylinder("Probe lead", 0.006, 0.55, (0.12, 0.875, 0.16), "x", black, 0.0, 8, yaw=-35)
box("Probe case", (0.30, 0.10, 0.20), (0.1, 0.27, 0), black, 0.012)
box("Checklist board", (0.23, 0.32, 0.008), (0.22, 0.85, -0.06), polymer, 0.003, tilt=-1.45)
box("Checklist", (0.21, 0.29, 0.002), (0.22, 0.86, -0.06), paper, 0.0, tilt=-1.45)
export("diagnostic_cart")

# --- Drum station on a spill pallet -----------------------------------
for x in (-0.6, 0.6):
    box("Sump wall", (0.04, 0.16, 1.24), (x, 0.08, 0), yellow, 0.006)
for z in (-0.6, 0.6):
    box("Sump wall", (1.24, 0.16, 0.04), (0, 0.08, z), yellow, 0.006)
box("Sump floor", (1.2, 0.02, 1.2), (0, 0.01, 0), yellow, 0.002)
for index in range(11):
    box("Grate bar", (1.16, 0.02, 0.03), (0, 0.15, -0.55 + index * 0.11), galv, 0.002)
for x, material in ((-0.29, rust), (0.29, drum)):
    cylinder("Drum", 0.29, 0.88, (x, 0.60, 0), "y", material, 0.008, 24)
    for y in (0.36, 0.84):
        cylinder("Rolling hoop", 0.296, 0.03, (x, y, 0), "y", material, 0.003, 24)
    cylinder("Bung", 0.03, 0.02, (x + 0.15, 1.05, 0.1), "y", steel, 0.002, 10)
cylinder("Hand pump", 0.025, 0.95, (-0.29, 1.30, -0.08), "y", steel, 0.003, 10)
box("Pump handle", (0.26, 0.03, 0.03), (-0.20, 1.72, -0.08), red, 0.006)
cylinder("Spout", 0.012, 0.22, (-0.40, 1.55, -0.08), "x", steel, 0.0, 8)
cylinder("Funnel", 0.10, 0.12, (0.32, 1.10, -0.08), "y", polymer, 0.006, 16)
box("Absorbent pad", (0.40, 0.006, 0.40), (0.45, 0.165, 0.42), paper, 0.0, yaw=18)
box("Hazard label", (0.18, 0.18, 0.003), (0.29, 0.66, 0.292), yellow, 0.0)
export("drum_station")

# --- Gas cylinder cage --------------------------------------------------
for x in (-0.44, 0.44):
    box("Cage post", (0.04, 1.50, 0.04), (x, 0.75, 0.38), yellow, 0.004)
    box("Wall foot", (0.06, 1.50, 0.04), (x, 0.75, 0.02), yellow, 0.004)
for y in (0.06, 0.75, 1.48):
    box("Cage rail", (0.92, 0.035, 0.035), (0, y, 0.38), yellow, 0.004)
    for x in (-0.44, 0.44):
        box("Side rail", (0.035, 0.035, 0.36), (x, y, 0.2), yellow, 0.004)
for index, material in enumerate((red, steel, pipe_water)):
    x = -0.27 + index * 0.27
    cylinder("Cylinder", 0.11, 1.18, (x, 0.65, 0.18), "y", material, 0.01, 20)
    sphere("Cylinder shoulder", 0.11, (x, 1.24, 0.18), material, (1.0, 0.45, 1.0))
    cylinder("Valve guard", 0.05, 0.10, (x, 1.33, 0.18), "y", brass, 0.004, 12)
for y in (0.95, 0.45):
    box("Restraint chain", (0.86, 0.02, 0.02), (0, y, 0.31), steel, 0.0)
box("Gas sign", (0.32, 0.22, 0.004), (0, 1.62, 0.02), yellow, 0.0)
export("cylinder_cage")

# --- Maintenance notice board -----------------------------------------
box("Board frame", (1.24, 0.92, 0.03), (0, 1.55, 0.015), steel, 0.006)
box("Board face", (1.18, 0.86, 0.01), (0, 1.55, 0.032), ivory, 0.0)
for index in range(9):
    w, h = rng.uniform(0.18, 0.24), rng.uniform(0.22, 0.30)
    x = -0.44 + (index % 4) * 0.29 + rng.uniform(-0.02, 0.02)
    y = 1.80 - (index // 4) * 0.33 + rng.uniform(-0.03, 0.03)
    if y < 1.2:
        continue
    box("Notice", (w, h, 0.002), (x, y, 0.039), paper, 0.0, roll=rng.uniform(-0.05, 0.05))
    box("Pin", (0.015, 0.015, 0.01), (x, y + h * 0.42, 0.044), lamp_r if index % 3 else pipe_air, 0.002)
box("Shelf", (1.0, 0.025, 0.22), (0, 1.02, 0.11), steel, 0.004)
for index, material in enumerate((enamel, red, ivory, enamel, yellow)):
    binder(-0.40 + index * 0.065, 1.035, 0.10, 0.20, material, rng.uniform(-3, 3))
box("Clipboard", (0.23, 0.32, 0.008), (0.28, 1.20, 0.02), polymer, 0.003)
box("Clipboard sheet", (0.21, 0.28, 0.002), (0.28, 1.19, 0.026), paper, 0.0)
export("notice_board")

# --- Eyewash and hose reel point ----------------------------------------
box("Backplate", (0.70, 0.90, 0.02), (0, 1.35, 0.01), ivory, 0.004)
box("Eyewash sign", (0.26, 0.26, 0.004), (-0.18, 1.70, 0.022), pipe_water, 0.0)
cylinder("Supply", 0.02, 0.50, (-0.18, 1.18, 0.06), "y", steel, 0.002, 10)
cylinder("Bowl", 0.14, 0.06, (-0.18, 0.95, 0.16), "y", ivory, 0.01, 20)
cylinder("Push flag", 0.05, 0.012, (-0.05, 1.02, 0.12), "z", lamp_g, 0.002, 12)
cylinder("Reel drum", 0.22, 0.12, (0.20, 1.35, 0.12), "z", red, 0.006, 24)
torus("Hose turns", 0.16, 0.024, (0.20, 1.35, 0.13), "z", red, 24)
torus("Hose turns", 0.12, 0.024, (0.20, 1.35, 0.13), "z", red, 24)
cylinder("Nozzle", 0.02, 0.16, (0.34, 1.12, 0.14), "y", brass, 0.002, 10)
export("eyewash_point")

# --- Spares crate -------------------------------------------------------
for x in (-0.48, 0.48):
    box("Crate end", (0.03, 0.62, 0.60), (x, 0.31, 0), timber, 0.004)
for z in (-0.29, 0.29):
    for y in (0.1, 0.31, 0.52):
        box("Crate slat", (1.0, 0.16, 0.025), (0, y, z), timber, 0.003)
box("Crate floor", (0.96, 0.03, 0.58), (0, 0.04, 0), timber, 0.003)
box("Packing", (0.88, 0.18, 0.5), (0, 0.42, 0), paper, 0.04)
cylinder("Spare motor", 0.16, 0.42, (-0.12, 0.56, 0), "x", enamel, 0.008, 20)
box("Motor foot", (0.30, 0.06, 0.26), (-0.12, 0.42, 0), enamel, 0.006)
box("Lid", (1.02, 0.025, 0.62), (0.70, 0.40, 0.05), timber, 0.003, roll=1.3)
box("Stencil", (0.30, 0.10, 0.003), (0, 0.33, 0.304), black, 0.0)
export("spares_crate")

# =============================================================================
# B-02 security
# =============================================================================

# --- Operator surveillance console ------------------------------------
# 2.40 m desk with a raked control surface and a two-tier monitor hutch.
# Operators sit on the +Z side; screens face +Z. Root on the floor at the
# desk's rear edge centre.
box("Desk pedestal", (0.50, 0.72, 0.62), (-0.92, 0.36, 0.33), enamel, 0.012)
box("Desk pedestal", (0.50, 0.72, 0.62), (0.92, 0.36, 0.33), enamel, 0.012)
for side in (-0.92, 0.92):
    for y in (0.18, 0.40, 0.60):
        box("Drawer", (0.44, 0.18, 0.012), (side, y, 0.646), ivory, 0.004)
box("Kneehole modesty", (1.30, 0.55, 0.02), (0, 0.44, 0.08), enamel, 0.004)
box("Worktop", (2.40, 0.04, 0.80), (0, 0.74, 0.40), ivory, 0.01)
box("Worktop edge", (2.40, 0.03, 0.02), (0, 0.74, 0.805), black, 0.004)
box("Control rake", (2.20, 0.06, 0.26), (0, 0.80, 0.22), enamel, 0.01, tilt=-0.3)
for index in range(18):
    box("Selector key", (0.04, 0.02, 0.04), (-0.95 + index * 0.11, 0.84, 0.24), yellow if index % 5 == 0 else steel, 0.003)
for index in range(6):
    cylinder("Status lamp", 0.012, 0.02, (-0.80 + index * 0.32, 0.86, 0.15), "y", lamp_g if index != 4 else lamp_r, 0.0, 10)
box("Hutch back", (2.30, 0.80, 0.06), (0, 1.16, 0.03), enamel, 0.01)
box("Hutch shelf", (2.30, 0.04, 0.40), (0, 1.17, 0.20), enamel, 0.006)
for row, (y, depth) in enumerate(((0.98, 0.34), (1.39, 0.30))):
    for col in range(3):
        x = -0.74 + col * 0.74
        face = live if (row, col) not in ((1, 2), (0, 0)) else dead
        box("Monitor body", (0.50, 0.38, depth), (x, y, 0.22 - row * 0.02), polymer, 0.03, tilt=0.06 if row else 0.0)
        box("Monitor screen", (0.42, 0.30, 0.004), (x, y + 0.01, 0.22 - row * 0.02 + depth * 0.5 + 0.002), face, 0.0, tilt=0.06 if row else 0.0)
        box("Monitor badge", (0.06, 0.012, 0.004), (x - 0.17, y - 0.17, 0.22 - row * 0.02 + depth * 0.5 + 0.002), steel, 0.0)
box("Keyboard", (0.46, 0.025, 0.16), (-0.25, 0.775, 0.58), polymer, 0.006, yaw=3)
for index in range(3):
    box("Key row", (0.42, 0.006, 0.03), (-0.25, 0.79, 0.53 + index * 0.04), black, 0.0, yaw=3)
box("Joystick base", (0.18, 0.05, 0.16), (0.35, 0.785, 0.56), polymer, 0.01)
cylinder("Joystick", 0.014, 0.12, (0.35, 0.86, 0.55), "y", black, 0.003, 10)
sphere("Joystick grip", 0.022, (0.35, 0.93, 0.55), black)
box("Telephone", (0.20, 0.07, 0.22), (0.80, 0.79, 0.52), polymer, 0.02, yaw=-12)
box("Handset", (0.20, 0.04, 0.05), (0.80, 0.84, 0.47), polymer, 0.015, yaw=-12)
cylinder("Lamp base", 0.07, 0.02, (-0.98, 0.77, 0.60), "y", black, 0.003, 16)
box("Lamp arm", (0.02, 0.40, 0.02), (-0.98, 0.96, 0.52), black, 0.0, tilt=0.5)
box("Lamp arm", (0.02, 0.30, 0.02), (-0.98, 1.16, 0.55), black, 0.0, tilt=-0.9)
cylinder("Lamp shade", 0.07, 0.12, (-0.98, 1.14, 0.68), "y", black, 0.004, 16)
cylinder("Mug", 0.04, 0.10, (0.60, 0.81, 0.66), "y", ivory, 0.004, 14)
torus("Mug handle", 0.025, 0.007, (0.645, 0.81, 0.66), "z", ivory, 12)
box("Shift log", (0.22, 0.012, 0.30), (0.10, 0.765, 0.62), paper, 0.002, yaw=-6)
box("Shift log", (0.21, 0.008, 0.29), (0.12, 0.775, 0.63), paper, 0.002, yaw=4)
export("cctv_console")

# --- Monitor wall bracket -------------------------------------------------
box("Wall rail", (1.70, 0.06, 0.04), (0, 2.25, 0.02), galv, 0.004)
box("Wall rail", (1.70, 0.06, 0.04), (0, 1.55, 0.02), galv, 0.004)
for col in range(3):
    x = -0.56 + col * 0.56
    box("Arm", (0.05, 0.75, 0.05), (x, 1.90, 0.04), galv, 0.003)
    for row, y in enumerate((1.70, 2.10)):
        face = live if (row + col) % 3 else (amber if col == 1 else dead)
        box("Monitor body", (0.50, 0.36, 0.30), (x, y, 0.22), polymer, 0.03, tilt=0.1 if row else 0.02)
        box("Monitor screen", (0.42, 0.29, 0.004), (x, y + 0.01, 0.373), face, 0.0, tilt=0.1 if row else 0.02)
cylinder("Conduit", 0.02, 0.50, (0.82, 2.42, 0.03), "y", galv, 0.002, 10)
box("Cable loom", (0.04, 0.04, 1.5), (0, 1.53, 0.07), black, 0.006, yaw=90)
export("monitor_wall")

# --- Key cabinet ---------------------------------------------------------
box("Cabinet", (0.46, 0.56, 0.08), (0, 1.55, 0.04), enamel, 0.008)
box("Back board", (0.42, 0.52, 0.004), (0, 1.55, 0.012), ivory, 0.0)
for row in range(4):
    for col in range(6):
        x, y = -0.17 + col * 0.068, 1.73 - row * 0.12
        cylinder("Hook", 0.004, 0.03, (x, y, 0.03), "z", brass, 0.0, 6)
        if (row * 6 + col) % 5 != 3:
            box("Key tag", (0.025, 0.04, 0.003), (x, y - 0.035, 0.04), (yellow, lamp_r, pipe_air, ivory)[(row + col) % 4], 0.0)
            box("Key", (0.008, 0.04, 0.003), (x, y - 0.075, 0.042), steel, 0.0)
box("Glass door", (0.44, 0.54, 0.006), (0, 1.55, 0.083), glass, 0.0)
box("Door lock", (0.03, 0.05, 0.02), (0.20, 1.55, 0.09), steel, 0.003)
export("key_cabinet")

# --- Security equipment locker ------------------------------------------
# 1.00 m double-door locker; the left door is open on radios charging,
# torches and high-visibility vests.
box("Carcass", (1.0, 1.95, 0.50), (0, 0.975, 0.25), enamel, 0.012)
box("Interior", (0.96, 1.88, 0.02), (0, 0.975, 0.03), black, 0.0)
for y in (0.55, 1.05, 1.45):
    box("Shelf", (0.96, 0.02, 0.46), (0, y, 0.25), enamel, 0.003)
for index in range(5):
    box("Radio charger", (0.12, 0.08, 0.16), (-0.38 + index * 0.13, 1.10, 0.22), polymer, 0.008)
    box("Radio", (0.06, 0.20, 0.04), (-0.38 + index * 0.13, 1.24, 0.22), black, 0.008)
    cylinder("Charge lamp", 0.008, 0.01, (-0.38 + index * 0.13, 1.12, 0.305), "z", lamp_g if index != 3 else lamp_a, 0.0, 8)
for index in range(4):
    cylinder("Torch", 0.03, 0.26, (-0.30 + index * 0.08, 0.70, 0.25), "y", black if index % 2 else yellow, 0.004, 12)
box("Rail", (0.92, 0.02, 0.02), (0, 1.85, 0.25), steel, 0.0)
for index in range(3):
    box("Vest", (0.06, 0.62, 0.40), (0.15 + index * 0.1, 1.50, 0.25), hivis, 0.02)
    box("Vest band", (0.065, 0.04, 0.405), (0.15 + index * 0.1, 1.40, 0.25), paper, 0.002)
box("Door right", (0.49, 1.90, 0.02), (0.245, 0.975, 0.505), enamel, 0.005)
box("Door left open", (0.49, 1.90, 0.02), (-0.50 - 0.09, 0.975, 0.50 + 0.22), enamel, 0.005, yaw=-108)
box("Handle", (0.03, 0.18, 0.03), (0.04, 1.0, 0.525), steel, 0.004)
box("Asset tag", (0.12, 0.05, 0.003), (0.30, 1.62, 0.517), paper, 0.0)
export("equipment_locker")

# --- Archive shelving with binders ---------------------------------------
for x in (-0.49, 0.49):
    for z in (0.02, 0.36):
        box("Upright", (0.03, 2.0, 0.03), (x, 1.0, z), galv, 0.003)
for y in (0.08, 0.48, 0.88, 1.28, 1.68, 1.98):
    box("Shelf", (1.0, 0.02, 0.38), (0, y, 0.19), galv, 0.003)
for shelf, y in enumerate((0.09, 0.49, 0.89, 1.29, 1.69)):
    x = -0.46
    while x < 0.42:
        if rng.random() < 0.18 and shelf in (1, 3):
            carton((0.30, 0.25, 0.33), (x + 0.16, y + 0.135, 0.19), 0, True)
            x += 0.33
            continue
        color = rng.choice((enamel, enamel, ivory, red, pipe_air, paper))
        width = rng.choice((0.05, 0.06, 0.075))
        lean = rng.uniform(-4, 4) if rng.random() < 0.2 else 0.0
        binder(x + width * 0.5, y, 0.19, 0.30, color, lean, width)
        x += width + 0.004
    if shelf == 2:
        box("Leaning binder", (0.06, 0.31, 0.30), (0.40, y + 0.15, 0.19), red, 0.004, roll=0.35)
export("archive_shelf")

# --- CCTV camera --------------------------------------------------------
box("Wall plate", (0.10, 0.14, 0.012), (0, 0, 0.006), ivory, 0.003)
box("Arm", (0.04, 0.04, 0.22), (0, -0.02, 0.12), ivory, 0.004, tilt=-0.25)
box("Housing", (0.10, 0.10, 0.26), (0, -0.08, 0.30), ivory, 0.01, tilt=-0.35)
box("Sunshield", (0.13, 0.012, 0.30), (0, -0.015, 0.31), ivory, 0.003, tilt=-0.35)
cylinder("Lens", 0.035, 0.02, (0, -0.13, 0.43), "z", dead, 0.002, 14)
cylinder("Status LED", 0.006, 0.006, (0.035, -0.11, 0.425), "z", lamp_r, 0.0, 6)
export("cctv_camera")

# --- Evacuation procedure board ----------------------------------------
box("Frame", (0.92, 0.68, 0.025), (0, 1.55, 0.012), steel, 0.004)
box("Face", (0.86, 0.62, 0.004), (0, 1.55, 0.027), paper, 0.0)
box("Header band", (0.86, 0.08, 0.004), (0, 1.82, 0.03), pipe_water, 0.0)
for x0, z0, w, h in ((-0.30, 1.62, 0.30, 0.20), (0.05, 1.62, 0.25, 0.20), (-0.30, 1.40, 0.55, 0.12)):
    box("Plan room", (w, h, 0.002), (x0 + w * 0.5, z0, 0.031), ivory, 0.0)
for x, y, w, h in ((-0.30, 1.52, 0.55, 0.02), (0.24, 1.52, 0.02, 0.22), (0.24, 1.42, 0.12, 0.02)):
    box("Escape route", (w, h, 0.002), (x + w * 0.5, y, 0.033), pipe_water, 0.0)
box("You are here", (0.03, 0.03, 0.003), (-0.20, 1.53, 0.035), lamp_r, 0.0)
for index in range(5):
    box("Procedure line", (0.24, 0.012, 0.002), (0.24, 1.70 - index * 0.025, 0.031), black, 0.0)
export("evacuation_board")

# --- Bottle water cooler -----------------------------------------------
box("Cabinet", (0.32, 0.95, 0.34), (0, 0.475, 0), ivory, 0.02)
box("Drip tray", (0.20, 0.03, 0.10), (0, 0.78, 0.19), black, 0.004)
for x, material in ((-0.05, pipe_air), (0.05, lamp_r)):
    box("Tap", (0.03, 0.05, 0.05), (x, 0.88, 0.18), material, 0.004)
cylinder("Collar", 0.10, 0.04, (0, 0.97, 0), "y", polymer, 0.004, 18)
cylinder("Bottle", 0.13, 0.36, (0, 1.17, 0), "y", glass, 0.01, 20)
sphere("Bottle shoulder", 0.13, (0, 1.35, 0), glass, (1.0, 0.35, 1.0), 18)
cylinder("Cup dispenser", 0.04, 0.26, (0.20, 0.75, 0.0), "y", polymer, 0.004, 12)
export("water_cooler")

# --- First-aid cabinet --------------------------------------------------
box("Cabinet", (0.50, 0.60, 0.18), (0, 1.45, 0.09), ivory, 0.012)
box("Cross bar", (0.20, 0.06, 0.004), (0, 1.52, 0.182), pipe_water, 0.0)
box("Cross bar", (0.06, 0.20, 0.004), (0, 1.52, 0.182), pipe_water, 0.0)
box("Handle", (0.03, 0.10, 0.025), (0.21, 1.42, 0.19), steel, 0.004)
box("Inventory card", (0.12, 0.08, 0.002), (-0.13, 1.25, 0.181), paper, 0.0)
export("first_aid_cabinet")

# =============================================================================
# B-04 logistics
# =============================================================================

# --- Electric counterbalance forklift ------------------------------------
# 1.0 t compact truck, 1.05 m wide, 2.02 m to the guard. Forks point toward
# local +Z and rest on the floor. Root on the floor at the drive axle centre.
for x in (-0.42, 0.42):
    cylinder("Drive wheel", 0.21, 0.18, (x, 0.21, 0.25), "x", black, 0.01, 20)
    cylinder("Rim", 0.12, 0.185, (x, 0.21, 0.25), "x", steel, 0.004, 16)
    cylinder("Steer wheel", 0.16, 0.14, (x * 0.85, 0.16, -0.85), "x", black, 0.01, 18)
box("Chassis", (0.98, 0.42, 1.30), (0, 0.42, -0.30), yellow, 0.03)
box("Counterweight", (1.02, 0.62, 0.32), (0, 0.55, -1.02), enamel, 0.05)
box("Counterweight lip", (1.00, 0.10, 0.04), (0, 0.24, -1.17), black, 0.01)
box("Battery cover", (0.86, 0.20, 0.72), (0, 0.73, -0.45), yellow, 0.03)
box("Seat", (0.46, 0.10, 0.44), (0, 0.90, -0.55), black, 0.04)
box("Seat back", (0.46, 0.44, 0.10), (0, 1.12, -0.78), black, 0.04, tilt=-0.15)
box("Dash", (0.70, 0.36, 0.20), (0, 0.80, 0.05), yellow, 0.02)
box("Steering column", (0.08, 0.36, 0.08), (0, 1.02, 0.02), black, 0.01, tilt=0.5)
torus("Steering wheel", 0.15, 0.016, (0, 1.20, -0.08), "y", black)
for index in range(3):
    box("Lever", (0.02, 0.18, 0.02), (0.22 + index * 0.05, 1.04, 0.08), black, 0.0, tilt=0.15)
    sphere("Lever knob", 0.018, (0.22 + index * 0.05, 1.13, 0.065), (lamp_r, black, black)[index])
for x in (-0.46, 0.46):
    box("Guard post", (0.05, 1.20, 0.05), (x, 1.43, 0.12), black, 0.006)
    box("Guard post", (0.05, 1.05, 0.05), (x, 1.40, -0.95), black, 0.006, tilt=0.12)
box("Guard canopy", (0.98, 0.05, 1.12), (0, 2.02, -0.42), black, 0.01)
for index in range(5):
    box("Canopy slat", (0.96, 0.03, 0.04), (0, 2.04, -0.85 + index * 0.21), black, 0.004)
cylinder("Beacon", 0.05, 0.08, (0.36, 2.10, -0.88), "y", lamp_a, 0.004, 14)
for x in (-0.30, 0.30):
    box("Mast channel", (0.10, 1.98, 0.12), (x, 1.05, 0.36), steel, 0.01)
    box("Inner channel", (0.07, 1.90, 0.08), (x * 0.82, 1.05, 0.40), steel, 0.008)
for y in (0.40, 1.15, 1.95):
    box("Mast tie", (0.68, 0.06, 0.08), (0, y, 0.38), steel, 0.006)
cylinder("Lift ram", 0.035, 1.5, (0, 0.95, 0.30), "y", galv, 0.003, 12)
box("Carriage", (0.92, 0.42, 0.06), (0, 0.30, 0.47), black, 0.008)
box("Load backrest", (0.92, 0.60, 0.03), (0, 0.80, 0.47), black, 0.004)
for x in (-0.28, 0.28):
    box("Fork shank", (0.10, 0.40, 0.04), (x, 0.24, 0.51), black, 0.006)
    box("Fork blade", (0.10, 0.04, 1.00), (x, 0.03, 1.00), black, 0.006)
box("Data plate", (0.12, 0.08, 0.003), (0.494, 0.55, -0.20), paper, 0.0, yaw=90)
box("Warning chevrons", (1.0, 0.08, 0.003), (0, 0.40, -1.182), black, 0.0)
cylinder("Charge socket", 0.04, 0.04, (-0.50, 0.62, -0.60), "x", polymer, 0.004, 12)
export("forklift")

# --- Roll cage ------------------------------------------------------------
for x in (-0.33, 0.33):
    for z in (-0.38, 0.38):
        caster(x, z, 0.12)
box("Cage base", (0.72, 0.05, 0.82), (0, 0.15, 0), galv, 0.004)
for x in (-0.35, 0.35):
    box("Side frame", (0.025, 1.55, 0.025), (x, 0.95, -0.40), galv, 0.002)
    box("Side frame", (0.025, 1.55, 0.025), (x, 0.95, 0.40), galv, 0.002)
    for y in range(7):
        box("Mesh bar", (0.012, 0.012, 0.80), (x, 0.30 + y * 0.22, 0), galv, 0.0)
    for z in range(5):
        box("Mesh bar", (0.012, 1.50, 0.012), (x, 0.95, -0.32 + z * 0.16), galv, 0.0)
for y in range(7):
    box("Back bar", (0.70, 0.012, 0.012), (0, 0.30 + y * 0.22, -0.40), galv, 0.0)
box("Mid shelf", (0.68, 0.02, 0.78), (0, 0.90, 0), galv, 0.002)
for index, (x, y, z, w, h, d) in enumerate(((-0.15, 0.18, -0.15, 0.36, 0.30, 0.42), (0.17, 0.18, -0.18, 0.30, 0.34, 0.36),
        (0.0, 0.18, 0.22, 0.60, 0.22, 0.30), (-0.14, 0.48, -0.1, 0.34, 0.26, 0.50), (-0.12, 0.91, 0.0, 0.40, 0.30, 0.60))):
    carton((w, h, d), (x, y + h * 0.5, z), rng.uniform(-6, 6), index % 2 == 0)
box("Open gate", (0.70, 1.20, 0.012), (0.0, 0.85, 0.58), galv, 0.002, yaw=0, tilt=-0.9)
box("Dispatch tag", (0.10, 0.14, 0.003), (0.36, 1.25, 0.20), paper, 0.0, yaw=90)
export("roll_cage")

# --- Shrink-wrapped pallet load ----------------------------------------
deck = pallet()
for layer in range(3):
    for col in range(3):
        for row in range(2):
            w, d = 0.39, 0.38
            carton((w, 0.30, d), (-0.40 + col * 0.40, deck + 0.15 + layer * 0.30, -0.19 + row * 0.38),
                rng.uniform(-1.5, 1.5), row == 1 and layer < 2)
box("Wrap", (1.22, 0.86, 0.80), (0, deck + 0.47, 0), wrap, 0.02)
box("Shipping label", (0.18, 0.12, 0.003), (0.30, deck + 0.55, 0.402), paper, 0.0)
box("Corner board", (0.05, 0.86, 0.05), (0.60, deck + 0.46, 0.39), board, 0.0)
box("Corner board", (0.05, 0.86, 0.05), (-0.60, deck + 0.46, 0.39), board, 0.0)
export("pallet_wrapped")

# --- Pallet of feed sacks ------------------------------------------------
deck = pallet()
for layer in range(4):
    turn = layer % 2
    for index in range(3):
        if turn:
            x, z, w, d = -0.40 + index * 0.40, 0.0, 0.38, 0.76
        else:
            x, z, w, d = 0.0, -0.26 + index * 0.26, 1.14, 0.25
        box("Sack", (w, 0.14, d), (x + rng.uniform(-0.02, 0.02), deck + 0.07 + layer * 0.14, z + rng.uniform(-0.02, 0.02)),
            board if layer != 3 or index != 1 else paper, 0.05, rng.uniform(-3, 3))
box("Sack print", (0.28, 0.10, 0.003), (0.0, deck + 0.43, 0.39), feed, 0.0)
box("Torn sack", (0.40, 0.08, 0.30), (0.30, deck + 0.60, -0.10), paper, 0.04, yaw=25)
box("Spilt feed", (0.50, 0.01, 0.34), (0.70, 0.005, 0.20), board, 0.004, yaw=10)
export("pallet_sacks")

# --- Pallet of strapped drums -------------------------------------------
deck = pallet()
for x in (-0.29, 0.29):
    for z in (-0.20, 0.20):
        cylinder("Drum", 0.19, 0.62, (x, deck + 0.31, z), "y", drum, 0.008, 20)
        cylinder("Drum lid ring", 0.192, 0.03, (x, deck + 0.61, z), "y", drum, 0.003, 20)
        cylinder("Drum bung", 0.03, 0.02, (x + 0.08, deck + 0.63, z), "y", polymer, 0.002, 10)
for y in (deck + 0.18, deck + 0.46):
    box("Strap", (1.0, 0.04, 0.012), (0, y, 0.395), orange, 0.0)
    box("Strap", (1.0, 0.04, 0.012), (0, y, -0.395), orange, 0.0)
    box("Strap", (0.012, 0.04, 0.80), (0.485, y, 0), orange, 0.0)
    box("Strap", (0.012, 0.04, 0.80), (-0.485, y, 0), orange, 0.0)
box("Ratchet", (0.08, 0.06, 0.04), (0.2, deck + 0.46, 0.41), steel, 0.004)
box("Hazard diamond", (0.12, 0.12, 0.003), (-0.29, deck + 0.35, 0.392), yellow, 0.0, roll=0.785)
export("pallet_drums")

# --- Inventory standing station ----------------------------------------
box("Desk top", (1.20, 0.04, 0.62), (0, 1.03, 0), ivory, 0.01)
for x in (-0.56, 0.56):
    box("Leg", (0.05, 1.01, 0.05), (x, 0.505, -0.26), galv, 0.004)
    box("Leg", (0.05, 1.01, 0.05), (x, 0.505, 0.26), galv, 0.004)
box("Lower shelf", (1.14, 0.025, 0.56), (0, 0.25, 0), galv, 0.003)
box("Modesty panel", (1.14, 0.50, 0.02), (0, 0.65, -0.29), enamel, 0.004)
box("Monitor stand", (0.20, 0.02, 0.16), (-0.25, 1.06, -0.15), polymer, 0.004)
box("Monitor neck", (0.04, 0.20, 0.03), (-0.25, 1.16, -0.18), polymer, 0.004)
box("Monitor", (0.46, 0.30, 0.06), (-0.25, 1.36, -0.16), polymer, 0.01, tilt=0.08)
box("Monitor screen", (0.40, 0.25, 0.004), (-0.25, 1.36, -0.128), live, 0.0, tilt=0.08)
box("Keyboard", (0.42, 0.022, 0.14), (-0.22, 1.06, 0.12), polymer, 0.005)
box("Label printer", (0.22, 0.16, 0.26), (0.35, 1.13, -0.10), polymer, 0.02)
box("Printer slot", (0.12, 0.006, 0.02), (0.35, 1.17, 0.032), black, 0.0)
box("Label strip", (0.08, 0.002, 0.12), (0.35, 1.12, 0.09), paper, 0.0, tilt=-0.4)
box("Scanner holster", (0.06, 0.12, 0.05), (0.62, 0.95, 0.10), black, 0.006)
box("Scanner", (0.05, 0.16, 0.08), (0.62, 1.04, 0.10), yellow, 0.01, tilt=0.4)
box("Document tray", (0.26, 0.06, 0.34), (0.10, 1.08, 0.08), black, 0.004)
box("Delivery notes", (0.21, 0.02, 0.29), (0.10, 1.09, 0.08), paper, 0.002)
for index in range(3):
    carton((0.24, 0.16, 0.22), (-0.38 + index * 0.27, 0.34, 0.02), rng.uniform(-6, 6), False)
cylinder("Waste bin", 0.16, 0.42, (0.72, 0.21, 0.20), "y", polymer, 0.006, 16)
export("inventory_station")

# --- Truck charging point -----------------------------------------------
box("Charger cabinet", (0.52, 0.72, 0.30), (0, 1.40, 0.15), ivory, 0.015)
for index in range(5):
    box("Vent slot", (0.30, 0.012, 0.004), (0, 1.62 - index * 0.025, 0.302), black, 0.0)
for index, material in enumerate((lamp_g, lamp_a, black)):
    cylinder("Charge lamp", 0.014, 0.015, (-0.12 + index * 0.06, 1.28, 0.305), "z", material, 0.0, 10)
box("Display", (0.12, 0.05, 0.004), (0.12, 1.28, 0.302), amber, 0.0)
box("Warning plate", (0.18, 0.12, 0.003), (0, 1.12, 0.302), yellow, 0.0)
box("Cable hook", (0.04, 0.04, 0.16), (0, 0.92, 0.08), galv, 0.004)
torus("Charge cable", 0.15, 0.022, (0, 0.80, 0.16), "z", black, 18)
box("Connector", (0.10, 0.14, 0.07), (0.12, 0.64, 0.18), lamp_r, 0.01)
cylinder("Conduit", 0.025, 1.0, (-0.18, 2.20, 0.04), "y", galv, 0.002, 10)
export("charging_point")

# --- Wall impact rail module (2.00 m) ------------------------------------
for x in (-0.8, 0.0, 0.8):
    box("Bracket", (0.06, 0.40, 0.12), (x, 0.32, 0.06), steel, 0.004)
for y in (0.22, 0.44):
    box("Rail", (2.0, 0.10, 0.06), (0, y, 0.13), yellow, 0.01)
    box("Scuffed band", (1.4, 0.02, 0.003), (0.1, y, 0.162), black, 0.0)
export("impact_rail")

# --- Sack truck ---------------------------------------------------------
for x in (-0.18, 0.18):
    box("Frame tube", (0.03, 1.20, 0.03), (x, 0.70, 0), red, 0.004, tilt=0.18)
for y in (0.45, 0.85, 1.20):
    box("Cross tube", (0.36, 0.025, 0.025), (0, y, -0.12 + y * 0.18), red, 0.003)
box("Toe plate", (0.40, 0.012, 0.22), (0, 0.06, 0.14), galv, 0.003)
for x in (-0.22, 0.22):
    cylinder("Wheel", 0.12, 0.07, (x, 0.12, -0.05), "x", black, 0.006, 16)
box("Handle grip", (0.42, 0.03, 0.03), (0, 1.30, -0.32), black, 0.006)
export("sack_truck")

# --- PPE station --------------------------------------------------------
box("Board", (1.10, 0.80, 0.02), (0, 1.50, 0.01), ivory, 0.004)
box("Header", (1.10, 0.10, 0.004), (0, 1.86, 0.022), pipe_air, 0.0)
for index in range(3):
    x = -0.38 + index * 0.24
    cylinder("Hook", 0.008, 0.10, (x, 1.68, 0.06), "z", steel, 0.0, 8)
    sphere("Hard hat", 0.11, (x, 1.70, 0.14), yellow if index != 2 else ivory, (1.0, 0.62, 1.1))
    box("Hat brim", (0.22, 0.01, 0.26), (x, 1.66, 0.14), yellow if index != 2 else ivory, 0.003)
for index in range(2):
    box("Vest", (0.34, 0.50, 0.05), (0.26 + index * 0.18, 1.33, 0.06 + index * 0.03), hivis, 0.02)
    box("Vest band", (0.345, 0.04, 0.055), (0.26 + index * 0.18, 1.25, 0.06 + index * 0.03), paper, 0.002)
box("Ear defender box", (0.26, 0.18, 0.14), (-0.30, 1.22, 0.08), polymer, 0.01)
export("ppe_station")

# =============================================================================
# Shared services
# =============================================================================

# --- Overhead service run (2.00 m) -------------------------------------
# Trapeze hangers carry a water pipe, an air pipe and a conduit bundle.
# Root at the soffit, everything hangs below local Y = 0 to -0.34.
for x in (-0.85, 0.85):
    for z in (-0.22, 0.22):
        cylinder("Hanger rod", 0.008, 0.30, (x, -0.15, z), "y", galv, 0.0, 8)
    box("Trapeze", (0.05, 0.04, 0.56), (x, -0.31, 0), galv, 0.004)
cylinder("Water main", 0.06, 2.0, (0, -0.24, -0.14), "x", pipe_water, 0.003, 18)
cylinder("Air main", 0.035, 2.0, (0, -0.255, 0.02), "x", pipe_air, 0.003, 14)
for z in (0.12, 0.16, 0.20):
    cylinder("Conduit", 0.014, 2.0, (0, -0.276, z), "x", galv, 0.0, 10)
cylinder("Flow band", 0.064, 0.07, (0.3, -0.24, -0.14), "x", yellow, 0.0, 18)
box("Junction box", (0.12, 0.10, 0.10), (-0.4, -0.25, 0.17), galv, 0.006)
export("overhead_services")

# --- Wall conduit drop with junction box -------------------------------
cylinder("Conduit drop", 0.016, 1.1, (0, 2.10, 0.03), "y", galv, 0.0, 10)
box("Junction box", (0.16, 0.16, 0.08), (0, 1.50, 0.04), galv, 0.008)
box("Box label", (0.08, 0.03, 0.002), (0, 1.53, 0.081), yellow, 0.0)
cylinder("Conduit stub", 0.016, 0.40, (0.20, 1.50, 0.03), "x", galv, 0.0, 10)
box("Isolator", (0.10, 0.14, 0.07), (0.44, 1.50, 0.035), ivory, 0.008)
box("Isolator key", (0.02, 0.06, 0.02), (0.44, 1.50, 0.08), red, 0.003)
export("conduit_drop")

# --- Wall clock and emergency phone ------------------------------------
cylinder("Clock rim", 0.16, 0.05, (0, 0, 0.025), "z", black, 0.006, 28)
cylinder("Clock face", 0.145, 0.004, (0, 0, 0.052), "z", paper, 0.0, 28)
box("Hour hand", (0.012, 0.08, 0.002), (0.02, 0.03, 0.056), black, 0.0, roll=-0.6)
box("Minute hand", (0.008, 0.12, 0.002), (-0.03, 0.04, 0.058), black, 0.0, roll=0.7)
export("wall_clock")

box("Phone box", (0.26, 0.36, 0.12), (0, 1.40, 0.06), red, 0.012)
box("Handset", (0.06, 0.22, 0.05), (-0.06, 1.42, 0.14), black, 0.012)
cylinder("Cord", 0.006, 0.20, (-0.06, 1.24, 0.14), "y", black, 0.0, 6)
box("Phone label", (0.14, 0.05, 0.002), (0.05, 1.52, 0.121), paper, 0.0)
export("emergency_phone")

# --- Waste bin and loose cartons ----------------------------------------
cylinder("Bin", 0.20, 0.55, (0, 0.275, 0), "y", enamel, 0.008, 20)
cylinder("Bin rim", 0.205, 0.03, (0, 0.55, 0), "y", black, 0.003, 20)
box("Liner fold", (0.18, 0.05, 0.02), (0, 0.56, 0.19), polymer, 0.004)
export("waste_bin")

carton((0.50, 0.36, 0.40), (0, 0.18, 0), 0)
carton((0.36, 0.26, 0.30), (0.04, 0.49, -0.02), 12)
carton((0.30, 0.20, 0.30), (0.48, 0.10, 0.10), -20)
export("carton_stack")

print("Station detail family written to", OUTPUT)
