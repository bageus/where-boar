extends RefCounted

## The steep-wall cliff rocks the ground places on its own (terrain.gd), in the order planning mode names them.

const ScatterEdits = preload("res://game/presentation/hunt_map/props/scatter_edits.gd")


## Broad cliff walls half sunk into every steep stretch, so cliffs read as one rocky face.
## Returns [mesh, Transform3D] of every cliff rock placed (moss grows on them, gatherables.gd).
static func place(ground: StaticBody3D) -> Array:
	var w = ground._shape.map_width
	var d = ground._shape.map_depth
	var rng = RandomNumberGenerator.new()
	rng.seed = 11
	var spots: Array = ground.CLIFF_ROCKS.map(func(_m: Mesh) -> Array[Transform3D]: return [] as Array[Transform3D])
	var hulls: Array = ground.CLIFF_ROCKS.map(func(m: Mesh) -> Shape3D: return m.create_convex_shape(true, true))
	var cliff_n = 0
	for cj in range(1, d - 2, ground.CLIFF_STEP):
		for ci in range(1, w - 2, ground.CLIFF_STEP):
			var best = Vector2i(-1, -1)
			var best_y = ground.ROCK_NORMAL_Y
			for j in range(cj, mini(cj + ground.CLIFF_STEP, d - 1)):
				for i in range(ci, mini(ci + ground.CLIFF_STEP, w - 1)):
					var ny = ground._normal(i, j).y
					if ny < best_y:
						best_y = ny
						best = Vector2i(i, j)
			if best.x < 0:
				continue
			var k = rng.randi() % ground.CLIFF_ROCKS.size()
			var box = ground.CLIFF_ROCKS[k].get_aabb()
			var size = rng.randf_range(16.0, 22.0) / box.size.x
			var x = best.x - (w - 1) * 0.5
			var z = best.y - (d - 1) * 0.5
			var down = ground._normal(best.x, best.y)  # the wall's face (+z) looks down the slope
			var rot = Basis(Vector3.UP, atan2(down.x, down.z) + rng.randf_range(-0.2, 0.2)).scaled(Vector3.ONE * size)
			var original = Transform3D(rot, Vector3(x, ground.height_at(x, z) - box.size.y * size * 0.45, z))
			var edit: Variant = ground._object_edits.get("cliffs_%d" % cliff_n)  # planned move or delete (scatter_edits.gd)
			cliff_n += 1
			if edit is bool:
				continue
			var spot: Transform3D = edit if edit is Transform3D else original
			if ground.planning:
				ScatterEdits.make(ground, "cliffs_%d" % (cliff_n - 1), ground.CLIFF_ROCKS[k], spot, original, hulls[k], Transform3D.IDENTITY)
				continue
			spots[k].append(spot)
			var shape = CollisionShape3D.new()
			shape.shape = hulls[k]
			shape.transform = spot
			ground.add_child(shape)
	var placed = []
	for k in ground.CLIFF_ROCKS.size():
		ground._add_multimesh(ground.CLIFF_ROCKS[k], spots[k], Vector3.ZERO, null, 0.0)
		for spot: Transform3D in spots[k]:
			placed.append([ground.CLIFF_ROCKS[k], spot])
	return placed
