extends RefCounted

## One-line descriptions of loot for the tutorial mode's list at the right (issue #144).

const BAG := "stays in your bag until you sell it or hand it in for a quest"
const TIPS := {
	"grass": "a bundle of grass", "stick": "dry sticks", "feather": "a bird's feather", "berry": "edible berries",
	"poison_berry": "poisonous, handle with care", "daisy": "a field flower", "mushroom": "forest mushrooms",
	"frog": "a swamp frog", "larva": "a fat larva", "stone": "a stone, for the sling",
	"rooster": "a caught rooster", "turkey": "a caught turkey", "kiwi": "a rare kiwi", "crow": "a rare crow", "falcon": "a rare falcon",
	"item_metal_tusk": "forge metal", "item_metal_plate": "forge metal", "item_component": "a forge part",
}


## "Name: description; it stays in the bag ..." for the loot id.
static func of(id: String, name_: String) -> String:
	return "%s: %s; %s" % [name_, TIPS.get(id, "loot"), BAG]
