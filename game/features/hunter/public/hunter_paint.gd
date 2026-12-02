extends RefCounted

## Painting on the hunter (issues #18, #71, #72). The owner's hunters are made of flat-coloured parts (tunic, belt,
## hair, beard, skin...) without textures, so a "spot" is one such part: parts maps mesh name -> "#rrggbb".

const BLACK := "#2a2622"  # ShopCatalog.PAINTS black
const WHITE := "#f1ede2"  # ShopCatalog.PAINTS white
const Looks = preload("res://game/features/hunter/presentation/hunter_looks.gd")


## The hunter of this kind with its painted parts.
static func body(kind: String, parts: Dictionary) -> Node3D:
	var model := Looks.body(kind)
	apply(model, parts)
	return model


## Gives every painted part its own material in the chosen colour.
static func apply(model: Node3D, parts: Dictionary) -> void:
	parts = parts.duplicate()
	if parts.get("Туловище с руками", "") == BLACK or parts.get("Голова", "") == BLACK:  # dark face: the eyes turn white (owner, 2026-12-02)
		for eye in ["Левый глаз", "Правый глаз"]:
			if not parts.has(eye):
				parts[eye] = WHITE
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if parts.has(mi.name) and mi.mesh.surface_get_material(0) is BaseMaterial3D:
			var painted: BaseMaterial3D = mi.mesh.surface_get_material(0).duplicate()
			painted.albedo_color = Color(parts[mi.name])
			mi.set_surface_override_material(0, painted)


## The part of the model nearest to a ray (in world space), or null when it misses.
static func pick(model: Node3D, origin: Vector3, direction: Vector3) -> MeshInstance3D:
	var best: MeshInstance3D
	var best_dist := INF
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var arrays := mi.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(verts.size()))
		var back := mi.global_transform.affine_inverse()
		var from := back * origin
		var dir := (back.basis * direction).normalized()
		for t in index.size() / 3:
			var hit: Variant = Geometry3D.ray_intersects_triangle(from, dir, verts[index[t * 3]], verts[index[t * 3 + 1]], verts[index[t * 3 + 2]])
			if hit != null and from.distance_to(hit) < best_dist:
				best_dist = from.distance_to(hit)
				best = mi
	return best
