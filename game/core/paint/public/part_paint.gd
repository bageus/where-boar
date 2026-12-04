extends RefCounted

## Part painting (issue #143) for models made of flat colours, either in materials or in vertex colours (the riding
## boar, the saddle): a part is every face of one mesh in one original colour; a textured surface (huts) is a part
## of its own. spots maps "<mesh name>/#<rrggbb original>" (or "<mesh name>/s<surface>") -> "#rrggbb", the same
## Progress.spots shape the hunter uses.

const SOURCE := "paint_source"  # meta: the unpainted mesh of a repainted vertex-coloured mesh


## Repaints every spot found on the meshes under root.
static func apply(root: Node, spots: Dictionary) -> void:
	if spots.is_empty():
		return
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var source: Mesh = mi.get_meta(SOURCE, mi.mesh)
		var copy := ArrayMesh.new()
		var recoloured := false
		for s in source.get_surface_count():
			var arrays := source.surface_get_arrays(s)
			if _vertex_coloured(source, s):
				var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
				for i in colors.size():
					var key := _key(mi, colors[i])
					if spots.has(key):
						colors[i] = Color(spots[key])
						recoloured = true
				arrays[Mesh.ARRAY_COLOR] = colors
			else:
				var material := source.surface_get_material(s) as BaseMaterial3D
				if material and spots.has(_material_key(mi, material, s)):
					var painted: BaseMaterial3D = material.duplicate()
					painted.albedo_color = Color(spots[_material_key(mi, material, s)])
					mi.set_surface_override_material(s, painted)
			copy.add_surface_from_arrays(source.surface_get_primitive_type(s), arrays, source.surface_get_blend_shape_arrays(s),
					{}, source.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			copy.surface_set_material(s, source.surface_get_material(s))
		if recoloured and source is ArrayMesh:
			mi.set_meta(SOURCE, source)
			mi.mesh = copy


## The spot key of the face nearest along a world-space ray, or "" when it misses.
static func pick(root: Node, origin: Vector3, direction: Vector3) -> String:
	var best := ""
	var best_dist := INF
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var source: Mesh = mi.get_meta(SOURCE, mi.mesh)
		var back := mi.global_transform.affine_inverse()
		var from := back * origin
		var dir := (back.basis * direction).normalized()
		for s in source.get_surface_count():
			if source.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var arrays := source.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(verts.size()))
			for t in index.size() / 3:
				var hit: Variant = Geometry3D.ray_intersects_triangle(from, dir, verts[index[t * 3]], verts[index[t * 3 + 1]], verts[index[t * 3 + 2]])
				if hit != null and from.distance_to(hit) < best_dist:
					best_dist = from.distance_to(hit)
					var material := source.surface_get_material(s) as BaseMaterial3D
					if _vertex_coloured(source, s):
						best = _key(mi, arrays[Mesh.ARRAY_COLOR][index[t * 3]])
					elif material:
						best = _material_key(mi, material, s)
	return best


static func _vertex_coloured(mesh: Mesh, surface: int) -> bool:
	var material := mesh.surface_get_material(surface) as BaseMaterial3D
	return material != null and material.vertex_color_use_as_albedo and mesh.surface_get_format(surface) & Mesh.ARRAY_FORMAT_COLOR


## A textured surface (the huts) is one part, tinted over its texture.
static func _material_key(mi: MeshInstance3D, material: BaseMaterial3D, surface: int) -> String:
	return "%s/s%d" % [mi.name, surface] if material.albedo_texture else _key(mi, material.albedo_color)


static func _key(mi: MeshInstance3D, color: Color) -> String:
	return "%s/#%s" % [mi.name, color.to_html(false)]
