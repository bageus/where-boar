extends SceneTree

## Issue #109: torches and campfires of the camp stand clear of every building and of each other,
## burn only at night and are out by day.

const CampScene = preload("res://game/presentation/camp/public/camp.tscn")
const Progress = preload("res://game/features/settlement/public/progress.gd")

var _camp: Node3D
var _frame := 0
var _failures := 0


func _initialize() -> void:
	_camp = CampScene.instantiate()
	_camp.progress = Progress.from_dict({})
	root.add_child(_camp)


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame < 4:
		return false
	var lights: Node3D = _camp.get_node("NightLights")
	var dressing: Node3D = _camp.get_node("Dressing")
	var solids: Array[Rect2] = []
	solids.append(dressing.world_footprint(_camp.get_node("Longhouse")))
	for station: Node3D in _camp.get_node("Stations").get_children():
		solids.append(lights._rect(station))
	var hulls: Array[PackedVector2Array] = []  # tents are turned: their outline, not a box round it
	for tent: Node3D in _camp.get_node("ClanHill").tents:
		hulls.append(lights._hull(tent))
	var spots: Array[Vector3] = []
	var fires := 0
	var outside: Array[Vector3] = []
	for node in lights.get_children():
		if node is OmniLight3D:
			continue
		spots.append(node.position)
		if not node.has_meta("inner"):
			outside.append(node.position)
		fires += 1
	print("torches and campfires: %d" % spots.size())
	for spot in spots:
		print("  at (%.1f, %.1f)" % [spot.x, spot.z])
		var patch := Rect2(spot.x - 0.15, spot.z - 0.15, 0.3, 0.3)
		for rect in solids:
			if rect.intersects(patch):
				_fail("light at %s stands inside %s" % [spot, rect])
	for spot in outside:
		for hull in hulls:
			if Geometry2D.is_point_in_polygon(Vector2(spot.x, spot.z), hull):
				_fail("light at %s stands inside a clan tent" % spot)
	for tent: Node3D in _camp.get_node("ClanHill").tents:
		var inner := 0
		for node in lights.get_children():
			if node.has_meta("inner") and Geometry2D.is_point_in_polygon(Vector2(node.position.x, node.position.z), lights._hull(tent)):
				inner += 1
		if inner != 2:
			_fail("clan tent at %s has %d torches inside" % [tent.global_position, inner])
		var near := 0
		var door: Vector3 = lights._front(tent, lights._footprint(tent), 0.0, 1.3)
		for spot in outside:
			if Vector2(spot.x - door.x, spot.z - door.z).length() < 6.0:
				near += 1
		if near < 2:
			_fail("clan tent at %s has %d torches by it" % [tent.global_position, near])
	for a in spots.size():
		for b in range(a + 1, spots.size()):
			if Vector2(spots[a].x - spots[b].x, spots[a].z - spots[b].z).length() < 0.8:
				_fail("lights too close: %s %s" % [spots[a], spots[b]])
	if spots.size() < 25:
		_fail("only %d lights placed" % spots.size())
	DayNight.dark = 0.0
	lights._process(0.0)
	_check_lit(lights, false)
	DayNight.dark = 1.0
	lights._process(0.0)
	_check_lit(lights, true)
	print("night lights test: %d failures" % _failures)
	quit(1 if _failures else 0)
	return true


func _check_lit(lights: Node3D, night: bool) -> void:
	for flame: Node3D in lights.find_children("Flame*", "Node3D", true, false):
		if flame.visible != night:
			_fail("a flame is %s at %s" % ["lit" if flame.visible else "out", "night" if night else "day"])
			return


func _fail(message: String) -> void:
	_failures += 1
	printerr("FAIL: ", message)
