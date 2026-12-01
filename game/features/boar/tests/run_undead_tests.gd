extends SceneTree

const Undead = preload("res://game/features/boar/domain/undead.gd")


func _init() -> void:
	var failures := 0
	failures += _check(_plain_weapons_do_nothing(), "plain weapons never hurt the undead")
	failures += _check(_enchanted_brings_down_then_it_rises(), "enchanted hits bring it down, then it rises with full health")
	failures += _check(_slower_than_hunter_and_strikes_in_reach(), "slower than the walking hunter, strikes only in reach and not while rising")
	print("undead tests: %d failure(s)" % failures)
	quit(1 if failures else 0)


func _check(ok: bool, name: String) -> int:
	if not ok:
		push_error("FAIL: " + name)
	return 0 if ok else 1


func _risen(kind: Undead.Kind) -> Undead:
	var u := Undead.new(kind)
	u.tick(Undead.RISE_SECONDS)
	return u


func _plain_weapons_do_nothing() -> bool:
	var u := _risen(Undead.Kind.SKELETON)
	return not u.take_hit(100, false) and u.health == Undead.STATS[Undead.Kind.SKELETON]["health"] and not u.down


func _enchanted_brings_down_then_it_rises() -> bool:
	var ok := true
	for kind in [Undead.Kind.SKELETON, Undead.Kind.ZOMBIE]:
		var u := _risen(kind)
		var hp: int = Undead.STATS[kind]["health"]
		ok = ok and not u.take_hit(hp - 1, true) and u.take_hit(1, true) and u.down
		ok = ok and not u.tick(Undead.STATS[kind]["revive"] - 0.1) and u.down
		ok = ok and u.tick(0.2) and not u.down and u.health == hp and u.rising()
	return ok


func _slower_than_hunter_and_strikes_in_reach() -> bool:
	var u := Undead.new(Undead.Kind.ZOMBIE)
	var early := u.strike(0.5) or u.take_hit(99, true)  # still rising: no strike, no damage
	u.tick(Undead.RISE_SECONDS)
	var far := u.strike(Undead.REACH + 1.0)
	var near := u.strike(1.0)
	var again := u.strike(1.0)  # waits for the pause
	u.tick(Undead.STRIKE_GAP)
	return not early and not far and near and not again and u.strike(1.0) \
			and Undead.new(Undead.Kind.SKELETON).speed() < 4.0
