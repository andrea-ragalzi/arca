"""Generate B-03 props with Blender 4.0.2 in background mode."""

from pathlib import Path
import bpy


OUTPUT = Path(__file__).resolve().parents[2] / "arca/assets/environment/office"
bpy.ops.wm.read_factory_settings(use_empty=True)


def material(name, color, metal, roughness):
    finish = bpy.data.materials.new(name)
    finish.use_nodes = True
    shader = finish.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Roughness"].default_value = roughness
    return finish


steel = material("Baked enamel", (0.049, 0.086, 0.093), 0.25, 0.55)
edge = material("Handled steel", (0.21, 0.24, 0.24), 0.7, 0.38)
rubber = material("Black rubber", (0.019, 0.023, 0.024), 0, 0.83)
fabric = material("Slate upholstery", (0.066, 0.093, 0.094), 0, 0.95)
worktop = material("Slate laminate", (0.17, 0.20, 0.19), 0, 0.57)


def part(name, size, center, finish, bevel=0.012):
    # Input axes are Godot X, height, depth. Blender forward is -Y.
    x, y, z = center
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, -z, y))
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = (size[0], size[2], size[1])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(finish)
    chamfer = obj.modifiers.new("Edge chamfer", "BEVEL")
    chamfer.width = bevel
    chamfer.segments = 2
    bpy.ops.object.modifier_apply(modifier=chamfer.name)
    for polygon in obj.data.polygons:
        polygon.use_smooth = True
    obj.data.use_auto_smooth = True
    normals = obj.modifiers.new("Face-weighted normals", "WEIGHTED_NORMAL")
    bpy.ops.object.modifier_apply(modifier=normals.name)
    return obj


def export(name):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.data.uv_layers.new(name="Lightmap")
    obj.data.uv_layers.active_index = 1
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(island_margin=0.025)
    bpy.ops.object.mode_set(mode="OBJECT")
    obj.data.uv_layers.active_index = 0
    bpy.ops.export_scene.gltf(filepath=str(OUTPUT / f"{name}.glb"), export_format="GLB")
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)


# Desk units are 2.2 × 0.8 × 1 m and are scaled to existing collision bounds.
part("Worktop", (2.19, 0.07, 0.99), (0, 0.765, 0), worktop, 0.024)
part("Front edge", (2.12, 0.024, 0.025), (0, 0.745, -0.49), edge)
part("Cable apron", (2.07, 0.2, 0.09), (0, 0.623, 0.33), steel)
part("Pedestal", (0.57, 0.66, 0.8), (-0.74, 0.35, 0), steel, 0.02)
for height in (0.18, 0.38, 0.58):
    part("Drawer", (0.53, 0.17, 0.04), (-0.74, height, -0.4), steel)
    part("Pull extrusion", (0.24, 0.03, 0.036), (-0.74, height + 0.04, -0.433), edge)
for depth in (-0.385, 0.385):
    part("Frame upright", (0.061, 0.72, 0.07), (0.99, 0.36, depth), steel)
    part("Rubber foot", (0.09, 0.035, 0.1), (0.99, 0.0175, depth), rubber)
part("End stretcher", (0.05, 0.05, 0.8), (0.99, 0.22, 0), edge)
export("operations_desk")

part("Seat", (0.54, 0.103, 0.49), (0, 0.47, 0), fabric, 0.04)
part("Back", (0.49, 0.47, 0.096), (0, 0.77, 0.22), fabric, 0.044)
part("Spine", (0.085, 0.41, 0.06), (0, 0.61, 0.25), steel)
part("Gas lift", (0.065, 0.37, 0.065), (0, 0.25, 0), edge)
part("Wheelbase", (0.61, 0.054, 0.068), (0, 0.088, 0), steel)
part("Wheelbase", (0.068, 0.054, 0.61), (0, 0.088, 0), steel)
for x, z in [(-0.29, 0), (0.29, 0), (0, -0.29), (0, 0.29)]:
    part("Caster", (0.077, 0.072, 0.074), (x, 0.047, z), rubber, 0.021)
export("operator_chair")

part("Rack frame", (3.18, 1.42, 0.30), (0, 0, 0), steel, 0.036)
for x in (-1.02, 0, 1.02):
    part("Instrument bay", (0.96, 1.15, 0.055), (x, -0.02, 0.137), rubber)
    part("Latch", (0.073, 0.13, 0.026), (x + 0.4, 0.53, 0.164), edge)
    for rib in range(6):
        part("Cooling slot", (0.072, 0.025, 0.027), (x - 0.28 + 0.092 * rib, 0.57, 0.155), rubber, 0.004)
export("telemetry_rack")

part("Cabinet carcass", (2.39, 1.97, 0.56), (0, 0.995, -0.02), steel, 0.037)
part("Cabinet plinth", (2.25, 0.065, 0.54), (0, 0.033, -0.005), rubber)
for x in (-1.149, 1.149):
    part("Face stile", (0.066, 1.91, 0.05), (x, 1.014, 0.277), edge)
export("filing_cabinet")

for y in (-0.277, 0.277):
    part("Shelf", (1.26, 0.052, 0.29), (0, y, 0), steel)
for x in (-0.603, 0.603):
    part("Shelf cheek", (0.054, 0.61, 0.29), (x, 0, 0), steel)
part("Shelf back", (1.21, 0.60, 0.034), (0, 0, -0.122), rubber)
part("Shelf lip", (1.20, 0.03, 0.022), (0, -0.244, 0.137), edge)
export("records_shelf")
