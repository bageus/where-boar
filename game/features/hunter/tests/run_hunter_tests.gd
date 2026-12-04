extends SceneTree

const Stamina = preload("res://game/features/hunter/domain/stamina.gd")
const Loadout = preload("res://game/features/hunter/domain/loadout.gd")
const Health = preload("res://game/features/hunter/domain/health.gd")
const ForgeTools = preload("res://game/features/hunter/domain/forge_tools.gd")
const Ride = preload("res://game/features/hunter/domain/ride.gd")
const BoarTypes = preload("res://game/features/boar/public/boar_types.gd")
const RadialMenu = preload("res://game/features/hunter/presentation/radial_menu.gd")
const Landing = preload("res://game/features/hunter/presentation/landing.gd")


func _init() -> void:
	var failures := 0
	failures += _check(_upgrades_raise_caps(), "quiver, pouch and spear lashing raise the carry caps (#141)")
	failures += _check(_sprint_drains_stamina(), "sprint drains stamina")
	failures += _check(_walking_restores_stamina(), "walking restores stamina")
	failures += _check(_empty_stamina_locks_sprint_until_recovered(), "empty stamina locks sprint until 20")
	failures += _check(_lunge_costs_stamina(), "lunge costs 25 and fails without stamina")
	failures += _check(_spear_throw_and_pick(), "spear is thrown once and picked up again")
	failures += _check(_nets_run_out(), "nets run out and can be picked up")
	failures += _check(_health_runs_down_to_zero(), "damage lowers health and stops at zero")
	failures += _check(_clan_stew_boosts_stamina_and_speed(), "the clan stew raises max stamina and on-foot speed by its shares")
	failures += _check(_forge_armor_takes_damage_first(), "the best forge armor owned takes damage before health")
	failures += _check(_bought_weapons_unlock(), "bought weapons unlock; arrows run out")
	failures += _check(_weapon_limit(), "three weapons besides the knife; the net does not count")
	failures += _check(_bait_strongest_first(), "bait is placed strongest first and counted as used")
	failures += _check(_traps_cycle_and_run_out(), "the active trap is placed, then the next in stock")
	failures += _check(_sling_stones_run_out_and_refill(), "sling stones run out, piles refill them, a new hunt restores the pouch")
	failures += _check(_meal_and_water(), "one of each meal kind stacks on max stamina; water sips restore it")
	failures += _check(_porter_and_any_trap(), "porter adds nets and arrows; any trap in stock can be set")
	failures += _check(_trap_carry_caps(), "one trap of each type alone, three with a helper")
	failures += _check(_ride_by_mount_type(), "mount type sets speed and perk; only the stab works when riding")
	failures += _check(_saddles_from_items(), "saddled mount types come from camp items")
	failures += _check(_forge_tools(), "forge upgrades: booster ramps and resets, war cry stuns, spark and cry recharge, thrower spears, shock armor")
	failures += _check(_radial_choice(), "the ring menu picks the choice the mouse points at")
	failures += _check(_stuck_item_rides_nearest_bone(), "a stuck arrow rides the boar's nearest bone")
	print("hunter tests: %d failure(s)" % failures)
	quit(1 if failures else 0)


func _check(ok: bool, name: String) -> int:
	if not ok:
		push_error("FAIL: " + name)
	return 0 if ok else 1


func _sprint_drains_stamina() -> bool:
	var stamina := Stamina.new()
	return stamina.tick(1.0, true) and is_equal_approx(stamina.value, 98.0)


func _walking_restores_stamina() -> bool:
	var stamina := Stamina.new()
	stamina.value = 50.0
	return not stamina.tick(1.0, false) and is_equal_approx(stamina.value, 52.6)


func _empty_stamina_locks_sprint_until_recovered() -> bool:
	var stamina := Stamina.new()
	stamina.tick(100.0, true)
	var emptied := stamina.value == 0.0
	var locked := not stamina.tick(1.0, true)
	var still_locked := not stamina.tick(0.1, true)
	stamina.tick(8.0, false)
	return emptied and locked and still_locked and stamina.tick(0.1, true)


func _lunge_costs_stamina() -> bool:
	var stamina := Stamina.new()
	var first := stamina.try_lunge()
	stamina.value = 10.0
	var weak := stamina.try_lunge()  # short of stamina: a weaker lunge, stamina to 0
	return is_equal_approx(first, 1.0) and is_equal_approx(weak, 0.4) and stamina.value == 0.0


func _spear_throw_and_pick() -> bool:
	var loadout := Loadout.new()
	var thrown := loadout.throw_spear()
	var again := loadout.throw_spear()
	loadout.pick_spear()
	var single := thrown and not again and loadout.spear_in_hand
	var armed := Loadout.new()
	armed.equip({"item_spear": 5})
	var lost_none := armed.used.is_empty()
	var three := armed.spears == 3 and armed.throw_spear() and armed.throw_spear() and armed.throw_spear()
	var empty := not armed.throw_spear()
	for i in 4:
		armed.pick_spear()
	var mixed := Loadout.new()
	mixed.equip({"item_spear": 1, "item_spear_bone": 1, "item_spear_wood": 2})
	var order: bool = mixed.spear_kinds == ["flint", "bone", "wood"]
	mixed.throw_spear()
	mixed.throw_spear()
	var bone_gone: bool = mixed.thrown_kind == "bone" and mixed.used == {"item_spear": 1, "item_spear_bone": 1}
	mixed.pick_spear("bone")
	mixed.pick_spear("flint")
	return single and three and empty and armed.spears == 3 and lost_none and armed.used.is_empty() \
			and order and bone_gone and mixed.spear_kinds == ["flint", "bone", "wood"] and mixed.used.is_empty()


func _nets_run_out() -> bool:
	var loadout := Loadout.new()
	loadout.equip({"item_net": 9})
	var capped := loadout.nets == Loadout.NET_CAP
	for i in Loadout.NET_CAP:
		loadout.throw_net()
	var empty := not loadout.throw_net()
	loadout.pick_net()
	# Two nets left on the map are lost from camp stock (owner, 2026-10-27).
	return capped and empty and loadout.nets == 1 and loadout.used == {"item_net": 2}


func _health_runs_down_to_zero() -> bool:
	var health := Health.new()
	health.take(30)
	var hurt := health.value == 70 and not health.is_down()
	health.take(500)
	return hurt and health.value == 0 and health.is_down()


func _clan_stew_boosts_stamina_and_speed() -> bool:
	var stamina := Stamina.new()
	stamina.eat(20.0)
	stamina.boost(0.15)
	var ride := Ride.new()
	ride.foot_scale = 1.05
	var health := Health.new()
	health.blessing = 0.25  # the shaman's blessing
	health.eat(20)
	return health.max_value == 150 and health.value == 150 and is_equal_approx(stamina.max_value, 138.0) and stamina.value == stamina.max_value and is_equal_approx(ride.speed(4.0), 4.2)


func _forge_armor_takes_damage_first() -> bool:
	var loadout := Loadout.new()
	loadout.equip({"item_armor": 1, "item_armor_shock": 1})
	var health := Health.new()
	health.armor = loadout.armor
	health.take(250)
	var shielded := health.value == 100 and health.armor == 50
	health.take(80)
	return shielded and health.armor == 0 and health.value == 70


func _weapon_limit() -> bool:
	var loadout := Loadout.new()
	loadout.equip({"item_bow": 1, "item_club": 1, "item_sling": 1})
	return loadout.has(Loadout.Weapon.SPEAR) and loadout.has(Loadout.Weapon.CLUB) and loadout.has(Loadout.Weapon.SLING) \
		and not loadout.has(Loadout.Weapon.BOW) and loadout.has(Loadout.Weapon.NET) and loadout.has(Loadout.Weapon.KNIFE)


func _bought_weapons_unlock() -> bool:
	var loadout := Loadout.new()
	var locked := not loadout.has(Loadout.Weapon.BOW) and not loadout.shoot_arrow()
	loadout.equip({"item_bow": 1, "item_club": 0, "item_arrow": 5})
	for i in 5:
		loadout.shoot_arrow()
	return locked and loadout.has(Loadout.Weapon.BOW) and not loadout.has(Loadout.Weapon.CLUB) \
		and loadout.has(Loadout.Weapon.SPEAR) and loadout.has(Loadout.Weapon.KNIFE) and not loadout.shoot_arrow() \
		and loadout.used == {"item_arrow": 5}


func _bait_strongest_first() -> bool:
	var loadout := Loadout.new()
	loadout.equip({"item_acorns": 1, "item_apple": 1})
	var first := loadout.place_bait()
	var second := loadout.place_bait()
	return first == "item_apple" and second == "item_acorns" and loadout.place_bait() == "" \
		and loadout.used == {"item_apple": 1, "item_acorns": 1}


func _traps_cycle_and_run_out() -> bool:
	var loadout := Loadout.new()
	loadout.equip({"item_snare": 1, "item_cage": 1})
	loadout.trap_id = "item_cage"
	return loadout.place_trap() == "item_cage" and loadout.place_trap() == "item_snare" and loadout.place_trap() == "" \
		and loadout.used == {"item_snare": 1, "item_cage": 1}


func _sling_stones_run_out_and_refill() -> bool:
	var loadout := Loadout.new()
	loadout.equip({"item_sling": 1, "item_stone": 2})
	loadout.sling_stone()
	loadout.sling_stone()
	var empty := not loadout.sling_stone()
	loadout.pick_stones(Loadout.STONE_CAP + 5)
	# Found stones beyond the two spent go into camp stock (used below zero), up to the pouch cap.
	return empty and loadout.stones == Loadout.STONE_CAP and loadout.used == {"item_stone": 2 - Loadout.STONE_CAP}


func _meal_and_water() -> bool:
	var loadout := Loadout.new()
	loadout.equip({"item_stew": 2, "item_feast": 1, "item_water_bag": 1, "item_water": 2})
	var stamina := Stamina.new()
	var meals := loadout.eat_meals()
	stamina.eat(meals.x)
	var health := Health.new()
	health.eat(int(meals.y))
	health.take(200)
	health.heal(500)
	var fed := is_equal_approx(stamina.max_value, 170.0) and is_equal_approx(stamina.value, 170.0) and health.value == 140
	stamina.value = 0.0
	stamina.drink(40.0)
	for i in 2:
		loadout.drink()
	return fed and is_equal_approx(stamina.value, 40.0) and not loadout.drink() \
		and loadout.used == {"item_feast": 1, "item_stew": 1, "item_water": 2} and loadout.eat_meals() == Vector2.ZERO


func _porter_and_any_trap() -> bool:
	var loadout := Loadout.new()
	loadout.equip({"item_porter": 1, "item_cage": 1, "item_net": 9, "item_arrow": 30})
	return loadout.nets == Loadout.NET_CAP + 2 and loadout.arrows == Loadout.ARROW_CAP + 6 \
		and loadout.place_any_trap() == "item_cage" and loadout.place_any_trap() == ""


func _upgrades_raise_caps() -> bool:
	var loadout := Loadout.new()
	loadout.equip({"item_up_quiver": 2, "item_up_pouch": 3, "item_up_spear_rack": 1, "item_spear": 9, "item_arrow": 99, "item_stone": 99})
	return loadout.arrows == Loadout.ARROW_CAP + 2 and loadout.stones == Loadout.STONE_CAP + 3 \
		and loadout.max_spears == Loadout.MAX_SPEARS + 1 and loadout.spears == Loadout.MAX_SPEARS + 1


func _trap_carry_caps() -> bool:
	var alone := Loadout.new()
	alone.equip({"item_snare": 5, "item_pit": 2})
	var helped := Loadout.new()
	helped.equip({"item_trap_setter": 1, "item_snare": 5, "item_pit": 2})
	return alone.traps["item_snare"] == 1 and alone.traps["item_pit"] == 1 \
		and helped.traps["item_snare"] == 3 and helped.traps["item_pit"] == 2


func _ride_by_mount_type() -> bool:
	var ride := Ride.new()
	var on_foot := ride.speed(4.0) == 4.0 and ride.allows(Loadout.Weapon.NET, false)
	ride.mount(BoarTypes.find("armored_black"))
	var armored := ride.shrugs_off_knock() and not ride.rams() and ride.speed(4.0) == 6.5
	ride.mount(BoarTypes.find("aggressive_red"))
	var angry := ride.rams() and not ride.shrugs_off_knock()
	var stab_only := ride.allows(Loadout.Weapon.SPEAR, true) and ride.allows(Loadout.Weapon.CLUB, false) \
		and ride.allows(Loadout.Weapon.SLING, false)
	var unseated := ride.is_unseated_by(BoarTypes.find("armored_black")) \
		and ride.is_unseated_by(BoarTypes.find("common_brown"))
	ride.dismount()
	unseated = unseated and not ride.is_unseated_by(BoarTypes.find("common_brown"))
	ride.dismount()
	return on_foot and armored and angry and unseated and stab_only and not ride.is_riding()


func _saddles_from_items() -> bool:
	var loadout := Loadout.new()
	loadout.equip({"item_saddle_aggressive_red": 1, "item_saddle_runner_grey": 0})
	return loadout.saddled == ["aggressive_red"]


func _radial_choice() -> bool:
	# Four choices: top, right, bottom, left (screen y grows down).
	return RadialMenu.choice_at(Vector2(0, -100), 4) == 0 and RadialMenu.choice_at(Vector2(100, 10), 4) == 1 \
		and RadialMenu.choice_at(Vector2(0, 100), 4) == 2 and RadialMenu.choice_at(Vector2(-100, 0), 4) == 3 \
		and RadialMenu.choice_at(Vector2(5, 5), 4) == -1


func _forge_tools() -> bool:
	var tools := ForgeTools.new()
	var start := tools.boost(0.1, true, false)
	var fast := tools.boost(ForgeTools.BOOST_SECONDS, true, false)
	var reset := tools.boost(0.1, true, true)
	var stunned := ForgeTools.cry_stun(false, 0.9) == 10.0 and ForgeTools.cry_stun(true, 0.5) == 1.5 and ForgeTools.cry_stun(true, 1.0) <= 3.0
	var waits := tools.use_cry() and not tools.use_cry() and tools.use_spark() and not tools.use_spark()
	tools.tick(ForgeTools.CRY_COOLDOWN)
	var loadout := Loadout.new()
	loadout.equip({"item_booster": 1, "item_jump": 1, "item_stun_sling": 1, "item_spear_iron": 2, "item_armor_shock": 1})
	return start < 1.1 and is_equal_approx(fast, ForgeTools.BOOST_MAX) and reset == 1.0 and stunned and waits and tools.use_cry() \
		and loadout.tool == "item_booster" and loadout.shock_armor and loadout.stun_sling and loadout.has(Loadout.Weapon.SLING) \
		and loadout.spear_kind == "iron" and Loadout.SPEAR_DAMAGE["iron"] == 3


func _stuck_item_rides_nearest_bone() -> bool:
	var boar := Node3D.new()
	root.add_child(boar)
	var skeleton := Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	boar.add_child(skeleton)
	skeleton.add_bone("hips")
	skeleton.add_bone("head")
	skeleton.set_bone_rest(1, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 1.0)))
	skeleton.reset_bone_poses()
	var socket := Landing._nearest_bone(boar, Vector3(0.1, 0.0, 0.9))
	var again := Landing._nearest_bone(boar, Vector3(0.0, 0.2, 1.1))
	var bare := Node3D.new()
	var ok: bool = socket is BoneAttachment3D and socket.bone_idx == 1 and again == socket \
			and socket.transform.origin.is_equal_approx(Vector3(0.0, 0.0, 1.0)) \
			and Landing._nearest_bone(bare, Vector3.ZERO) == bare
	boar.free()
	bare.free()
	return ok
