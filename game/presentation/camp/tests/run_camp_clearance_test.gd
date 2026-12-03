extends SceneTree

## Camp placement clearance: bushes, ferns, display traps, rocks and other buildings must not stand
## inside a building's footprint (or a display trap inside a rock), and no two pieces of furniture inside a
## tent or hut may touch (owner, repeatedly: objects must never overlap). Boxes are in the camp's XZ plane;
## rocks and furniture are compared at full size.

const CampScene = preload("res://game/presentation/camp/public/camp.tscn")
const Progress = preload("res://game/features/settlement/public/progress.gd")
const ShopDisplay = preload("res://game/presentation/camp/props/shop_display.gd")
const ClanTent = preload("res://game/presentation/camp/props/clan_tent.gd")

var _camp: Node3D
var _frame := 0
var _failures := 0


func _initialize() -> void:
	_camp = CampScene.instantiate()
	_camp.progress = Progress.from_dict({})
	root.add_child(_camp)


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame < 3:
		return false
	var boxes := {"Longhouse": _footprint(_camp.get_node("Longhouse"))}
	for station: Node3D in _camp.get_node("Stations").get_children():
		if station.name != "StartHunt":
			boxes[str(station.name)] = _footprint(station)
	var keys := boxes.keys()
	for a in keys.size():
		for b in range(a + 1, keys.size()):
			# Tent and hut boxes are loose at the corners: compare their inner 60 %.
			# The chest stands against the totem on purpose (issue #80): their boxes overlap.
			if [keys[a], keys[b]] in [["Totem", "Chest"], ["Chest", "Totem"]]:
				continue
			if _inner(boxes[keys[a]]).intersects(_inner(boxes[keys[b]])):
				_fail("buildings overlap: %s / %s" % [keys[a], keys[b]])
		for rock in _rocks():
			if _overlaps(boxes[keys[a]], rock):
				_fail("%s inside a rock at %s" % [keys[a], _east(rock)])
	var tents: Array[Rect2] = []
	for tent: Node3D in _camp.get_node("ClanHill").tents:
		var box := _footprint(tent)
		tents.append(box)
		for rock in _rocks():
			if _overlaps(box, rock):
				_fail("clan tent at %s inside a rock at %s" % [box, _east(rock)])
		_check_furniture("clan tent at %s" % box.get_center(), tent.get_children().filter(
				func(n: Node) -> bool: return n is Node3D and n.scene_file_path != ""))
		for key in keys:
			if _inner(box).intersects(_inner(boxes[key])):
				_fail("clan tent at %s overlaps %s" % [box.get_center(), key])
	for a in tents.size():
		for b in range(a + 1, tents.size()):
			if _inner(tents[a]).intersects(_inner(tents[b])):
				_fail("clan tents overlap: %s / %s" % [tents[a].get_center(), tents[b].get_center()])
	for t: Array in ShopDisplay.TRAP_SPOTS:
		var trap := _trap_rect(t)
		for key in keys:
			if boxes[key].intersects(trap):
				_fail("trap %s inside %s" % [t[0], key])
		for rock: Rect2 in _camp.get_node("Scenery").rim_rocks:
			if rock.intersects(trap):
				_fail("trap %s inside a rim rock at %s" % [t[0], rock.get_center()])
	for plant: Rect2 in _camp.get_node("Dressing").plant_boxes:
		for key in keys:
			if boxes[key].intersects(plant):
				_fail("plant at %s inside %s" % [plant.get_center(), key])
		for rock: Rect2 in _camp.get_node("Scenery").rim_rocks:
			if rock.intersects(plant):
				_fail("plant at %s inside a rim rock" % plant.get_center())
	for station: Node3D in _camp.get_node("Stations").get_children():
		if station.has_node("Decor"):
			_check_furniture(str(station.name), station.get_node("Decor").get_children())
	_check_tent_plans()
	_check_spawn()
	print("camp clearance: %d failures" % _failures)
	quit(1 if _failures > 0 else 0)
	return true


func _footprint(building: Node3D) -> Rect2:
	var box := Rect2()
	var first := true
	for mesh: MeshInstance3D in building.find_children("*", "MeshInstance3D", true, false):
		if ShopDisplay in _scripts(mesh):
			continue
		var world := mesh.global_transform * mesh.get_aabb()
		var rect := Rect2(world.position.x, world.position.z, world.size.x, world.size.z)
		box = rect if first else box.merge(rect)
		first = false
	return box


## Rim rocks as boxes, wall rocks as their outlines at the height of a building.
func _rocks() -> Array[PackedVector2Array]:
	var scenery: Node = _camp.get_node("Scenery")
	var outlines: Array[PackedVector2Array] = scenery.wall_rocks.duplicate()
	for rock: Rect2 in scenery.rim_rocks:
		outlines.append(_poly(rock))
	return outlines


func _poly(box: Rect2) -> PackedVector2Array:
	return PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])


func _overlaps(box: Rect2, outline: PackedVector2Array) -> bool:
	return not Geometry2D.intersect_polygons(_poly(box), outline).is_empty()


## No two pieces touch: their turned bounding boxes on the ground (not the looser world-aligned ones).
func _check_furniture(where: String, pieces: Array) -> void:
	var shapes: Array[PackedVector2Array] = []
	for piece: Node3D in pieces:
		shapes.append(_ground_shape(piece))
	for a in shapes.size():
		for b in range(a + 1, shapes.size()):
			if not Geometry2D.intersect_polygons(shapes[a], shapes[b]).is_empty():
				_fail("%s: furniture touches: %s / %s" % [where, pieces[a].name, pieces[b].name])


## A founded clan's tent holds more stands and shelves than the hill's demo tents: lay out every level with
## up to 12 extra pieces as clan_tent.gd does and check that none touch.
## The hunter's spawn in camp: clear of buildings, tents, rocks and plants, and in reach of the totem and chest.
func _check_spawn() -> void:
	var hunter: Node3D = _camp.get_node("Hunter")
	var spot := Vector2(hunter.global_position.x, hunter.global_position.z)
	var boxes: Array[Rect2] = [_footprint(_camp.get_node("Longhouse"))]
	for station: Node3D in _camp.get_node("Stations").get_children():
		if station.name != "StartHunt":
			boxes.append(_footprint(station))
	for tent: Node3D in _camp.get_node("ClanHill").tents:
		boxes.append(_footprint(tent))
	boxes.append_array(_camp.get_node("Dressing").plant_boxes)
	for box in boxes:
		if box.grow(0.4).has_point(spot):
			_fail("hunter spawn at %s inside %s" % [spot, box])
	for rock in _rocks():
		if Geometry2D.is_point_in_polygon(spot, rock):
			_fail("hunter spawn at %s inside a rock" % spot)
	for station_name in ["Totem", "Chest"]:
		var station: Node3D = _camp.get_node("Stations/" + station_name)
		if station.distance_to(hunter.global_position) > 2.5:
			_fail("hunter spawn out of reach of the %s" % station_name)


func _check_tent_plans() -> void:
	for level in ClanTent.INTERIORS.size():
		for extra in [2, 4, 7, 12]:
			var layout := ClanTent.plan(level, extra)
			var pieces: Array = []
			for i in extra + 2:
				var scene: PackedScene = [ClanTent.QUIVER, ClanTent.BASKET][i] if i < 2 else (ClanTent.STAND if i % 2 == 0 else ClanTent.SHELVES[0][0])
				var piece: Node3D = scene.instantiate()
				var spot: Vector3 = layout["spots"][i]
				piece.position = Vector3(spot.x, 0.0, spot.y)
				piece.rotation.y = spot.z
				piece.scale = Vector3.ONE * layout["scale"]
				root.add_child(piece)
				pieces.append(piece)
			_check_furniture("level %d tent with %d extra pieces" % [level, extra], pieces)
			for piece: Node3D in pieces:
				piece.free()


func _ground_shape(node: Node3D) -> PackedVector2Array:
	var points := PackedVector2Array()
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var box := mesh.get_aabb()
		for c in 8:
			var corner := mesh.global_transform * (box.position + box.size * Vector3(c & 1, (c >> 1) & 1, (c >> 2) & 1))
			points.append(Vector2(corner.x, corner.z))
	return Geometry2D.convex_hull(points)


func _inner(box: Rect2) -> Rect2:
	return Rect2(box.position + box.size * 0.2, box.size * 0.6)


## The display trap's real ground footprint, from its meshes placed as shop_display.gd places them.
func _trap_rect(spot: Array) -> Rect2:
	var model: Node3D = load(ShopDisplay.TRAP_MODELS[spot[0]]).instantiate()
	model.rotation.y = spot[3]
	model.scale = Vector3.ONE * float(spot[4])
	model.position = Vector3(spot[1], 0.0, spot[2])
	root.add_child(model)
	var box := Rect2()
	var first := true
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var world := mesh.global_transform * mesh.get_aabb()
		var rect := Rect2(world.position.x, world.position.z, world.size.x, world.size.z)
		box = rect if first else box.merge(rect)
		first = false
	model.free()
	return box


## True when the mesh belongs to a shop display (its goods are not part of the building).
func _scripts(mesh: Node) -> Array:
	var found := []
	var node := mesh.get_parent()
	while node != null:
		found.append(node.get_script())
		node = node.get_parent()
	return found


func _fail(text: String) -> void:
	_failures += 1
	print("FAIL ", text)


func _east(outline: PackedVector2Array) -> Vector2:
	var best := outline[0]
	for p in outline:
		if p.x > best.x:
			best = p
	return best
