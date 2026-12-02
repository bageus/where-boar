extends SceneTree

## Camp placement clearance: bushes, ferns, display traps, rim rocks and other buildings must not stand
## inside a building's footprint (or a display trap inside a rock). Boxes are in the camp's XZ plane.

const CampScene = preload("res://game/presentation/camp/public/camp.tscn")
const Progress = preload("res://game/features/settlement/public/progress.gd")
const ShopDisplay = preload("res://game/presentation/camp/props/shop_display.gd")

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
		for rock: Rect2 in _camp.get_node("Scenery").rim_rocks:
			if _inner(boxes[keys[a]]).intersects(_inner(rock)):
				_fail("%s inside a rim rock at %s" % [keys[a], rock.get_center()])
	var tents: Array[Rect2] = []
	for tent: Node3D in _camp.get_node("ClanHill").tents:
		var box := _footprint(tent)
		tents.append(box)
		for rock: Rect2 in _camp.get_node("Scenery").rim_rocks:
			if box.grow(-box.size.x * 0.1).intersects(rock):
				_fail("clan tent at %s inside a rim rock at %s" % [box.get_center(), rock.get_center()])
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
	for rock: Rect2 in _camp.get_node("Scenery").rim_rocks:
		print("ROCK ", rock.position.x, " ", rock.position.y, " ", rock.size.x, " ", rock.size.y)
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
