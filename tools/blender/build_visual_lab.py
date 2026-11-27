"""VIS-01 laboratory for the experimental visual sandbox (Blender 4.0.2, background mode).

Builds a dressed Dino Crisis research laboratory and its service corridor in two
states that share one architectural shell:

  Shell         architecture and fixed furniture present in both states
  IntactSet     dressing that only exists while the lab is intact
  AbandonedSet  debris, fallen panels and vines that only exist when abandoned
  Dyn_*         separate pieces with their own pivot or special material
                (pendant lamps, broken luminaire, cables, glass, tanks, screens, water)

Outputs (paths relative to the ARCA root):
  arca/sandbox/lab/assets/visual_lab.glb           geometry, UV1 world-scale, UV2 lightmap atlas
  arca/sandbox/lab/assets/lightmaps/*.exr          light-group bakes (see BAKES)
  arca/sandbox/lab/assets/probes/*.exr             equirect reflection panoramas
  arca/sandbox/lab/lab_layout.json                 collisions, lights, markers for the Godot builder

Lightmap packing per baked object and state:
  <obj>_<state>_main.exr   RGB indirect irradiance of the state's main light group
                           (intact: ceiling luminaires and corridor lamps;
                           abandoned: breach floodlight and the surviving lamp)
  <obj>_<state>_aux.exr    R = emergency red group luminance (indirect only)
                           G = Third Energy glow luminance (direct + indirect, no Godot light)
                           B = ambient occlusion (1 m)
Groups combine linearly, so Godot scales each with a runtime energy.

    blender -b --python-exit-code 1 --python tools/blender/build_visual_lab.py -- [--no-bake] [--samples N] [--denoise]

Denoising requires a Blender build with OpenImageDenoise. The geometry-only
command and the bake use identical UV2 packing at the production resolutions.
"""

import json
import math
import random
import sys
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[2]
LAB = ROOT / "arca/sandbox/lab"
ASSETS = LAB / "assets"
TEXTURES = LAB / "textures"
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
BAKE = "--no-bake" not in ARGS
SAMPLES = int(ARGS[ARGS.index("--samples") + 1]) if "--samples" in ARGS else 160
RNG = random.Random(1987)

(ASSETS / "lightmaps").mkdir(parents=True, exist_ok=True)
(ASSETS / "probes").mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

# --------------------------------------------------------------------------------------
# Coordinates: everything is authored in Godot axes (x right, y up, z forward) in metres.
# Blender stores (x, -z, y); the glTF exporter converts back to Godot axes.
# --------------------------------------------------------------------------------------


def B(x: float, y: float, z: float) -> Vector:
	return Vector((x, -z, y))


COLLECTIONS: dict[str, bpy.types.Collection] = {}
for name in ("Shell", "IntactSet", "AbandonedSet", "Dynamic", "Bake"):
	collection = bpy.data.collections.new(name)
	scene.collection.children.link(collection)
	COLLECTIONS[name] = collection

LAYOUT: dict = {"collisions": [], "ramps": [], "lights": [], "markers": {}, "dynamic": {}, "probes": {}, "screens": []}

# --------------------------------------------------------------------------------------
# Materials. Names are the contract with the Godot builder (arca/sandbox/lab/materials).
# --------------------------------------------------------------------------------------

MATERIAL_SPECS = {
	# name: (texture set or None, tint RGB (linear), roughness, metallic, world tile metres)
	"lab_floor": ("lab_floor", (0.92, 0.92, 0.9), None, 0.0, 2.0),
	"lab_wall_tiles": ("lab_wall_tiles", (0.95, 0.96, 0.93), None, 0.0, 1.0),
	"lab_plaster": ("lab_plaster", (0.62, 0.64, 0.6), None, 0.0, 2.0),
	"panel_blue": ("panel_blue", (0.55, 0.75, 0.85), None, 0.25, 1.2),
	"ceiling": ("ceiling_concrete", (0.7, 0.7, 0.68), None, 0.0, 2.0),
	"corridor_floor": ("corridor_floor", (0.8, 0.8, 0.8), None, 0.9, 1.0),
	"corridor_wall": ("corridor_wall", (0.75, 0.75, 0.72), None, 0.0, 2.0),
	"grating": ("grating", (0.7, 0.7, 0.7), None, 0.9, 1.0),
	"steel": (None, (0.23, 0.25, 0.24), 0.36, 0.85, 1.0),
	"steel_dark": (None, (0.06, 0.07, 0.075), 0.45, 0.7, 1.0),
	"enamel_slate": (None, (0.061, 0.106, 0.129), 0.47, 0.3, 1.0),
	"enamel_ivory": (None, (0.36, 0.39, 0.34), 0.55, 0.15, 1.0),
	"safety_yellow": (None, (0.47, 0.31, 0.061), 0.5, 0.1, 1.0),
	"safety_red": (None, (0.42, 0.045, 0.035), 0.45, 0.1, 1.0),
	"pipe_green": (None, (0.08, 0.16, 0.1), 0.5, 0.3, 1.0),
	"epoxy": (None, (0.018, 0.02, 0.022), 0.22, 0.0, 1.0),
	"rubber": (None, (0.015, 0.016, 0.017), 0.85, 0.0, 1.0),
	"hazard": (None, (1.0, 1.0, 1.0), 0.55, 0.1, 0.5),
	"paper": (None, (0.62, 0.6, 0.52), 0.8, 0.0, 1.0),
	"binder": (None, (0.2, 0.2, 0.2), 0.6, 0.0, 1.0),
	"cork": (None, (0.32, 0.2, 0.11), 0.85, 0.0, 1.0),
	"whiteboard": (None, (0.75, 0.77, 0.74), 0.15, 0.0, 1.0),
	"concrete_debris": ("ceiling_concrete", (0.55, 0.55, 0.52), None, 0.0, 0.6),
	"vine": (None, (0.05, 0.11, 0.03), 0.65, 0.0, 1.0),
	"leaf": (None, (0.07, 0.17, 0.035), 0.55, 0.0, 1.0),
	"glass_lab": (None, (0.8, 0.9, 0.92), 0.05, 0.0, 1.0),
	"glass_tank": (None, (0.8, 0.95, 0.95), 0.03, 0.0, 1.0),
	"glass_amber": (None, (0.4, 0.15, 0.02), 0.08, 0.0, 1.0),
	"tank_fluid": (None, (0.05, 0.55, 0.6), 0.1, 0.0, 1.0),
	"specimen": (None, (0.12, 0.09, 0.07), 0.6, 0.0, 1.0),
	"luminaire": (None, (0.9, 0.92, 0.88), 0.4, 0.0, 1.0),
	"lamp_bulb": (None, (1.0, 0.85, 0.6), 0.4, 0.0, 1.0),
	"emergency_lens": (None, (0.6, 0.03, 0.02), 0.3, 0.0, 1.0),
	"screen": (None, (0.01, 0.03, 0.02), 0.2, 0.0, 1.0),
	"led": (None, (0.1, 0.7, 0.3), 0.3, 0.0, 1.0),
	"energy_core": (None, (0.3, 0.66, 0.72), 0.2, 0.0, 1.0),
	"water": (None, (0.02, 0.025, 0.025), 0.03, 0.0, 1.0),
}
# Emission for preview, panorama renders and the Third Energy bake group.
EMISSIVE = {
	"luminaire": ((1.0, 0.95, 0.86), 9.0, "A"),
	"lamp_bulb": ((1.0, 0.8, 0.55), 12.0, "A"),
	"emergency_lens": ((1.0, 0.06, 0.03), 6.0, "B"),
	"tank_fluid": ((0.18, 0.75, 0.82), 3.5, "D"),
	"energy_core": ((0.35, 0.85, 1.0), 14.0, "D"),
	"screen": ((0.1, 0.9, 0.45), 1.6, "D"),
	"led": ((0.2, 1.0, 0.4), 4.0, "D"),
}
MATERIALS: dict[str, bpy.types.Material] = {}
EMISSION_NODES: dict[str, bpy.types.ShaderNode] = {}
LAYOUT["materials"] = {name: {"textures": spec[0], "tint": spec[1], "roughness": spec[2], "metallic": spec[3],
	"tile": spec[4], "emission": EMISSIVE.get(name)} for name, spec in MATERIAL_SPECS.items()}


def load_image(path: Path, colour: bool) -> bpy.types.Image:
	image = bpy.data.images.load(str(path), check_existing=True)
	image.colorspace_settings.name = "sRGB" if colour else "Non-Color"
	return image


def make_hazard_texture() -> bpy.types.Image:
	size = 256
	image = bpy.data.images.new("hazard", size, size)
	ys, xs = np.mgrid[0:size, 0:size]
	stripe = ((xs + ys) // (size // 4)) % 2
	yellow = np.array([0.47, 0.31, 0.061, 1.0])
	black = np.array([0.02, 0.02, 0.02, 1.0])
	pixels = np.where(stripe[..., None] == 0, yellow, black).astype(np.float32)
	image.pixels.foreach_set(pixels.ravel())
	image.filepath_raw = str(TEXTURES / "hazard.png")
	image.file_format = "PNG"
	image.save()
	return image


HAZARD = make_hazard_texture()


def build_material(name: str) -> bpy.types.Material:
	textures, tint, roughness, metallic, _tile = MATERIAL_SPECS[name]
	material = bpy.data.materials.new(name)
	material.use_nodes = True
	nodes = material.node_tree.nodes
	links = material.node_tree.links
	shader = nodes["Principled BSDF"]
	uv = nodes.new("ShaderNodeUVMap")
	uv.uv_map = "UVMap"
	shader.inputs["Metallic"].default_value = metallic
	tint_node = nodes.new("ShaderNodeRGB")
	tint_node.outputs[0].default_value = (*tint, 1.0)
	if textures:
		folder = TEXTURES / textures
		albedo = nodes.new("ShaderNodeTexImage")
		albedo.image = load_image(folder / "albedo.jpg", True)
		links.new(uv.outputs[0], albedo.inputs[0])
		mix = nodes.new("ShaderNodeMix")
		mix.data_type = "RGBA"
		mix.blend_type = "MULTIPLY"
		mix.inputs[0].default_value = 1.0
		links.new(albedo.outputs[0], mix.inputs[6])
		links.new(tint_node.outputs[0], mix.inputs[7])
		links.new(mix.outputs[2], shader.inputs["Base Color"])
		if (folder / "orm.png").exists():
			orm = nodes.new("ShaderNodeTexImage")
			orm.image = load_image(folder / "orm.png", False)
			links.new(uv.outputs[0], orm.inputs[0])
			split = nodes.new("ShaderNodeSeparateColor")
			links.new(orm.outputs[0], split.inputs[0])
			links.new(split.outputs[1], shader.inputs["Roughness"])
		if (folder / "normal.png").exists():
			normal_image = nodes.new("ShaderNodeTexImage")
			normal_image.image = load_image(folder / "normal.png", False)
			links.new(uv.outputs[0], normal_image.inputs[0])
			normal_map = nodes.new("ShaderNodeNormalMap")
			normal_map.uv_map = "UVMap"
			normal_map.inputs[0].default_value = 0.8
			links.new(normal_image.outputs[0], normal_map.inputs[1])
			links.new(normal_map.outputs[0], shader.inputs["Normal"])
		if (folder / "opacity.png").exists():
			opacity = nodes.new("ShaderNodeTexImage")
			opacity.image = load_image(folder / "opacity.png", False)
			links.new(uv.outputs[0], opacity.inputs[0])
			links.new(opacity.outputs[0], shader.inputs["Alpha"])
			material.blend_method = "CLIP"
	elif name == "hazard":
		image = nodes.new("ShaderNodeTexImage")
		image.image = HAZARD
		links.new(uv.outputs[0], image.inputs[0])
		links.new(image.outputs[0], shader.inputs["Base Color"])
	else:
		links.new(tint_node.outputs[0], shader.inputs["Base Color"])
	if roughness is not None:
		shader.inputs["Roughness"].default_value = roughness
	if name.startswith("glass") or name == "water":
		shader.inputs["Transmission Weight"].default_value = 0.0 if name == "water" else 0.92
		shader.inputs["IOR"].default_value = 1.45 if name != "water" else 1.33
	if name in EMISSIVE:
		colour, strength, _group = EMISSIVE[name]
		shader.inputs["Emission Color"].default_value = (*colour, 1.0)
		shader.inputs["Emission Strength"].default_value = strength
		EMISSION_NODES[name] = shader
	return material


for material_name in MATERIAL_SPECS:
	MATERIALS[material_name] = build_material(material_name)

# --------------------------------------------------------------------------------------
# Geometry helpers. All meshes are built in world space; static parts are joined later.
# --------------------------------------------------------------------------------------


def _finish(name: str, bm: bmesh.types.BMesh, material: str, collection: str, smooth_angle: float = 0.6,
		pivot: Vector | None = None) -> bpy.types.Object:
	mesh = bpy.data.meshes.new(name)
	bm.to_mesh(mesh)
	bm.free()
	mesh.materials.append(MATERIALS[material])
	for polygon in mesh.polygons:
		polygon.use_smooth = True
	mesh.use_auto_smooth = True
	mesh.auto_smooth_angle = smooth_angle
	obj = bpy.data.objects.new(name, mesh)
	COLLECTIONS[collection].objects.link(obj)
	if pivot is not None:
		# Keep a meaningful origin for dynamic pieces (pendant pivot, hinge).
		mesh.transform(Matrix.Translation(-pivot))
		obj.location = pivot
	world_uv(obj, MATERIAL_SPECS[material][4])
	return obj


def world_uv(obj: bpy.types.Object, tile: float) -> None:
	"""Box-project UV1 from world position so every surface keeps the same texel density."""
	mesh = obj.data
	if not mesh.uv_layers:
		mesh.uv_layers.new(name="UVMap")
	uv_layer = mesh.uv_layers[0]
	matrix = obj.matrix_world
	normal_matrix = matrix.to_3x3().inverted().transposed()
	for polygon in mesh.polygons:
		normal = (normal_matrix @ polygon.normal).normalized()
		ax, ay, az = abs(normal.x), abs(normal.y), abs(normal.z)
		for loop_index in polygon.loop_indices:
			co = matrix @ mesh.vertices[mesh.loops[loop_index].vertex_index].co
			if az >= ax and az >= ay:
				u, v = co.x, co.y
			elif ax >= ay:
				u, v = co.y * (1 if normal.x > 0 else -1), co.z
			else:
				u, v = co.x * (-1 if normal.y > 0 else 1), co.z
			uv_layer.data[loop_index].uv = (u / tile, v / tile)


def box(name: str, size, center, material: str, collection: str = "Shell", bevel: float = 0.006,
		rotation_y: float = 0.0, collide: bool = False, pivot=None, segments: int = 1) -> bpy.types.Object:
	sx, sy, sz = size
	bm = bmesh.new()
	bmesh.ops.create_cube(bm, size=1.0)
	bmesh.ops.scale(bm, vec=Vector((sx, sz, sy)), verts=bm.verts)
	if bevel > 0.0 and min(size) > bevel * 2.5:
		bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=segments, profile=0.5, affect="EDGES",
			clamp_overlap=True)
	if rotation_y:
		bmesh.ops.rotate(bm, cent=Vector(), matrix=Matrix.Rotation(rotation_y, 3, "Z"), verts=bm.verts)
	bmesh.ops.translate(bm, vec=B(*center), verts=bm.verts)
	obj = _finish(name, bm, material, collection, pivot=B(*pivot) if pivot else None)
	if collide:
		add_collision(name, size, center, rotation_y)
	return obj


def cylinder(name: str, radius: float, height: float, base, material: str, collection: str = "Shell",
		segments: int = 24, axis: str = "y", radius_top: float | None = None, caps: bool = True,
		bevel: float = 0.0, pivot=None) -> bpy.types.Object:
	bm = bmesh.new()
	bmesh.ops.create_cone(bm, cap_ends=caps, cap_tris=False, segments=segments, radius1=radius,
		radius2=radius if radius_top is None else radius_top, depth=height)
	if bevel > 0.0 and caps:
		rims = [edge for edge in bm.edges if not all(len(face.verts) == 4 for face in edge.link_faces)]
		bmesh.ops.bevel(bm, geom=rims, offset=bevel, segments=1, profile=0.5, affect="EDGES", clamp_overlap=True)
	bmesh.ops.translate(bm, vec=Vector((0, 0, height * 0.5)), verts=bm.verts)
	if axis == "x":
		bmesh.ops.rotate(bm, cent=Vector(), matrix=Matrix.Rotation(math.pi * 0.5, 3, "Y"), verts=bm.verts)
	elif axis == "z":
		bmesh.ops.rotate(bm, cent=Vector(), matrix=Matrix.Rotation(math.pi * 0.5, 3, "X"), verts=bm.verts)
	bmesh.ops.translate(bm, vec=B(*base), verts=bm.verts)
	return _finish(name, bm, material, collection, smooth_angle=1.0, pivot=B(*pivot) if pivot else None)


def sphere(name: str, radius: float, center, material: str, collection: str = "Shell", scale=(1, 1, 1),
		subdivisions: int = 2, noise: float = 0.0) -> bpy.types.Object:
	bm = bmesh.new()
	bmesh.ops.create_icosphere(bm, subdivisions=subdivisions, radius=radius)
	sx, sy, sz = scale
	bmesh.ops.scale(bm, vec=Vector((sx, sz, sy)), verts=bm.verts)
	if noise > 0.0:
		for vert in bm.verts:
			vert.co += vert.normal * RNG.uniform(-noise, noise)
	bmesh.ops.translate(bm, vec=B(*center), verts=bm.verts)
	return _finish(name, bm, material, collection, smooth_angle=1.2)


def tube(name: str, points, radius: float, material: str, collection: str = "Shell", resolution: int = 10,
		pivot=None) -> bpy.types.Object:
	"""Pipe or cable through Godot-space points, converted to a mesh."""
	curve = bpy.data.curves.new(name + "_curve", "CURVE")
	curve.dimensions = "3D"
	curve.bevel_depth = radius
	curve.bevel_resolution = 2
	curve.use_fill_caps = True
	spline = curve.splines.new("BEZIER")
	spline.bezier_points.add(len(points) - 1)
	for index, point in enumerate(points):
		bezier = spline.bezier_points[index]
		bezier.co = B(*point)
		bezier.handle_left_type = bezier.handle_right_type = "AUTO"
	spline.resolution_u = resolution
	holder = bpy.data.objects.new(name + "_tmp", curve)
	scene.collection.objects.link(holder)
	depsgraph = bpy.context.evaluated_depsgraph_get()
	mesh = bpy.data.meshes.new_from_object(holder.evaluated_get(depsgraph))
	bpy.data.objects.remove(holder)
	bpy.data.curves.remove(curve)
	bm = bmesh.new()
	bm.from_mesh(mesh)
	bpy.data.meshes.remove(mesh)
	return _finish(name, bm, material, collection, smooth_angle=1.2, pivot=B(*pivot) if pivot else None)


def torus(name: str, major: float, minor: float, center, material: str, axis: str = "z",
		collection: str = "Shell") -> bpy.types.Object:
	bm = bmesh.new()
	segments, sides = 24, 8
	rings = []
	for i in range(segments):
		a = math.tau * i / segments
		ring = []
		for j in range(sides):
			b = math.tau * j / sides
			r = major + minor * math.cos(b)
			local = Vector((r * math.cos(a), r * math.sin(a), minor * math.sin(b)))
			ring.append(bm.verts.new(local))
		rings.append(ring)
	for i in range(segments):
		for j in range(sides):
			bm.faces.new((rings[i][j], rings[(i + 1) % segments][j], rings[(i + 1) % segments][(j + 1) % sides],
				rings[i][(j + 1) % sides]))
	if axis == "x":
		bmesh.ops.rotate(bm, cent=Vector(), matrix=Matrix.Rotation(math.pi * 0.5, 3, "Y"), verts=bm.verts)
	elif axis == "y":
		pass  # ring lies in Blender XY = Godot XZ (horizontal)
	else:
		bmesh.ops.rotate(bm, cent=Vector(), matrix=Matrix.Rotation(math.pi * 0.5, 3, "X"), verts=bm.verts)
	bmesh.ops.translate(bm, vec=B(*center), verts=bm.verts)
	return _finish(name, bm, material, collection, smooth_angle=1.2)


def quad(name: str, size, center, material: str, collection: str = "Shell", facing: str = "+z",
		rotation_y: float = 0.0, tilt: float = 0.0) -> bpy.types.Object:
	"""Single-sided plane. `facing` is the Godot-space normal."""
	w, h = size
	bm = bmesh.new()
	verts = [bm.verts.new(Vector(v)) for v in ((-w / 2, -h / 2, 0), (w / 2, -h / 2, 0), (w / 2, h / 2, 0), (-w / 2, h / 2, 0))]
	bm.faces.new(verts)
	# Built facing Blender +Z (= Godot +Y). Rotate to the requested Godot normal.
	rotations = {"+y": Matrix.Identity(3), "-y": Matrix.Rotation(math.pi, 3, "X"),
		"+z": Matrix.Rotation(math.pi * 0.5, 3, "X"), "-z": Matrix.Rotation(-math.pi * 0.5, 3, "X"),
		"+x": Matrix.Rotation(math.pi * 0.5, 3, "Y") @ Matrix.Rotation(math.pi * 0.5, 3, "Z"),
		"-x": Matrix.Rotation(-math.pi * 0.5, 3, "Y") @ Matrix.Rotation(-math.pi * 0.5, 3, "Z")}
	matrix = rotations[facing]
	if tilt:
		matrix = Matrix.Rotation(tilt, 3, "X") @ matrix
	if rotation_y:
		matrix = Matrix.Rotation(rotation_y, 3, "Z") @ matrix
	bmesh.ops.rotate(bm, cent=Vector(), matrix=matrix, verts=bm.verts)
	bmesh.ops.translate(bm, vec=B(*center), verts=bm.verts)
	return _finish(name, bm, material, collection)


def add_collision(name: str, size, center, rotation_y: float = 0.0) -> None:
	LAYOUT["collisions"].append({"name": name, "size": list(size), "center": list(center), "rotation_y": rotation_y})


def add_ramp(name: str, x_range, z_range, rise: float) -> None:
	"""Walkable slope rising from z_range[0] (y=0) to z_range[1] (y=rise)."""
	LAYOUT["ramps"].append({"name": name, "x": list(x_range), "z": list(z_range), "rise": rise})


def add_light(name: str, kind: str, position, group: str, colour, blender_power: float, godot_energy: float,
		godot_range: float = 6.0, direction=(0, -1, 0), angle: float = 60.0, shadow: bool = False,
		size=(0.1, 0.1), states=("intact",), dynamic_only: bool = False) -> None:
	data_type = {"omni": "POINT", "spot": "SPOT", "area": "AREA"}[kind]
	light_data = bpy.data.lights.new(name, data_type)
	light_data.color = colour
	light_data.energy = blender_power
	if kind == "spot":
		light_data.spot_size = math.radians(angle)
		light_data.spot_blend = 0.45
		light_data.shadow_soft_size = 0.05
	elif kind == "area":
		light_data.shape = "RECTANGLE"
		light_data.size, light_data.size_y = size
	else:
		light_data.shadow_soft_size = 0.06
	obj = bpy.data.objects.new(name, light_data)
	COLLECTIONS["Bake"].objects.link(obj)
	obj.location = B(*position)
	d = Vector(direction).normalized()
	obj.rotation_euler = (-B(*d)).to_track_quat("Z", "Y").to_euler()
	obj["group"] = group
	LAYOUT["lights"].append({"name": name, "kind": kind, "position": list(position), "direction": list(direction),
		"group": group, "colour": list(colour), "energy": godot_energy, "range": godot_range, "angle": angle,
		"shadow": shadow, "states": list(states), "dynamic_only": dynamic_only})


# --------------------------------------------------------------------------------------
# Dimensions
# --------------------------------------------------------------------------------------

LAB_X = 4.5          # lab interior is x in [-4.5, 4.5]
LAB_Z = 11.0         # lab interior is z in [0, 11]
LAB_H = 2.65
COR_X = 1.5          # corridor interior is x in [-1.5, 1.5]
COR_Z = -16.0        # corridor runs from z = -16 to 0
COR_H = 2.5
DOOR_W = 0.9         # half width of the lab doorway
DOOR_H = 2.3
WALL = 0.2
BREACH = ((0.6, 1.8), (4.5, 6.0))   # ceiling hole x, z ranges
BAY = (1.0, 7.0)                    # containment bay starts at x = 1.0, z = 7.0
BAY_H = 0.3

# --------------------------------------------------------------------------------------
# Laboratory shell
# --------------------------------------------------------------------------------------

# Floor in three strips around the sump channel at z 1.4..1.8.
box("LabFloorA", (LAB_X * 2, 0.1, 1.4), (0, -0.05, 0.7), "lab_floor", bevel=0)
box("LabFloorB", (LAB_X * 2, 0.1, LAB_Z - 1.8), (0, -0.05, 1.8 + (LAB_Z - 1.8) / 2), "lab_floor", bevel=0)
box("SumpBed", (LAB_X * 2 - 0.2, 0.05, 0.4), (0, -0.2, 1.6), "steel_dark", bevel=0)
box("SumpLipA", (LAB_X * 2 - 0.2, 0.03, 0.03), (0, -0.015, 1.415), "steel", bevel=0.004)
box("SumpLipB", (LAB_X * 2 - 0.2, 0.03, 0.03), (0, -0.015, 1.785), "steel", bevel=0.004)
box("SumpGrating", (LAB_X * 2 - 0.25, 0.02, 0.36), (0, -0.012, 1.6), "grating", bevel=0)
add_collision("LabFloor", (LAB_X * 2, 0.2, LAB_Z), (0, -0.1, LAB_Z / 2))

# Ceiling with the breach opening.
(bx0, bx1), (bz0, bz1) = BREACH
ceiling_parts = [
	((-LAB_X, bx0), (0, LAB_Z)), ((bx1, LAB_X), (0, LAB_Z)),
	((bx0, bx1), (0, bz0)), ((bx0, bx1), (bz1, LAB_Z)),
]
for index, ((x0, x1), (z0, z1)) in enumerate(ceiling_parts):
	box(f"Soffit{index}", (x1 - x0, 0.08, z1 - z0), ((x0 + x1) / 2, LAB_H + 0.04, (z0 + z1) / 2), "ceiling", bevel=0)
# T-bar grid at 1.0 m (skipping the breach, which the intact panel or wreckage fills).
for x in np.arange(-LAB_X + 1.0, LAB_X, 1.0):
	for z0, z1 in ((0.0, bz0), (bz1, LAB_Z)) if bx0 - 0.05 < x < bx1 + 0.05 else ((0.0, LAB_Z),):
		box(f"TBarX{x:.1f}_{z0:.1f}", (0.03, 0.025, z1 - z0), (x, LAB_H - 0.012, (z0 + z1) / 2), "steel", bevel=0.003)
for z in np.arange(1.0, LAB_Z, 1.0):
	box(f"TBarZ{z:.1f}", (LAB_X * 2, 0.025, 0.03), (0, LAB_H - 0.012, z), "steel", bevel=0.003)
# Service void above the breach.
VOID_H = 0.7
box("VoidWallW", (0.06, VOID_H, bz1 - bz0 + 0.6), (bx0 - 0.33, LAB_H + VOID_H / 2, (bz0 + bz1) / 2), "ceiling", bevel=0)
box("VoidWallE", (0.06, VOID_H, bz1 - bz0 + 0.6), (bx1 + 0.33, LAB_H + VOID_H / 2, (bz0 + bz1) / 2), "ceiling", bevel=0)
box("VoidWallN", (bx1 - bx0 + 0.72, VOID_H, 0.06), ((bx0 + bx1) / 2, LAB_H + VOID_H / 2, bz1 + 0.33), "ceiling", bevel=0)
box("VoidWallS", (bx1 - bx0 + 0.72, VOID_H, 0.06), ((bx0 + bx1) / 2, LAB_H + VOID_H / 2, bz0 - 0.33), "ceiling", bevel=0)
box("VoidTop", (bx1 - bx0 + 0.72, 0.06, bz1 - bz0 + 0.72), ((bx0 + bx1) / 2, LAB_H + VOID_H + 0.03, (bz0 + bz1) / 2), "ceiling", bevel=0)
box("VoidDuct", (0.42, 0.3, bz1 - bz0 + 0.6), (bx0 + 0.05, LAB_H + 0.42, (bz0 + bz1) / 2), "steel", bevel=0.01)
tube("VoidPipe", [(bx1 + 0.25, LAB_H + 0.25, bz0 - 0.3), (bx1 + 0.25, LAB_H + 0.25, bz1 + 0.3)], 0.05, "pipe_green")
box("VoidFloodlight", (0.22, 0.16, 0.2), (bx1 - 0.15, LAB_H + VOID_H - 0.12, bz1 - 0.1), "steel_dark", bevel=0.01)


def wall_run(prefix: str, axis: str, fixed: float, start: float, end: float, inner_sign: float,
		openings=()) -> None:
	"""A wall with tiled wainscot, chair rail, skirting and plaster above. `axis` is the run axis."""
	segments = []
	cursor = start
	for o0, o1 in sorted(openings):
		segments.append((cursor, o0))
		cursor = o1
	segments.append((cursor, end))
	for index, (a, b) in enumerate(segments):
		if b - a < 0.01:
			continue
		length = b - a
		mid = (a + b) / 2
		def place(size_run, height, depth, y, offset, material, name, bevel=0.0):
			if axis == "z":
				box(f"{prefix}{name}{index}", (depth, height, size_run), (fixed - inner_sign * offset, y, mid), material, bevel=bevel)
			else:
				box(f"{prefix}{name}{index}", (size_run, height, depth), (mid, y, fixed - inner_sign * offset), material, bevel=bevel)
		place(length, LAB_H, WALL, LAB_H / 2, -WALL / 2, "lab_plaster", "Core")
		place(length, 1.1, 0.025, 0.65, 0.012, "lab_wall_tiles", "Tiles")
		place(length, 0.1, 0.035, 0.05, 0.018, "rubber", "Skirt", 0.004)
		place(length, 0.05, 0.04, 1.215, 0.02, "steel", "Rail", 0.006)
		place(length, 0.12, 0.03, LAB_H - 0.06, 0.015, "enamel_slate", "Cornice", 0.004)
		if axis == "z":
			add_collision(f"{prefix}{index}", (WALL, LAB_H, length), (fixed + inner_sign * -1 * -WALL / 2 * -1 if False else fixed + (WALL / 2) * (-inner_sign), LAB_H / 2, mid))
		else:
			add_collision(f"{prefix}{index}", (length, LAB_H, WALL), (mid, LAB_H / 2, fixed + (WALL / 2) * (-inner_sign)))


# inner_sign: direction from the wall towards the room interior.
wall_run("WallW", "z", -LAB_X, 0.0, LAB_Z, +1.0)
wall_run("WallE", "z", LAB_X, 0.0, LAB_Z, -1.0)
wall_run("WallN", "x", LAB_Z, -LAB_X, LAB_X, -1.0)
wall_run("WallS", "x", 0.0, -LAB_X, LAB_X, +1.0, openings=[(-DOOR_W, DOOR_W)])
box("DoorLintel", (DOOR_W * 2, LAB_H - DOOR_H, WALL), (0, (LAB_H + DOOR_H) / 2, -WALL / 2), "lab_plaster", bevel=0)
# Door frame with hazard reveals.
for side in (-1, 1):
	box(f"DoorJamb{side}", (0.12, DOOR_H, WALL + 0.08), (side * (DOOR_W + 0.04), DOOR_H / 2, -WALL / 2), "steel", bevel=0.01)
	box(f"DoorHazard{side}", (0.02, DOOR_H - 0.1, WALL + 0.02), (side * (DOOR_W - 0.0), DOOR_H / 2, -WALL / 2), "hazard", bevel=0)
box("DoorHead", (DOOR_W * 2 + 0.2, 0.14, WALL + 0.08), (0, DOOR_H + 0.05, -WALL / 2), "steel", bevel=0.01)
box("DoorSill", (DOOR_W * 2, 0.012, WALL + 0.1), (0, 0.006, -WALL / 2), "steel", bevel=0.003)
box("DoorPanel", (0.18, 0.28, 0.05), (DOOR_W + 0.32, 1.25, 0.03), "enamel_ivory", bevel=0.008)
box("DoorPanelKey", (0.1, 0.06, 0.012), (DOOR_W + 0.32, 1.3, 0.058), "screen", bevel=0.002)

# Enamel pilasters dividing the side walls into bays.
for z in (1.0, 3.2, 5.4, 7.6, 9.8):
	for side in (-1, 1):
		box(f"Pilaster{side}_{z}", (0.07, LAB_H - 0.12, 0.26), (side * (LAB_X - 0.035), (LAB_H - 0.12) / 2, z), "enamel_slate", bevel=0.01)

# Recessed linear luminaires (housing in shell, diffuser uses the emissive material).
LUMINAIRES = [(-2.4, 3.0), (2.4, 3.0), (2.4, 5.4), (2.0, 9.3)]
for index, (x, z) in enumerate(LUMINAIRES):
	box(f"LumHousing{index}", (0.34, 0.05, 1.3), (x, LAB_H - 0.025, z), "steel", bevel=0.006)
	box(f"LumDiffuser{index}", (0.26, 0.012, 1.2), (x, LAB_H - 0.055, z), "luminaire", bevel=0.002)
	add_light(f"Luminaire{index}", "area", (x, LAB_H - 0.07, z), "A", (1.0, 0.95, 0.86), 70.0, 1.15,
		godot_range=6.5, size=(0.26, 1.2), shadow=(index == 0))

# Ceiling services: duct, sprinkler main and a cable tray.
box("Duct", (0.5, 0.26, LAB_Z), (3.2, LAB_H - 0.2, LAB_Z / 2), "steel", bevel=0.012)
for z in np.arange(0.6, LAB_Z, 1.5):
	box(f"DuctBand{z:.1f}", (0.54, 0.3, 0.04), (3.2, LAB_H - 0.2, z), "steel_dark", bevel=0.004)
	box(f"DuctHanger{z:.1f}", (0.02, 0.1, 0.02), (3.2, LAB_H - 0.03, z), "steel_dark", bevel=0)
tube("Sprinkler", [(-1.0, LAB_H - 0.12, 0.2), (-1.0, LAB_H - 0.12, LAB_Z - 0.2)], 0.035, "safety_red")
for z in np.arange(1.0, LAB_Z, 2.0):
	cylinder(f"SprinklerHead{z:.0f}", 0.018, 0.06, (-1.0, LAB_H - 0.2, z), "steel", segments=10)
box("CableTray", (0.36, 0.06, LAB_Z), (-3.6, LAB_H - 0.25, LAB_Z / 2), "steel", bevel=0.004)
for k, (dx, r) in enumerate(((-0.1, 0.02), (-0.03, 0.025), (0.05, 0.018), (0.11, 0.022))):
	tube(f"TrayCable{k}", [(-3.6 + dx, LAB_H - 0.2, 0.1), (-3.6 + dx, LAB_H - 0.2 + RNG.uniform(-0.01, 0.01), LAB_Z / 2),
		(-3.6 + dx, LAB_H - 0.2, LAB_Z - 0.1)], r, "rubber")

# Emergency lamps (red), shell fixtures with emissive lenses.
EMERGENCY = [(-LAB_X + 0.08, 2.2, 6.5, "+x"), (LAB_X - 0.08, 2.2, 1.6, "-x"), (2.0, 2.2, LAB_Z - 0.08, "-z"),
	(-0.0, 2.2, 0.08, "+z")]
for index, (x, y, z, facing) in enumerate(EMERGENCY):
	normal = {"+x": (1, 0, 0), "-x": (-1, 0, 0), "+z": (0, 0, 1), "-z": (0, 0, -1)}[facing]
	box(f"EmergencyBody{index}", (0.16 if facing[1] == "z" else 0.08, 0.12, 0.08 if facing[1] == "z" else 0.16),
		(x, y, z), "steel_dark", bevel=0.01)
	sphere(f"EmergencyLens{index}", 0.045, (x + normal[0] * 0.05, y, z + normal[2] * 0.05), "emergency_lens", scale=(1, 0.8, 1))
	add_light(f"Emergency{index}", "omni", (x + normal[0] * 0.15, y, z + normal[2] * 0.15), "B", (1.0, 0.08, 0.04),
		25.0, 0.9, godot_range=4.0, states=("intact", "abandoned"))

# --------------------------------------------------------------------------------------
# Containment bay: platform, ramp, steps, glazed partition, specimen tanks, energy console
# --------------------------------------------------------------------------------------

box("BayPlatform", (LAB_X - BAY[0], BAY_H, LAB_Z - BAY[1]), ((LAB_X + BAY[0]) / 2, BAY_H / 2, (LAB_Z + BAY[1]) / 2),
	"corridor_floor", bevel=0.008)
box("BayNosing", (LAB_X - BAY[0], 0.03, 0.06), ((LAB_X + BAY[0]) / 2, BAY_H - 0.015, BAY[1] + 0.03), "hazard", bevel=0.003)
add_collision("BayPlatform", (LAB_X - BAY[0], BAY_H, LAB_Z - BAY[1]), ((LAB_X + BAY[0]) / 2, BAY_H / 2, (LAB_Z + BAY[1]) / 2))
# Ramp on the west side of the bay front, steps on the east side.
RAMP_X = (BAY[0], 2.4)
RAMP_Z = (5.0, BAY[1])
ramp_len = RAMP_Z[1] - RAMP_Z[0]
ramp_angle = math.atan2(BAY_H, ramp_len)
box("Ramp", (RAMP_X[1] - RAMP_X[0], 0.06, math.hypot(ramp_len, BAY_H)),
	((RAMP_X[0] + RAMP_X[1]) / 2, BAY_H / 2 - 0.03, (RAMP_Z[0] + RAMP_Z[1]) / 2), "corridor_floor", bevel=0.004)
bpy.data.objects["Ramp"].data.transform(Matrix.Translation(B((RAMP_X[0] + RAMP_X[1]) / 2, BAY_H / 2 - 0.03, (RAMP_Z[0] + RAMP_Z[1]) / 2))
	@ Matrix.Rotation(-ramp_angle, 4, "X") @ Matrix.Translation(-B((RAMP_X[0] + RAMP_X[1]) / 2, BAY_H / 2 - 0.03, (RAMP_Z[0] + RAMP_Z[1]) / 2)))
world_uv(bpy.data.objects["Ramp"], 1.0)
box("RampSkirtW", (0.04, BAY_H, ramp_len), (RAMP_X[0] - 0.02, BAY_H / 2, (RAMP_Z[0] + RAMP_Z[1]) / 2), "steel", bevel=0.003)
add_ramp("Ramp", RAMP_X, RAMP_Z, BAY_H)
STEP_X = (2.4, LAB_X)
for index, (z0, height) in enumerate(((6.4, 0.1), (6.7, 0.2))):
	box(f"Step{index}", (STEP_X[1] - STEP_X[0], height, BAY[1] - z0), ((STEP_X[0] + STEP_X[1]) / 2, height / 2, (z0 + BAY[1]) / 2),
		"corridor_floor", bevel=0.006)
	box(f"StepNosing{index}", (STEP_X[1] - STEP_X[0], 0.02, 0.05), ((STEP_X[0] + STEP_X[1]) / 2, height - 0.01, z0 + 0.025),
		"hazard", bevel=0.002)
add_ramp("StepsSlope", STEP_X, (6.1, BAY[1]), BAY_H)
# Handrail along the ramp's open west edge.
for z in (5.05, 6.0, 6.95):
	y0 = BAY_H * (z - RAMP_Z[0]) / ramp_len
	cylinder(f"RailPost{z}", 0.022, 0.95, (BAY[0] + 0.05, y0, z), "safety_yellow", segments=12)
tube("Rail", [(BAY[0] + 0.05, 0.95, 5.05), (BAY[0] + 0.05, 0.95 + BAY_H * 0.5, 6.0), (BAY[0] + 0.05, 0.95 + BAY_H, 6.95)],
	0.025, "safety_yellow")
add_collision("RampRail", (0.08, 1.0, ramp_len), (BAY[0] + 0.05, 0.5, (RAMP_Z[0] + RAMP_Z[1]) / 2))

# Glazed partition along x = 1.0 between the bay and the main laboratory.
for z in np.arange(BAY[1], LAB_Z + 0.01, 1.0):
	box(f"Mullion{z:.0f}", (0.08, LAB_H - BAY_H, 0.07), (BAY[0], BAY_H + (LAB_H - BAY_H) / 2, z), "enamel_slate", bevel=0.008)
box("PartitionSill", (0.14, 0.14, LAB_Z - BAY[1]), (BAY[0], BAY_H + 0.07, (BAY[1] + LAB_Z) / 2), "enamel_slate", bevel=0.01)
box("PartitionHead", (0.14, 0.1, LAB_Z - BAY[1]), (BAY[0], LAB_H - 0.05, (BAY[1] + LAB_Z) / 2), "enamel_slate", bevel=0.01)
box("PartitionGlass", (0.012, LAB_H - BAY_H - 0.24, LAB_Z - BAY[1] - 0.04), (BAY[0], BAY_H + 0.14 + (LAB_H - BAY_H - 0.24) / 2,
	(BAY[1] + LAB_Z) / 2), "glass_lab", collection="Dynamic", bevel=0)
add_collision("Partition", (0.12, LAB_H, LAB_Z - BAY[1]), (BAY[0], LAB_H / 2, (BAY[1] + LAB_Z) / 2))

# Specimen tanks with Third Energy fluid.
TANKS = [(2.5, 9.7), (3.8, 9.7)]
for index, (x, z) in enumerate(TANKS):
	cylinder(f"TankPlinth{index}", 0.5, 0.25, (x, BAY_H, z), "steel", segments=32, bevel=0.01)
	cylinder(f"TankPlinthRing{index}", 0.52, 0.03, (x, BAY_H + 0.22, z), "steel_dark", segments=32)
	cylinder(f"TankCap{index}", 0.5, 0.22, (x, BAY_H + 1.95, z), "steel", segments=32, bevel=0.01)
	cylinder(f"TankCapRing{index}", 0.47, 0.04, (x, BAY_H + 1.93, z), "safety_yellow", segments=32)
	for k, angle in enumerate((0.3, 2.4, 4.4)):
		cylinder(f"TankStrut{index}_{k}", 0.018, 1.7, (x + math.cos(angle) * 0.46, BAY_H + 0.25, z + math.sin(angle) * 0.46),
			"steel_dark", segments=8)
	tube(f"TankFeedA{index}", [(x - 0.15, BAY_H + 2.17, z), (x - 0.15, LAB_H - 0.05, z - 0.05)], 0.035, "steel")
	tube(f"TankFeedB{index}", [(x + 0.2, BAY_H + 2.17, z + 0.1), (x + 0.25, LAB_H - 0.1, z + 0.3), (x + 0.25, LAB_H - 0.1, LAB_Z - 0.1)],
		0.028, "pipe_green")
	cylinder(f"TankGlass{index}", 0.44, 1.7, (x, BAY_H + 0.25, z), "glass_tank", collection="Dynamic", segments=40, caps=False)
	cylinder(f"TankFluid{index}", 0.42, 1.5, (x, BAY_H + 0.27, z), "tank_fluid", collection="Dynamic", segments=40)
	# Curled embryo silhouette.
	sphere(f"SpecimenBody{index}", 0.16, (x, BAY_H + 1.05, z), "specimen", collection="Dynamic", scale=(1.0, 1.25, 0.85), subdivisions=3)
	sphere(f"SpecimenHead{index}", 0.08, (x + 0.09, BAY_H + 1.27, z - 0.04), "specimen", collection="Dynamic", scale=(1.4, 0.9, 0.9), subdivisions=2)
	tube(f"SpecimenTail{index}", [(x - 0.1, BAY_H + 0.95, z + 0.05), (x - 0.12, BAY_H + 0.78, z - 0.08), (x + 0.04, BAY_H + 0.72, z - 0.12)],
		0.035, "specimen", collection="Dynamic")
	add_collision(f"Tank{index}", (1.0, 2.2, 1.0), (x, BAY_H + 1.1, z))
	add_light(f"TankGlow{index}", "omni", (x, BAY_H + 1.0, z - 0.6), "D", (0.3, 0.85, 0.95), 0.0, 0.8,
		godot_range=3.0, states=("intact", "abandoned"), dynamic_only=True)

# Third Energy console (the time-shift device). The core and ring are Godot-side components.
DEVICE = (3.2, BAY_H, 7.9)
box("ConsoleBase", (0.62, 0.8, 0.5), (DEVICE[0], BAY_H + 0.4, DEVICE[2]), "enamel_ivory", bevel=0.02)
box("ConsoleTop", (0.66, 0.06, 0.42), (DEVICE[0], BAY_H + 0.86, DEVICE[2] - 0.06), "steel", bevel=0.01)
box("ConsoleScreen", (0.36, 0.2, 0.012), (DEVICE[0], BAY_H + 0.98, DEVICE[2] + 0.14), "screen", bevel=0.002)
box("ConsoleKick", (0.6, 0.08, 0.46), (DEVICE[0], BAY_H + 0.04, DEVICE[2]), "rubber", bevel=0.005)
for k, dx in enumerate((-0.2, -0.1, 0.0, 0.1, 0.2)):
	box(f"ConsoleKey{k}", (0.06, 0.012, 0.05), (DEVICE[0] + dx, BAY_H + 0.895, DEVICE[2] - 0.15), "safety_yellow" if k == 2 else "steel_dark", bevel=0.002)
cylinder("CoreMountPost", 0.04, 0.55, (DEVICE[0], BAY_H + 0.89, DEVICE[2] + 0.05), "steel", segments=12)
torus("CoreRing", 0.26, 0.022, (DEVICE[0], BAY_H + 1.6, DEVICE[2] + 0.05), "steel_dark", axis="z")
add_collision("Console", (0.7, 1.0, 0.6), (DEVICE[0], BAY_H + 0.5, DEVICE[2]))
LAYOUT["markers"]["device"] = [DEVICE[0], BAY_H, DEVICE[2]]
LAYOUT["markers"]["core"] = [DEVICE[0], BAY_H + 1.6, DEVICE[2] + 0.05]
LAYOUT["screens"].append({"name": "ConsoleScreen", "channel": 2})

# --------------------------------------------------------------------------------------
# Benches and furniture
# --------------------------------------------------------------------------------------


def base_cabinets(prefix: str, x0: float, x1: float, z0: float, z1: float, front: str, height: float = 0.86) -> None:
	"""Cabinet run with doors on the `front` side ("+x", "-x", "+z", "-z")."""
	cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	box(f"{prefix}Carcass", (x1 - x0, height - 0.1, z1 - z0), (cx, 0.1 + (height - 0.1) / 2, cz), "enamel_slate", bevel=0.006)
	inset = 0.05
	if front in ("+x", "-x"):
		box(f"{prefix}Plinth", (x1 - x0 - 2 * inset, 0.1, z1 - z0), (cx - (inset if front == "+x" else -inset), 0.05, cz), "rubber", bevel=0)
		count = max(1, round((z1 - z0) / 0.6))
		width = (z1 - z0) / count
		face_x = x1 if front == "+x" else x0
		sign = 1 if front == "+x" else -1
		for k in range(count):
			zc = z0 + width * (k + 0.5)
			box(f"{prefix}Door{k}", (0.02, height - 0.16, width - 0.008), (face_x + sign * 0.01, 0.13 + (height - 0.16) / 2, zc), "panel_blue", bevel=0.004)
			box(f"{prefix}Pull{k}", (0.025, 0.022, 0.14), (face_x + sign * 0.035, height - 0.12, zc + width * 0.3), "steel", bevel=0.004)
	else:
		box(f"{prefix}Plinth", (x1 - x0, 0.1, z1 - z0 - 2 * inset), (cx, 0.05, cz - (inset if front == "+z" else -inset)), "rubber", bevel=0)
		count = max(1, round((x1 - x0) / 0.6))
		width = (x1 - x0) / count
		face_z = z1 if front == "+z" else z0
		sign = 1 if front == "+z" else -1
		for k in range(count):
			xc = x0 + width * (k + 0.5)
			box(f"{prefix}Door{k}", (width - 0.008, height - 0.16, 0.02), (xc, 0.13 + (height - 0.16) / 2, face_z + sign * 0.01), "panel_blue", bevel=0.004)
			box(f"{prefix}Pull{k}", (0.14, 0.022, 0.025), (xc + width * 0.3, height - 0.12, face_z + sign * 0.035), "steel", bevel=0.004)


def worktop(name: str, x0: float, x1: float, z0: float, z1: float, height: float = 0.86) -> None:
	box(name, (x1 - x0 + 0.04, 0.04, z1 - z0 + 0.04), ((x0 + x1) / 2, height + 0.02, (z0 + z1) / 2), "epoxy", bevel=0.008)


def crt(name: str, position, facing_yaw: float, size: float = 0.36, channel: int = 0, collection: str = "Shell") -> None:
	x, y, z = position
	box(f"{name}Case", (size, size * 0.85, size * 0.95), (x, y + size * 0.425, z), "enamel_ivory", rotation_y=facing_yaw, bevel=0.02, collection=collection)
	box(f"{name}Bezel", (size * 0.86, size * 0.7, 0.02), (x - math.sin(facing_yaw) * size * 0.48, y + size * 0.45, z - math.cos(facing_yaw) * size * 0.48),
		"steel_dark", rotation_y=facing_yaw, bevel=0.006, collection=collection)
	screen = quad(f"Screen_{name}", (size * 0.72, size * 0.56), (x - math.sin(facing_yaw) * size * 0.495, y + size * 0.45, z - math.cos(facing_yaw) * size * 0.495),
		"screen", collection="Dynamic", facing="-z", rotation_y=facing_yaw)
	# Reset UVs to 0..1 so the instrument display shader fills the face.
	uv = screen.data.uv_layers[0]
	for loop_index, loop in enumerate(screen.data.loops):
		uv.data[loop_index].uv = [(0, 0), (1, 0), (1, 1), (0, 1)][loop_index % 4]
	LAYOUT["screens"].append({"name": screen.name, "channel": channel})
	box(f"{name}Keyboard", (size * 0.9, 0.025, size * 0.35), (x - math.sin(facing_yaw) * size * 0.85, y + 0.012, z - math.cos(facing_yaw) * size * 0.85),
		"enamel_ivory", rotation_y=facing_yaw, bevel=0.006, collection=collection)


def binders(prefix: str, x: float, y: float, z0: float, z1: float, collection: str = "Shell", lean: bool = False) -> None:
	z = z0
	k = 0
	colours = ["binder", "panel_blue", "safety_red", "enamel_ivory", "binder", "safety_yellow"]
	while z < z1 - 0.06:
		width = RNG.uniform(0.04, 0.07)
		height = RNG.uniform(0.26, 0.31)
		tilt = RNG.uniform(-0.06, 0.06) if lean else 0.0
		obj = box(f"{prefix}Binder{k}", (0.22, height, width), (x, y + height / 2, z + width / 2), RNG.choice(colours), collection=collection, bevel=0.004)
		if tilt:
			obj.data.transform(Matrix.Translation(B(x, y, z)) @ Matrix.Rotation(tilt, 4, "Y") @ Matrix.Translation(-B(x, y, z)))
		z += width + 0.004
		k += 1


def bottles(prefix: str, x0: float, x1: float, y: float, z0: float, z1: float, count: int, collection: str = "Shell") -> None:
	for k in range(count):
		x = RNG.uniform(x0, x1)
		z = RNG.uniform(z0, z1)
		r = RNG.uniform(0.025, 0.045)
		h = RNG.uniform(0.12, 0.24)
		material = RNG.choice(["glass_amber", "glass_lab", "glass_amber", "enamel_ivory"])
		cylinder(f"{prefix}Bottle{k}", r, h, (x, y, z), material, collection=collection, segments=14)
		cylinder(f"{prefix}BottleCap{k}", r * 0.55, 0.03, (x, y + h, z), "rubber", collection=collection, segments=10)


# West bench run.
BW = (-LAB_X, -LAB_X + 0.7)
base_cabinets("BenchW", BW[0], BW[1], 1.9, 9.2, "+x")
worktop("BenchWTop", BW[0], BW[1], 1.9, 9.2)
add_collision("BenchW", (0.72, 0.9, 7.3), ((BW[0] + BW[1]) / 2, 0.45, (1.9 + 9.2) / 2))
for y in (1.45, 1.85):
	box(f"ShelfW{y}", (0.3, 0.025, 7.3), (-LAB_X + 0.15, y, (1.9 + 9.2) / 2), "steel", bevel=0.004)
for z in (2.0, 4.4, 6.8, 9.1):
	box(f"ShelfBracket{z}", (0.3, 0.5, 0.025), (-LAB_X + 0.15, 1.6, z), "steel_dark", bevel=0.004)
binders("ShelfWLow", -LAB_X + 0.13, 1.465, 2.1, 3.9)
binders("ShelfWHigh", -LAB_X + 0.13, 1.865, 6.9, 8.6)
bottles("ShelfW", -LAB_X + 0.06, -LAB_X + 0.25, 1.465, 4.6, 6.4, 14)
bottles("ShelfWHi", -LAB_X + 0.06, -LAB_X + 0.25, 1.865, 2.2, 4.0, 9)
crt("CrtW1", (-LAB_X + 0.36, 0.88, 3.1), -math.pi / 2, channel=0)
crt("CrtW2", (-LAB_X + 0.36, 0.88, 7.4), -math.pi / 2, size=0.32, channel=1)
# Centrifuge and microscope on the bench.
box("CentrifugeBody", (0.42, 0.26, 0.48), (-LAB_X + 0.34, 0.88 + 0.13, 4.9), "enamel_ivory", bevel=0.03)
cylinder("CentrifugeLid", 0.17, 0.03, (-LAB_X + 0.34, 1.14, 4.9), "steel", segments=24, bevel=0.005)
box("CentrifugePanel", (0.02, 0.08, 0.3), (-LAB_X + 0.555, 0.98, 4.9), "screen", bevel=0.002)
box("MicroscopeBase", (0.18, 0.04, 0.26), (-LAB_X + 0.35, 0.9, 5.9), "enamel_ivory", bevel=0.01)
tube("MicroscopeArm", [(-LAB_X + 0.32, 0.9, 5.82), (-LAB_X + 0.3, 1.15, 5.84), (-LAB_X + 0.34, 1.22, 5.95)], 0.025, "enamel_ivory")
cylinder("MicroscopeTube", 0.022, 0.16, (-LAB_X + 0.36, 1.04, 5.98), "steel_dark", segments=12)
# Test tube racks.
for k, z in enumerate((6.35, 6.55)):
	box(f"TubeRack{k}", (0.1, 0.05, 0.18), (-LAB_X + 0.45, 0.905, z), "enamel_ivory", bevel=0.004)
	for j in range(5):
		cylinder(f"TestTube{k}_{j}", 0.008, 0.11, (-LAB_X + 0.45, 0.9, z - 0.07 + j * 0.035), "glass_lab", segments=8)
# Sink.
box("SinkBasin", (0.42, 0.012, 0.5), (-LAB_X + 0.38, 0.882, 8.55), "steel", bevel=0.004)
tube("Faucet", [(-LAB_X + 0.1, 0.88, 8.55), (-LAB_X + 0.1, 1.15, 8.55), (-LAB_X + 0.28, 1.18, 8.55), (-LAB_X + 0.32, 1.08, 8.55)], 0.012, "steel")

# Fume hood in the north-west corner.
HX = (-LAB_X, -3.3)
HZ = (9.6, LAB_Z)
base_cabinets("Hood", HX[0], HX[1], HZ[0], HZ[1], "+x")
worktop("HoodTop", HX[0], HX[1], HZ[0], HZ[1])
box("HoodBack", (0.05, 1.0, HZ[1] - HZ[0]), (HX[0] + 0.03, 1.4, (HZ[0] + HZ[1]) / 2), "enamel_ivory", bevel=0.004)
box("HoodSideS", (HX[1] - HX[0], 1.0, 0.05), ((HX[0] + HX[1]) / 2, 1.4, HZ[0] + 0.025), "enamel_ivory", bevel=0.006)
box("HoodCanopy", (HX[1] - HX[0] + 0.02, 0.35, HZ[1] - HZ[0]), ((HX[0] + HX[1]) / 2, 2.075, (HZ[0] + HZ[1]) / 2), "enamel_ivory", bevel=0.01)
box("HoodSashFrame", (0.04, 0.05, HZ[1] - HZ[0] - 0.1), (HX[1] - 0.02, 1.5, (HZ[0] + HZ[1]) / 2), "steel", bevel=0.004)
box("HoodSash", (0.008, 0.62, HZ[1] - HZ[0] - 0.14), (HX[1] - 0.02, 1.58, (HZ[0] + HZ[1]) / 2), "glass_lab", collection="Dynamic", bevel=0)
box("HoodLight", (0.3, 0.01, 1.0), ((HX[0] + HX[1]) / 2, 1.89, (HZ[0] + HZ[1]) / 2), "luminaire", bevel=0)
box("HoodDuct", (0.3, LAB_H - 2.25, 0.3), (HX[0] + 0.35, 2.25 + (LAB_H - 2.25) / 2, (HZ[0] + HZ[1]) / 2), "steel", bevel=0.006)
add_collision("Hood", (HX[1] - HX[0], 2.3, HZ[1] - HZ[0]), ((HX[0] + HX[1]) / 2, 1.15, (HZ[0] + HZ[1]) / 2))
bottles("Hood", HX[0] + 0.15, HX[1] - 0.25, 0.88, HZ[0] + 0.2, HZ[1] - 0.2, 6)

# Central island.
IX = (-2.0, 0.0)
IZ = (3.2, 6.8)
base_cabinets("IslandW", IX[0], (IX[0] + IX[1]) / 2, IZ[0], IZ[1], "-x")
base_cabinets("IslandE", (IX[0] + IX[1]) / 2, IX[1], IZ[0], IZ[1], "+x")
worktop("IslandTop", IX[0], IX[1], IZ[0], IZ[1])
add_collision("Island", (IX[1] - IX[0] + 0.04, 0.92, IZ[1] - IZ[0] + 0.04), ((IX[0] + IX[1]) / 2, 0.46, (IZ[0] + IZ[1]) / 2))
for z in (IZ[0] + 0.15, (IZ[0] + IZ[1]) / 2, IZ[1] - 0.15):
	box(f"ReagentPost{z:.2f}", (0.03, 0.85, 0.03), ((IX[0] + IX[1]) / 2, 0.9 + 0.425, z), "steel", bevel=0.003)
for y in (1.3, 1.68):
	box(f"ReagentShelf{y}", (0.28, 0.02, IZ[1] - IZ[0] - 0.2), ((IX[0] + IX[1]) / 2, y, (IZ[0] + IZ[1]) / 2), "steel", bevel=0.003)
bottles("Reagent", -1.12, -0.88, 1.31, IZ[0] + 0.25, IZ[1] - 0.25, 16)
bottles("ReagentHi", -1.12, -0.88, 1.69, IZ[0] + 0.25, IZ[1] - 0.25, 10)
crt("CrtIsland", (-0.45, 0.88, 4.1), math.pi / 2, size=0.34, channel=3)
box("IslandCentrifuge", (0.36, 0.22, 0.4), (-1.6, 0.99, 5.6), "enamel_ivory", bevel=0.025)
cylinder("IslandCentrifugeLid", 0.14, 0.025, (-1.6, 1.1, 5.6), "steel", segments=20, bevel=0.004)
for k in range(4):
	cylinder(f"Beaker{k}", RNG.uniform(0.035, 0.05), RNG.uniform(0.09, 0.14), (-0.35 + RNG.uniform(-0.1, 0.1), 0.88, 5.7 + k * 0.12), "glass_lab", segments=14, caps=True)

# Server racks and a UPS on the south wall, east of the door.
for k, x in enumerate((2.3, 2.95)):
	box(f"Rack{k}", (0.6, 2.0, 0.8), (x, 1.0, 0.45), "steel_dark", bevel=0.01)
	box(f"RackDoor{k}", (0.54, 1.86, 0.02), (x, 1.0, 0.86), "grating", bevel=0.002)
	for j in range(7):
		box(f"RackLed{k}_{j}", (0.012, 0.012, 0.01), (x - 0.2 + (j % 3) * 0.03, 0.4 + j * 0.22, 0.875), "led", bevel=0)
	add_collision(f"Rack{k}", (0.62, 2.0, 0.82), (x, 1.0, 0.45))
box("Ups", (0.5, 0.6, 0.6), (3.7, 0.3, 0.35), "enamel_ivory", bevel=0.02)
box("UpsPanel", (0.2, 0.08, 0.012), (3.7, 0.5, 0.656), "screen", bevel=0.002)
add_collision("Ups", (0.52, 0.6, 0.62), (3.7, 0.3, 0.35))
tube("RackConduit", [(2.3, 2.0, 0.45), (2.3, 2.4, 0.45), (3.2, 2.42, 0.45)], 0.03, "steel")

# Gas cylinders chained to the south wall, west of the door.
for k, (x, material) in enumerate(((-2.4, "safety_yellow"), (-2.1, "pipe_green"), (-1.8, "steel"))):
	cylinder(f"GasBottle{k}", 0.11, 1.32, (x, 0.0, 0.3), material, segments=20, bevel=0.03)
	cylinder(f"GasValve{k}", 0.035, 0.12, (x, 1.32, 0.3), "steel", segments=10)
tube("GasChain", [(-2.55, 1.0, 0.18), (-2.1, 0.97, 0.43), (-1.65, 1.0, 0.18)], 0.008, "steel")
box("GasBracket", (1.0, 0.06, 0.04), (-2.1, 1.0, 0.03), "steel", bevel=0.004)
add_collision("GasBottles", (0.95, 1.45, 0.32), (-2.1, 0.72, 0.3))
# Wall terminal in the Dino Crisis style.
box("TerminalBody", (0.5, 0.62, 0.14), (-3.4, 1.3, 0.07), "enamel_ivory", bevel=0.02)
box("TerminalHood", (0.52, 0.06, 0.2), (-3.4, 1.64, 0.1), "enamel_slate", bevel=0.01)
quad_t = quad("Screen_Terminal", (0.34, 0.24), (-3.4, 1.38, 0.142), "screen", collection="Dynamic", facing="+z")
for loop_index in range(4):
	quad_t.data.uv_layers[0].data[loop_index].uv = [(0, 0), (1, 0), (1, 1), (0, 1)][loop_index]
LAYOUT["screens"].append({"name": "Screen_Terminal", "channel": 1})
for k in range(9):
	box(f"TerminalKey{k}", (0.04, 0.03, 0.012), (-3.48 + (k % 3) * 0.055, 1.12 - (k // 3) * 0.04, 0.145), "steel_dark", bevel=0.002)
cylinder("Extinguisher", 0.075, 0.5, (-1.25, 0.25, 0.16), "safety_red", segments=16, bevel=0.02)
box("ExtinguisherBracket", (0.12, 0.08, 0.06), (-1.25, 0.6, 0.04), "steel", bevel=0.004)

# Tall lockers on the east wall.
for k, z in enumerate((1.9, 2.5, 3.1, 3.7)):
	box(f"Locker{k}", (0.5, 1.9, 0.58), (LAB_X - 0.26, 0.95, z), "panel_blue", bevel=0.008)
	box(f"LockerVent{k}", (0.02, 0.12, 0.36), (LAB_X - 0.52, 1.7, z), "steel_dark", bevel=0.002)
	box(f"LockerHandle{k}", (0.03, 0.14, 0.03), (LAB_X - 0.53, 1.05, z + 0.2), "steel", bevel=0.004)
add_collision("Lockers", (0.52, 1.9, 2.4), (LAB_X - 0.26, 0.95, 2.8))

# North wall boards and electrical panel.
box("Pinboard", (1.4, 0.9, 0.025), (-1.9, 1.6, LAB_Z - 0.03), "cork", bevel=0.004)
box("PinboardFrame", (1.46, 0.96, 0.02), (-1.9, 1.6, LAB_Z - 0.015), "steel", bevel=0.003)
for k in range(9):
	quad(f"PinnedNote{k}", (RNG.uniform(0.14, 0.22), RNG.uniform(0.18, 0.28)),
		(-2.45 + (k % 3) * 0.42 + RNG.uniform(-0.05, 0.05), 1.85 - (k // 3) * 0.27, LAB_Z - 0.045), "paper", facing="-z",
		rotation_y=0.0, tilt=0.0)
box("Whiteboard", (1.6, 1.0, 0.02), (0.0, 1.55, LAB_Z - 0.03) if False else (-0.1 + 0.0, 1.55, LAB_Z - 0.03), "whiteboard", bevel=0.004)
box("WhiteboardTray", (1.5, 0.03, 0.06), (-0.1, 1.04, LAB_Z - 0.05), "steel", bevel=0.003)
box("ElectricalPanel", (0.5, 0.7, 0.14), (-3.0, 1.45, LAB_Z - 0.08), "enamel_slate", bevel=0.01)
box("ElectricalHazard", (0.16, 0.12, 0.004), (-3.0, 1.62, LAB_Z - 0.152), "hazard", bevel=0)
tube("PanelConduit", [(-3.0, 1.8, LAB_Z - 0.06), (-3.0, LAB_H - 0.1, LAB_Z - 0.06)], 0.025, "steel")

# --------------------------------------------------------------------------------------
# Service corridor
# --------------------------------------------------------------------------------------

box("CorridorFloor", (COR_X * 2, 0.1, -COR_Z), (0, -0.05, COR_Z / 2), "corridor_floor", bevel=0)
add_collision("CorridorFloor", (COR_X * 2, 0.2, -COR_Z), (0, -0.1, COR_Z / 2))
box("CorridorSoffit", (COR_X * 2 + 0.4, 0.1, -COR_Z), (0, COR_H + 0.05, COR_Z / 2), "ceiling", bevel=0)
add_collision("CorridorSoffit", (COR_X * 2, 0.1, -COR_Z), (0, COR_H + 0.05, COR_Z / 2))
add_collision("LabSoffit", (LAB_X * 2, 0.1, LAB_Z), (0, LAB_H + 0.05, LAB_Z / 2))
for side in (-1, 1):
	x = side * (COR_X + WALL / 2)
	box(f"CorridorWall{side}", (WALL, COR_H, -COR_Z), (x, COR_H / 2, COR_Z / 2), "corridor_wall", bevel=0)
	box(f"CorridorKick{side}", (0.03, 0.35, -COR_Z), (side * (COR_X - 0.015), 0.175, COR_Z / 2), "enamel_slate", bevel=0.004)
	box(f"CorridorStripe{side}", (0.012, 0.1, -COR_Z), (side * (COR_X - 0.006), 1.05, COR_Z / 2), "safety_yellow", bevel=0)
	add_collision(f"CorridorWall{side}", (WALL, COR_H, -COR_Z), (x, COR_H / 2, COR_Z / 2))
# Lab front wall closes over the corridor ceiling.
box("CorridorHeader", (COR_X * 2 + 0.4, LAB_H - COR_H + 0.2, WALL), (0, COR_H + (LAB_H - COR_H) / 2, -WALL / 2 - 0.0), "lab_plaster", bevel=0)
# Floor seams.
for z in np.arange(COR_Z + 1.0, 0.0, 1.0):
	box(f"FloorSeam{z:.0f}", (COR_X * 2, 0.006, 0.03), (0, 0.003, z), "steel_dark", bevel=0)
# Structural ribs every 2 m.
for k, z in enumerate(np.arange(COR_Z + 1.0, -0.5, 2.0)):
	for side in (-1, 1):
		box(f"RibPost{k}_{side}", (0.14, COR_H - 0.05, 0.22), (side * (COR_X - 0.07), (COR_H - 0.05) / 2, z), "steel", bevel=0.012)
		box(f"RibFoot{k}_{side}", (0.2, 0.04, 0.3), (side * (COR_X - 0.1), 0.02, z), "steel_dark", bevel=0.006)
		add_collision(f"RibPost{k}_{side}", (0.14, COR_H, 0.22), (side * (COR_X - 0.07), COR_H / 2, z))
	box(f"RibBeam{k}", (COR_X * 2, 0.2, 0.22), (0, COR_H - 0.1, z), "steel", bevel=0.012)
	box(f"RibHazard{k}", (0.6, 0.04, 0.23), (0, COR_H - 0.2, z), "hazard", bevel=0.002)
# Pipe bank on the east wall with brackets and valves.
PIPES = [(1.7, 0.06, "pipe_green"), (1.92, 0.05, "steel"), (2.16, 0.085, "safety_red")]
for k, (y, radius, material) in enumerate(PIPES):
	tube(f"CorridorPipe{k}", [(COR_X - 0.2 - radius, y, COR_Z + 0.3), (COR_X - 0.2 - radius, y, -0.3)], radius, material)
for k, z in enumerate(np.arange(COR_Z + 2.0, -0.5, 2.0)):
	box(f"PipeBracket{k}", (0.32, 0.6, 0.04), (COR_X - 0.18, 1.94, z), "steel_dark", bevel=0.004)
for k, z in enumerate((-11.0, -4.0)):
	torus(f"ValveWheel{k}", 0.13, 0.014, (COR_X - 0.48, 1.7, z), "safety_red", axis="x")
	tube(f"ValveStem{k}", [(COR_X - 0.26, 1.7, z), (COR_X - 0.48, 1.7, z)], 0.015, "steel")
	cylinder(f"ValveBody{k}", 0.09, 0.16, (COR_X - 0.26, 1.7 - 0.08, z), "steel", segments=16, bevel=0.01)
# Cable tray on the west wall.
box("CorridorTray", (0.3, 0.05, -COR_Z), (-COR_X + 0.22, COR_H - 0.35, COR_Z / 2), "steel", bevel=0.004)
for k in range(3):
	tube(f"CorridorCable{k}", [(-COR_X + 0.14 + k * 0.07, COR_H - 0.3, COR_Z + 0.2), (-COR_X + 0.14 + k * 0.07, COR_H - 0.3, -0.2)],
		0.02, "rubber")
# Caged bulkhead lamps (west wall) and emergency beacons (east wall).
CORRIDOR_LAMPS = [-14.0, -10.0, -6.0, -2.0]
for k, z in enumerate(CORRIDOR_LAMPS):
	box(f"LampBase{k}", (0.08, 0.2, 0.2), (-COR_X + 0.04, 2.0, z), "steel_dark", bevel=0.01)
	sphere(f"LampBulb{k}", 0.06, (-COR_X + 0.14, 2.0, z), "lamp_bulb", scale=(1.0, 1.3, 1.0))
	for j in range(3):
		torus(f"LampCage{k}_{j}", 0.085, 0.006, (-COR_X + 0.14, 1.92 + j * 0.08, z), "steel_dark", axis="y")
	survives = z == -6.0
	add_light(f"CorridorLamp{k}", "omni", (-COR_X + 0.3, 2.0, z), "C" if survives else "A", (1.0, 0.82, 0.6),
		35.0 if not survives else 28.0, 1.0, godot_range=5.0, shadow=(k == 1), states=("intact", "abandoned") if survives else ("intact",))
for k, z in enumerate((-12.0, -4.0)):
	box(f"BeaconBase{k}", (0.08, 0.14, 0.14), (COR_X - 0.04, 2.35, z), "steel_dark", bevel=0.008)
	sphere(f"BeaconLens{k}", 0.05, (COR_X - 0.1, 2.35, z), "emergency_lens")
	add_light(f"CorridorEmergency{k}", "omni", (COR_X - 0.25, 2.3, z), "B", (1.0, 0.08, 0.04), 25.0, 0.9,
		godot_range=4.5, states=("intact", "abandoned"))
# Bulkhead door at the far end.
box("BulkheadFrame", (COR_X * 2, COR_H, 0.3), (0, COR_H / 2, COR_Z + 0.15), "steel", bevel=0.02)
box("BulkheadLeaf", (1.4, 2.1, 0.1), (0, 1.07, COR_Z + 0.33), "panel_blue", bevel=0.02)
box("BulkheadStripeL", (0.08, 2.0, 0.02), (-0.62, 1.07, COR_Z + 0.39), "hazard", bevel=0)
box("BulkheadStripeR", (0.08, 2.0, 0.02), (0.62, 1.07, COR_Z + 0.39), "hazard", bevel=0)
torus("BulkheadWheel", 0.2, 0.02, (0, 1.2, COR_Z + 0.42), "steel", axis="z")
cylinder("BulkheadPort", 0.13, 0.03, (0, 1.75, COR_Z + 0.38), "steel_dark", axis="z", segments=24)
add_collision("Bulkhead", (COR_X * 2, COR_H, 0.4), (0, COR_H / 2, COR_Z + 0.2))
box("CorridorDrain", (0.5, 0.01, 0.5), (0, 0.005, -7.0), "grating", bevel=0)

# --------------------------------------------------------------------------------------
# Intact-only dressing
# --------------------------------------------------------------------------------------

box("IntactCeilingPanel", (bx1 - bx0, 0.03, bz1 - bz0), ((bx0 + bx1) / 2, LAB_H - 0.015, (bz0 + bz1) / 2), "ceiling", collection="IntactSet", bevel=0)
box("IntactTBar", (0.03, 0.025, bz1 - bz0), (1.0, LAB_H - 0.012, (bz0 + bz1) / 2), "steel", collection="IntactSet", bevel=0.003)
box("IntactLumHousing", (0.34, 0.05, 1.3), (-2.4, LAB_H - 0.025, 8.0), "steel", collection="IntactSet", bevel=0.006)
box("IntactLumDiffuser", (0.26, 0.012, 1.2), (-2.4, LAB_H - 0.055, 8.0), "luminaire", collection="IntactSet", bevel=0.002)
add_light("Luminaire4", "area", (-2.4, LAB_H - 0.07, 8.0), "A", (1.0, 0.95, 0.86), 70.0, 1.15, godot_range=6.5, size=(0.26, 1.2))
for k, (x, z) in enumerate(((0.3, 3.9), (0.35, 6.1), (-3.3, 6.9))):
	cylinder(f"StoolSeat{k}", 0.17, 0.05, (x, 0.62, z), "rubber", collection="IntactSet", segments=20, bevel=0.01)
	cylinder(f"StoolPost{k}", 0.025, 0.55, (x, 0.07, z), "steel", collection="IntactSet", segments=10)
	torus(f"StoolRing{k}", 0.15, 0.01, (x, 0.28, z), "steel", axis="y", collection="IntactSet")
	cylinder(f"StoolFoot{k}", 0.2, 0.05, (x, 0.02, z), "steel_dark", collection="IntactSet", segments=5)
for k in range(4):
	quad(f"Clipboard{k}", (0.22, 0.3), (-LAB_X + 0.4 + RNG.uniform(-0.05, 0.05), 0.885, 2.5 + k * 1.6), "paper",
		collection="IntactSet", facing="+y", rotation_y=RNG.uniform(-0.4, 0.4))
cylinder("CoffeeMug", 0.04, 0.09, (-1.7, 0.88, 4.4), "enamel_ivory", collection="IntactSet", segments=16)
binders("IntactShelf", -LAB_X + 0.13, 1.865, 4.4, 6.2, collection="IntactSet")

# --------------------------------------------------------------------------------------
# Abandoned-only dressing (no collision; nothing tall on the walking line)
# --------------------------------------------------------------------------------------

fallen = box("FallenCeilingPanel", (bx1 - bx0 - 0.1, 0.03, bz1 - bz0 - 0.2), (0.32, 0.55, 5.3), "ceiling", collection="AbandonedSet", bevel=0)
fallen.data.transform(Matrix.Translation(B(0.32, 0.55, 5.3)) @ Matrix.Rotation(1.15, 4, "Y") @ Matrix.Translation(-B(0.32, 0.55, 5.3)))
world_uv(fallen, 2.0)
for k in range(28):
	angle = RNG.uniform(0, math.tau)
	distance = RNG.uniform(0.0, 0.85) ** 1.4
	x = 1.2 + math.cos(angle) * distance * 0.9
	z = 5.25 + math.sin(angle) * distance * 1.1
	size = RNG.uniform(0.03, 0.1) if distance > 0.25 else RNG.uniform(0.06, 0.16)
	sphere(f"Rubble{k}", size, (x, size * 0.45, z), "concrete_debris", collection="AbandonedSet",
		scale=(RNG.uniform(0.8, 1.4), RNG.uniform(0.4, 0.8), RNG.uniform(0.8, 1.4)), subdivisions=1, noise=size * 0.25)
for k in range(10):
	quad(f"ScatteredPaper{k}", (0.21, 0.29), (RNG.uniform(-3.4, 0.6), 0.004 + k * 0.0004, RNG.uniform(1.0, 9.0)), "paper",
		collection="AbandonedSet", facing="+y", rotation_y=RNG.uniform(0, math.tau))
# Toppled stool beside the island and a fallen gas bottle against the wall.
seat = cylinder("ToppledStoolSeat", 0.17, 0.05, (0.45, 0.17, 6.5), "rubber", collection="AbandonedSet", segments=20, axis="z")
cylinder("ToppledStoolPost", 0.025, 0.55, (0.45, 0.17, 6.55), "steel", collection="AbandonedSet", segments=10, axis="x")
cylinder("FallenGasBottle", 0.11, 1.32, (-3.9, 0.11, 0.35), "safety_yellow", collection="AbandonedSet", segments=20, axis="x", bevel=0.03)
# Vines entering through the breach.
for k in range(7):
	x = RNG.uniform(bx0 + 0.1, bx1 - 0.1)
	z = RNG.uniform(bz0 + 0.1, bz1 - 0.1)
	length = RNG.uniform(0.7, 1.5)
	points = [(x, LAB_H + 0.4, z), (x + RNG.uniform(-0.1, 0.1), LAB_H - 0.05, z + RNG.uniform(-0.1, 0.1)),
		(x + RNG.uniform(-0.15, 0.15), LAB_H - length * 0.6, z + RNG.uniform(-0.15, 0.15)),
		(x + RNG.uniform(-0.2, 0.2), LAB_H - length, z + RNG.uniform(-0.2, 0.2))]
	tube(f"Vine{k}", points, RNG.uniform(0.008, 0.02), "vine", collection="AbandonedSet", resolution=8)
	for j in range(6):
		t = RNG.uniform(0.15, 1.0)
		leaf_y = LAB_H + 0.2 - (length + 0.2) * t
		quad(f"Leaf{k}_{j}", (0.09, 0.06), (x + RNG.uniform(-0.12, 0.12), leaf_y, z + RNG.uniform(-0.12, 0.12)), "leaf",
			collection="AbandonedSet", facing="+z", rotation_y=RNG.uniform(0, math.tau), tilt=RNG.uniform(-0.6, 0.6))
# Glass shards below the partition and a sagging conduit in the corridor.
for k in range(14):
	quad(f"Shard{k}", (RNG.uniform(0.03, 0.08), RNG.uniform(0.03, 0.09)), (BAY[0] - RNG.uniform(0.1, 0.6), 0.003, RNG.uniform(7.2, 10.5)),
		"glass_lab", collection="AbandonedSet", facing="+y", rotation_y=RNG.uniform(0, math.tau))
tube("SaggingConduit", [(-COR_X + 0.2, COR_H - 0.3, -9.0), (-COR_X + 0.5, 1.75, -7.5), (-COR_X + 0.2, COR_H - 0.3, -6.0)], 0.022, "rubber",
	collection="AbandonedSet")
for k in range(9):
	sphere(f"CorridorRubble{k}", RNG.uniform(0.03, 0.07), (RNG.uniform(-1.3, -0.8), 0.02, RNG.uniform(-9.5, -5.5)),
		"concrete_debris", collection="AbandonedSet", scale=(1.2, 0.6, 1.0), subdivisions=1, noise=0.01)
# Breach floodlight (abandoned main group).
add_light("BreachFlood", "spot", ((bx0 + bx1) / 2 + 0.25, LAB_H + VOID_H - 0.2, bz1 - 0.15), "C", (1.0, 0.86, 0.66), 450.0, 4.0,
	godot_range=6.0, direction=(-0.15, -1.0, -0.3), angle=50.0, shadow=True, states=("abandoned",))

# --------------------------------------------------------------------------------------
# Dynamic pieces with pivots
# --------------------------------------------------------------------------------------

PENDANTS = [(-1.0, 4.2), (-1.0, 5.8)]
for k, (x, z) in enumerate(PENDANTS):
	pivot = (x, LAB_H, z)
	drop = 0.78
	tube(f"PendantCable{k}", [(x, LAB_H, z), (x, LAB_H - drop, z)], 0.006, "rubber", collection="Dynamic", pivot=pivot)
	cylinder(f"PendantShade{k}", 0.2, 0.16, (x, LAB_H - drop - 0.16, z), "enamel_slate", collection="Dynamic", segments=24,
		radius_top=0.05, caps=False, pivot=pivot)
	sphere(f"PendantBulb{k}", 0.045, (x, LAB_H - drop - 0.1, z), "lamp_bulb", collection="Dynamic")
	bpy.data.objects[f"PendantBulb{k}"].data.transform(Matrix.Translation(-B(*pivot)))
	bpy.data.objects[f"PendantBulb{k}"].location = B(*pivot)
	add_light(f"Pendant{k}", "spot", (x, LAB_H - drop - 0.14, z), "A", (1.0, 0.85, 0.62), 60.0, 1.6, godot_range=4.0, angle=70.0,
		shadow=(k == 0))
	LAYOUT["dynamic"][f"Pendant{k}"] = {"pivot": list(pivot), "parts": [f"PendantCable{k}", f"PendantShade{k}", f"PendantBulb{k}"],
		"light": f"Pendant{k}", "kind": "pendant"}
# Broken luminaire hanging from one chain (abandoned).
hinge = (-2.4, LAB_H - 0.03, 8.6)
box("BrokenLumHousing", (0.34, 0.05, 1.3), (-2.4, LAB_H - 0.62, 8.05), "steel", collection="Dynamic", bevel=0.006, pivot=hinge)
broken = bpy.data.objects["BrokenLumHousing"]
broken.data.transform(Matrix.Translation(B(0, -0.6, 0.55) - B(0, 0, 0)) if False else Matrix())
broken.rotation_euler = (math.radians(62), 0, 0)
tube("BrokenLumChain", [hinge, (-2.4, LAB_H - 0.25, 8.62)], 0.006, "steel", collection="Dynamic", pivot=hinge)
LAYOUT["dynamic"]["BrokenLuminaire"] = {"pivot": list(hinge), "parts": ["BrokenLumHousing", "BrokenLumChain"], "kind": "broken_luminaire",
	"rest_pitch": 62.0}
# Loose cables from the tray (abandoned) — swayed in the vertex shader.
for k, z in enumerate((3.4, 6.2, 8.9)):
	top = (-3.6 + 0.12, LAB_H - 0.25, z)
	tube(f"LooseCable{k}", [top, (-3.4, LAB_H - 0.7, z + 0.1), (-3.3, LAB_H - 1.05 - k * 0.1, z + 0.05)], 0.012, "rubber",
		collection="Dynamic", pivot=top)
	LAYOUT["dynamic"][f"LooseCable{k}"] = {"pivot": list(top), "parts": [f"LooseCable{k}"], "kind": "cable"}
# Water: puddle under the breach (abandoned) and the flooded corridor section (abandoned).
quad("WaterPuddle", (1.7, 1.5), (1.25, 0.006, 5.3), "water", collection="Dynamic", facing="+y")
quad("WaterCorridor", (COR_X * 2 - 0.1, 4.0), (0, 0.008, -7.0), "water", collection="Dynamic", facing="+y")
quad("WaterSump", (LAB_X * 2 - 0.25, 0.36), (0, -0.09, 1.6), "water", collection="Dynamic", facing="+y")

# --------------------------------------------------------------------------------------
# Markers for the Godot builder and the benchmark
# --------------------------------------------------------------------------------------

LAYOUT["markers"].update({
	"spawn": [0.0, 0.05, -14.2], "spawn_yaw": 0.0,
	"raptor_spawn": [3.0, 0.05, 4.2],
	"lab_probe": {"position": [0.0, 1.4, 5.5], "box_min": [-LAB_X, 0.0, 0.0], "box_max": [LAB_X, LAB_H, LAB_Z]},
	"corridor_probe": {"position": [0.0, 1.25, -8.0], "box_min": [-COR_X, 0.0, COR_Z], "box_max": [COR_X, COR_H, 0.0]},
	"breach": [(bx0 + bx1) / 2, LAB_H, (bz0 + bz1) / 2],
	"lab_bounds": [[-LAB_X, 0.0, 0.0], [LAB_X, LAB_H, LAB_Z]],
	"corridor_bounds": [[-COR_X, 0.0, COR_Z], [COR_X, COR_H, 0.0]],
	# Benchmark walk: corridor, doorway, around the island, up the ramp, back to the doorway.
	"route": [[0.0, 0.05, -12.0], [0.0, 0.05, -4.0], [0.0, 0.05, 1.2], [0.6, 0.05, 2.6], [-2.8, 0.05, 3.0], [-2.8, 0.05, 7.6],
		[0.5, 0.05, 7.6], [1.7, 0.05, 5.2], [1.7, 0.36, 7.6], [2.6, 0.36, 8.2], [1.7, 0.36, 7.6], [1.7, 0.05, 4.6], [0.4, 0.05, 2.4],
		[0.0, 0.05, -2.0]],
	"raptor_patrol": [[3.0, 0.05, 4.2], [0.6, 0.05, 2.4], [-2.8, 0.05, 2.6], [-2.9, 0.05, 8.0], [0.4, 0.05, 8.2], [1.7, 0.05, 5.0],
		[1.7, 0.36, 7.7], [2.9, 0.36, 8.6], [1.7, 0.36, 7.7], [3.4, 0.05, 5.2]],
	# Capture poses: player position, camera yaw (forward +Z), extra pitch.
	"poses": {
		"corridor": [[0.0, 0.05, -11.5], 0.0, -0.05],
		"doorway": [[0.0, 0.05, -1.6], 0.12, -0.04],
		"island": [[2.0, 0.05, 2.2], -0.75, -0.06],
		"bay": [[-0.6, 0.05, 6.6], 1.45, -0.04],
		"breach": [[2.6, 0.05, 3.4], -0.45, 0.18],
		"benches": [[-1.0, 0.05, 1.6], -0.55, -0.1],
	},
})

# --------------------------------------------------------------------------------------
# Join static sets, lightmap UVs
# --------------------------------------------------------------------------------------


def join_collection(collection_name: str, object_name: str) -> bpy.types.Object | None:
	objects = [obj for obj in COLLECTIONS[collection_name].objects if obj.type == "MESH"]
	if not objects:
		return None
	bpy.ops.object.select_all(action="DESELECT")
	for obj in objects:
		obj.select_set(True)
	bpy.context.view_layer.objects.active = objects[0]
	bpy.ops.object.join()
	joined = bpy.context.view_layer.objects.active
	joined.name = object_name
	joined.data.name = object_name
	return joined


def lightmap_uv(obj: bpy.types.Object, margin: float) -> None:
	mesh = obj.data
	if len(mesh.uv_layers) < 2:
		mesh.uv_layers.new(name="UV2")
	mesh.uv_layers.active_index = 1
	bpy.ops.object.select_all(action="DESELECT")
	obj.select_set(True)
	bpy.context.view_layer.objects.active = obj
	bpy.ops.object.mode_set(mode="EDIT")
	bpy.ops.mesh.select_all(action="SELECT")
	bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=margin, area_weight=0.0, scale_to_bounds=False)
	bpy.ops.uv.pack_islands(rotate=True, margin=margin)
	bpy.ops.object.mode_set(mode="OBJECT")
	mesh.uv_layers.active_index = 0
	mesh.uv_layers[0].active_render = True


BAKED = {}
for collection_name, object_name, size in (("Shell", "LabShell", 2048), ("IntactSet", "LabIntact", 1024), ("AbandonedSet", "LabAbandoned", 1024)):
	obj = join_collection(collection_name, object_name)
	if obj is not None:
		lightmap_uv(obj, 0.004 if size >= 2048 else 0.008)
		BAKED[object_name] = (obj, size)
		print(f"VISUAL LAB: {object_name} {len(obj.data.polygons)} faces, lightmap {size}")

# --------------------------------------------------------------------------------------
# Cycles bakes and reflection panoramas
# --------------------------------------------------------------------------------------

scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = SAMPLES
scene.cycles.use_denoising = "--denoise" in ARGS
scene.cycles.max_bounces = 6
scene.cycles.diffuse_bounces = 4
scene.cycles.glossy_bounces = 2
scene.cycles.transmission_bounces = 4
world = bpy.data.worlds.new("Underground")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.0, 0.0, 0.0, 1.0)
scene.world = world
lights = [obj for obj in COLLECTIONS["Bake"].objects if obj.type == "LIGHT"]
STATE_SETS = {"intact": ("LabShell", "LabIntact"), "abandoned": ("LabShell", "LabAbandoned")}
LIGHT_STATES = {item["name"]: item["states"] for item in LAYOUT["lights"]}


def configure(state: str, groups: set[str], emissive_groups: set[str]) -> None:
	"""Show the geometry of one state and enable only the requested light groups."""
	for name, (obj, _size) in BAKED.items():
		obj.hide_render = name not in STATE_SETS[state]
	for obj in COLLECTIONS["Dynamic"].objects:
		obj.hide_render = obj.name.startswith(("Water", "Broken", "Loose")) and state == "intact"
	for light in lights:
		light.hide_render = not (light["group"] in groups and state in LIGHT_STATES[light.name])
	for material_name, shader in EMISSION_NODES.items():
		_colour, strength, group = EMISSIVE[material_name]
		shader.inputs["Emission Strength"].default_value = strength if group in emissive_groups else 0.0


def bake_image(obj: bpy.types.Object, size: int, label: str, bake_type: str, pass_filter: set[str]) -> np.ndarray:
	image = bpy.data.images.new(label, size, size, float_buffer=True, alpha=False)
	for slot in obj.material_slots:
		nodes = slot.material.node_tree.nodes
		target = nodes.get("BakeTarget") or nodes.new("ShaderNodeTexImage")
		target.name = "BakeTarget"
		target.image = image
		nodes.active = target
	obj.data.uv_layers.active_index = 1
	bpy.ops.object.select_all(action="DESELECT")
	obj.select_set(True)
	bpy.context.view_layer.objects.active = obj
	scene.render.bake.margin = 6
	scene.render.bake.use_clear = True
	if bake_type == "AO":
		scene.world.light_settings.distance = 1.0
		bpy.ops.object.bake(type="AO", uv_layer="UV2")
	else:
		scene.render.bake.use_pass_direct = "DIRECT" in pass_filter
		scene.render.bake.use_pass_indirect = "INDIRECT" in pass_filter
		scene.render.bake.use_pass_color = False
		bpy.ops.object.bake(type="DIFFUSE", pass_filter=pass_filter, uv_layer="UV2")
	obj.data.uv_layers.active_index = 0
	pixels = np.empty(size * size * 4, dtype=np.float32)
	image.pixels.foreach_get(pixels)
	bpy.data.images.remove(image)
	result = pixels.reshape(size, size, 4)
	if not np.isfinite(result).all() or (bake_type == "AO" and not np.any(result[..., 0] > 0)):
		raise RuntimeError(f"Invalid bake pixels in {label}. Verify the target image and UV2 layout.")
	return result


def save_exr(pixels: np.ndarray, path: Path) -> None:
	size = pixels.shape[0]
	image = bpy.data.images.new(path.stem, size, size, float_buffer=True, alpha=False)
	image.pixels.foreach_set(pixels.astype(np.float32).ravel())
	image.filepath_raw = str(path)
	image.file_format = "OPEN_EXR"
	scene.render.image_settings.file_format = "OPEN_EXR"
	scene.render.image_settings.color_depth = "16"
	scene.render.image_settings.exr_codec = "ZIP"
	image.save_render(str(path), scene=scene)
	bpy.data.images.remove(image)


def luminance(pixels: np.ndarray) -> np.ndarray:
	return pixels[..., 0] * 0.2126 + pixels[..., 1] * 0.7152 + pixels[..., 2] * 0.0722


MAIN_GROUP = {"intact": "A", "abandoned": "C"}
if BAKE:
	for state, members in STATE_SETS.items():
		for object_name in members:
			obj, size = BAKED[object_name]
			configure(state, {MAIN_GROUP[state]}, set())
			main = bake_image(obj, size, f"{object_name}_{state}_main", "DIFFUSE", {"INDIRECT"})
			configure(state, {"B"}, set())
			red = bake_image(obj, size, f"{object_name}_{state}_red", "DIFFUSE", {"INDIRECT"})
			configure(state, set(), {"D"})
			glow = bake_image(obj, size, f"{object_name}_{state}_glow", "DIFFUSE", {"DIRECT", "INDIRECT"})
			configure(state, set(), set())
			ao = bake_image(obj, size, f"{object_name}_{state}_ao", "AO", set())
			main[..., 3] = 1.0
			save_exr(main, ASSETS / "lightmaps" / f"{object_name}_{state}_main.exr")
			aux = np.zeros_like(main)
			aux[..., 0] = luminance(red)
			aux[..., 1] = luminance(glow)
			aux[..., 2] = ao[..., 0]
			aux[..., 3] = 1.0
			save_exr(aux, ASSETS / "lightmaps" / f"{object_name}_{state}_aux.exr")
			print(f"VISUAL LAB BAKE: {object_name} {state} main max {main[..., :3].max():.3f} red {aux[..., 0].max():.3f} "
				f"glow {aux[..., 1].max():.3f} ao mean {aux[..., 2].mean():.3f}")

	# Equirect reflection panoramas, rendered with every emitter of the state visible.
	camera_data = bpy.data.cameras.new("Probe")
	camera_data.type = "PANO"
	camera_data.panorama_type = "EQUIRECTANGULAR"
	camera = bpy.data.objects.new("Probe", camera_data)
	scene.collection.objects.link(camera)
	scene.camera = camera
	scene.render.resolution_x = 1024
	scene.render.resolution_y = 512
	scene.render.resolution_percentage = 100
	scene.render.image_settings.file_format = "OPEN_EXR"
	scene.render.image_settings.color_depth = "16"
	for probe_name in ("lab_probe", "corridor_probe"):
		position = LAYOUT["markers"][probe_name]["position"]
		camera.location = B(*position)
		# Godot equirect: centre column looks down -Z (Godot forward is -Z for direction_to_equirect).
		camera.rotation_euler = (math.pi / 2, 0.0, 0.0)
		for state in ("intact", "abandoned"):
			groups = {"A", "B"} if state == "intact" else {"B", "C"}
			configure(state, groups, {"A", "B", "D"} if state == "intact" else {"B", "D"})
			scene.render.filepath = str(ASSETS / "probes" / f"{probe_name}_{state}.exr")
			bpy.ops.render.render(write_still=True)
			print(f"VISUAL LAB PROBE: {probe_name} {state}")

# Leave emitters on for the exported preview materials and restore all geometry.
for object_name, (obj, _size) in BAKED.items():
	obj.hide_render = False
	for slot in obj.material_slots:
		target = slot.material.node_tree.nodes.get("BakeTarget")
		if target is not None:
			slot.material.node_tree.nodes.remove(target)

# --------------------------------------------------------------------------------------
# Export
# --------------------------------------------------------------------------------------

for light in lights:
	light.select_set(False)
bpy.ops.object.select_all(action="DESELECT")
for collection_name in ("Shell", "IntactSet", "AbandonedSet", "Dynamic"):
	for obj in COLLECTIONS[collection_name].objects:
		if obj.type == "MESH":
			obj.select_set(True)
# Export named material slots without embedding the bake inputs in the GLB.
# Godot reconstructs the runtime materials from the layout and source maps.
export_materials = {name: bpy.data.materials.new(f"Export_{name}") for name in MATERIALS}
for obj in bpy.context.selected_objects:
	for slot in obj.material_slots:
		slot.material = export_materials[slot.material.name]
bpy.ops.export_scene.gltf(filepath=str(ASSETS / "visual_lab.glb"), export_format="GLB", use_selection=True,
	export_materials="EXPORT", export_texcoords=True, export_normals=True, export_tangents=True,
	export_apply=True, export_lights=False, export_cameras=False)
stats = {name: len(obj.data.polygons) for name, (obj, _size) in BAKED.items()}
stats.update({obj.name: len(obj.data.polygons) for obj in COLLECTIONS["Dynamic"].objects if obj.type == "MESH"})
LAYOUT["stats"] = {"faces": stats, "samples": SAMPLES, "baked": BAKE}
(LAB / "lab_layout.json").write_text(json.dumps(LAYOUT, indent=1))
print(f"VISUAL LAB: exported {ASSETS / 'visual_lab.glb'}; {len(LAYOUT['collisions'])} collisions, {len(LAYOUT['lights'])} lights")
