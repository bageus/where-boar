extends RefCounted

## Puts the rare birds that rolled for this trip onto a map (issues #81-#86). The map hands over its Wild node,
## the hunter, the terrain and the hunt; caught birds report through on_caught like any wild bird.

const RareBirds = preload("res://game/features/companions/public/rare_birds.gd")
const KiwiGatherer = preload("res://game/presentation/hunt_map/props/kiwi_gatherer.gd")
const WILD := {
	"rooster": preload("res://game/features/companions/public/wild_rooster.tscn"),
	"turkey": preload("res://game/features/companions/public/wild_turkey.tscn"),
	"kiwi": preload("res://game/features/companions/public/wild_kiwi.tscn"),
	"raven": preload("res://game/features/companions/public/wild_raven.tscn"),
	"falcon": preload("res://game/features/companions/public/wild_falcon.tscn"),
}
## Rock props are this tall, metres (the collision box of rock.tscn).
const ROCK_TOP := 1.2
## How close the hunter may come before a falcon is gone, metres (ASSUMPTION).
const FALCON_FLY_RADIUS := 9.0
## Ravens fly off too, never walk (owner, 2026-12-03), metres (ASSUMPTION).
const RAVEN_FLY_RADIUS := 6.0
## Kiwis start this far from the hunter, metres (ASSUMPTION).
const KIWI_DISTANCE := Vector2(8.0, 16.0)


## Rolls and places the birds; undead: the zombie/skeleton mode started (crows only). Returns the ids that appeared.
static func spawn(map: Node3D, stats: Dictionary, undead: bool, hunt: RefCounted, on_caught: Callable, on_refused := Callable()) -> Array[String]:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return place(map, RareBirds.roll(stats, undead, rng), hunt, on_caught, on_refused)


## Puts the given rare birds on the map.
static func place(map: Node3D, ids: Array[String], hunt: RefCounted, on_caught: Callable, on_refused := Callable()) -> Array[String]:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var terrain: Node3D = map.get_node("Terrain")
	var perches := _perches(map, terrain)
	perches.shuffle()
	for id in ids:
		if id in RareBirds.PERCHERS and perches.is_empty():
			continue  # no perch left: these birds never walk on the ground
		var bird: CharacterBody3D = WILD[RareBirds.BIRDS[id]["base"]].instantiate()
		var info: Dictionary = RareBirds.BIRDS[id]
		bird.animal_id = id
		bird.voice = info["base"]
		bird.sound = info.get("sound", "")
		bird.look = {"scale": info["scale"], "tint": info["tint"]}
		if id.begins_with("golden_"):
			bird.look["golden"] = true
		bird.speed_mult = info["speed"]
		bird.hunter = map.get_node("Hunter")
		bird.caught.connect(on_caught)
		bird.room = hunt.bird_room
		if on_refused.is_valid():
			bird.refused.connect(on_refused)
		if id in RareBirds.PERCHERS:
			bird.perched = true
			bird.fly_radius = FALCON_FLY_RADIUS if id.ends_with("falcon") else RAVEN_FLY_RADIUS
			bird.position = perches.pop_back()
		else:
			bird.position = _free_spot(terrain, bird.hunter.global_position, id == "kiwi" or id == "golden_kiwi", rng)
		map.get_node("Wild").add_child(bird)
		if id.ends_with("kiwi"):
			var runner := KiwiGatherer.new()
			runner.animal = bird
			runner.hunt = hunt
			runner.gatherables = terrain.get_node("Gatherables")
			bird.add_child(runner)
	return ids


static func _free_spot(terrain: Node3D, hunter_at: Vector3, near_hunter: bool, rng: RandomNumberGenerator) -> Vector3:
	var at := Vector2(hunter_at.x, hunter_at.z) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(KIWI_DISTANCE.x, KIWI_DISTANCE.y)
	var spot: Variant = null if near_hunter else terrain.free_spot(rng)
	if spot != null:
		at = Vector2(spot.x, spot.z)
	return Vector3(at.x, terrain.height_at(at.x, at.y) + 0.3, at.y)


## Stump tops and rock tops of the map (never two birds on one perch).
static func _perches(map: Node3D, terrain: Node3D) -> Array[Vector3]:
	var out: Array[Vector3] = terrain.perches.duplicate()
	for prop in map.get_node("Props").get_children():
		if prop.scene_file_path.ends_with("rock.tscn"):
			out.append((prop as Node3D).global_position + Vector3.UP * ROCK_TOP)
	return out
