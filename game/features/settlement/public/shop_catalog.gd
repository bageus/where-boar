extends RefCounted

## What camp shops sell and for how many tusks (section 13; ASSUMPTION prices, D013).
## unique items (weapons) are bought once; others stack, up to max when given; pack is how many one
## purchase adds (default 1).
## requires_caught names a boar type that must be in the pens; requires_item an item that must be owned.

## shortcut: everything in camp is free and unlocked while the owner tests the slice (2026-10-27);
## set to false (or delete) before balancing prices.
static var free_for_testing := false

const ITEMS := {
	"item_club": {"name": "Club", "shop": "weapon_shop", "price": 75, "unique": true, "slot": "main"},
	"item_sling": {"name": "Sling", "shop": "weapon_shop", "price": 110, "unique": true, "slot": "weapon"},
	"item_bow": {"name": "Bow", "shop": "weapon_shop", "price": 190, "unique": true, "slot": "weapon"},
	# Ammo is stock that is lost when left on the map (owner, 2026-10-27); prices ASSUMPTION (D013).
	"item_spear": {"name": "Spear", "shop": "weapon_shop", "price": 25, "unique": false, "max": 3, "slot": "weapon", "group": "spear"},
	"item_spear_bone": {"name": "Bone spear", "shop": "weapon_shop", "price": 14, "unique": false, "max": 3, "slot": "weapon", "group": "spear"},
	# Made for the spear thrower (issue #11): on sale once the forge has made it.
	"item_spear_iron": {"name": "Thrower spear", "shop": "weapon_shop", "price": 40, "unique": false, "max": 3, "slot": "weapon", "group": "spear",
		"requires_item": "item_spear_thrower"},
	"item_spear_wood": {"name": "Wooden spear", "shop": "weapon_shop", "price": 6, "unique": false, "max": 3, "slot": "weapon", "group": "spear"},
	"item_net": {"name": "Net", "shop": "hunting_hut", "price": 3, "unique": false, "max": 5, "slot": "weapon", "tab": "Traps"},
	"item_arrow": {"name": "Arrows (x6)", "shop": "weapon_shop", "price": 6, "unique": false, "max": 24, "pack": 6},
	"item_stone": {"name": "Sling stones (x5)", "shop": "weapon_shop", "price": 2, "unique": false, "max": 20, "pack": 5},
	"item_acorns": {"name": "Acorns (bait)", "shop": "hunting_hut", "price": 4, "unique": false, "icon": "res://assets/icon/bait/acorns.png", "slot": "bait", "pull": 12, "lasts": 20, "tab": "Baits"},
	"item_red_berries": {"name": "Red berries (bait)", "shop": "hunting_hut", "price": 5, "unique": false, "icon": "res://assets/icon/bait/red_berries.png", "slot": "bait", "pull": 14, "lasts": 22, "tab": "Baits"},
	"item_blueberries": {"name": "Blueberries (bait)", "shop": "hunting_hut", "price": 5, "unique": false, "icon": "res://assets/icon/bait/blueberries.png", "slot": "bait", "pull": 14, "lasts": 22, "tab": "Baits"},
	"item_apple": {"name": "Apple (bait)", "shop": "hunting_hut", "price": 7, "unique": false, "icon": "res://assets/icon/bait/apple.png", "slot": "bait", "pull": 18, "lasts": 35, "tab": "Baits"},
	"item_pear": {"name": "Pear (bait)", "shop": "hunting_hut", "price": 7, "unique": false, "icon": "res://assets/icon/bait/pear.png", "slot": "bait", "pull": 18, "lasts": 35, "tab": "Baits"},
	"item_bananas": {"name": "Bananas (bait)", "shop": "hunting_hut", "price": 9, "unique": false, "icon": "res://assets/icon/bait/bananas.png", "slot": "bait", "pull": 20, "lasts": 35, "tab": "Baits"},
	"item_mandarin": {"name": "Mandarin (bait)", "shop": "hunting_hut", "price": 9, "unique": false, "icon": "res://assets/icon/bait/mandarin.png", "slot": "bait", "pull": 20, "lasts": 30, "tab": "Baits"},
	"item_mango": {"name": "Mango (bait)", "shop": "hunting_hut", "price": 11, "unique": false, "icon": "res://assets/icon/bait/mango.png", "slot": "bait", "pull": 22, "lasts": 35, "tab": "Baits"},
	"item_mixed_berries": {"name": "Mixed berries (bait)", "shop": "hunting_hut", "price": 13, "unique": false, "icon": "res://assets/icon/bait/mixed_berries.png", "slot": "bait", "pull": 24, "lasts": 40, "tab": "Baits"},
	"item_pit": {"name": "Leaf pit (trap)", "shop": "hunting_hut", "price": 30, "unique": false, "slot": "trap", "tab": "Traps"},
	"item_snare": {"name": "Snare (trap)", "shop": "hunting_hut", "price": 12, "unique": false, "slot": "trap", "tab": "Traps"},
	"item_tripwire": {"name": "Tripwire (trap)", "shop": "hunting_hut", "price": 16, "unique": false, "slot": "trap", "tab": "Traps"},
	"item_cage": {"name": "Stake cage (trap)", "shop": "hunting_hut", "price": 42, "unique": false, "slot": "trap", "tab": "Traps"},
	"item_fence": {"name": "Fence (trap)", "shop": "hunting_hut", "price": 24, "unique": false, "slot": "trap", "tab": "Traps"},
	# Upgrades (#141, ASSUMPTION effects as the issue lists them): each purchase is one level, up to max.
	"item_up_backpack": {"name": "Backpack (+1 of each forest find carried)", "shop": "hunting_hut", "price": 50, "unique": false, "max": 8, "tab": "Other"},
	"item_up_quiver": {"name": "Big quiver (+1 arrow carried)", "shop": "hunting_hut", "price": 80, "unique": false, "max": 8, "tab": "Other"},
	"item_up_pouch": {"name": "Big pouch (+1 sling stone carried)", "shop": "hunting_hut", "price": 60, "unique": false, "max": 8, "tab": "Other"},
	"item_up_spear_rack": {"name": "Spear lashing (+1 spear carried)", "shop": "hunting_hut", "price": 120, "unique": false, "max": 3, "tab": "Other"},
	"item_up_bait_pouch": {"name": "Bait pouch (+1 bait carried)", "shop": "hunting_hut", "price": 70, "unique": false, "max": 6, "tab": "Other"},
	"item_water_bag": {"name": "Water bag", "shop": "hunting_hut", "price": 18, "unique": true, "tab": "Other"},
	"item_water": {"name": "Water (3 sips, needs the bag)", "shop": "well", "price": 0, "unique": false, "max": 3, "pack": 3},
	"item_stew": {"name": "Herb stew (+20 stamina, +10 health)", "shop": "campfire", "price": 5, "unique": false},
	"item_roast": {"name": "Roast (+35 stamina, +20 health)", "shop": "campfire", "price": 10, "unique": false},
	"item_feast": {"name": "Feast (+50 stamina, +30 health)", "shop": "campfire", "price": 16, "unique": false},
	"item_porter": {"name": "Porter (carries +2 nets, +6 arrows)", "shop": "tavern", "price": 65, "unique": true},
	# Only one of the crew goes on a hunt (issue #12): hiring one sends the other home.
	"item_trap_setter": {"name": "Trap setter (sets 2 traps at escape zones)", "shop": "tavern", "price": 85, "unique": true, "crew": true},
	"item_warrior": {"name": "Warrior (attacks boars with you)", "shop": "tavern", "price": 120, "unique": true, "crew": true},
	"item_healer": {"name": "Healer (heals you when you walk up to him)", "shop": "tavern", "price": 100, "unique": true, "crew": true},
	# Hired crewmen all stay; this picks the one that goes on the next hunt (#121). Free, needs the hire.
	"item_take_trap_setter": {"name": "Take the trap setter on the hunt", "shop": "tavern", "price": 0, "unique": true, "pick": "item_trap_setter"},
	"item_take_warrior": {"name": "Take the warrior on the hunt", "shop": "tavern", "price": 0, "unique": true, "pick": "item_warrior"},
	"item_take_healer": {"name": "Take the healer on the hunt", "shop": "tavern", "price": 0, "unique": true, "pick": "item_healer"},
	# Birds can be bought without catching one (#119); price ASSUMPTION (D013): twice what the cages pay.
	"item_buy_rooster": {"name": "Buy a rooster", "shop": "cages", "price": 45, "unique": false, "bird": "rooster"},
	"item_buy_turkey": {"name": "Buy a turkey", "shop": "cages", "price": 85, "unique": false, "bird": "turkey"},
	# Pick which helper animal goes on the next hunt (owner, 2026-10-27); free, needs one in the pen.
	"item_take_rooster": {"name": "Take the rooster on the hunt", "shop": "cages", "price": 0, "unique": true, "companion": "rooster"},
	"item_take_turkey": {"name": "Take the turkey on the hunt", "shop": "cages", "price": 0, "unique": true, "companion": "turkey"},
	"item_saddle_runner_grey": {"name": "Saddle a Runner (fast)", "shop": "pens", "price": 1000, "unique": true, "requires_caught": "runner_grey", "requires_hunts": 45},
	"item_saddle_aggressive_red": {"name": "Saddle an Angry boar (rams)", "shop": "pens", "price": 1000, "unique": true, "requires_caught": "aggressive_red", "requires_hunts": 45},
	"item_saddle_armored_black": {"name": "Saddle an Armored boar (steady)", "shop": "pens", "price": 1000, "unique": true, "requires_caught": "armored_black", "requires_hunts": 45},
	# Which saddled boar is ridden on the next hunt (issue #16); free, needs its saddle.
	"item_ride_runner_grey": {"name": "Ride the Runner", "shop": "pens", "price": 0, "unique": true, "mount": "runner_grey"},
	"item_ride_aggressive_red": {"name": "Ride the Angry boar", "shop": "pens", "price": 0, "unique": true, "mount": "aggressive_red"},
	"item_ride_armored_black": {"name": "Ride the Armored boar", "shop": "pens", "price": 0, "unique": true, "mount": "armored_black"},
	# Private hunts from the signpost need it, for every player (issue #24); bought on its private tab.
	"item_team_pass": {"name": "Team pass", "shop": "signpost", "price": 1200, "unique": true},
	# A hut of one's own (issue #22); its clan tent upgrade lets the owner found a clan (issue #27).
	"item_hut": {"name": "Buy this hut", "shop": "hut", "price": 5500, "unique": true},
	"item_clan_tent": {"name": "Upgrade the hut: clan tent", "shop": "hut", "price": 9000, "unique": true, "requires_item": "item_hut"},
	# The shaman enchants every weapon for an hour; only enchanted weapons hurt skeletons and zombies (issue #55). Price ASSUMPTION.
	"item_enchant": {"name": "Enchant weapons (1 hour, hurts the dead)", "shop": "shaman_hut", "price": 100, "unique": false, "enchant": 3600, "hidden": true},  # hidden for now (#140)
	# The forge is built from everyone's gifts (issue #11): each purchase gives its price to the build.
	"item_forge_100": {"name": "Give to the forge", "shop": "forge", "price": 100, "unique": false, "donate": 100},
	"item_forge_500": {"name": "Give to the forge", "shop": "forge", "price": 500, "unique": false, "donate": 500},
	"item_forge_2000": {"name": "Give to the forge", "shop": "forge", "price": 2000, "unique": false, "donate": 2000},
	"item_forge_5000": {"name": "Give to the forge", "shop": "forge", "price": 5000, "unique": false, "donate": 5000},
	# Forge recipes (issue #11): open once the forge is built; parts are terminator metal (issue 8).
	# Costs ASSUMPTION (D013): a terminator drops 2 metal tusks, 2 plates and 1 component.
	"item_armor": {"slot": "armor", "name": "Armor (takes 200 damage)", "shop": "forge", "tab": "Armor", "price": 600, "unique": true,
		"parts": {"item_metal_plate": 12, "item_component": 4, "item_metal_tusk": 6}},
	"item_armor_shock": {"slot": "armor", "name": "Shock armor (takes 300 damage, no knockback)", "shop": "forge", "tab": "Armor", "price": 1500,
		"unique": true, "parts": {"item_metal_plate": 24, "item_component": 10, "item_metal_tusk": 14}},
	"item_stun_sling": {"slot": "weapon", "name": "Stun sling (a spark stuns for 5 s)", "shop": "forge", "tab": "Weapons", "price": 4000, "unique": true,
		"parts": {"item_metal_plate": 10, "item_component": 20, "item_metal_tusk": 10}},
	"item_spear_thrower": {"slot": "weapon", "name": "Spear thrower (shoots spears)", "shop": "forge", "tab": "Weapons", "price": 6000, "unique": true,
		"parts": {"item_metal_plate": 30, "item_component": 20, "item_metal_tusk": 30}},
	"item_booster": {"slot": "tool", "name": "Booster (speed builds up while running)", "shop": "forge", "tab": "Upgrades", "price": 1000, "unique": true,
		"parts": {"item_metal_plate": 8, "item_component": 8, "item_metal_tusk": 6}},
	"item_jump": {"slot": "tool", "name": "Jumper (long jumps)", "shop": "forge", "tab": "Upgrades", "price": 1000, "unique": true,
		"parts": {"item_metal_plate": 8, "item_component": 8, "item_metal_tusk": 6}},
	"item_war_cry": {"slot": "tool", "name": "War cry (boars stand stunned 10 s, terminators up to 3 s)", "shop": "forge", "tab": "Upgrades",
		"price": 5000, "unique": true, "parts": {"item_metal_plate": 10, "item_component": 25, "item_metal_tusk": 20}},
	"item_ram_shield": {"slot": "tool", "name": "Ram shield (run into boars to knock them back)", "shop": "forge", "tab": "Upgrades", "price": 5000,
		"unique": true, "parts": {"item_metal_plate": 30, "item_component": 10, "item_metal_tusk": 20}},
}

## Beauty hut colours (issue #18): white and black free, the rest bought in packs of PAINT_PACK coats.
## Prices ASSUMPTION (D013).
const PAINTS := {
	"white": {"name": "White", "color": "#f1ede2", "price": 0}, "black": {"name": "Black", "color": "#2a2622", "price": 0},
	"red": {"name": "Clay red", "color": "#b8442f", "price": 25}, "ochre": {"name": "Ochre", "color": "#d39a2c", "price": 25},
	"green": {"name": "Moss green", "color": "#5f8a3a", "price": 40}, "blue": {"name": "Berry blue", "color": "#3f5fa8", "price": 55},
	"purple": {"name": "Plum", "color": "#7a3f8f", "price": 70},
	"lime": {"name": "Lime", "color": "#a8c93a", "price": 60}, "berry": {"name": "Berry", "color": "#a8325a", "price": 80},
	"flower": {"name": "Flower pink", "color": "#e87fb0", "price": 100},
}
const PAINT_PACK := 5
## What can be painted: the hut and the ridden boar (hunter and gear come later, P3-117).
const PAINT_TARGETS: Array[String] = ["hut", "mount"]

## Forge recipe tabs, in order (issue #11).
const FORGE_TABS: Array[String] = ["Armor", "Weapons", "Upgrades"]
const PART_NAMES := {"item_metal_tusk": "metal tusks", "item_metal_plate": "metal plates", "item_component": "components"}

## Tusks the forge needs before it opens (issue #11).
const FORGE_COST := 45000

## Huts (issue #74): six stand in camp, all are for sale until the player owns one, then the rest read Occupied.
const HUT_OFFERS := [0, 1, 2, 3, 4, 5]
## The leaf bait in a bought hut grows back after a day (issue #57); which baits it can bear (ASSUMPTION).
const LEAF_RESPAWN := 86400
const LEAF_BAITS := ["item_acorns", "item_red_berries", "item_blueberries", "item_apple"]

## Gear box (issue #15): how much of each slot the hunter takes on a hunt; a hired helper (porter or tavern
## crewman) doubles baits and traps. "weapon" counts kinds (all spears are one), "bait" and "trap" count
## pieces. The knife is always carried; "main" is the club; "tool" is one forge upgrade. Items with no slot
## always go along.
const SLOTS := {"main": 1, "weapon": 2, "bait": 3, "trap": 1, "armor": 1, "tool": 1}
const HELPER_SLOTS := {"bait": 6, "trap": 2}

## What each camp shop buys (issues #13, #16, #17, #18, #21, #28): id -> units for one tusk, or
## [units, tusks] for dearer goods. Birds come out of the cages, baits out of gear, the rest is forest finds.
const SELL := {
	"weapon_shop": {"stone": [6, 2], "feather": [6, 2]},
	"campfire": {"stick": [6, 2], "mushroom": [5, 3]},
	"beauty_hut": {"berry": [5, 3], "daisy": [5, 3]},
	"shaman_hut": {"poison_berry": [3, 2], "larva": [2, 2], "frog": [3, 3]},
	"pens": {"grass": [6, 2], "mushroom": [5, 3]},
	# ASSUMPTION (D013): a caught bird sells for a few tusks, a bait for half its price.
	"cages": {"rooster": [1, 12], "turkey": [1, 22], "kiwi": [1, 30], "crow": [1, 60], "falcon": [1, 60]},
	"hunting_hut": {"bait": 2, "item_acorns": [2, 5], "item_red_berries": [1, 3], "item_blueberries": [1, 3], "item_apple": [1, 4],
		"item_pear": [1, 4], "item_bananas": [1, 5], "item_mandarin": [1, 5], "item_mango": [1, 6], "item_mixed_berries": [1, 7]},
}
## Ids SELL takes out of the cages (Progress.helpers) rather than the forest finds.
## Rare birds (issues #81-#86): id -> name. Prices: the kiwi sells for 2x a turkey, the crow and falcon for 2x a kiwi (issue),
## golden birds are trophies and are not sold (owner).
const RARE_BIRDS := {"golden_rooster": "Golden roosters", "golden_turkey": "Golden turkeys", "kiwi": "Kiwis", "golden_kiwi": "Golden kiwis",
	"crow": "Crows", "golden_crow": "Golden crows", "falcon": "Falcons", "golden_falcon": "Golden falcons"}
const BIRD_IDS := ["rooster", "turkey", "golden_rooster", "golden_turkey", "kiwi", "golden_kiwi", "crow", "golden_crow", "falcon", "golden_falcon"]
const MATERIAL_NAMES := {
	"stone": "Stones", "feather": "Feathers", "stick": "Sticks", "mushroom": "Mushrooms", "berry": "Berries",
	"daisy": "Daisies", "poison_berry": "Poisonous berries", "larva": "Larvae", "frog": "Frogs", "grass": "Grass",
	"rooster": "Roosters", "turkey": "Turkeys", "bait": "Baits",
}


## What a new game starts with in stock: one spear, three nets, five sling stones (owner, 2026-10-27).
const STARTER_KIT := {"item_spear": 1, "item_net": 1, "item_stone": 5, "item_water_bag": 1, "item_stew": 1}


## What item_id costs right now.
static func price(item_id: String) -> int:
	return 0 if free_for_testing else ITEMS[item_id]["price"]


## What a pack of a paint costs right now (free while testing, like the shops).
static func price_of_paint(color_id: String) -> int:
	return 0 if free_for_testing else PAINTS[color_id]["price"]


## Parts item_id takes right now (nothing while testing, like the price).
static func parts(item_id: String) -> Dictionary:
	return {} if free_for_testing else ITEMS[item_id].get("parts", {})


## Item ids sold at shop_id, in catalog order.
static func for_shop(shop_id: String) -> Array[String]:
	var ids: Array[String] = []
	for item_id in ITEMS:
		if ITEMS[item_id]["shop"] == shop_id and not ITEMS[item_id].get("hidden", false):
			ids.append(item_id)
	return ids


## Units sold for how many tusks at shop_id: Vector2i(units, tusks).
static func sell_rate(shop_id: String, id: String) -> Vector2i:
	var rate: Variant = SELL[shop_id][id]
	return Vector2i(rate[0], rate[1]) if rate is Array else Vector2i(rate, 1)


## Shown name of a sellable id: a material, a bird or a catalog item.
static func sell_name(id: String) -> String:
	return ITEMS[id]["name"] if ITEMS.has(id) else RARE_BIRDS.get(id, MATERIAL_NAMES.get(id, id))
