extends SceneTree

const Progress = preload("res://game/features/settlement/public/progress.gd")
const ShopCatalog = preload("res://game/features/settlement/public/shop_catalog.gd")
const QuestBoard = preload("res://game/features/settlement/public/quest_board.gd")
const Shaman = preload("res://game/features/settlement/public/shaman.gd")
const HuntLobby = preload("res://game/features/settlement/public/hunt_lobby.gd")


func _init() -> void:
	ShopCatalog.free_for_testing = false
	var failures := 0
	failures += _check(_achievements_count_and_reward(), "deeds are counted over hunts, reaching a goal earns the achievement once and opens an extra net (#137)")
	failures += _check(_difficulty_steps(), "boars toughen by 10% every 50 hunts (#114)")
	failures += _check(_free_for_testing_costs_nothing(), "while testing, items are free and saddles unlocked")
	failures += _check(_hunt_adds_tusks_and_catches(), "a hunt adds tusks and live catches and spends bait")
	failures += _check(_spend_needs_enough_tusks(), "spending needs enough tusks")
	failures += _check(_round_trip(), "progress survives to_dict/from_dict")
	failures += _check(_bad_data_falls_back(), "malformed save data falls back to defaults")
	failures += _check(_buy_weapon_once(), "a weapon is bought once for its price")
	failures += _check(_one_crewman_at_a_time(), "all hires stay; the picked crewman is the only one on the hunt (#121)")
	failures += _check(_birds_and_upgrades(), "birds can be bought uncaught, upgrades stack to their max (#119 #141)")
	failures += _check(_lobby_picks_and_splits(), "the signpost sends the right players and splits a crowd into even hunts")
	failures += _check(_pick_helper_from_pen(), "a helper in the pen can be taken on the hunt, one at a time")
	failures += _check(_extra_spears_stop_at_two(), "spears stack to three, arrows come in packs, new games get the starter kit once")
	failures += _check(_saddle_needs_caught_boar(), "a saddle needs a caught boar of its type")
	failures += _check(_pen_holds_five_newest(), "the camp pen keeps the five newest caught boars, oldest out first")
	failures += _check(_hunt_brings_finds_home(), "forest finds of a hunt join the camp materials")
	failures += _check(_sell_whole_tusks_only(), "selling pays whole tusks and keeps the rest of the stack")
	failures += _check(_forge_takes_gifts_until_built(), "the forge takes gifts until its cost is reached")
	failures += _check(_forge_recipes_need_forge_and_metal(), "forge recipes need the built forge, tusks and metal parts")
	failures += _check(_trophies_paint_and_blessing(), "hunts roll rare trophies, paint is bought and used up, the shaman's clock, all saved")
	failures += _check(_hunter_spots_and_tent_tiers(), "painted hunter parts cost one coat each and survive a save, clan tent tiers are bought in order")
	failures += _check(_clan_supplies_refill_and_lend(), "the tent's quiver, basket and weapon stand refill with time, fill the hunter and lend one weapon per hunt")
	failures += _check(_clan_stew_lasts_and_grows(), "the clan stew is eaten once per buff, which lasts longer and works harder with the level")
	failures += _check(_clan_needs_hut_and_tent(), "a clan is founded with the hut, its clan tent and a name, rates its hunts and survives a save")
	failures += _check(_quests_accept_progress_claim(), "quests are drawn, accepted, met by hunts or materials and claimed once")
	failures += _check(_rare_birds_stats_and_kiwi_quest(), "catches and turkey hunts are counted for good, a seen kiwi adds its quest once, rare birds sell")
	failures += _check(_hut_and_board_survive_save(), "the bought hut, forge gifts, materials and quests survive a save")
	failures += _check(_ride_a_saddled_boar(), "the pens pick which saddled boar is ridden; only its saddle goes on the hunt")
	failures += _check(_leaf_bait_daily(), "the hut leaf gives one bait a day and the time survives a save")
	failures += _check(_sell_birds_and_baits(), "cages sell caught birds, the hunting hut sells baits back")
	failures += _check(_gear_box_caps(), "the gear box packs 2 weapon kinds, 3 baits, 1 trap; a helper doubles baits and traps")
	print("settlement tests: %d failure(s)" % failures)
	quit(1 if failures else 0)


func _check(ok: bool, name: String) -> int:
	if not ok:
		push_error("FAIL: " + name)
	return 0 if ok else 1


func _hunt_adds_tusks_and_catches() -> bool:
	var hunt := Hunt.new(3)
	hunt.record("common_brown", BoarOutcome.Kind.DEAD)
	hunt.record("golden_tusk", BoarOutcome.Kind.CAPTURED)
	hunt.record("runner_grey", BoarOutcome.Kind.ESCAPED)
	hunt.used_items = {"item_acorns": 1}
	hunt.helpers_caught = {"rooster": 1}
	hunt.invasion.loot = {"item_metal_plate": 2}
	var progress := Progress.new()
	progress.items = {"item_acorns": 3}
	progress.add_hunt(hunt)
	return progress.tusks == 23 and progress.hunts == 1 and progress.caught == {"golden_tusk": 1} and progress.items["item_acorns"] == 2 \
		and progress.helpers == {"rooster": 1} and progress.items["item_metal_plate"] == 2


func _pen_holds_five_newest() -> bool:
	var hunt := Hunt.new(3)
	for id in ["bone", "bone", "bun", "camo", "tiny", "golden_tusk"]:
		hunt.record(id, BoarOutcome.Kind.CAPTURED)
	var progress := Progress.new()
	progress.add_hunt(hunt)
	var back := Progress.from_dict(JSON.parse_string(JSON.stringify(progress.to_dict())))
	var old := Progress.from_dict({"caught": {"bun": 7}})
	return progress.pen.size() == 5 and back.pen == progress.pen and old.pen.size() == 5 and progress.pen[-1] == "golden_tusk" \
		and progress.pen[0] != "" and progress.pen.count("bone") == 1


func _spend_needs_enough_tusks() -> bool:
	var progress := Progress.new()
	progress.tusks = 10
	return not progress.spend(11) and progress.spend(10) and progress.tusks == 0


func _round_trip() -> bool:
	var progress := Progress.new()
	progress.tusks = 7
	progress.caught = {"common_brown": 2}
	progress.items = {"item_bow": 1}
	var back := Progress.from_dict(JSON.parse_string(JSON.stringify(progress.to_dict())))
	return back.tusks == 7 and back.caught == {"common_brown": 2} and back.owns("item_bow")


func _forge_recipes_need_forge_and_metal() -> bool:
	var progress := Progress.new()
	progress.tusks = 2100
	progress.items = {"item_metal_plate": 25, "item_component": 5, "item_metal_tusk": 10}
	var before_built := not progress.buy("item_armor")
	progress.forge = ShopCatalog.FORGE_COST
	var short := not progress.buy("item_armor_shock")
	return before_built and short and progress.buy("item_armor") and progress.owns("item_armor") and progress.tusks == 1500 \
		and progress.items["item_metal_plate"] == 13 and progress.items["item_component"] == 1 and not progress.buy("item_armor")


func _trophies_paint_and_blessing() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var helmets := 0
	for i in 20000:
		helmets += Progress.Trophies.roll(true, rng).count("camo_helmet")
	var rare := helmets > 60 and helmets < 140 and Progress.Trophies.roll(false, rng).is_empty()
	var progress := Progress.new()
	progress.tusks = 100
	var paint: bool = progress.paint_target("hut", "white") and not progress.paint_target("mount", "red") \
		and not progress.buy_paint("white") and progress.buy_paint("red") and progress.tusks == 75 \
		and progress.paint_target("mount", "red") and progress.paints["red"] == ShopCatalog.PAINT_PACK - 1
	progress.trophies = {"lucky_coin": 1}
	progress.blessed_until = 5000
	var back := Progress.from_dict(JSON.parse_string(JSON.stringify(progress.to_dict())))
	var clock: bool = Shaman.active(7200 + 30) and Shaman.seconds_left(7200 + 30) == 570 \
		and not Shaman.active(7200 + 600) and Shaman.seconds_left(7200 + 600) == 3000
	return rare and paint and clock and back.paint == {"hut": "white", "mount": "red"} and back.paints == progress.paints \
		and back.trophies == {"lucky_coin": 1} and back.blessed_until == 5000


func _hunter_spots_and_tent_tiers() -> bool:
	var progress := Progress.new()
	progress.clan = Progress.Clan.new()
	progress.clan.name = "Tuskers"
	progress.tusks = 100
	progress.buy_paint("red")
	var coat: int = progress.paints["red"]
	var stroke: bool = progress.paint_part("lanky", "Рот", "red") and progress.paint_part("lanky", "Шея", "white") \
		and progress.paints["red"] == coat - 1 and not progress.paint_part("lanky", "Рот", "nope")
	var back := Progress.from_dict(JSON.parse_string(JSON.stringify(progress.to_dict())))
	var saved: bool = back.spots["lanky"]["Рот"] == ShopCatalog.PAINTS["red"]["color"] and back.spots["lanky"].size() == 2
	progress.wash_spots("lanky")
	return stroke and saved and progress.spots.is_empty()


func _clan_supplies_refill_and_lend() -> bool:
	var progress := Progress.new()
	progress.clan = Progress.Clan.new()
	progress.clan.name = "Supply"
	progress.clan.deeds["hunts"] = 100  # level 1: quiver 12, one piece per 10 minutes, one stand of 4
	var full := progress.clan.supply("quiver", 0) == 12
	progress.items["item_arrow"] = 20
	var topped: bool = progress.claim_ammo("quiver", 0) == 4 and progress.items["item_arrow"] == 24  # the hunter's cap
	progress.items["item_arrow"] = 0
	var took: bool = progress.claim_ammo("quiver", 0) == 8 and progress.clan.supply("quiver", 0) == 0
	var refilled := progress.clan.supply("quiver", 600 * 2) == 2 and progress.clan.supply("quiver", 600 * 99) == 12
	var lent: bool = progress.borrow_weapon(0) == "item_bow" and progress.borrow_weapon(0) == "" and progress.hunt_items()["item_bow"] == 1
	progress.add_hunt(Hunt.new(3))
	var returned: bool = progress.borrowed == "" and not progress.hunt_items().has("item_bow")
	var back := Progress.Clan.from_dict(progress.clan.to_dict())
	return full and topped and took and refilled and lent and returned and back.supply("weapons", 0) == 3 \
			and progress.clan.furniture_level() == 1 and progress.clan.shelves()["start"] == 2

func _clan_stew_lasts_and_grows() -> bool:
	var clan := Progress.Clan.new()
	clan.name = "Stew"
	var first := clan.eat_stew(1000) and not clan.eat_stew(1000 + 7199) and clan.stew_active(1000 + 7199)
	var worn_off := not clan.stew_active(1000 + 7200)
	clan.deeds["hunts"] = 100  # rating 10000: Common, level 1
	var stronger := clan.eat_stew(9000) and clan.stew_until == 9000 + 3 * 3600 and is_equal_approx(clan.stew_bonus()["stamina"], 0.2)
	var back := Progress.Clan.from_dict(clan.to_dict())
	return first and worn_off and stronger and back.stew_until == clan.stew_until


func _clan_needs_hut_and_tent() -> bool:
	var progress := Progress.new()
	progress.tusks = 20000
	var no_tent_first := not progress.buy("item_clan_tent") and progress.buy("item_hut") and not progress.found_clan("Tusks")
	var founded := progress.buy("item_clan_tent") and not progress.found_clan("  ") and progress.found_clan(" Tusks ")
	var leader_no_hut := not progress.owns("item_hut") and not progress.buy("item_hut") and progress.hut_slot == -1
	progress.clan.rules = {"hunts": 5}
	var hunt := Hunt.new(3)
	hunt.clan = true
	hunt.record("common_brown", BoarOutcome.Kind.DEAD)
	hunt.record("golden_tusk", BoarOutcome.Kind.CAPTURED)
	hunt.invasion.record_terminator(true)
	progress.add_hunt(hunt)
	progress.add_hunt(Hunt.new(1))  # nothing killed or caught: not a hunt for the clan
	var back := Progress.from_dict(JSON.parse_string(JSON.stringify(progress.to_dict())))
	var gone := Progress.from_dict(JSON.parse_string(JSON.stringify(progress.to_dict())))
	gone.trophies = {"golden_tusk": 1}
	gone.tusks = 1000000
	var disbanded: bool = gone.disband_clan() and gone.clan == null and not gone.owns("item_clan_tent") and gone.trophies.is_empty() \
		and not gone.disband_clan() and not gone.owns("item_hut") and gone.tusks > 0 and gone.buy("item_hut") and gone.owns("item_hut")
	return disbanded and no_tent_first and founded and leader_no_hut and back.clan.name == "Tusks" and back.clan.rules == {"hunts": 5} \
		and back.clan.rating() == 100 + 20 + 50 + 200 and back.clan.achievements() == ["First hunt", "First boar caught", "First terminator"] \
		and back.clan.tier_name() == "New" and Progress.from_dict({}).clan == null


func _bad_data_falls_back() -> bool:
	var back := Progress.from_dict({"tusks": -5, "caught": "oops", "start_topup": true})
	var old := Progress.from_dict({"tusks": 12})  # a save from before the 50M start gets topped up once
	return back.tusks == 0 and back.caught.is_empty() and old.tusks == Progress.START_TUSKS and Progress.from_dict(old.to_dict()).tusks == Progress.START_TUSKS


func _free_for_testing_costs_nothing() -> bool:
	ShopCatalog.free_for_testing = true
	var progress := Progress.new()
	var ok := progress.buy("item_bow") and progress.buy("item_saddle_runner_grey") and progress.tusks == 0
	ShopCatalog.free_for_testing = false
	return ok


func _pick_helper_from_pen() -> bool:
	var progress := Progress.new()
	var empty_pen := not progress.buy("item_take_turkey") and progress.companion == ""
	progress.helpers = {"rooster": 1, "turkey": 2}
	var turkey := progress.buy("item_take_turkey") and progress.sold_out("item_take_turkey")
	var rooster := progress.buy("item_take_rooster") and not progress.sold_out("item_take_turkey")
	return empty_pen and turkey and rooster and Progress.from_dict(progress.to_dict()).companion == "rooster"


func _one_crewman_at_a_time() -> bool:
	var progress := Progress.new()
	progress.tusks = 1000
	var hired := progress.buy("item_porter") and progress.buy("item_trap_setter") and progress.buy("item_warrior")
	var on_hunt := progress.hunt_items()
	var first := hired and progress.owns("item_trap_setter") and progress.crew_pick() == "item_warrior" and on_hunt.has("item_warrior") \
		and not on_hunt.has("item_trap_setter") and on_hunt.has("item_porter") \
		and progress.team() == PackedStringArray(["Porter", "Trap setter", "Warrior"])
	var again := Progress.from_dict(progress.to_dict())
	return first and progress.buy("item_take_trap_setter") and progress.hunt_items().has("item_trap_setter") \
		and not progress.hunt_items().has("item_warrior") and again.crew_pick() == "item_warrior" and not Progress.new().buy("item_take_healer")


func _birds_and_upgrades() -> bool:
	var progress := Progress.new()
	progress.tusks = 10000
	var bird: bool = progress.buy("item_buy_rooster") and progress.helpers.get("rooster", 0) == 1 and progress.tusks == 10000 - 45
	for i in 9:
		progress.buy("item_up_backpack")
	progress.buy("item_up_bait_pouch")
	return bird and progress.level("item_up_backpack") == 8 and progress.slot_cap("bait") == ShopCatalog.SLOTS["bait"] + 1 \
		and Hunt.pocket_of("grass", 8) == 20 and Hunt.pocket_of("nothing", 8) == 0 \
		and not Progress.new().buy("item_buy_turkey")


func _lobby_picks_and_splits() -> bool:
	var me := {"name": "me", "clan": "tusks", "pass": true}
	var mate := {"name": "mate", "clan": "tusks", "pass": false}
	var friend := {"name": "friend", "clan": "", "pass": true}
	var stranger := {"name": "stranger", "clan": "", "pass": true}
	var circle := [me, mate, friend, stranger]
	var nobody_without_pass: bool = HuntLobby.entrants("private", mate, circle, PackedStringArray(["me"])).is_empty()
	var sizes := HuntLobby.split(range(9)).map(func(g: Array) -> int: return g.size())
	return HuntLobby.entrants("public", me, circle, PackedStringArray()).size() == 4 \
		and HuntLobby.entrants("clan", me, circle, PackedStringArray()) == [me, mate] \
		and HuntLobby.entrants("private", me, circle, PackedStringArray(["friend", "mate"])) == [me, friend] \
		and nobody_without_pass and sizes == [3, 3, 3] and HuntLobby.split([me]) == [[me]] \
		and HuntLobby.timer(5) == 10 and HuntLobby.timer(90) == 60


func _buy_weapon_once() -> bool:
	var progress := Progress.new()
	progress.tusks = 120
	var bought := progress.buy("item_sling")
	var twice := progress.buy("item_sling")
	var too_expensive := progress.buy("item_bow")  # 10 left, the bow costs 190
	return bought and not twice and not too_expensive and progress.tusks == 10 \
		and progress.owns("item_sling") and not progress.buy("item_unknown")


func _extra_spears_stop_at_two() -> bool:
	var progress := Progress.new()
	progress.tusks = 100
	var three := progress.buy("item_spear") and progress.buy("item_spear") and progress.buy("item_spear")
	var spears: bool = three and not progress.buy("item_spear") and progress.items["item_spear"] == 3 and progress.sold_out("item_spear")
	var arrows: bool = progress.buy("item_arrow") and progress.items["item_arrow"] == 6
	var kit: Dictionary = Progress.from_dict({}).items
	var old_save_kit: Dictionary = Progress.from_dict({"items": {"item_net": 1}}).items
	var kept: Dictionary = Progress.from_dict({"items": {"item_net": 1}, "kit": true}).items
	return spears and arrows and kit == ShopCatalog.STARTER_KIT and old_save_kit["item_net"] == 1 and kept == {"item_net": 1}


func _saddle_needs_caught_boar() -> bool:
	var progress := Progress.new()
	progress.tusks = 1100
	var locked := not progress.buy("item_saddle_runner_grey")
	progress.caught = {"runner_grey": 1}
	var young := not progress.buy("item_saddle_runner_grey")  # needs 45 hunts too
	progress.hunts = 45
	return locked and young and progress.tusks == 1100 and progress.buy("item_saddle_runner_grey") and progress.tusks == 100


func _hunt_brings_finds_home() -> bool:
	var progress := Progress.new()
	progress.materials = {"stick": 5}
	var hunt := Hunt.new()
	hunt.gather("stick")
	hunt.gather("frog")
	progress.add_hunt(hunt)
	return progress.materials == {"stick": 6, "frog": 1}


func _sell_whole_tusks_only() -> bool:
	var progress := Progress.new()
	progress.materials = {"stick": 30}
	var earned := progress.sell("stick", 30, 12)
	return earned == 2 and progress.tusks == 2 and progress.materials["stick"] == 6 and progress.sell("stick", 6, 12) == 0 \
		and progress.sell("feather", 50, 12) == 0


func _forge_takes_gifts_until_built() -> bool:
	var progress := Progress.new()
	progress.tusks = ShopCatalog.FORGE_COST + 500
	for i in ShopCatalog.FORGE_COST / 5000:
		progress.buy("item_forge_5000")
	return progress.forge_built() and not progress.buy("item_forge_100") and progress.tusks == 500 \
		and not progress.items.has("item_forge_5000")


func _quests_accept_progress_claim() -> bool:
	var board := QuestBoard.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	board.renew_if_due(1000, rng)
	var drawn := board.quests.size() == QuestBoard.POOL_SIZE and board.renews_at == 1000 + QuestBoard.RENEW_SECONDS
	var kinds := board.quests.map(func(q: Dictionary) -> String: return q["kind"])
	board.renew_if_due(2000, rng)
	var kept: bool = board.quests.map(func(q: Dictionary) -> String: return q["kind"]) == kinds
	board.quests = [{"kind": "catch", "amount": 2, "reward": 20, "have": 0, "state": "open"},
		{"kind": "stick", "amount": 12, "reward": 2, "have": 0, "state": "open"}]
	var progress := Progress.new()
	progress.quests = board
	var hunt := Hunt.new(2)
	hunt.record("common_brown", BoarOutcome.Kind.CAPTURED)
	progress.add_hunt(hunt)  # not accepted yet: does not count, and the open hunt quests are drawn again
	var redrawn := board.quests.filter(func(q: Dictionary) -> bool: return q["kind"] in QuestBoard.HUNT_KINDS).size() == QuestBoard.HUNT_SLOTS
	board.quests = [{"kind": "catch", "amount": 2, "reward": 20, "have": 0, "state": "open"},
		{"kind": "stick", "amount": 12, "reward": 2, "have": 0, "state": "open"},
		{"kind": "leader_kill", "amount": 1, "reward": 50, "have": 0, "state": "accepted"},
		{"kind": "melee", "amount": 1, "reward": 40, "have": 0, "state": "accepted"},
		{"kind": "bow", "amount": 1, "reward": 45, "have": 0, "state": "accepted"}]
	board.accept(0)
	board.accept(1)
	progress.add_hunt(hunt)
	var half := not board.can_claim(0, progress.materials)
	var special := Hunt.new(4)
	special.record("common_brown", BoarOutcome.Kind.DEAD, false, true)
	special.record("common_brown", BoarOutcome.Kind.DEAD)
	special.record("common_brown", BoarOutcome.Kind.CAPTURED)
	special.weapons_used = {"melee": true}
	special.returned = true
	progress.add_hunt(special)
	var rules: bool = board.quests[2]["have"] == 1 and board.quests[3]["have"] == 1 and board.quests[4]["have"] == 0
	progress.add_hunt(hunt)
	progress.materials = {"stick": 30}
	var before := progress.tusks
	var claimed := progress.claim_quest(0) and progress.claim_quest(1) and not progress.claim_quest(1)
	return drawn and kept and redrawn and rules and half and claimed and progress.tusks == before + 22 and progress.materials["stick"] == 18 \
		and board.claimed_count() == 2


func _hut_and_board_survive_save() -> bool:
	var progress := Progress.new()
	progress.hut_slot = 3
	progress.hut_variant = 4
	progress.forge = 1200
	progress.materials = {"frog": 5}
	progress.quests.renew_if_due(10)
	progress.quests.accept(1)
	var back := Progress.from_dict(JSON.parse_string(JSON.stringify(progress.to_dict())))
	var bad := Progress.from_dict({"hut_slot": 99, "quests": {"quests": [{"kind": "nope"}, 5]}})
	return back.hut_slot == 3 and back.hut_variant == 4 and back.forge == 1200 and back.materials == {"frog": 5} \
		and back.quests.quests.size() == QuestBoard.POOL_SIZE and back.quests.quests[1]["state"] == "accepted" \
		and back.quests.renews_at == progress.quests.renews_at and bad.hut_slot == -1 and bad.quests.quests.is_empty()


func _ride_a_saddled_boar() -> bool:
	var progress := Progress.new()
	var locked := not progress.buy("item_ride_armored_black")
	progress.items = {"item_saddle_runner_grey": 1, "item_saddle_armored_black": 1}
	var first := progress.riding() == "runner_grey"
	var picked := progress.buy("item_ride_armored_black") and progress.sold_out("item_ride_armored_black")
	var taken := progress.hunt_items()
	var back := Progress.from_dict(progress.to_dict())
	return locked and first and picked and taken.has("item_saddle_armored_black") and not taken.has("item_saddle_runner_grey") \
		and back.riding() == "armored_black"


func _leaf_bait_daily() -> bool:
	var progress := Progress.new()
	var first := progress.take_leaf_bait(100000)
	var again := progress.take_leaf_bait(100000 + 3600)
	var back: Progress = Progress.from_dict(progress.to_dict())
	var next: String = back.take_leaf_bait(100000 + ShopCatalog.LEAF_RESPAWN)
	return first != "" and again == "" and next != "" and back.leaf_taken_at > 100000


func _sell_birds_and_baits() -> bool:
	var progress := Progress.new()
	progress.helpers = {"rooster": 2}
	progress.items = {"item_mango": 3}
	progress.carried = {"item_mango": 3}
	var rate := ShopCatalog.sell_rate("cages", "rooster")
	var birds: bool = progress.sell("rooster", 1, rate.x, rate.y) == 12 and progress.helpers["rooster"] == 1
	rate = ShopCatalog.sell_rate("hunting_hut", "item_mango")
	var bait: bool = progress.sell("item_mango", 2, rate.x, rate.y) == 12 and progress.items["item_mango"] == 1
	return birds and bait and progress.carried["item_mango"] == 1 and ShopCatalog.sell_rate("pens", "grass") == Vector2i(6, 2)


func _gear_box_caps() -> bool:
	var progress := Progress.new()
	progress.items = {"item_spear": 2, "item_spear_wood": 1, "item_net": 3, "item_bow": 1, "item_club": 1, "item_acorns": 5,
		"item_pit": 2, "item_snare": 1, "item_feast": 1}
	var weapons := progress.carry("item_spear") == 2 and progress.carry("item_spear_wood") == 1 and progress.carry("item_net") == 3 \
		and progress.carry("item_bow") == 0 and progress.carry("item_club") == 1 and progress.slot_used("weapon") == 2
	for i in 5:
		progress.carry("item_acorns")
	var baits: bool = progress.carried["item_acorns"] == 3 and progress.in_box("item_acorns") == 2
	var traps := progress.carry("item_pit") == 1 and progress.carry("item_snare") == 0
	var taken := progress.hunt_items()
	var hunt_kit: bool = taken["item_bow"] == 0 and taken["item_feast"] == 1 and taken["item_acorns"] == 3
	progress.store("item_net")
	var swapped := progress.carry("item_bow") == 1
	progress.items["item_porter"] = 1
	var helped := progress.carry("item_acorns") == 2 and progress.carry("item_snare") == 1 and progress.carry("item_pit") == 0
	var fresh := Progress.from_dict({})
	return weapons and baits and traps and hunt_kit and swapped and helped and fresh.carried.get("item_net") == 1 and fresh.carried.get("item_spear") == 1


func _rare_birds_stats_and_kiwi_quest() -> bool:
	var progress := Progress.new()
	var hunt := Hunt.new(1)
	hunt.helpers_caught = {"rooster": 2, "kiwi": 1}
	hunt.scouted = true
	hunt.rare_seen.append("kiwi")
	progress.add_hunt(hunt)
	var kiwi_quests: Array = progress.quests.quests.filter(func(q: Dictionary) -> bool: return q["kind"] == "kiwi")
	var again := Progress.from_dict(progress.to_dict())
	var sold: int = again.sell("kiwi", 1, 1, ShopCatalog.sell_rate("cages", "kiwi").y)
	return again.bird_stats == {"rooster": 2, "kiwi": 1, "turkey_hunts": 1} and again.quests.kiwi_seen and kiwi_quests.size() == 1 and kiwi_quests[0]["state"] == "open" \
			and sold == 30 and ShopCatalog.SELL["cages"].keys().all(func(id: String) -> bool: return id in ShopCatalog.BIRD_IDS)


func _achievements_count_and_reward() -> bool:
	var progress := Progress.new()
	progress.items["item_net"] = 5
	progress.stats["net"] = 249
	var hunt := Hunt.new(1)
	hunt.record("common_brown", BoarOutcome.Kind.CAPTURED)
	hunt.record("common_brown", BoarOutcome.Kind.DEAD)
	hunt.kills_by = {"bow": 1}
	hunt.used_items = {"item_water": 2, "item_stew": 1}
	hunt.gathered = {"stone": 3}
	progress.add_hunt(hunt)
	var first: bool = progress.last_achieved == ["quiet_hunter"] and progress.stats["kill_bow"] == 1 and progress.stats["water"] == 2 \
		and progress.stats["food"] == 1 and progress.stats["stone"] == 3 and progress.stats["loot"] == 3
	progress.add_hunt(Hunt.new(1))
	var extra: bool = progress.last_achieved.is_empty() and progress.sold_out("item_net") == false
	var back := Progress.from_dict(progress.to_dict())
	return first and extra and back.achieved == ["quiet_hunter"] and back.stats["net"] == 250


func _difficulty_steps() -> bool:
	var Difficulty = load("res://game/features/boar/public/difficulty.gd")
	return Difficulty.scale(49) == 1.0 and is_equal_approx(Difficulty.scale(50), 1.1) and is_equal_approx(Difficulty.scale(120), 1.2) \
		and Difficulty.scaled(3, 1.0) == 3 and Difficulty.scaled(3, 1.1) == 4 and Difficulty.scaled(20, 1.1) == 22
