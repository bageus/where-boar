extends SceneTree

const CyborgRules = preload("res://game/features/boar/domain/cyborg.gd")


func _init() -> void:
	var failures := 0
	failures += _check(_armor_soaks_before_health(), "armour soaks hits before health")
	failures += _check(_slower_than_hunter(), "cyborg is slower than the walking hunter")
	failures += _check(_turret_clamped_to_90(), "turret aim is clamped to 90 degrees each side")
	failures += _check(_cannon_cooldown(), "cannon fires once, then waits 2-3 s")
	failures += _check(_machinegun_bursts(), "machinegun fires a burst of rounds")
	failures += _check(_seen_hiding_is_searched(), "hunter seen hiding is searched for at the spot, found up close")
	failures += _check(_gives_up_after_search(), "cyborg gives up after searching and patrols")
	failures += _check(_hit_makes_it_hunt(), "a hit turns a patrolling cyborg toward the shooter")
	failures += _check(_point_blank_fires_burst(), "kicked up close it hunts and fires a full burst")
	failures += _check(_marks_follow_certainty(), "magnifier while searching, ? while unsure or just lost, eye while hunting")
	print("cyborg tests: %d failure(s)" % failures)
	quit(1 if failures else 0)


func _check(ok: bool, name: String) -> int:
	if not ok:
		push_error("FAIL: " + name)
	return 0 if ok else 1


func _armor_soaks_before_health() -> bool:
	var c := CyborgRules.new(CyborgRules.Gun.CANNON, 30, 50)
	c.take_hit(20)
	var first := c.armor == 10 and c.health == 50
	c.take_hit(20)
	var second := c.armor == 0 and c.health == 40
	c.take_hit(100)
	return first and second and c.is_dead()


func _slower_than_hunter() -> bool:
	return CyborgRules.CHASE_SPEED < 4.0


func _turret_clamped_to_90() -> bool:
	var side := CyborgRules.turret_target(Vector2.ZERO, Vector2.RIGHT, Vector2(0, 5))
	var behind := CyborgRules.turret_target(Vector2.ZERO, Vector2.RIGHT, Vector2(-5, 1))
	return is_equal_approx(side, PI / 2) and is_equal_approx(absf(behind), PI / 2)


func _chasing(gun: CyborgRules.Gun) -> CyborgRules:
	var c := CyborgRules.new(gun, 10, 10)
	c.think(CyborgRules.NOTICE_TIME, Vector2.ZERO, Vector2(10, 0), true)
	return c


func _cannon_cooldown() -> bool:
	var c := _chasing(CyborgRules.Gun.CANNON)
	var shots := 0
	for i in 19:  # 1.9 s at 0.1
		shots += c.update_turret(0.1, Vector2.ZERO, Vector2.RIGHT, Vector2(10, 0), 0.0)
	var later := 0
	for i in 15:
		later += c.update_turret(0.1, Vector2.ZERO, Vector2.RIGHT, Vector2(10, 0), 0.0)
	return shots == 1 and later == 1


func _machinegun_bursts() -> bool:
	var c := _chasing(CyborgRules.Gun.MACHINEGUN)
	var shots := 0
	for i in 30:
		shots += c.update_turret(0.05, Vector2.ZERO, Vector2.RIGHT, Vector2(10, 0), 0.0)
	return shots == CyborgRules.BURST_ROUNDS


func _seen_hiding_is_searched() -> bool:
	var c := _chasing(CyborgRules.Gun.CANNON)
	var target := c.think(0.1, Vector2.ZERO, Vector2(12, 0), false)  # stepped into a bush
	var searching := c.state == CyborgRules.State.SEARCH and target == Vector2(10, 0)
	c.think(0.1, Vector2(11, 0), Vector2(12, 0), false)
	return searching and c.state == CyborgRules.State.CHASE


func _gives_up_after_search() -> bool:
	var c := _chasing(CyborgRules.Gun.CANNON)
	c.think(0.1, Vector2.ZERO, Vector2(30, 0), false)
	for i in 100:
		c.think(0.1, Vector2(10, 0), Vector2(30, 0), false)
	return c.state == CyborgRules.State.PATROL and c.speed() == CyborgRules.PATROL_SPEED


func _hit_makes_it_hunt() -> bool:
	var c := CyborgRules.new(CyborgRules.Gun.CANNON, 10, 10)
	c.take_hit(1, Vector2(5, 5))
	return c.state == CyborgRules.State.SEARCH and c.last_seen == Vector2(5, 5)


func _marks_follow_certainty() -> bool:
	var c := CyborgRules.new(CyborgRules.Gun.CANNON, 10, 10)
	var patrol := c.mark() == CyborgRules.Mark.SEARCH
	var stands := c.think(0.5, Vector2.ZERO, Vector2(10, 0), true) == Vector2.INF
	var doubt := c.state == CyborgRules.State.NOTICE and c.mark() == CyborgRules.Mark.DOUBT
	c.think(0.6, Vector2.ZERO, Vector2(10, 0), true)
	var sure := c.state == CyborgRules.State.CHASE and c.mark() == CyborgRules.Mark.SURE
	c.think(0.1, Vector2.ZERO, Vector2(10, 0), false)
	var lost := c.mark() == CyborgRules.Mark.DOUBT
	c.think(CyborgRules.DOUBT_TIME, Vector2.ZERO, Vector2(10, 0), false)
	return patrol and stands and doubt and sure and lost and c.mark() == CyborgRules.Mark.SEARCH


func _point_blank_fires_burst() -> bool:
	var c := CyborgRules.new(CyborgRules.Gun.MACHINEGUN, 10, 10)
	c.point_blank(Vector2(2, 0))
	var shots := 1  # the scene fires the first round itself
	for i in 20:
		shots += c.update_turret(0.05, Vector2.ZERO, Vector2.RIGHT, Vector2(2, 0), 0.0)
	return c.state == CyborgRules.State.CHASE and shots == CyborgRules.BURST_ROUNDS
