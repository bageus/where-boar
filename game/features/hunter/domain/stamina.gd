extends RefCounted

## Hunter stamina: sprint and lunge spend it, anything else restores it (M001).
## Numbers are ASSUMPTION (D013), balanced in phase 2.

const MAX := 100.0
## Owner asked for 2 per second of running (playtest 2026-10-27).
const SPRINT_COST := 2.0
const LUNGE_COST := 25.0
## Owner 2026-12-02: recovers 30% faster than running spends it.
const REGEN := SPRINT_COST * 1.3
## After running dry, sprint stays locked until stamina is back to this value.
const RECOVER_AT := 20.0

## MAX plus the meal eaten before the hunt (M012).
var max_value := MAX
var value := MAX
var _exhausted := false


## Advances stamina by delta seconds and returns whether the hunter sprints this tick.
func tick(delta: float, wants_sprint: bool) -> bool:
	if wants_sprint and not _exhausted:
		value = maxf(0.0, value - SPRINT_COST * delta)
		_exhausted = value == 0.0
		return true
	value = minf(max_value, value + REGEN * delta)
	if value >= RECOVER_AT:
		_exhausted = false
	return false


## Spends stamina for a lunge: all of it when short, so the lunge is weaker (owner 2026-12-03).
## Returns the strength 0..1 (0 = nothing left, the caller makes a plain jump).
func try_lunge() -> float:
	var spent := minf(value, LUNGE_COST)
	value -= spent
	return spent / LUNGE_COST


## A camp meal raises the maximum for this hunt and starts it full (M012).
func eat(bonus: float) -> void:
	max_value = MAX + bonus
	value = max_value


## The clan stew (issue #23) raises this hunt's maximum by a share and starts it full.
func boost(share: float) -> void:
	max_value *= 1.0 + share
	value = max_value


## A sip from the water bag restores stamina at once, even mid-sprint (M012).
func drink(amount: float) -> void:
	value = minf(max_value, value + amount)
	if value >= RECOVER_AT:
		_exhausted = false
