extends RefCounted

## A river drawn in planning mode (P3-106): digs a channel along a polyline, then draws its water and wade zones.
## shortcut: the map's own river bed stays as a dry hollow once its water is hidden; fill it with the ground brush.

const SEGMENT := preload("res://game/presentation/hunt_map/props/river_segment.tscn")
## The bed lies this far under the water, and the banks slope up over this many metres.
const BED_DEPTH := 1.0
const BANK := 4.0
## Wade zones are this far apart along the course (river_segment.tscn is 6 m long, 9 m across).
const SPACING := 4.5
const SEGMENT_WIDTH := 9.0


## Distance from a map point to the nearest part of the course.
static func distance(points: Array, x: float, z: float) -> float:
	var at := Vector2(x, z)
	var best := INF
	for n in points.size() - 1:
		var a: Vector2 = points[n]
		var edge: Vector2 = points[n + 1] - a
		var t := clampf((at - a).dot(edge) / maxf(edge.length_squared(), 0.0001), 0.0, 1.0)
		best = minf(best, at.distance_to(a + edge * t))
	return best


## Ground height after the river is dug: the lower of the old height and the bed (banks blend back over BANK metres).
static func bed_at(points: Array, half: float, x: float, z: float, water_y: float, old: float) -> float:
	var d := distance(points, x, z)
	return minf(old, lerpf(water_y - BED_DEPTH, old, smoothstep(half, half + BANK, d))) if d < half + BANK else old


## The height map's data with the river dug; every changed cell is noted in edits ("i,j" -> metres).
static func carve(shape: HeightMapShape3D, points: Array, half: float, water_y: float, edits: Dictionary) -> PackedFloat32Array:
	var data := shape.map_data
	var w := shape.map_width
	for j in shape.map_depth:
		for i in w:
			var k := j * w + i
			var low := bed_at(points, half, i - (w - 1) * 0.5, j - (shape.map_depth - 1) * 0.5, water_y, data[k])
			if low < data[k]:
				data[k] = low
				edits["%d,%d" % [i, j]] = low
	return data


## Planning brush: digs the river along points (Vector2 x, z), draws its water, and keeps it in terrain.river for the layout.
static func draw(terrain: Node3D, points: Array, half: float) -> void:
	terrain.river = {"points": points.map(func(p: Vector2) -> Array: return [p.x, p.y]), "half": half}
	terrain.own_shape()
	var shape: HeightMapShape3D = terrain.get_node("Collision").shape
	shape.map_data = carve(shape, points, half, terrain.WATER_Y, terrain.height_edits)
	build(terrain, points, half, terrain.WATER_Y)
	terrain.rebuild()


## Replaces the level's river water and wade zones (its "Water" plane and "River" segments) with ones along the course.
static func build(terrain: Node3D, points: Array, half: float, water_y: float) -> void:
	var level := terrain.get_parent()
	var old := level.get_node_or_null("Water") as MeshInstance3D
	var material: Material = old.mesh.material if old else null
	if old:
		old.hide()
	var previous := level.get_node_or_null("CourseWater")
	if previous:
		level.remove_child(previous)
		previous.free()
	var water := MeshInstance3D.new()
	water.name = "CourseWater"
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.mesh = _ribbon(points, half + BANK, water_y, material)
	level.add_child.call_deferred(water)  # the level may still be setting up its children
	var holder := level.get_node_or_null("River")
	if holder == null:
		holder = Node3D.new()
		holder.name = "River"
		level.add_child.call_deferred(holder)
	for segment in holder.get_children():
		holder.remove_child(segment)
		segment.free()
	for n in points.size() - 1:
		var a: Vector2 = points[n]
		var edge: Vector2 = points[n + 1] - a
		for s in range(0, maxi(ceili(edge.length() / SPACING), 1)):
			var at := a + edge.normalized() * minf(s * SPACING, edge.length())
			var segment := SEGMENT.instantiate() as Node3D
			segment.basis = Basis(Vector3.UP, atan2(-edge.y, edge.x)).scaled(Vector3(1.0, 1.0, (half * 2.0 + 2.0) / SEGMENT_WIDTH))
			segment.position = Vector3(at.x, water_y - 0.05, at.y)
			holder.add_child(segment)


## A flat strip of water, `reach` metres either side of the course.
static func _ribbon(points: Array, reach: float, water_y: float, material: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	if material == null:
		var plain := StandardMaterial3D.new()
		plain.albedo_color = Color(0.1, 0.4, 0.65, 0.8)
		plain.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material = plain
	tool.set_material(material)
	tool.set_normal(Vector3.UP)
	for n in points.size():
		var along: Vector2 = (points[mini(n + 1, points.size() - 1)] - points[maxi(n - 1, 0)]).normalized()
		var side := Vector2(-along.y, along.x) * reach
		for dir in [-1.0, 1.0]:
			var at: Vector2 = points[n] + side * dir
			tool.set_uv(at / 20.0)
			tool.add_vertex(Vector3(at.x, water_y, at.y))
	return tool.commit()
