extends RefCounted

## Trophies on shelves (issue #19): pure decoration to show off, in the clan tent and the player's hut.
## A shelf row holds 1-3 pieces by size (Trophies.PER_ROW); a caged rare bird stands on a row like a medium piece.
## Boards sit at TIER_Y + n * TIER_STEP in the shelf model's own units (read off shelf_2/3/4: 2 to 4 boards,
## 2 m wide); trophy models are placeholders (boxes) except the two boar figures.

const Trophies = preload("res://game/features/settlement/public/trophies.gd")
const CAGE = preload("res://assets/models/furniture/Prehistoric_Single_Cage.glb")
const FIGURES := {
	"skeleton_boar": preload("res://assets/models/boar_new/02_skeleton.glb"),
	"zombie_boar": preload("res://assets/models/boar_new/14_green_boar_rigged.glb"),
}
const TIER_Y := 0.2
const TIER_STEP := 0.6
const ROW_WIDTH := 1.8
## Piece height on the shelf in shelf units, by size.
const HEIGHT := {"small": 0.3, "medium": 0.42, "large": 0.5}
const COLORS := {"camo_helmet": Color(0.35, 0.45, 0.25), "camo_cloak": Color(0.3, 0.4, 0.22), "rabbit_foot": Color(0.8, 0.75, 0.65),
	"cinnabon_hat": Color(0.75, 0.5, 0.3), "shaggy_cloak": Color(0.45, 0.32, 0.2), "golden_cloak": Color(0.95, 0.75, 0.2),
	"lucky_coin": Color(1.0, 0.82, 0.2)}


## What to show: one entry per trophy won, then one per caged rare bird. Entry: {"id", "size", "bird"}.
static func items(trophies: Dictionary, birds: Dictionary) -> Array:
	var out: Array = []
	for id: String in trophies:
		for i in trophies[id]:
			out.append({"id": id, "size": Trophies.size_of(id), "bird": false})
	for id: String in birds:
		if id in Trophies.RARE_BIRDS:
			for i in birds[id]:
				out.append({"id": id, "size": "medium", "bird": true})
	return out


## Puts as many of items as fit on shelf (a shelf model with tiers boards, any scale) and returns the rest.
static func stock(shelf: Node3D, tiers: int, pending: Array) -> Array:
	var left := pending.duplicate()
	for tier in tiers:
		if left.is_empty():
			break
		var size: String = left[0]["size"]  # a board holds one size class
		var cap: int = Trophies.PER_ROW[size]
		var row: Array = []
		while not left.is_empty() and row.size() < cap and left[0]["size"] == size:
			row.append(left.pop_front())
		for n in row.size():
			var piece := _piece(row[n])
			var step := ROW_WIDTH / row.size()
			piece.position += Vector3(-ROW_WIDTH * 0.5 + step * (n + 0.5), TIER_Y + TIER_STEP * tier, 0.0)
			shelf.add_child(piece)
	return left


## A piece standing on y = 0 at x = z = 0, as tall as its size says.
static func _piece(item: Dictionary) -> Node3D:
	var node: Node3D
	if item["bird"]:
		node = CAGE.instantiate()
	elif FIGURES.has(item["id"]):
		node = FIGURES[item["id"]].instantiate()
	else:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.7, 1.0, 0.5) if item["size"] == "large" else Vector3(1.0, 0.7, 1.0)
		mesh.mesh = box
		var material := StandardMaterial3D.new()
		material.albedo_color = COLORS.get(item["id"], Color(0.6, 0.55, 0.5))
		mesh.material_override = material
		node = mesh
	var holder := Node3D.new()
	holder.add_child(node)
	var bounds := _bounds(node)
	var fit: float = HEIGHT[item["size"]] / maxf(bounds.size.y, 0.001)
	holder.scale = Vector3.ONE * fit
	node.position = Vector3(-(bounds.position.x + bounds.size.x * 0.5), -bounds.position.y, -(bounds.position.z + bounds.size.z * 0.5))
	var wrap := Node3D.new()
	wrap.add_child(holder)
	return wrap


static func _bounds(node: Node3D) -> AABB:
	var box := AABB()
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for mesh: MeshInstance3D in meshes:
		var xform := Transform3D()  # the mesh's transform up to node (node itself excluded)
		var up: Node = mesh
		while up != node:
			xform = (up as Node3D).transform * xform
			up = up.get_parent()
		var local := xform * mesh.get_aabb()
		box = local if box.size == Vector3.ZERO else box.merge(local)
	return box


## Hangs what the shelves could not hold (issue #131) on the wall: a flat row of pieces along the line from from_pt
## to to_pt (local x/z of parent) at height y, facing the way yaw says, each as wide as width. Returns how many hung.
static func hang(parent: Node3D, pending: Array, from_pt: Vector2, to_pt: Vector2, y: float, yaw: float, width: float) -> int:
	var count := mini(pending.size(), maxi(1, floori(from_pt.distance_to(to_pt) / width)))
	for n in count:
		var piece := _piece(pending[n])
		var along := (n + 0.5) / count
		var at := from_pt.lerp(to_pt, along)
		piece.position = Vector3(at.x, y, at.y)
		piece.rotation.y = yaw
		piece.scale = Vector3(1.0, 1.0, 0.35) * (width / 0.6)  # flat against the wall
		parent.add_child(piece)
	return count
