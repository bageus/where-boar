extends RefCounted

## Lasting progress between hunts (section 13): tusks to spend and animals caught alive.
## Plain data in and out (to_dict/from_dict) so the save adapter never sees this class.

const ShopCatalog = preload("res://game/features/settlement/public/shop_catalog.gd")
const QuestBoard = preload("res://game/features/settlement/public/quest_board.gd")
const Clan = preload("res://game/features/settlement/public/clan.gd")
const Trophies = preload("res://game/features/settlement/public/trophies.gd")
const Achievements = preload("res://game/features/settlement/public/achievements.gd")

## Tusks a fresh save starts with (owner request 2026-12-02, ASSUMPTION: start balance, not a cheat).
const START_TUSKS := 50000000
const PEN_MAX := 5
const SADDLE := "item_saddle_"

var tusks := 0
## Set by buy when gear had no room in the pack and went to the chest; the shop shows and clears it.
var chest_notice := ""
## type_id -> animals caught alive and kept in camp.
var caught: Dictionary = {}
## Boars standing in the camp pen, oldest first; a new catch pushes the oldest out (owner, 2026-10-29).
var pen: Array[String] = []
## item_id -> count of bought gear.
var items: Dictionary = {}
## animal_id -> helper animals (rooster, turkey) living in the camp pen (D024).
var helpers: Dictionary = {}
## Hunts finished; 0 means the next hunt is the first and shows hints (section 16).
var hunts := 0
## Helper animal taken on the next hunt ("rooster", "turkey" or "" for the first one in the pen).
var companion := ""
## Tavern crewman picked for the next hunt (#121); "" takes the first one hired.
var crewman := ""
## Saddled boar type ridden on the next hunt ("" for the first saddle bought; issue #16).
var mount := ""
## Slotted item_id -> count packed for the hunt (issue #15); the rest of items stays in the gear box.
var carried: Dictionary = {}
## material id -> forest finds carried to camp (sticks, feathers, berries...), sold at shops (issue #21).
var materials: Dictionary = {}
## The bought hut: its camp slot and its look (one of the five variants, kept for good; issue #22); -1 = none.
var hut_slot := -1
## Unix time the burdock-leaf bait in the hut was last taken (issue #57); a new one grows after 24 hours.
var leaf_taken_at := 0
var hut_variant := -1
## Tusks given to building the forge (issue #11).
var forge := 0
## Daily quests on the camp board (issue #25).
var quests := QuestBoard.new()
## The hunter's clan, null until founded at the totem (issue #27).
var clan: Clan = null
## trophy id -> count won on hunts (issue #19); last_trophies are the last hunt's, for the results.
var trophies: Dictionary = {}
var last_trophies: Array[String] = []
## Lifetime deed counters, earned achievement ids and the last hunt's new ones (#137).
var stats: Dictionary = {}
var achieved: Array[String] = []
var last_achieved: Array[String] = []
## Weapon lent by the clan tent's stand for the next hunt only (issue #50); shortcut: not saved, lost on quit.
var borrowed := ""
## Unix time the shaman's blessing wears off (issue #20).
var blessed_until := 0
## Unix time the shaman's weapon enchantment wears off (issue #55).
var enchanted_until := 0
## Beauty hut (issue #18): paint target ("hut", "mount") -> colour id, and colour id -> units of paint bought.
var paint: Dictionary = {}
var paints: Dictionary = {}
## Painted parts of each hunter model: kind -> {part name -> "#rrggbb"}, see HunterPaint.
var spots: Dictionary = {}
## Birds caught over all time: id -> count, plus "turkey_hunts" (hunts the turkey scouted); drives the rare birds (issues #81-#86).
var bird_stats: Dictionary = {}


## Adds a finished hunt's tusks, live catches and forest finds and takes spent consumables out of stock.
## rng rolls the hunt's trophies (issue #19). A gathering trip keeps its finds but is not counted as a hunt.
func add_hunt(hunt: Hunt, rng := RandomNumberGenerator.new()) -> void:
	borrowed = ""
	hunts += 0 if hunt.gathering else 1
	var earned := hunt.count_all(BoarOutcome.Kind.DEAD) + hunt.count_all(BoarOutcome.Kind.CAPTURED) > 0
	last_trophies = Trophies.roll(earned, rng)
	for trophy_id in last_trophies:
		trophies[trophy_id] = trophies.get(trophy_id, 0) + 1
	if not hunt.downed:  # a dead hunter's catches and kills pay nothing
		Achievements.count_hunt(stats, hunt)
	last_achieved = Achievements.newly_done(stats, achieved)
	achieved.append_array(last_achieved)
	tusks += hunt.tusks()
	for animal_id in hunt.helpers_caught:
		helpers[animal_id] = helpers.get(animal_id, 0) + hunt.helpers_caught[animal_id]
		bird_stats[animal_id] = bird_stats.get(animal_id, 0) + hunt.helpers_caught[animal_id]
	if hunt.scouted and not hunt.gathering:
		bird_stats["turkey_hunts"] = bird_stats.get("turkey_hunts", 0) + 1
	for item_id in hunt.invasion.loot:  # metal from terminators (issue 8)
		items[item_id] = items.get(item_id, 0) + hunt.invasion.loot[item_id]
	for material_id in hunt.gathered:
		# Camp stock is capped like the pockets (owner 2026-12-03); the surplus is lost. ASSUMPTION: cap = pocket size.
		materials[material_id] = mini(materials.get(material_id, 0) + hunt.gathered[material_id], Hunt.pocket_of(material_id, level("item_up_backpack")))
	for item_id in hunt.used_items:
		items[item_id] = maxi(0, items.get(item_id, 0) - hunt.used_items[item_id])
	_fit_carried()
	if not hunt.downed:
		quests.add_hunt(hunt)
	if not hunt.gathering:
		quests.renew_hunt_quests()
	if hunt.rare_seen.any(func(id: String) -> bool: return id.ends_with("kiwi")):
		quests.unlock_kiwi()
	if clan and not hunt.downed:
		clan.add_hunt(hunt)
	for type_id in hunt.type_ids():
		var alive := 0 if hunt.downed else hunt.count(type_id, BoarOutcome.Kind.CAPTURED)
		if alive > 0:
			caught[type_id] = caught.get(type_id, 0) + alive
			for i in alive:
				pen.append(type_id)
	pen = pen.slice(maxi(0, pen.size() - PEN_MAX))


## Pays cost tusks; false and no change when there are not enough.
func spend(cost: int) -> bool:
	if cost < 0 or cost > tusks:
		return false
	tusks -= cost
	return true


## Buys one catalog item; false when unknown, already owned (unique), locked or too expensive.
func buy(item_id: String) -> bool:
	var item: Dictionary = ShopCatalog.ITEMS.get(item_id, {})
	if item.has("companion") or item.has("mount") or item.has("pick"):
		if not unlocked(item_id):
			return false
		if item.has("mount"):
			mount = item["mount"]
		elif item.has("pick"):
			crewman = item["pick"]
		else:
			companion = item["companion"]
		return true
	if item.has("bird"):  # a bought bird needs no catch (#119)
		if not spend(ShopCatalog.price(item_id)):
			return false
		helpers[item["bird"]] = helpers.get(item["bird"], 0) + 1
		return true
	if item.is_empty() or sold_out(item_id) or not unlocked(item_id) or (forge_built() and item.has("donate")) \
			or not has_parts(item_id) or not spend(ShopCatalog.price(item_id)):
		return false
	var parts := ShopCatalog.parts(item_id)
	for part_id in parts:
		items[part_id] -= parts[part_id]
	if item.has("donate"):
		forge += item["donate"]
		return true
	if item.has("enchant"):  # a spell, not a thing: nothing goes into the pack
		enchanted_until = int(Time.get_unix_time_from_system()) + item["enchant"]
		return true
	if item.get("crew", false):  # all hires stay, the newest goes along until another is picked (#121)
		crewman = item_id
	items[item_id] = mini(items.get(item_id, 0) + item.get("pack", 1), item.get("max", 1 << 30))
	if item_id == "item_clan_tent":  # the hut became the tent: a clan leader owns no hut and cannot buy one
		items.erase("item_hut")
		hut_slot = -1
		hut_variant = -1
	if carry(item_id) == 0 and item.has("slot"):  # pack full: the gear waits in the chest
		chest_notice = "%s is in the gear box (your pack is full)." % item["name"]
	return true


## True when no more of item_id can be bought: a unique item owned, or a stack at its max.
func sold_out(item_id: String) -> bool:
	var item: Dictionary = ShopCatalog.ITEMS.get(item_id, {})
	if item.has("companion"):
		return companion == item["companion"]
	if item.has("mount"):
		return riding() == item["mount"]
	if item.has("pick"):
		return crew_pick() == item["pick"]
	var have: int = items.get(item_id, 0)
	return (item.get("unique", false) and have > 0) or have >= item.get("max", 1 << 30) + Achievements.extra_cap(achieved, item_id)


## Buys a pack of a paid colour (issue #18); white and black are free and never run out.
func buy_paint(color_id: String) -> bool:
	if not ShopCatalog.PAINTS.has(color_id) or ShopCatalog.PAINTS[color_id]["price"] == 0 \
			or not spend(ShopCatalog.price_of_paint(color_id)):
		return false
	paints[color_id] = paints.get(color_id, 0) + ShopCatalog.PAINT_PACK
	return true


## Paints a target, spending one unit of a paid colour; false when out of it.
func paint_target(target: String, color_id: String) -> bool:
	if target not in ShopCatalog.PAINT_TARGETS or not ShopCatalog.PAINTS.has(color_id):
		return false
	if ShopCatalog.PAINTS[color_id]["price"] > 0:
		if paints.get(color_id, 0) <= 0:
			return false
		paints[color_id] -= 1
	paint[target] = color_id
	return true


## Paints one part of the hunter of this kind, or of "mount", "hut", "gear" (#143, the whole-object paint of
## that target is dropped); a paid colour uses one coat (false when out of it).
func paint_part(kind: String, part: String, color_id: String) -> bool:
	if not ShopCatalog.PAINTS.has(color_id) or part == "":
		return false
	if ShopCatalog.PAINTS[color_id]["price"] > 0:
		if paints.get(color_id, 0) <= 0:
			return false
		paints[color_id] -= 1
	paint.erase(kind)
	if not spots.has(kind):
		spots[kind] = {}
	spots[kind][part] = ShopCatalog.PAINTS[color_id]["color"]
	return true


## Washes the hunter of this kind (or the mount, hut, gear) back to its own colours.
func wash_spots(kind: String) -> void:
	spots.erase(kind)
	paint.erase(kind)


## Founding a clan takes the hut and its clan tent upgrade and a name (issue #27); false and no clan otherwise.
func found_clan(clan_name: String) -> bool:
	if clan or clan_name.strip_edges() == "" or not owns("item_clan_tent"):
		return false
	clan = Clan.new()
	clan.name = clan_name.strip_edges()
	return true


## Disbands the clan for good (issue #95): the clan, its tent and its trophies are lost and the leader has no
## hut either, so a new one must be bought. False when there is no clan.
func disband_clan() -> bool:
	if not clan:
		return false
	clan = null
	items.erase("item_clan_tent")
	trophies.clear()
	borrowed = ""
	return true


## True when the stock holds every part a forge recipe takes.
func has_parts(item_id: String) -> bool:
	var parts := ShopCatalog.parts(item_id)
	for part_id in parts:
		if items.get(part_id, 0) < parts[part_id]:
			return false
	return true


## A saddle needs a caught boar of its type in the pens (D021); a forge recipe needs the forge built.
func unlocked(item_id: String) -> bool:
	if item_id == "item_hut" and owns("item_clan_tent"):
		return false
	if ShopCatalog.ITEMS.get(item_id, {}).has("parts"):
		return forge_built()
	if ShopCatalog.ITEMS.get(item_id, {}).has("requires_item"):
		return owns(ShopCatalog.ITEMS[item_id]["requires_item"])
	if ShopCatalog.ITEMS.get(item_id, {}).has("pick"):
		return owns(ShopCatalog.ITEMS[item_id]["pick"])
	var animal: String = ShopCatalog.ITEMS.get(item_id, {}).get("companion", "")
	if animal != "":
		return helpers.get(animal, 0) > 0
	var ride: String = ShopCatalog.ITEMS.get(item_id, {}).get("mount", "")
	if ride != "":
		return owns(SADDLE + ride)
	if hunts < ShopCatalog.ITEMS.get(item_id, {}).get("requires_hunts", 0) and not ShopCatalog.free_for_testing:
		return false
	var needs: String = ShopCatalog.ITEMS.get(item_id, {}).get("requires_caught", "")
	return needs == "" or caught.get(needs, 0) > 0 or ShopCatalog.free_for_testing


func forge_built() -> bool:
	return forge >= ShopCatalog.FORGE_COST


## Sells up to count of a material (or bird, or bait) for pay tusks per units; only whole lots go.
## Returns tusks earned.
@warning_ignore("integer_division")
func sell(material_id: String, count: int, units: int, pay := 1) -> int:
	var bin := stock(material_id)
	var sold := mini(count, bin.get(material_id, 0)) / units * units
	if sold <= 0:
		return 0
	bin[material_id] -= sold
	_fit_carried()
	tusks += sold / units * pay
	return sold / units * pay


## Where a sellable id is kept: caught birds in the cages, catalog items in gear, the rest in forest finds.
func stock(id: String) -> Dictionary:
	if id in ShopCatalog.BIRD_IDS:
		return helpers
	return items if ShopCatalog.ITEMS.has(id) else materials


## Boar type ridden on the next hunt: the picked one while its saddle is owned, else the first saddle.
func riding() -> String:
	if mount != "" and owns(SADDLE + mount):
		return mount
	for item_id in items:
		if item_id.begins_with(SADDLE) and items[item_id] > 0:
			return item_id.trim_prefix(SADDLE)
	return ""


## The crewman who goes on the next hunt: the picked one while hired, else the first hired; "" when none.
func crew_pick() -> String:
	if crewman != "" and owns(crewman):
		return crewman
	for item_id in ShopCatalog.ITEMS:
		if ShopCatalog.ITEMS[item_id].get("crew", false) and owns(item_id):
			return item_id
	return ""


## Levels bought of an upgrade (#141).
func level(item_id: String) -> int:
	return items.get(item_id, 0)


## A hired helper (porter or any tavern crewman) doubles the baits and traps taken (issue #15).
func helped() -> bool:
	return owns("item_porter") or ShopCatalog.ITEMS.keys().any(func(id: String) -> bool: return ShopCatalog.ITEMS[id].get("crew", false) and owns(id))


func slot_cap(slot: String) -> int:
	var base: int = ShopCatalog.HELPER_SLOTS.get(slot, ShopCatalog.SLOTS[slot]) if helped() else ShopCatalog.SLOTS[slot]
	return base + (level("item_up_bait_pouch") if slot == "bait" else 0)


## Room used in a slot: pieces for baits and traps, kinds for the rest (all spears are one kind).
func slot_used(slot: String) -> int:
	var kinds := {}
	var pieces := 0
	for item_id in carried:
		var item: Dictionary = ShopCatalog.ITEMS[item_id]
		if item["slot"] == slot:
			pieces += carried[item_id]
			kinds[item.get("group", item_id)] = true
	return pieces if slot in ["bait", "trap"] else kinds.size()


## Left in the gear box (owned, not packed).
func in_box(item_id: String) -> int:
	return items.get(item_id, 0) - carried.get(item_id, 0)


## Packs item_id from the box: the whole stack (baits and traps as far as the pack has room). Returns how many moved.
func carry(item_id: String) -> int:
	var slot: String = ShopCatalog.ITEMS.get(item_id, {}).get("slot", "")
	if slot == "" or in_box(item_id) <= 0:
		return 0
	var item: Dictionary = ShopCatalog.ITEMS[item_id]
	var group: String = item.get("group", item_id)
	var kind_packed := carried.keys().any(func(id: String) -> bool: return ShopCatalog.ITEMS[id].get("group", id) == group)
	var moved := 0
	if slot in ["bait", "trap"]:
		moved = maxi(0, mini(in_box(item_id), slot_cap(slot) - slot_used(slot)))
	elif kind_packed or slot_used(slot) < slot_cap(slot):
		moved = in_box(item_id)
	if moved > 0:
		carried[item_id] = carried.get(item_id, 0) + moved
	return moved


## Puts the whole stack of item_id back into the box.
func store(item_id: String) -> void:
	var have: int = carried.get(item_id, 0)
	if have <= 0:
		return
	carried.erase(item_id)


## Gear the next hunt takes: slotted items only as packed, and only the ridden boar's saddle.
func hunt_items() -> Dictionary:
	var taken := {}
	for item_id in items:
		if ShopCatalog.ITEMS.get(item_id, {}).has("slot"):
			taken[item_id] = carried.get(item_id, 0)
		elif ShopCatalog.ITEMS.get(item_id, {}).get("crew", false):  # only the picked crewman goes
			if item_id == crew_pick():
				taken[item_id] = items[item_id]
		elif not item_id.begins_with(SADDLE) or item_id == SADDLE + riding():
			taken[item_id] = items[item_id]
	if borrowed != "":
		taken[borrowed] = taken.get(borrowed, 0) + 1
	return taken


## Fills the hunter's arrows or stones from the clan tent's quiver ("quiver") or basket; returns how many came.
func claim_ammo(supply_id: String, now: int) -> int:
	var item_id := "item_arrow" if supply_id == "quiver" else "item_stone"
	var got := clan.take(supply_id, ShopCatalog.ITEMS[item_id]["max"] - items.get(item_id, 0), now) if clan else 0
	items[item_id] = items.get(item_id, 0) + got
	return got


## Lends one more weapon for the next hunt from the clan tent's stands: a bow if the hunter has none, else a
## spear. Returns its item id, or "" when no stand has one or one is lent already.
func borrow_weapon(now: int) -> String:
	if not clan or borrowed != "" or clan.take("weapons", 1, now) == 0:
		return ""
	borrowed = "item_spear" if owns("item_bow") else "item_bow"
	return borrowed


## Packs everything that fits, in catalog order (new games and saves from before the gear box).
func pack_all() -> void:
	for item_id in ShopCatalog.ITEMS:
		while carry(item_id) > 0:
			pass


## Spent or sold gear leaves the pack too.
func _fit_carried() -> void:
	for item_id in carried.keys():
		carried[item_id] = mini(carried[item_id], items.get(item_id, 0))
		if carried[item_id] <= 0:
			carried.erase(item_id)


## Pays a claimed quest's reward; gathering quests hand their materials over (issue #25).
func claim_quest(index: int) -> bool:
	var reward := quests.claim(index, materials)
	tusks += reward
	return reward > 0


## Names of the hired tavern team (porter and crewman), shown at the bottom of the tavern (issue #12).
func team() -> PackedStringArray:
	var names := PackedStringArray()
	for item_id in ShopCatalog.for_shop("tavern"):
		if owns(item_id):
			names.append(ShopCatalog.ITEMS[item_id]["name"].get_slice(" (", 0))
	return names


## True once a day has passed since the leaf bait was taken (never taken counts as ready).
func leaf_ready(now: int) -> bool:
	return now - leaf_taken_at >= ShopCatalog.LEAF_RESPAWN


## Takes today's bait off the hut's leaf into the gear; "" when it has not grown back yet.
func take_leaf_bait(now: int, rng := RandomNumberGenerator.new()) -> String:
	if not leaf_ready(now):
		return ""
	var baits := ShopCatalog.LEAF_BAITS
	var item_id: String = baits[rng.randi() % baits.size()]
	items[item_id] = items.get(item_id, 0) + 1
	leaf_taken_at = now
	return item_id


func owns(item_id: String) -> bool:
	return items.get(item_id, 0) > 0


func to_dict() -> Dictionary:
	return {"tusks": tusks, "caught": caught.duplicate(), "items": items.duplicate(), "helpers": helpers.duplicate(),
		"pen": pen.duplicate(), "hunts": hunts, "kit": true, "start_topup": true, "companion": companion, "crewman": crewman, "mount": mount,
		"carried": carried.duplicate(), "materials": materials.duplicate(),
		"hut_slot": hut_slot, "leaf_taken_at": leaf_taken_at, "hut_variant": hut_variant, "forge": forge, "quests": quests.to_dict(),
		"clan": clan.to_dict() if clan else {}, "trophies": trophies.duplicate(), "blessed_until": blessed_until, "enchanted_until": enchanted_until,
		"paint": paint.duplicate(), "paints": paints.duplicate(), "spots": spots.duplicate(true),
		"bird_stats": bird_stats.duplicate(), "stats": stats.duplicate(), "achieved": achieved.duplicate()}


## Unknown or malformed fields fall back to defaults instead of failing the load.
static func from_dict(data: Dictionary) -> RefCounted:
	var progress := new()
	progress.tusks = maxi(0, int(data.get("tusks", START_TUSKS)))
	if not data.is_empty() and not data.get("start_topup", false):  # one-time: saves from before the 50M start get topped up
		progress.tusks = maxi(progress.tusks, START_TUSKS)
	progress.hunts = maxi(0, int(data.get("hunts", 0)))
	progress.caught = _counts(data.get("caught", {}))
	progress.items = _counts(data.get("items", {}))
	var saved_pen: Variant = data.get("pen")
	if saved_pen is Array:
		for type_id in saved_pen:
			progress.pen.append(str(type_id))
	else:  # saves from before the pen list: stand the old catches in it
		for type_id in progress.caught:
			for i in progress.caught[type_id]:
				progress.pen.append(type_id)
	progress.pen = progress.pen.slice(maxi(0, progress.pen.size() - PEN_MAX))
	progress.helpers = _counts(data.get("helpers", {}))
	progress.companion = str(data.get("companion", ""))
	progress.crewman = str(data.get("crewman", ""))
	progress.mount = str(data.get("mount", ""))
	progress.materials = _counts(data.get("materials", {}))
	for material_id in progress.materials:  # saves from before the camp cap
		progress.materials[material_id] = mini(progress.materials[material_id], Hunt.pocket_of(material_id, progress.level("item_up_backpack")))
	var slot := int(data.get("hut_slot", -1))
	var variant := int(data.get("hut_variant", -1))
	if slot >= 0 and slot < 6 and variant >= 0 and variant < 5:
		progress.hut_slot = slot
		progress.hut_variant = variant
	progress.leaf_taken_at = maxi(0, int(data.get("leaf_taken_at", 0)))
	progress.forge = maxi(0, int(data.get("forge", 0)))
	var saved_quests: Variant = data.get("quests")
	progress.quests = QuestBoard.from_dict(saved_quests if saved_quests is Dictionary else {})
	var saved_clan: Variant = data.get("clan")
	progress.clan = Clan.from_dict(saved_clan if saved_clan is Dictionary else {})
	progress.trophies = _counts(data.get("trophies", {}))
	progress.blessed_until = maxi(0, int(data.get("blessed_until", 0)))
	progress.enchanted_until = maxi(0, int(data.get("enchanted_until", 0)))
	progress.paints = _counts(data.get("paints", {}))
	progress.bird_stats = _counts(data.get("bird_stats", {}))
	progress.stats = _counts(data.get("stats", {}))
	for id in data.get("achieved", []):
		if Achievements.DEFS.has(str(id)):
			progress.achieved.append(str(id))
	var saved_spots: Variant = data.get("spots")
	if saved_spots is Dictionary:
		for kind in saved_spots:
			if saved_spots[kind] is Dictionary:
				progress.spots[str(kind)] = {}
				for part in saved_spots[kind]:
					if str(saved_spots[kind][part]).is_valid_html_color():
						progress.spots[str(kind)][str(part)] = str(saved_spots[kind][part])
	var saved_paint: Variant = data.get("paint")
	if saved_paint is Dictionary:
		for target in saved_paint:
			if ShopCatalog.PAINTS.has(str(saved_paint[target])):
				progress.paint[str(target)] = str(saved_paint[target])
	# New games, and saves from before ammo became stock, get the starter kit once.
	if not data.get("kit", false):
		for item_id in ShopCatalog.STARTER_KIT:
			progress.items[item_id] = maxi(progress.items.get(item_id, 0), ShopCatalog.STARTER_KIT[item_id])
	if data.get("carried") is Dictionary:
		var saved := _counts(data["carried"])
		for item_id in saved:
			if ShopCatalog.ITEMS.get(item_id, {}).has("slot"):
				progress.carried[item_id] = saved[item_id]
		progress._fit_carried()
	else:
		progress.pack_all()
	return progress


static func _counts(saved: Variant) -> Dictionary:
	var counts := {}
	if saved is Dictionary:
		for key in saved:
			counts[str(key)] = maxi(0, int(saved[key]))
	return counts
