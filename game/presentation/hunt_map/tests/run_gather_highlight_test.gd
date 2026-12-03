extends SceneTree

## A find at the hunter's feet gets the yellow outline (still finds are drawn by an outline copy made in code).

const MapScene = preload("res://game/presentation/hunt_map/public/gather_map.tscn")

var _frame := 0
var _failures := 0
var _map: Node3D


func _initialize() -> void:
	_map = MapScene.instantiate()
	root.add_child(_map)


func _physics_process(_delta: float) -> bool:
	_frame += 1
	if _frame == 10:
		var finds: Node3D = _map._terrain.get_node("Gatherables")
		var key: Array = finds._batches.keys().filter(func(k: Array) -> bool: return not finds._batches[k].is_empty())[0]
		var spot := finds.to_global((finds._batches[key][0][1] as Transform3D).origin)
		_map.get_node("Hunter").global_position = spot
	if _frame == 14:
		var finds: Node3D = _map._terrain.get_node("Gatherables")
		finds.glow(_map.get_node("Hunter").global_position, 1.3)
		var glow: Node3D = finds._glow
		_check(glow != null and glow.visible, "a find at the feet has an outline copy")
		_check(glow.get_child(0).material_overlay != null, "the outline copy carries the outline material")
		print("gather highlight test: %d failure(s)" % _failures)
		quit(1 if _failures else 0)
	return false


func _check(ok: bool, name: String) -> void:
	if not ok:
		_failures += 1
		push_error("FAIL: " + name)
