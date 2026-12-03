extends SceneTree

## Walks a hunter-sized capsule (r 0.4, h 1.8, as hunter.tscn) from the hill's square straight at every clan tent's
## door and checks it ends inside on the floor: the epic and legendary tents have raised decks with steps.

const ClanHill = preload("res://game/presentation/camp/props/clan_hill.gd")
const ClanTent = preload("res://game/presentation/camp/props/clan_tent.gd")
const SPEED := 4.0

var _hill: Node3D
var _failures := 0


func _initialize() -> void:
	_hill = Node3D.new()
	_hill.set_script(ClanHill)
	root.add_child(_hill)
	_run.call_deferred()


func _run() -> void:
	await physics_frame
	for i in _hill.tents.size():
		await _walk(i)
	print("clan tent walk: %d failures" % _failures)
	quit(1 if _failures > 0 else 0)


func _walk(i: int) -> void:
	var tent: Node3D = _hill.tents[i]
	var door := tent.global_basis.z.normalized()  # the door looks along the model's +z
	var walker := CharacterBody3D.new()
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	collision.shape = capsule
	collision.position.y = 0.9
	walker.add_child(collision)
	root.add_child(walker)
	var start := tent.global_position + door * 8.0 * tent.scale.x
	walker.global_position = start + Vector3(0.0, 0.2, 0.0)
	for frame in 240:
		walker.velocity = Vector3(-door.x * SPEED, walker.velocity.y - 9.8 / 60.0, -door.z * SPEED)
		walker.move_and_slide()
		if Vector2(walker.global_position.x - tent.global_position.x, walker.global_position.z - tent.global_position.z).length() < 1.0:
			break
		await physics_frame
	var reached := Vector2(walker.global_position.x - tent.global_position.x, walker.global_position.z - tent.global_position.z).length()
	var level: int = [0, 2, 3, 4, 5][i]
	var floor_y: float = tent.global_position.y + ClanTent.INTERIORS[level]["floor"] * tent.scale.x
	if reached > 2.0 or walker.global_position.y < floor_y - 0.15:
		_fail("tent %d (level %d): stopped %.1f m from the middle at height %.2f (floor %.2f)" % [i, level, reached, walker.global_position.y, floor_y])
	walker.queue_free()


func _fail(text: String) -> void:
	_failures += 1
	print("FAIL ", text)
