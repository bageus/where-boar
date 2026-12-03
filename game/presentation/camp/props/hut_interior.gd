extends RefCounted

## What stands inside a hut (issue #76): a bed, two shelves and a burdock leaf. In the player's own hut the bed
## (E opens the clan tent upgrade, #75) and the leaf (the day's bait, #57) are used and the shelves hold trophies; in
## the others they are scenery. Plain shapes for the bed and leaf; spots are fractions of the hut's footprint (ASSUMPTION, not checked live).

const Station = preload("res://game/presentation/camp/props/station.tscn")
const StationCode = preload("res://game/presentation/camp/props/station.gd")
## The huts are A-frames: the walls lean in, so the furniture stays in the middle strip of the floor (fractions of
## the footprint, the door side +z left free) and the shelves are a fifth of the width.
const BED_AT := Vector2(-0.18, 0.05)
const LEAF_AT := Vector2(0.2, 0.05)
const TrophyShelf = preload("res://game/presentation/camp/props/trophy_shelf.gd")
const SHELF_WIDTH := 0.2  # of the footprint's width
## A tall and a low shelf at the back corners (issue #19); the bed sits between them.
const SHELVES: Array = [
	{"model": preload("res://assets/models/furniture/shelf_3.glb"), "tiers": 3, "at": Vector2(-0.17, -0.34)},
	{"model": preload("res://assets/models/furniture/shelf_2.glb"), "tiers": 2, "at": Vector2(0.17, -0.34)},
]


## Rebuilds the interior of hut inside stations; nothing when mine is false (a free hut stays empty).
static func build(stations: Node3D, hut: Node3D, mine: bool, trophies: Array = []) -> void:
	for old in ["HutBed", "HutLeaf"]:
		var node := stations.get_node_or_null(old)
		if node and node.get_meta("hut") == hut.name:
			stations.remove_child(node)
			node.queue_free()
	var decor := hut.get_node_or_null("Decor")
	if decor:
		hut.remove_child(decor)
		decor.queue_free()
	var box: CollisionShape3D = hut.get_node("Body/Collision")
	var size := (box.shape as BoxShape3D).size
	decor = Node3D.new()
	decor.name = "Decor"
	hut.add_child(decor)
	var floor_y := box.position.y - size.y * 0.5 + 0.05
	var at := func(spot: Vector2) -> Vector3:
		return Vector3(box.position.x + spot.x * size.x, floor_y, box.position.z + spot.y * size.z)
	var left := trophies if mine else []
	for shelf in SHELVES:  # trophy shelves on the back wall, as wide as a share of the hut
		var node: Node3D = shelf["model"].instantiate()
		StationCode.paint_vertex_colors(node)
		left = TrophyShelf.stock(node, shelf["tiers"], left)
		node.position = at.call(shelf["at"])
		node.scale = Vector3.ONE * minf(SHELF_WIDTH * size.x / 2.0, 0.8 * size.y / (TrophyShelf.TIER_Y + TrophyShelf.TIER_STEP * shelf["tiers"]))
		decor.add_child(node)
	if not left.is_empty():  # no shelf room left: the rest hangs on the back wall above the shelves
		var back := box.position.z - size.z * 0.5 + 0.1
		var x := size.x * 0.45
		TrophyShelf.hang(decor, left, Vector2(-x, back), Vector2(x, back), box.position.y + size.y * 0.5 - 0.5, 0.0, 0.45)
	if not mine:  # scenery: the same bed and leaf, nothing to use
		for part: Array in [[_bed(), BED_AT], [_leaf(), LEAF_AT]]:
			var piece: Node3D = part[0].instantiate()
			piece.position = at.call(part[1])
			decor.add_child(piece)
		return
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
