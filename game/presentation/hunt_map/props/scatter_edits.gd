extends RefCounted

## Planning mode (trees, stumps, logs, cliff rocks the ground scatters): each one is a node under the ground's
## "Scattered" child so the planner can pick, move and delete it. Edits ride in the layout's "moved" and
## "removed" paths ("<ground>/Scattered/<kind>_<n>", n = order the ground placed it); play reads them back here.

const Trunk = preload("res://game/presentation/hunt_map/props/trunk.gd")
const LevelLayout = preload("res://game/core/level_layout/public/level_layout.gd")


## "<kind>_<n>" -> moved Transform3D, or false when deleted.
static func read(layout: Dictionary, ground_name: String) -> Dictionary:
	var prefix := "%s/Scattered/" % ground_name
	var edits := {}
	var moved: Dictionary = layout.get("moved", {})
	for path: String in moved:
		if path.begins_with(prefix):
			edits[path.trim_prefix(prefix)] = LevelLayout.from_array(moved[path])
	for path: String in layout.get("removed", []):
		if path.begins_with(prefix):
			edits[path.trim_prefix(prefix)] = false
	return edits


## A pickable body for one scattered object: shape is in model units, at shape_at inside the model.
static func make(ground: Node3D, key: String, mesh: Mesh, spot: Transform3D, original: Transform3D, shape: Shape3D, shape_at: Transform3D) -> void:
	var holder := ground.get_node_or_null("Scattered")
	if holder == null:
		holder = Node3D.new()
		holder.name = "Scattered"
		ground.add_child(holder)
	var body := StaticBody3D.new()
	body.name = key
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	body.add_child(visual)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.transform = shape_at
	body.add_child(collider)
	body.set_meta(LevelLayout.START_META, original)
	holder.add_child(body)
	body.transform = spot


static func objects(ground: Node3D) -> Array[Node]:
	var holder := ground.get_node_or_null("Scattered")
	var nodes: Array[Node] = []
	if holder:
		nodes.assign(holder.get_children())
	return nodes


## A scattered stump, log (a box) or tree (fit_height: a trunk), shaped like the one play builds.
static func make_prop(ground: Node3D, key: String, mesh: Mesh, spot: Transform3D, original: Transform3D, fit_height: bool) -> void:
	var size := original.basis.get_scale().x
	var box := mesh.get_aabb()
	if fit_height:
		var trunk := Trunk.base(mesh)
		var cylinder := CylinderShape3D.new()
		cylinder.radius = maxf(0.35 / size, trunk.y)
		make(ground, key, mesh, spot, original, cylinder, Transform3D(Basis.IDENTITY, Vector3(trunk.x, 1.0 / size, trunk.z)))
	else:
		var cuboid := BoxShape3D.new()
		cuboid.size = box.size * Vector3(0.7, 1.0, 0.9)
		make(ground, key, mesh, spot, original, cuboid, Transform3D(Basis.IDENTITY, box.get_center()))
