extends RefCounted

## What the hunter carries: the knife always, plus weapons and ammo from camp stock (M003, M004, D022).

enum Weapon { SPEAR, NET, CLUB, SLING, BOW, KNIFE }

# Ammo is camp stock (owner, 2026-10-27): the hunter takes up to the carry cap, and whatever is
# left on the map is gone; camp buys more. Caps are ASSUMPTION (D013).
const SPEAR_ID := "item_spear"
const NET_ID := "item_net"
const ARROW_ID := "item_arrow"
const STONE_ID := "item_stone"
const WATER_ID := "item_water"
const MAX_SPEARS := 3
## Spear kinds, the best first; the front one is in hand. Camp item id and stab/throw damage of each
## (owner, 2026-11-02; ASSUMPTION D013: damage 1 wooden, 2 bone and flint, they differ in price).
const SPEAR_KINDS := ["iron", "flint", "bone", "wood"]
const SPEAR_ITEMS := {"flint": SPEAR_ID, "bone": "item_spear_bone", "wood": "item_spear_wood", "iron": "item_spear_iron"}
const SPEAR_DAMAGE := {"iron": 3, "flint": 2, "bone": 2, "wood": 1}
const NET_CAP := 3
const ARROW_CAP := 12
const STONE_CAP := 10

## Camp item id that unlocks each bought weapon.
const ITEM_IDS := {
	Weapon.CLUB: "item_club",
	Weapon.SLING: "item_sling",
	Weapon.BOW: "item_bow",
}

## Bait item ids, the strongest first; the first one in stock starts active (ASSUMPTION).
const BAIT_IDS := ["item_mixed_berries", "item_mango", "item_bananas", "item_mandarin", "item_pear", "item_apple", "item_blueberries", "item_red_berries", "item_acorns"]

## Trap item ids in the order the trap menu shows them (M015).
const TRAP_IDS := ["item_pit", "item_snare", "item_tripwire", "item_cage", "item_fence"]
## Traps of each type carried: one alone, three with a hired helper (owner, 2026-10-30).
const TRAP_CAP := 1
const HELPER_TRAP_CAP := 3
const TRAP_SETTER_ID := "item_trap_setter"

## Camp meals and their stamina bonus; one of each kind is eaten at hunt start (M012, ASSUMPTION).
const MEALS := {"item_feast": 50.0, "item_roast": 35.0, "item_stew": 20.0}
## Extra max health from the same meals (issue #9: "max stamina and health for the run"); ASSUMPTION (D013).
const MEAL_HEALTH := {"item_feast": 30, "item_roast": 20, "item_stew": 10}
const WATER_BAG_ID := "item_water_bag"
## Forge armor and the damage it takes each hunt; the best one owned is worn (issue #11, ASSUMPTION).
## Forge upgrades carried one at a time (issue #11); the armor, stun sling and spear thrower have their own ids.
const TOOL_IDS := ["item_booster", "item_jump", "item_war_cry", "item_ram_shield"]
const STUN_SLING_ID := "item_stun_sling"
const THROWER_ID := "item_spear_thrower"
const ARMORS := {"item_armor_shock": 300, "item_armor": 200}
## Sips the bag holds; unused water stays in camp stock (owner, 2026-10-27).
const WATER_SIPS := 3
## A hired porter carries more nets and arrows (M013, ASSUMPTION).
const PORTER_ID := "item_porter"
const PORTER_NETS := 2
const PORTER_ARROWS := 6
## Camp item "item_saddle_<boar type id>" puts a saddle on a caught boar of that type.
## Upgrades from the hunting hut (#141): one more arrow, stone or spear carried per level.
const QUIVER_UP := "item_up_quiver"
const POUCH_UP := "item_up_pouch"
const SPEAR_UP := "item_up_spear_rack"
## Camp item "item_saddle_<boar type id>"
const SADDLE_PREFIX := "item_saddle_"

## Weapon classes used so far this hunt (see Hunt.weapons_used).
var used_classes: Dictionary = {}
## Weapon last swung or fired ("spear", "club", "knife", "sling", "bow", "net"), credited with a kill (#137).
var last_weapon := ""

## Spears carried right now; thrown ones are picked up again.
var spear_kinds: Array[String] = ["flint"]
var max_spears := MAX_SPEARS
var spears: int:
	get:
		return spear_kinds.size()
## Seconds left before a spear is back in hand after a throw (#31).
var rearm := 0.0
var spear_in_hand: bool:
	get:
		return not spear_kinds.is_empty() and rearm <= 0.0
## Kind of the spear in hand ("" when none).
var spear_kind: String:
	get:
		return spear_kinds[0] if not spear_kinds.is_empty() else ""
var nets := 0
var arrows := 0
var stones := 0
## Carry caps this hunt (the porter raises nets and arrows).
var net_cap := NET_CAP
var arrow_cap := ARROW_CAP
var stone_cap := STONE_CAP
## item_id -> bait carried this hunt.
var baits: Dictionary = {}
## item_id -> consumables spent this hunt; camp takes them out of stock afterwards.
var used: Dictionary = {}
## item_id -> traps carried this hunt.
var traps: Dictionary = {}
## Active bait and trap (F and T place them; holding the key opens a menu to pick another).
var bait_id: String = BAIT_IDS[0]
var trap_id: String = TRAP_IDS[0]
var water_sips := 0
var _meals: Dictionary = {}
## Damage the worn forge armor takes each hunt; 0 without armor.
var armor := 0
## Forge upgrade in use ("" when none), and whether the worn armor stops ram knockback (shock armor).
var tool := ""
var shock_armor := false
## The stun sling fires sparks instead of stones from the sling slot (no ammo).
var stun_sling := false
## Boar type ids with a saddle bought in camp (D021).
var saddled: Array[String] = []
var _bought: Array[Weapon] = []


## Takes the bought weapons from camp gear (item_id -> count).
func equip(items: Dictionary) -> void:
	_bought.clear()
	for weapon in ITEM_IDS:
		if items.get(ITEM_IDS[weapon], 0) > 0:
			_bought.append(weapon)
	baits.clear()
	for item_id in BAIT_IDS:
		baits[item_id] = items.get(item_id, 0)
	traps.clear()
	var helped: bool = items.get(PORTER_ID, 0) > 0 or items.get(TRAP_SETTER_ID, 0) > 0
	for item_id in TRAP_IDS:
		traps[item_id] = mini(items.get(item_id, 0), HELPER_TRAP_CAP if helped else TRAP_CAP)
	bait_id = _first_in_stock(BAIT_IDS, baits)
	trap_id = _first_in_stock(TRAP_IDS, traps)
	_meals.clear()
	for item_id in MEALS:
		_meals[item_id] = items.get(item_id, 0)
	water_sips = mini(items.get(WATER_ID, 0), WATER_SIPS) if items.get(WATER_BAG_ID, 0) > 0 else 0
	armor = 0
	for item_id in ARMORS:
		if items.get(item_id, 0) > 0:
			armor = maxi(armor, ARMORS[item_id])
	shock_armor = items.get("item_armor_shock", 0) > 0
	tool = ""
	for item_id in TOOL_IDS:
		if items.get(item_id, 0) > 0 and tool == "":
			tool = item_id
	stun_sling = items.get(STUN_SLING_ID, 0) > 0
	if stun_sling:
		_bought.append(Weapon.SLING)
	saddled.clear()
	for item_id in items:
		if item_id.begins_with(SADDLE_PREFIX) and items[item_id] > 0:
			saddled.append(item_id.trim_prefix(SADDLE_PREFIX))
	var porter: bool = items.get(PORTER_ID, 0) > 0
	net_cap = NET_CAP + (PORTER_NETS if porter else 0)
	arrow_cap = ARROW_CAP + (PORTER_ARROWS if porter else 0) + items.get(QUIVER_UP, 0)
	stone_cap = STONE_CAP + items.get(POUCH_UP, 0)
	max_spears = MAX_SPEARS + items.get(SPEAR_UP, 0)
	spear_kinds.clear()
	for kind in SPEAR_KINDS:
		for i in items.get(SPEAR_ITEMS[kind], 0):
			if spear_kinds.size() < max_spears:
				spear_kinds.append(kind)
	nets = mini(items.get(NET_ID, 0), net_cap)
	arrows = mini(items.get(ARROW_ID, 0), arrow_cap)
	stones = mini(items.get(STONE_ID, 0), stone_cap)


## Notes a real attack for the "only melee / net / bow" quests; a thrown spear counts as ranged.
func mark_attack(weapon: Weapon, thrown := false) -> void:
	last_weapon = Weapon.keys()[weapon].to_lower()
	used_classes[{Weapon.NET: "net", Weapon.BOW: "bow", Weapon.SLING: "ranged"}.get(weapon, "ranged" if thrown else "melee")] = true


## Weapons carried besides the knife (owner, 2026-12-03): three at most; the net is a trap and does not count.
const WEAPON_LIMIT := 3
const CARRIABLE := [Weapon.SPEAR, Weapon.CLUB, Weapon.SLING, Weapon.BOW]


func has(weapon: Weapon) -> bool:
	# The knife is never lost: the one weapon left when everything else is thrown away (owner, 2026-10-27).
	if weapon in [Weapon.NET, Weapon.KNIFE]:
		return true
	return weapon in CARRIABLE.filter(func(w: Weapon) -> bool: return (w == Weapon.SPEAR and spears > 0) or w in _bought).slice(0, WEAPON_LIMIT)


## Spears and nets leave the hotbar when none are left; the knife takes their place (owner, 2026-11-01).
## Bow and sling stay, and just fail without ammo.
func in_hotbar(weapon: Weapon) -> bool:
	if weapon == Weapon.SPEAR:
		return spears > 0
	if weapon == Weapon.NET:
		return nets > 0
	return has(weapon)


## Throws the spear in hand; thrown_kind says which one it was.
var thrown_kind := ""

func throw_spear() -> bool:
	if spear_kinds.is_empty():
		return false
	thrown_kind = spear_kinds.pop_front()
	_count(SPEAR_ITEMS[thrown_kind], 1)
	return true


## Takes a landed spear back; it goes behind the better ones.
func pick_spear(kind: String = "flint") -> void:
	if spear_kinds.size() >= max_spears:
		return
	spear_kinds.append(kind)
	spear_kinds.sort_custom(func(a: String, b: String) -> bool: return SPEAR_KINDS.find(a) < SPEAR_KINDS.find(b))
	_count(SPEAR_ITEMS[kind], -1)


func throw_net() -> bool:
	if nets == 0:
		return false
	nets -= 1
	_count(NET_ID, 1)
	return true


## A net that missed, or was taken off a caught boar (M004).
func pick_net() -> void:
	var gain := mini(1, net_cap - nets)
	nets += gain
	_count(NET_ID, -gain)


## An arrow that missed, or was taken out of a dead or caught boar.
func pick_arrow() -> void:
	var gain := mini(1, arrow_cap - arrows)
	arrows += gain
	_count(ARROW_ID, -gain)


## Stones picked up; found ones add to camp stock after the hunt, up to the pouch cap.
func pick_stones(count: int) -> void:
	var gain := mini(count, stone_cap - stones)
	stones += gain
	_count(STONE_ID, -gain)


func sling_stone() -> bool:
	if not has(Weapon.SLING) or stones == 0:
		return false
	stones -= 1
	_count(STONE_ID, 1)
	return true


## Net change of camp stock: spent counts up, recovered or found counts down (below 0 adds to stock).
func _count(item_id: String, spent: int) -> void:
	used[item_id] = used.get(item_id, 0) + spent
	if used[item_id] == 0:
		used.erase(item_id)


## Arrows are spent on release and picked up again like spears.
func shoot_arrow() -> bool:
	if not has(Weapon.BOW) or arrows == 0:
		return false
	arrows -= 1
	_count(ARROW_ID, 1)
	return true


## Spends the active bait, or the strongest one left when it ran out (and makes that one active);
## returns its item id, or "" when out of bait.
func place_bait() -> String:
	if baits.get(bait_id, 0) == 0:
		bait_id = _first_in_stock(BAIT_IDS, baits)
	if baits.get(bait_id, 0) == 0:
		return ""
	baits[bait_id] -= 1
	used[bait_id] = used.get(bait_id, 0) + 1
	return bait_id


## The active trap, or the first one left when it ran out, without spending it; "" when none is left.
func active_trap() -> String:
	if traps.get(trap_id, 0) == 0:
		trap_id = _first_in_stock(TRAP_IDS, traps)
	return trap_id if traps.get(trap_id, 0) > 0 else ""


## Spends the active trap, or the first one left when it ran out; returns its item id, or "" when none is left.
func place_trap() -> String:
	if traps.get(trap_id, 0) == 0:
		trap_id = _first_in_stock(TRAP_IDS, traps)
	return _spend_trap(trap_id)


## The first id with stock, else the first id.
static func _first_in_stock(ids: Array, stock: Dictionary) -> String:
	for item_id in ids:
		if stock.get(item_id, 0) > 0:
			return item_id
	return ids[0]


## Spends the first trap in stock, any type; for the trap setter (M013).
func place_any_trap() -> String:
	for item_id in TRAP_IDS:
		if traps.get(item_id, 0) > 0:
			return _spend_trap(item_id)
	return ""


func _spend_trap(item_id: String) -> String:
	if traps.get(item_id, 0) == 0:
		return ""
	traps[item_id] -= 1
	used[item_id] = used.get(item_id, 0) + 1
	return item_id


## Eats one of each meal kind carried; different meals stack, the same one does not (owner, 2026-10-27).
## Returns Vector2(max stamina bonus, max health bonus).
## What eat_meals() would give, without eating (the camp bars show the buff).
func meal_bonus() -> Vector2:
	var bonus := Vector2.ZERO
	for item_id in MEALS:
		if _meals[item_id] > 0:
			bonus += Vector2(MEALS[item_id], MEAL_HEALTH[item_id])
	return bonus


func eat_meals() -> Vector2:
	var bonus := Vector2.ZERO
	for item_id in MEALS:
		if _meals[item_id] > 0:
			bonus += Vector2(MEALS[item_id], MEAL_HEALTH[item_id])
			used[item_id] = used.get(item_id, 0) + 1
		_meals[item_id] = 0
	return bonus


func drink() -> bool:
	if water_sips == 0:
		return false
	water_sips -= 1
	_count(WATER_ID, 1)
	return true
