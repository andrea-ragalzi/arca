"""Build original ARCA clinical, freight and plant fittings in metres.

blender -b --python-exit-code 1 --python tools/blender/build_full_station_assets.py
"""
from math import pi
from pathlib import Path

import bpy

OUT = Path(__file__).resolve().parents[2] / "arca/assets/environment/station/expansion"
OUT.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)


def finish(name, color, metal, roughness, emission=0):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    surface = material.node_tree.nodes["Principled BSDF"]
    surface.inputs["Base Color"].default_value = (*color, 1)
    surface.inputs["Metallic"].default_value = metal
    surface.inputs["Roughness"].default_value = roughness
    surface.inputs["Emission Color"].default_value = (*color, 1)
    surface.inputs["Emission Strength"].default_value = emission
    return material


steel = finish("Satin steel", (.26, .30, .30), .65, .34)
blue = finish("Blue enamel", (.065, .115, .145), .28, .45)
ivory = finish("Clinical enamel", (.66, .66, .58), .12, .32)
green = finish("Bedding", (.16, .28, .23), 0, .88)
black = finish("Gasket", (.028, .035, .035), .05, .75)
yellow = finish("Safety yellow", (.58, .33, .053), .19, .47)
amber = finish("Standby LED", (.6, .28, .065), .10, .31, .80)
cyan = finish("Life support", (.10, .49, .52), .16, .26, .9)
glass = finish("Smoked polymer", (.085, .20, .21), .48, .22)
paper = finish("Work sheets", (.72, .65, .49), 0, .80)


def bevel(obj, material, radius):
    obj.data.materials.append(material)
    if radius:
        edges = obj.modifiers.new("Pressed edges", "BEVEL")
        edges.width = radius
        edges.segments = 2
        bpy.ops.object.modifier_apply(modifier=edges.name)
    for polygon in obj.data.polygons:
        polygon.use_smooth = True
    obj.data.use_auto_smooth = True
    normals = obj.modifiers.new("Face normals", "WEIGHTED_NORMAL")
    bpy.ops.object.modifier_apply(modifier=normals.name)


def box(name, size, p, material, radius=.014):
    x, y, z = p
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, -z, y))
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = (size[0], size[2], size[1])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    bevel(obj, material, radius)


def drum(name, radius, length, p, axis, material, vertices=20):
    x, y, z = p
    angle = {"x": (0, pi / 2, 0), "y": (0, 0, 0), "z": (pi / 2, 0, 0)}[axis]
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=length,
        location=(x, -z, y), rotation=angle)
    obj = bpy.context.object
    obj.name = name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    bevel(obj, material, .006)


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
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=.015)
    bpy.ops.object.mode_set(mode="OBJECT")
    obj.data.uv_layers.active_index = 0
    bpy.ops.export_scene.gltf(filepath=str(OUT / f"{name}.glb"), export_format="GLB")
    bpy.ops.object.delete(use_global=False)


def legs(width, depth, top, wheels=False):
    for x in (-width / 2 + .09, width / 2 - .09):
        for z in (.10, depth - .10):
            box("Leg", (.08, top - .09, .08), (x, (top + .09) / 2, z), steel)
            drum("Foot", .075, .09, (x, .052, z), "x" if wheels else "y", black, 12)


legs(1.0, 2.08, .56, wheels=True)
box("Bed chassis", (1.04, .13, 2.13), (0, .56, 1.07), blue)
box("Foam mattress", (.91, .16, 1.99), (0, .70, 1.04), ivory, .058)
box("Pillow", (.66, .11, .31), (0, .82, .30), ivory, .05)
box("Folded blanket", (.92, .079, .54), (0, .80, 1.65), green, .026)
for z in (.045, 2.10):
    box("End guard", (1.04, .42, .075), (0, .80, z), blue, .032)
for x in (-.49, .49):
    box("Hand rail", (.085, .055, .75), (x, .99, 1.14), steel, .02)
    for z in (.83, 1.45):
        box("Rail stand", (.043, .23, .039), (x, .90, z), steel)
export("treatment_bed")

box("Headwall frame", (1.28, .33, .11), (0, .19, .07), blue)
box("Instrument rail", (1.20, .055, .07), (0, .316, .13), steel)
for i in range(4):
    drum("Quick disconnect", .043, .026, (-.44 + .21 * i, .19, .145), "z", steel, 12)
    drum("Outlet label", .024, .032, (-.44 + .21 * i, .19, .16), "z", cyan if i in (0, 2) else yellow, 12)
box("Task lens", (.39, .049, .018), (0, .061, .13), ivory)
export("headwall")

legs(1.42, .65, .88)
box("Sink enclosure", (1.42, .21, .65), (0, .85, .325), ivory)
box("Backsplash", (1.40, .31, .065), (0, 1.06, .075), ivory)
box("Basin", (.79, .018, .35), (0, .954, .36), steel)
box("Empty basin reading", (.65, .018, .26), (0, .964, .36), black)
drum("Drain flange", .045, .017, (0, .974, .34), "y", steel)
drum("Faucet base", .035, .195, (.13, 1.06, .17), "y", steel)
drum("Faucet spout", .027, .20, (.13, 1.15, .25), "z", steel)
box("Soap dispenser", (.14, .25, .109), (-.48, 1.19, .11), blue)
export("clinical_sink")

legs(1.86, .72, .86)
box("Prep counter", (1.86, .075, .74), (0, .9, .37), ivory)
box("Drawer cluster", (.54, .57, .61), (-.58, .56, .36), blue)
for i in range(3):
    box("Drawer pull", (.28, .035, .04), (-.58, .44 + i * .17, .69), steel)
box("Work order", (.23, .019, .29), (.32, .949, .41), paper, .002)
box("Sterile tray", (.39, .037, .20), (-.28, .96, .49), steel)
for i in range(3):
    drum("Capped sample", .033, .106, (-.38 + .10 * i, 1.017, .49), "y", cyan, 12)
export("lab_counter")

box("Supply cabinet case", (1.45, 1.99, .55), (0, 1.03, .275), blue)
box("Open bay", (1.27, 1.75, .015), (0, 1.09, .553), black)
for i in range(4):
    box("Shelving", (1.30, .047, .18), (0, .34 + i * .43, .64), steel)
    for j in range(3):
        if (i + 1) * (j + 1) % 4:
            box("Supply carton", (.20, .20, .13), (-.42 + j * .38, .46 + i * .43, .652),
                ivory if j != 2 else green)
box("Toe board", (1.28, .13, .48), (0, .065, .28), black)
export("supply_cabinet")

box("Skid", (1.45, .17, 2.48), (0, .092, 1.28), steel)
box("Capsule body", (1.36, .79, 2.38), (0, .55, 1.28), ivory, .115)
box("Protective top", (1.17, .25, 1.60), (0, 1.01, 1.32), glass, .11)
box("Pump hood", (1.29, .31, .45), (0, .97, .35), blue, .035)
for x in (-.54, .54):
    box("Seal track", (.075, .12, 1.8), (x, .98, 1.36), black)
    box("Independent feed status", (.048, .068, 1.34), (x, 1.06, 1.36), cyan, .009)
    for z in (.57, 1.84):
        box("Hinge", (.095, .20, .13), (x * 1.12, .84, z), steel)
box("Foot monitor", (.42, .11, .15), (0, .86, 2.41), cyan)
export("care_capsule")

box("AHU plinth", (2.15, .16, 1.05), (0, .08, .55), steel)
box("Filter casing", (2.06, 1.67, 1.04), (0, .995, .56), blue)
for x in (-.57, .53):
    box("Maintenance door", (.86, 1.47, .082), (x, .99, 1.095), ivory, .025)
    box("Latch", (.11, .23, .05), (x + .24, 1.05, 1.16), steel)
    box("Service tag", (.26, .10, .033), (x, 1.59, 1.16), amber)
for i in range(9):
    box("Louvre", (.65, .036, .071), (.53, .52 + .097 * i, 1.15), steel, .004)
for x in (-.55, .55):
    box("Roof transition", (.72, .39, .60), (x, 2.01, .54), steel)
export("air_handler")

box("Weighbridge frame", (3.22, .10, 3.30), (0, .05, 1.65), blue)
for i in range(12):
    box("Chequer plate joint", (3.03, .018, .242), (0, .105, .27 + .25 * i), steel, .004)
for x in (-1.56, 1.56):
    box("Wheel lip", (.10, .12, 3.29), (x, .12, 1.65), yellow)
export("weighbridge")

box("Channel frame", (1.50, .028, .38), (0, .013, .19), black, .003)
for i in range(24):
    box("Drain bar", (.037, .026, .33), (-.72 + i * .0625, .03, .189), steel, .003)
export("drain_channel")

box("Reserve skid", (1.55, .18, 1.18), (0, .09, .60), steel)
box("Control housing", (1.46, 1.44, 1.05), (0, .90, .62), blue, .036)
for x in (-.46, 0, .46):
    drum("Accumulator", .167, .98, (x, 1.04, 1.12), "y", steel)
    drum("Collector collar", .184, .105, (x, 1.49, 1.12), "y", blue)
    box("Meter", (.135, .083, .022), (x, 1.10, 1.29), amber)
box("Cable gland", (.97, .30, .41), (0, 1.79, .64), black)
export("energy_reserve")

box("Converter pads", (2.72, .16, 1.67), (0, .08, .82), steel)
box("Converter body", (2.54, 1.39, 1.51), (0, .855, .84), blue, .065)
for x in (-.82, 0, .82):
    drum("Isolation standoff", .15, .49, (x, 1.79, .85), "y", ivory)
    for i in range(3):
        drum("Insulator rib", .193, .045, (x, 1.67 + i * .115, .85), "y", ivory)
    box("Louver strip", (.67, .66, .08), (x, .92, 1.6), black)
    for i in range(7):
        box("Cooling fin", (.65, .045, .045), (x, .64 + i * .086, 1.657), steel, .004)
export("converter")

box("Portal plinth", (5.6, .28, 1.55), (0, .14, .78), steel, .044)
for x in (-1.97, 1.97):
    box("Hoop shoe", (.86, .45, 1.12), (x, .44, .78), blue)
bpy.ops.mesh.primitive_torus_add(major_segments=32, minor_segments=12, location=(0, -.76, 2.04),
    major_radius=1.67, minor_radius=.189, rotation=(pi / 2, 0, 0))
bevel(bpy.context.object, blue, 0)
for x in (-1.65, 1.65):
    box("Caged emitter", (.17, .60, .21), (x, 2.07, 1.01), cyan, .035)
box("Lower bus", (2.31, .19, .66), (0, .36, .84), black)
export("portal_node")

box("Structure cassette", (2, 1.15, .12), (0, .575, .06), ivory)
box("Recessed steel kick", (2, .16, .127), (0, .08, .063), steel, .009)
box("Wash band", (2, .69, .13), (0, .512, .066), blue, .008)
box("Pressed joint", (.025, 1.15, .025), (.987, .575, .138), black, .003)
export("wall_cassette")
