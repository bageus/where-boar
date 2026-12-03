extends RefCounted

## Buildings with a roof (issue #100): the roofs cast baked shadows only, so the hunter's own live shadow would
## fall on the floor inside; the camp hides it while he stands within one of these footprints.


## Footprints of the buildings that have an inside: the listed extras, anything outside the stations (hill
## tents) and every walk-in station.
static func footprints(buildings: Array[Node3D], dressing: Node3D, extras: Array) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for building in buildings:
		if building in extras or building.get_parent().name != "Stations" or building.walk_in:
			rects.append(dressing.world_footprint(building))
	return rects


static func inside(rects: Array[Rect2], at: Vector3) -> bool:
	return rects.any(func(rect: Rect2) -> bool: return rect.has_point(Vector2(at.x, at.z)))
