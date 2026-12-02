extends RefCounted

## Trophies a hunt may bring home (issue #19): kept for good, shown in the clan tent and on the results,
## used as decoration later. Chances are per finished hunt; the issue gives 0.5% for the first four,
## the rest are ASSUMPTION (rarer).

const TROPHIES := {
	"camo_helmet": {"name": "Camouflage helmet", "chance": 0.005},
	"camo_cloak": {"name": "Camouflage cloak", "chance": 0.005},
	"rabbit_foot": {"name": "Rabbit's foot (for the spear)", "chance": 0.005},
	"cinnabon_hat": {"name": "Cinnabon hat", "chance": 0.005},
	"shaggy_cloak": {"name": "Shaggy cloak", "chance": 0.003},
	"golden_cloak": {"name": "Golden cloak", "chance": 0.001},
	"lucky_coin": {"name": "Golden lucky coin (necklace)", "chance": 0.001},
	"skeleton_boar": {"name": "Skeleton boar figure", "chance": 0.002},
	"zombie_boar": {"name": "Zombie boar figure", "chance": 0.002},
}
## How much room a trophy takes on a shelf row (ASSUMPTION): small ones go 3 to a shelf, medium 2, large 1.
## Unlisted ids are small. A caged rare bird is always medium; RARE_BIRDS lists the rare bird ids (issues #81-#86).
const SIZES := {"camo_cloak": "large", "shaggy_cloak": "large", "golden_cloak": "large", "skeleton_boar": "medium", "zombie_boar": "medium"}
const PER_ROW := {"small": 3, "medium": 2, "large": 1}
const RARE_BIRDS: Array[String] = ["golden_rooster", "golden_turkey", "kiwi", "golden_kiwi", "crow", "golden_crow", "falcon", "golden_falcon"]


## Trophy ids won on one hunt; a hunt with no boar killed or caught brings none.
static func roll(earned_any: bool, rng: RandomNumberGenerator) -> Array[String]:
	var won: Array[String] = []
	if not earned_any:
		return won
	for trophy_id in TROPHIES:
		if rng.randf() < TROPHIES[trophy_id]["chance"]:
			won.append(trophy_id)
	return won


static func names(trophy_ids: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for trophy_id in trophy_ids:
		out.append(TROPHIES.get(trophy_id, {}).get("name", trophy_id))
	return out


static func size_of(trophy_id: String) -> String:
	return SIZES.get(trophy_id, "small")
