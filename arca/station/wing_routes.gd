extends RefCounted
## Walked polylines of the full-station walkthrough (arca/tools/station_walkthrough.gd),
## used by the wing detail builder and its regression test to keep routes clear.

## Each polyline is an explicit PackedVector3Array: nested array literals in a
## typed constant convert to empty arrays, and constants cannot call constructors.
static var ROUTES: Array[PackedVector3Array] = [
	PackedVector3Array([Vector3(0.9, 0, 40.8), Vector3(8.2, 0, 40.8), Vector3(15, 0, 40.8), Vector3(15, 0, 33), Vector3(19.3, 0, 33), Vector3(34.6, 0, 33), Vector3(34.65, 0, 34.75)]),
	PackedVector3Array([Vector3(34.55, 0, 33), Vector3(38, 0, 33), Vector3(43, 0, 34.5)]),
	PackedVector3Array([Vector3(15, 0, 33), Vector3(15, 0, 23), Vector3(19, 0, 23), Vector3(38.2, 0, 23), Vector3(43.8, 0, 23)]),
	PackedVector3Array([Vector3(15, 0, 23), Vector3(15, 0, 15), Vector3(19.3, 0, 15), Vector3(24.5, 0, 14.5), Vector3(29.4, 0, 14.5)]),
	PackedVector3Array([Vector3(15, 0, 15), Vector3(15, 0, 6.5), Vector3(20.5, 0, 6.5)]),
	PackedVector3Array([Vector3(15, 0, 6.5), Vector3(15, 0, 45), Vector3(21, 0, 45)]),
	PackedVector3Array([Vector3(15, 0, 45), Vector3(15, 0, 47.3), Vector3(11.25, 0, 47.3)]),
	PackedVector3Array([Vector3(11.25, -5.4, 64.4), Vector3(15.5, -5.4, 64.4), Vector3(15.5, -5.4, 46.8), Vector3(11.2, -5.4, 46.8), Vector3(11.2, -5.4, 40), Vector3(16, -5.4, 40), Vector3(23.9, -5.4, 38)]),
	PackedVector3Array([Vector3(11.2, -5.4, 40), Vector3(11.2, -5.4, 30.5), Vector3(6.6, -5.4, 30.5), Vector3(6.1, -5.4, 29.2), Vector3(-8, -5.4, 29.2), Vector3(-8, -5.4, 34.95)]),
	PackedVector3Array([Vector3(-5, -5.4, 35.9), Vector3(-5, -5.4, 39.4), Vector3(5.35, -5.4, 45.8), Vector3(5.35, -5.4, 48.6), Vector3(-20.9, -5.4, 48.6)]),
	PackedVector3Array([Vector3(5.35, -5.4, 45.8), Vector3(11.2, -5.4, 45.8), Vector3(11.2, -5.4, 28), Vector3(18.3, -5.4, 28)]),
	PackedVector3Array([Vector3(11.2, -5.4, 28), Vector3(11.2, -5.4, 15), Vector3(18.3, -5.4, 15)]),
	PackedVector3Array([Vector3(11.2, -5.4, 16), Vector3(5.9, -5.4, 16)]),
	PackedVector3Array([Vector3(11.2, -5.4, 16), Vector3(11.2, -5.4, 1.5), Vector3(5.8, -5.4, 1.5), Vector3(4.2, -5.4, -1.2), Vector3(-17, -5.4, -1.2), Vector3(-23.9, -5.4, 0), Vector3(-25, -5.4, 0.7)]),
	PackedVector3Array([Vector3(-34.5, 0, 58.6), Vector3(-34.5, 0, 55.7), Vector3(-26, 0, 55.7), Vector3(-15.5, 0, 56.65), Vector3(-14.3, 0, 56.7)]),
	PackedVector3Array([Vector3(-14.625, 0, 51), Vector3(-14.625, 0, 44.45), Vector3(-17.45, 0, 45.7), Vector3(-18.75, 0, 45.7), Vector3(-18.75, 0, 49.2)]),
	PackedVector3Array([Vector3(-18.75, 0, 44.45), Vector3(-23.49, 0, 45.7), Vector3(-25, 0, 45.7), Vector3(-25, 0, 49.4)]),
	PackedVector3Array([Vector3(-25, 0, 44.45), Vector3(-33.8, 0, 44.45), Vector3(-34.5, 0, 45.7), Vector3(-34.5, 0, 55.7), Vector3(-34.5, 0, 58.8), Vector3(-33.52, 0, 59.5)]),
]


## True when any walked segment on the same level passes within `clearance` of `rect`.
static func blocks(rect: Rect2, floor_y: float, clearance: float) -> bool:
	var grown := rect.grow(clearance)
	var corners := [grown.position, Vector2(grown.end.x, grown.position.y), grown.end,
		Vector2(grown.position.x, grown.end.y)]
	for route: PackedVector3Array in ROUTES:
		for index in route.size() - 1:
			var a := route[index]
			var b := route[index + 1]
			if absf(a.y - floor_y) > 1.0 and absf(b.y - floor_y) > 1.0:
				continue
			var a2 := Vector2(a.x, a.z)
			var b2 := Vector2(b.x, b.z)
			if not Rect2(a2, Vector2.ZERO).expand(b2).grow(0.001).intersects(grown):
				continue
			if grown.has_point(a2) or grown.has_point(b2):
				return true
			for edge in 4:
				if Geometry2D.segment_intersects_segment(a2, b2, corners[edge], corners[(edge + 1) % 4]) != null:
					return true
	return false
