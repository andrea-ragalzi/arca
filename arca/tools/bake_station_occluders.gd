extends RefCounted
## Build one render-only occluder from conservative static shell proxies.
## The CollisionShape3D nodes remain authoritative for physics.

var vertices := PackedVector3Array()
var indices := PackedInt32Array()

const BOX_FACES := [0, 2, 1, 0, 3, 2, 4, 5, 6, 4, 6, 7,
	0, 1, 5, 0, 5, 4, 3, 7, 6, 3, 6, 2,
	0, 4, 7, 0, 7, 3, 1, 2, 6, 1, 6, 5]


func include(root: Node3D, parent_transform: Transform3D = Transform3D.IDENTITY) -> void:
	var transform := parent_transform * root.transform
	if root is StaticBody3D:
		for child: Node in root.get_children():
			if not child is CollisionShape3D or child.disabled:
				continue
			if child.shape is BoxShape3D:
				var size: Vector3 = child.shape.size
				if size.x * size.y * size.z > 0.40 and maxf(size.x, size.z) >= 2.2 						and (size.y > 2.1 or (size.x > 3.1 and size.z > 3.1)):
					append_box(transform * child.transform, (size - Vector3.ONE * 0.045).max(Vector3.ONE * 0.04))
			elif child.shape is ConcavePolygonShape3D and root.get_node_or_null("Visual") != null:
				# The S2-15 visual ceiling is a planar slab over the collision underside.
				append_soffit(transform * child.transform, child.shape.get_faces())
		return
	for child: Node in root.get_children():
		if child is Node3D:
			include(child, transform)


func append_soffit(transform: Transform3D, faces: PackedVector3Array) -> void:
	if faces.size() != 6:
		return
	var bounds := AABB(faces[0], Vector3.ZERO)
	for point: Vector3 in faces:
		bounds = bounds.expand(point)
	if bounds.size.y > 0.001 or minf(bounds.size.x, bounds.size.z) < 1.5:
		return
	var band := Transform3D(Basis.IDENTITY, bounds.get_center() + Vector3.UP * 0.027)
	append_box(transform * band, Vector3(bounds.size.x - 0.05, 0.016, bounds.size.z - 0.05))


func append_box(transform: Transform3D, size: Vector3) -> void:
	var half := size / 2.0
	var base := vertices.size()
	for corner: Vector3 in [
		Vector3(-1,-1,-1), Vector3(1,-1,-1), Vector3(1,1,-1), Vector3(-1,1,-1),
		Vector3(-1,-1,1), Vector3(1,-1,1), Vector3(1,1,1), Vector3(-1,1,1),
	]:
		vertices.append(transform * (half * corner))
	for index: int in BOX_FACES:
		indices.append(base + index)


func add_to(station: Node3D) -> void:
	var baked := ArrayOccluder3D.new()
	baked.set_arrays(vertices, indices)
	var proxy := OccluderInstance3D.new()
	proxy.name = "StructuralOcclusion"
	proxy.occluder = baked
	station.add_child(proxy)
