extends Node

## A kiwi's loot run (issue #82): while the hunter hunts or gathers, the kiwi runs about and picks the finds up
## itself, one unit of each material per pass in random order, a third of each pocket size in all (RareBirds).
## Finds go straight into the hunt's pockets. Frightened by the hunter, the bird runs away as any bird would.

const RareBirds = preload("res://game/features/companions/public/rare_birds.gd")
## Close enough to a find to pick it up, metres.
const PICK_REACH := 0.9

var animal: CharacterBody3D
var hunt: RefCounted
var gatherables: Node3D
var _goals := {}
var _pass: Array[String] = []
var _material := ""
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_goals = RareBirds.kiwi_goals(Hunt.POCKET)


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(animal):
		queue_free()
		return
	if _material == "" and not _next():
		animal.seek = null
		set_physics_process(false)  # nothing left to collect
		return
	var spots: Array[Vector3] = gatherables.spots(_material)
	if spots.is_empty():  # the hunter took the last one
		_goals.erase(_material)
		_material = ""
		return
	var at: Vector3 = spots[0]
	for spot in spots:
		if spot.distance_squared_to(animal.global_position) < at.distance_squared_to(animal.global_position):
			at = spot
	animal.seek = at
	if Vector2(at.x - animal.global_position.x, at.z - animal.global_position.z).length() < PICK_REACH \
			and gatherables.take(_material, at, PICK_REACH):
		hunt.gather_by_kiwi(_material)
		_goals[_material] -= 1
		_material = ""


## Picks the next material of the pass (a new pass when it is used up); false when no goal is left.
func _next() -> bool:
	if _pass.is_empty():
		_pass = RareBirds.kiwi_pass(_goals, _rng)
	if _pass.is_empty():
		return false
	_material = _pass.pop_front()
	return true
