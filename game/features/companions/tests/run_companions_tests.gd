extends SceneTree

const CompanionRules = preload("res://game/features/companions/public/companion_rules.gd")
const RareBirds = preload("res://game/features/companions/public/rare_birds.gd")


func _init() -> void:
	var failures := 0
	failures += _check(_rooster_lands_behind_herd(), "rooster lands behind the herd, away from the hunter")
	failures += _check(_nearest_group_is_targeted(), "the group nearest the hunter is targeted")
	failures += _check(_rare_conditions(), "golden birds need 100 catches and none caught yet; falcon needs 100 turkey hunts; crows only with the dead")
	failures += _check(_kiwi_takes_a_third(), "the kiwi takes a third of each pocket, rounded down, one per pass")
	print("companions tests: %d failure(s)" % failures)
	quit(1 if failures else 0)


func _check(ok: bool, name: String) -> int:
	if not ok:
		push_error("FAIL: " + name)
	return 0 if ok else 1


func _rooster_lands_behind_herd() -> bool:
	var spot := CompanionRules.drive_point(Vector2(0, -10), Vector2(0, 10))
	return spot.is_equal_approx(Vector2(0, -10 - CompanionRules.DRIVE_DISTANCE))


func _nearest_group_is_targeted() -> bool:
	var boars: Array[Vector2] = [Vector2(0, 0), Vector2(2, 0), Vector2(30, 30)]
	return CompanionRules.target_group_centre(boars, Vector2(0, 10), 8.0).is_equal_approx(Vector2(1, 0))


func _rare_conditions() -> bool:
	var fresh := RareBirds.eligible({}, false)
	var stats := {"rooster": 100, "turkey_hunts": 100, "falcon": 100, "crow": 100}
	var later := RareBirds.eligible(stats, false)
	var dead := RareBirds.eligible(stats, true)
	var caught := RareBirds.eligible({"rooster": 100, "golden_rooster": 1}, false)
	return fresh == ["kiwi"] and "golden_rooster" in later and "falcon" in later and "golden_falcon" in later \
			and not "golden_turkey" in later and not "crow" in later and dead == ["crow", "golden_crow"] and not "golden_rooster" in caught


func _kiwi_takes_a_third() -> bool:
	var goals := RareBirds.kiwi_goals({"grass": 12, "larva": 4, "frog": 6, "bait": 5, "tiny": 2})
	var pass_ := RareBirds.kiwi_pass(goals, RandomNumberGenerator.new())
	pass_.sort()
	return goals == {"grass": 4, "larva": 1, "frog": 2, "bait": 1} and pass_ == ["bait", "frog", "grass", "larva"]
