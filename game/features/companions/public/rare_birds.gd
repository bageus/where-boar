extends RefCounted

## Rare birds (issues #81-#86): pure rules. Caught ones are trophies in the cages/on shelves (never helpers);
## `stats` is Progress.bird_stats: id -> birds of that id caught over all time, plus "turkey_hunts" (hunts that
## sent the turkey scouting). Kiwi, raven (crow) and falcon have their own rigged models (issue #108); the golden ones are the same models tinted gold.

const GOLDEN_AFTER := 100
## id -> name, base model ("rooster" or "turkey"), model scale, tint (golden ones only), speed (x the plain bird). Prices and shelf ids live in ShopCatalog/Trophies (settlement).
const BIRDS := {
	"golden_rooster": {"name": "Golden rooster", "base": "rooster", "scale": 1.0, "tint": Color(1.0, 0.8, 0.2), "speed": 2.0},
	"golden_turkey": {"name": "Golden turkey", "base": "turkey", "scale": 1.0, "tint": Color(1.0, 0.8, 0.2), "speed": 2.0},
	"kiwi": {"name": "Kiwi", "base": "kiwi", "sound": "kiwi", "scale": 0.55, "tint": Color(0.55, 0.4, 0.25), "speed": 1.5},
	"golden_kiwi": {"name": "Golden kiwi", "base": "kiwi", "sound": "kiwi", "scale": 0.55, "tint": Color(1.0, 0.8, 0.2), "speed": 1.5},
	"crow": {"name": "Crow", "base": "raven", "sound": "crow", "scale": 0.6, "tint": Color(0.12, 0.12, 0.15), "speed": 1.0},
	"golden_crow": {"name": "Golden crow", "base": "raven", "sound": "crow", "scale": 0.6, "tint": Color(1.0, 0.8, 0.2), "speed": 1.0},
	"falcon": {"name": "Falcon", "base": "falcon", "sound": "falcon", "scale": 0.5, "tint": Color(0.5, 0.38, 0.28), "speed": 1.0},
	"golden_falcon": {"name": "Golden falcon", "base": "falcon", "sound": "falcon", "scale": 0.5, "tint": Color(1.0, 0.8, 0.2), "speed": 1.0},
}
## Chance per trip once the condition holds (golden birds 10%, owner).
const CHANCE := {"golden_rooster": 0.1, "golden_turkey": 0.1, "kiwi": 0.03, "golden_kiwi": 0.1, "crow": 0.02,
	"golden_crow": 0.1, "falcon": 0.02, "golden_falcon": 0.1}
## Golden bird -> the plain bird 100 of which must have been caught.
const GOLDEN_OF := {"golden_rooster": "rooster", "golden_turkey": "turkey", "golden_kiwi": "kiwi", "golden_crow": "crow", "golden_falcon": "falcon"}
const PERCHERS := ["crow", "golden_crow", "falcon", "golden_falcon"]
## Birds only the undead mode brings.
const UNDEAD := ["crow", "golden_crow"]
## The kiwi collects a third of each pocket size (rounded down) over the trip.
const KIWI_SHARE := 3


static func is_rare(id: String) -> bool:
	return BIRDS.has(id)


static func name_of(id: String) -> String:
	return BIRDS.get(id, {}).get("name", id)


## Rare ids that may appear this trip. undead: the zombie/skeleton mode was triggered (crows); plain trips never roll crows.
static func eligible(stats: Dictionary, undead: bool) -> Array[String]:
	var out: Array[String] = []
	for id: String in BIRDS:
		if (id in UNDEAD) != undead:
			continue
		if GOLDEN_OF.has(id):
			if stats.get(GOLDEN_OF[id], 0) < GOLDEN_AFTER or stats.get(id, 0) > 0:
				continue
		elif id == "falcon" and stats.get("turkey_hunts", 0) < GOLDEN_AFTER:
			continue
		out.append(id)
	return out


## Rare ids that show up this trip.
static func roll(stats: Dictionary, undead: bool, rng: RandomNumberGenerator) -> Array[String]:
	var out: Array[String] = []
	for id in eligible(stats, undead):
		if rng.randf() < CHANCE[id]:
			out.append(id)
	if "falcon" in out and "crow" in out:  # a falcon never shares perches with a crow
		out.erase("falcon")
	return out


## How much of each material the kiwi may collect: a third of the pocket size, rounded down (4 -> 1, 12 -> 4).
@warning_ignore("integer_division")
static func kiwi_goals(pockets: Dictionary) -> Dictionary:
	var goals := {}
	for material: String in pockets:
		if pockets[material] / KIWI_SHARE > 0:
			goals[material] = pockets[material] / KIWI_SHARE
	return goals


## One pass over what is left: each material with a goal once, in random order.
static func kiwi_pass(goals: Dictionary, rng: RandomNumberGenerator) -> Array[String]:
	var pass_: Array[String] = []
	for material: String in goals:
		if goals[material] > 0:
			pass_.insert(rng.randi() % (pass_.size() + 1), material)
	return pass_
