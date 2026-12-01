extends RefCounted

## What stands inside the player's own hut (issue #76): a bed (E opens the clan tent upgrade, #75), a
## weapon rack, a burdock leaf with the day's bait (#57) and pads for big tusks and hides. Plain shapes
## until the owner supplies models; spots are fractions of the hut's footprint (ASSUMPTION, not checked live).

const Station = preload("res://game/presentation/camp/props/station.tscn")
const BED_AT := Vector2(0.0, -0.3)
const RACK_AT := Vector2(-0.3, 0.2)
const LEAF_AT := Vector2(0.28, 0.2)
const PAD_AT: Array[Vector2] = [Vector2(0.3, -0.3), Vector2(-0.32, -0.35)]


## Rebuilds the interior of hut inside stations; nothing when mine is false (a free hut stays empty).
static func build(stations: Node3D, hut: Node3D, mine: bool) -> void:
	for old in ["HutBed", "HutLeaf"]:
		var node := stations.get_node_or_null(old)
		if node and node.get_meta("hut") == hut.name:
			stations.remove_child(node)
			node.queue_free()
	var decor := hut.get_node_or_null("Decor")
	if decor:
		hut.remove_child(decor)
		decor.queue_free()
	if not mine:
		return
	var box: CollisionShape3D = hut.get_node("Body/Collision")
	var size := (box.shape as BoxShape3D).size
	decor = Node3D.new()
	decor.name = "Decor"
	hut.add_child(decor)
	var floor_y := box.position.y - size.y * 0.5 + 0.05
	var at := func(spot: Vector2) -> Vector3:
		return Vector3(box.position.x + spot.x * size.x, floor_y, box.position.z + spot.y * size.z)
	decor.add_child(_part(_box(Vector3(0.7, 0.2, 0.45)), at.call(RACK_AT) + Vector3(0, 0.1, 0), Color(0.45, 0.3, 0.18)))  # rack base
	decor.add_child(_part(_box(Vector3(0.08, 0.7, 0.08)), at.call(RACK_AT) + Vector3(-0.28, 0.4, 0), Color(0.4, 0.27, 0.15)))
	decor.add_child(_part(_box(Vector3(0.08, 0.7, 0.08)), at.call(RACK_AT) + Vector3(0.28, 0.4, 0), Color(0.4, 0.27, 0.15)))
	for spot in PAD_AT:  # a flat stone for a big tusk or a hide
		var pad := CylinderMesh.new()
		pad.top_radius = 0.22
		pad.bottom_radius = 0.25
		pad.height = 0.06
		decor.add_child(_part(pad, at.call(spot), Color(0.55, 0.52, 0.47)))
	_station(stations, hut, "HutBed", "hut_bed", "Lounger", _bed(), at.call(BED_AT))
	var leaf := _station(stations, hut, "HutLeaf", "hut_leaf", "Burdock leaf", _leaf(), at.call(LEAF_AT))
	leaf.set_meta("hut_leaf", true)


static func _station(stations: Node3D, hut: Node3D, node_name: String, id: String, title: String, scene: PackedScene, local: Vector3) -> Node3D:
	var station: Node3D = Station.instantiate()
	station.name = node_name
	station.station_id = id
	station.set_meta("hut", hut.name)
	station.title = title
	station.model = scene
	stations.add_child(station)
	station.global_position = hut.to_global(local)
	return station


static func _box(size: Vector3) -> Mesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func _part(mesh: Mesh, pos: Vector3, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	instance.material_override = material
	return instance


static func _pack(node: Node3D) -> PackedScene:
	for child in node.get_children():
		child.owner = node
	var scene := PackedScene.new()
	scene.pack(node)
	node.free()
	return scene


static func _bed() -> PackedScene:
	var root := Node3D.new()
	root.add_child(_part(_box(Vector3(1.6, 0.25, 0.9)), Vector3(0, 0.13, 0), Color(0.45, 0.3, 0.18)))
	root.add_child(_part(_box(Vector3(1.5, 0.12, 0.8)), Vector3(0, 0.3, 0), Color(0.72, 0.62, 0.45)))  # hide mattress
	return _pack(root)


static func _leaf() -> PackedScene:
	var root := Node3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.55
	disc.bottom_radius = 0.55
	disc.height = 0.03
	root.add_child(_part(disc, Vector3(0, 0.02, 0), Color(0.3, 0.55, 0.25)))
	return _pack(root)
