class_name Hunt
extends RefCounted

## Results of one hunt (M007): outcome counts per boar type and when the hunt is over.

const BoarTypes = preload("res://game/features/boar/public/boar_types.gd")
const Invasion = preload("res://game/features/hunt/public/invasion.gd")

## How many of each forest find fit in the pockets on one hunt (issue #26).
const POCKET := {"grass": 12, "stick": 12, "feather": 12, "poison_berry": 6, "daisy": 10, "berry": 10,
	"mushroom": 10, "frog": 6, "larva": 4, "stone": 12, "bait": 5}

## Extra room in every pocket from the backpack upgrade (#141).
var pocket_bonus := 0

## Birds one trip may bring to the cages, plain and golden together (#135); the cages' own birds count too (#134).
const BIRD_CAP := {"rooster": 5, "turkey": 5, "kiwi": 3, "crow": 1, "falcon": 1}

## Forest finds already in the camp stock and birds already in the cages: they use up the room (#134).
var stock: Dictionary = {}
var cages: Dictionary = {}
## Boars on the map when the hunt started.
var total := 0
var returned := false
## True during the loot countdown after the last terminator falls: the hunt stays open until it runs out.
var lingering := false
## A clan hunt: only these count for the clan rating (#116). Clan hunts need co-op, so nothing sets it yet.
var clan := false
## A trip to the gathering woods (no boars): its finds count, but not as a hunt.
var gathering := false
## item_id -> consumables (bait, traps) spent during the hunt.
var used_items: Dictionary = {}
## Boars held in traps right now; not free, counted as caught when the hunt ends (M007).
var held := 0
## animal_id -> wild helper animals (rooster, turkey) caught for the camp pen.
var helpers_caught: Dictionary = {}
## The turkey scouted on this hunt (counts towards the falcon, issue #86).
var scouted := false
## Rare birds that showed up on this trip (a kiwi unlocks its quest, issue #83).
var rare_seen: Array[String] = []
## material id -> forest finds picked up this hunt, carried to camp at the end (issues #21, #26).
var gathered: Dictionary = {}
## material id -> pocket room a kiwi's own finds took, so they never crowd out the hunter's (issue #82).
var kiwi_room: Dictionary = {}
## True when the hunter was downed: 70% of this hunt's loot and tusks are lost, no catch or kill counts for quests, deeds or the clan, trophies stay.
var downed := false
## Terminators of this hunt (issue 8); the default one never comes.
var invasion := Invasion.new()
## type_id -> BoarOutcome.Kind -> count
var _counts: Dictionary = {}
## type_id -> how many of the captured boars were wounded.
var _wounded: Dictionary = {}
var _resolved := 0
## The herd leader's fate this hunt (quests, issue #25).
var leader_killed := false
## Weapon classes used this hunt: "melee", "net", "bow", "ranged" (quests, issue #25).
var weapons_used: Dictionary = {}
## Weapon -> boars it killed (#137: "spear", "club", "knife", "sling", "bow"); the last weapon swung or fired gets the kill.
var kills_by: Dictionary = {}
## Boars that were held in traps when the hunt ended (#137); the rest of the live catches were nets.
var trap_catches := 0


func _init(p_total: int = 0) -> void:
	total = p_total


## Callers pass the public outcome; NONE means the boar was never counted.
## wounded only matters for CAPTURED: such a boar still counts as caught but pays less.
## True when this outcome (a kill, or the leader killed) calls the terminators down.
func record(type_id: String, kind: BoarOutcome.Kind, wounded := false, leader := false) -> bool:
	if kind == BoarOutcome.Kind.NONE:
		return false
	if wounded and kind == BoarOutcome.Kind.CAPTURED:
		_wounded[type_id] = _wounded.get(type_id, 0) + 1
	var per_type: Dictionary = _counts.get(type_id, {})
	per_type[kind] = per_type.get(kind, 0) + 1
	_counts[type_id] = per_type
	_resolved += 1
	leader_killed = leader_killed or (leader and kind == BoarOutcome.Kind.DEAD)
	return invasion.record_boar(kind == BoarOutcome.Kind.DEAD, kind == BoarOutcome.Kind.CAPTURED, leader)


func count(type_id: String, kind: BoarOutcome.Kind) -> int:
	return _counts.get(type_id, {}).get(kind, 0)


## Sum of one outcome over all types.
func count_all(kind: BoarOutcome.Kind) -> int:
	var sum := 0
	for type_id in _counts:
		sum += count(type_id, kind)
	return sum


func type_ids() -> Array:
	return _counts.keys()


## Boars still free on the map.
func remaining() -> int:
	return total - _resolved - held


## Hunt end: every boar still in a trap counts as captured (M007).
func close_traps(held_type_ids: Array) -> void:
	for type_id in held_type_ids:
		held -= 1
		record(type_id, BoarOutcome.Kind.CAPTURED)


## The hunt ends when the hunter returns to camp or no free boars and no terminators are left (section 07).
func is_over() -> bool:
	return returned or (remaining() <= 0 and invasion.left <= 0 and not lingering)


## Pocket size of a find with the backpack's bonus; 0 for an unknown find.
static func pocket_of(material_id: String, bonus: int) -> int:
	return POCKET[material_id] + bonus if POCKET.has(material_id) else 0


## Puts one find in the pockets; false (nothing taken) when that pocket is full or the find unknown.
func gather(material_id: String) -> bool:
	var have: int = gathered.get(material_id, 0)
	if have + stock.get(material_id, 0) >= pocket_of(material_id, pocket_bonus) + kiwi_room.get(material_id, 0):
		return false
	gathered[material_id] = have + 1
	return true


## What the pockets hold of a find: this trip's plus the camp stock.
func carried(material_id: String) -> int:
	return gathered.get(material_id, 0) + stock.get(material_id, 0)


## Everything picked up so far by id: forest finds, terminator metal, birds for the cages (loot list, #136).
func loot_counts() -> Dictionary:
	var all := gathered.duplicate()
	for source: Dictionary in [invasion.loot, helpers_caught]:
		for id: String in source:
			all[id] = all.get(id, 0) + source[id]
	return all


## True while one more bird of this kind fits: this trip's catch plus the cages stay under BIRD_CAP.
func bird_room(animal_id: String) -> bool:
	var base := animal_id.trim_prefix("golden_")
	var caught := 0
	for source: Dictionary in [helpers_caught, cages]:
		for id: String in source:
			if id.trim_prefix("golden_") == base:
				caught += source[id]
	return caught < BIRD_CAP.get(base, 1000)


## A kiwi's find goes straight into the pockets, beside the hunter's own room (issue #82).
func gather_by_kiwi(material_id: String) -> void:
	gathered[material_id] = gathered.get(material_id, 0) + 1
	kiwi_room[material_id] = kiwi_room.get(material_id, 0) + 1


## Rough tusk count shown during the hunt (owner, 2026-10-27): "< 10", "< 20", ... "< 1000", then "1000+".
static func tusk_bracket(tusk_count: int) -> String:
	for limit in [10, 20, 50, 100, 200, 500, 1000]:
		if tusk_count < limit:
			return "< %d" % limit
	return "1000+"


## rewards: type_id -> {"dead": int, "captured": int, "wounded": int}. Missing types pay nothing.
## Defaults to the authored boar types' rewards (section 15).
func tusks(rewards: Dictionary = BoarTypes.rewards()) -> int:
	var raw := _raw_tusks(rewards)
	return raw - _lost(raw) if downed else raw


## Tusks of this hunt lost to being downed.
func tusks_lost(rewards: Dictionary = BoarTypes.rewards()) -> int:
	return _lost(_raw_tusks(rewards)) if downed else 0


## Death on the hunt: 70% of what was found this hunt is lost (tusks too, in tusks()).
func down() -> void:
	downed = true
	for loot: Dictionary in [gathered, invasion.loot]:
		for id: String in loot.keys():
			lost_loot += _lost(loot[id])
			loot[id] -= _lost(loot[id])
			if loot[id] == 0:
				loot.erase(id)


## Loot items lost to being downed (for the results screen).
var lost_loot := 0


## Share of this hunt's tusks and loot lost when the hunter dies.
const DEATH_LOSS_PERCENT := 70


func _lost(amount: int) -> int:
	return amount * DEATH_LOSS_PERCENT / 100


func _raw_tusks(rewards: Dictionary) -> int:
	var total_tusks := 0
	for type_id in _counts:
		var reward: Dictionary = rewards.get(type_id, {})
		total_tusks += count(type_id, BoarOutcome.Kind.DEAD) * reward.get("dead", 0)
		var wounded: int = _wounded.get(type_id, 0)
		total_tusks += (count(type_id, BoarOutcome.Kind.CAPTURED) - wounded) * reward.get("captured", 0)
		total_tusks += wounded * reward.get("wounded", reward.get("captured", 0))
	return total_tusks
