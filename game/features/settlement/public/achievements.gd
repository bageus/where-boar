extends RefCounted

## Lifetime achievements (issue #137): a counter per deed, a goal, and the reward it unlocks.
## Rewards: "extra_net" and "extra_bag" open one more purchase (see Progress.extra_cap); every "golden_*" reward is only
## recorded for now (ASSUMPTION: no golden item models or effects exist yet, owner to decide what they do).

const DEFS := {
	"water_glutton": {"name": "Water glutton", "stat": "water", "goal": 500, "reward": "extra_bag"},
	"water_master": {"name": "Master water glutton", "stat": "water", "goal": 2000, "reward": "golden_bag"},
	"quiet_hunter": {"name": "Quiet hunter", "stat": "net", "goal": 250, "reward": "extra_net"},
	"master_hunter": {"name": "Master hunter", "stat": "net", "goal": 1000, "reward": "golden_net"},
	"sniper": {"name": "Sniper", "stat": "kill_bow", "goal": 1000, "reward": "golden_bow"},
	"crusher": {"name": "Crusher", "stat": "kill_club", "goal": 1000, "reward": "golden_club"},
	"butcher": {"name": "Butcher", "stat": "kill_knife", "goal": 1000, "reward": "golden_knife"},
	"spearman": {"name": "Spearman", "stat": "kill_spear", "goal": 1000, "reward": "golden_spear"},
	"horned": {"name": "Horned", "stat": "kill_sling", "goal": 1000, "reward": "golden_sling"},
	"trap_master": {"name": "Trap master", "stat": "trap", "goal": 1000, "reward": "golden_trap"},
	"haymaker": {"name": "Haymaker", "stat": "grass", "goal": 2000, "reward": "golden_hay"},
	"stick_man": {"name": "Stick man", "stat": "stick", "goal": 2000, "reward": "golden_stick"},
	"stonemason": {"name": "Stonemason", "stat": "stone", "goal": 2000, "reward": "golden_stone"},
	"plucker": {"name": "Plucker", "stat": "feather", "goal": 1000, "reward": "golden_feather"},
	"froggy": {"name": "Froggy", "stat": "frog", "goal": 1000, "reward": "golden_frog"},
	"mushroomer": {"name": "Mushroomer", "stat": "mushroom", "goal": 1000, "reward": "golden_mushroom"},
	"ornithologist": {"name": "Larva keeper", "stat": "larva", "goal": 1000, "reward": "golden_larva"},
	"herbarium": {"name": "Herbarium", "stat": "daisy", "goal": 1000, "reward": "golden_flower"},
	"compote": {"name": "Compote", "stat": "berry", "goal": 1000, "reward": "golden_berry"},
	"collector": {"name": "Collector", "stat": "loot", "goal": 10000, "reward": "golden_backpack"},
	"believer": {"name": "Believer", "stat": "ritual", "goal": 1000, "reward": "golden_mask"},
	"glutton": {"name": "Glutton", "stat": "food", "goal": 1000, "reward": "golden_bowl"},
}
## Forest finds that count as their own stat (the stat is the material id).
const FINDS: Array[String] = ["grass", "stick", "stone", "feather", "frog", "mushroom", "larva", "daisy", "berry"]
const MEALS: Array[String] = ["item_stew", "item_roast", "item_feast"]


## Adds one finished hunt to the stats; weapon kills and trap catches come from the hunt.
static func count_hunt(stats: Dictionary, hunt: Hunt) -> void:
	_add(stats, "water", hunt.used_items.get("item_water", 0))
	for meal in MEALS:
		_add(stats, "food", hunt.used_items.get(meal, 0))
	for weapon in hunt.kills_by:
		_add(stats, "kill_" + weapon, hunt.kills_by[weapon])
	_add(stats, "trap", hunt.trap_catches)
	_add(stats, "net", maxi(0, hunt.count_all(BoarOutcome.Kind.CAPTURED) - hunt.trap_catches))
	for find in FINDS:
		_add(stats, find, hunt.gathered.get(find, 0))
	for amount in hunt.loot_counts().values():
		_add(stats, "loot", amount)


## Ids of achievements whose goal the stats reach and that are not in done yet.
static func newly_done(stats: Dictionary, done: Array) -> Array[String]:
	var out: Array[String] = []
	for id in DEFS:
		if not done.has(id) and stats.get(DEFS[id]["stat"], 0) >= DEFS[id]["goal"]:
			out.append(id)
	return out


static func names(ids: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for id in ids:
		out.append(DEFS[id]["name"])
	return out


## Extra units of item_id the shop may sell beyond its max, from earned rewards.
static func extra_cap(done: Array, item_id: String) -> int:
	var reward: String = {"item_net": "extra_net", "item_water_bag": "extra_bag"}.get(item_id, "")
	return 1 if reward != "" and done.any(func(id: String) -> bool: return DEFS[id]["reward"] == reward) else 0


static func _add(stats: Dictionary, key: String, amount: int) -> void:
	if amount > 0:
		stats[key] = stats.get(key, 0) + amount
