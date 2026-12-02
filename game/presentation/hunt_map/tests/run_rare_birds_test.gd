extends SceneTree

## Gathering woods (map scene alone) with every rare bird placed: a kiwi collects a third of each pocket by itself, a falcon sits on a
## perch and flies away when the hunter comes close, a caught rare bird is counted (issues #81-#86).

const MapScene = preload("res://game/presentation/hunt_map/public/gather_map.tscn")
const RareSpawner = preload("res://game/presentation/hunt_map/props/rare_spawner.gd")
const RareBirds = preload("res://game/features/companions/public/rare_birds.gd")

var _frame := 0
var _failures := 0
var _map: Node3D


func _initialize() -> void:
	_map = MapScene.instantiate()
	root.add_child(_map)


func _physics_process(_delta: float) -> bool:
	_frame += 1
	if _frame == 10:
		var ids: Array[String] = []
		ids.assign(RareBirds.BIRDS.keys())
		RareSpawner.place(_map, ids, _map.hunt, _map._on_bird_caught)
		var found := {}
		for bird in _map.get_node("Wild").get_children().filter(func(n: Node) -> bool: return "animal_id" in n):
			found[bird.animal_id] = bird
		_check(found.size() == 10, "all eight rare birds stand beside the plain ones")
		_check(found["falcon"].perched and found["golden_rooster"].speed_mult == 2.0, "the falcon perches, the golden rooster is twice as fast")
		var hunter: Node3D = _map.get_node("Hunter")
		hunter.global_position = found["falcon"].global_position + Vector3(0.0, 0.0, 5.0)
		found["kiwi"].global_position = hunter.global_position + Vector3(0.0, 0.0, 12.0)
		found["golden_kiwi"].try_grab(found["golden_kiwi"].global_position)
		_check(_map.hunt.helpers_caught == {"golden_kiwi": 1}, "a caught rare bird is counted")
		return false
	if _frame == 2400:
		var gathered: Dictionary = _map.hunt.gathered
		var falcon_left := _map.get_node("Wild").get_children().any(func(b: Node) -> bool: return "animal_id" in b and b.animal_id == "falcon" and not b.is_queued_for_deletion())
		_check(not gathered.is_empty() and gathered.values().all(func(n: int) -> bool: return n <= 4), "the kiwi picked up finds, at most a third of a pocket")
		_check(not falcon_left, "the falcon flew away when the hunter came close")
		print("rare birds test: %d failure(s)" % _failures)
		quit(1 if _failures else 0)
	return false


func _check(ok: bool, name: String) -> void:
	if not ok:
		_failures += 1
		push_error("FAIL: " + name)
