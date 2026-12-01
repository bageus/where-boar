extends RefCounted

## Numbers and timers of the forge upgrades (issue #11): booster, jumper, war cry, ram shield and the stun spark.
## ASSUMPTION numbers (D013).

## The booster builds speed from 1x to BOOST_MAX over BOOST_SECONDS of running; stopping or hitting a wall resets it.
const BOOST_MAX := 1.7
const BOOST_SECONDS := 4.0
## The jumper's long jump: forward speed and rise, m/s.
const JUMP_FORWARD := 9.0
const JUMP_RISE := 6.5
## War cry: reach, cooldown, stun of a boar and the most a terminator is stunned (the roll picks 0..max).
const CRY_RADIUS := 15.0
const CRY_COOLDOWN := 15.0
const BOAR_STUN := 10.0
const TERMINATOR_STUN := 3.0
## Stun sling spark: reach, cooldown, stun of a boar and of a terminator.
const SPARK_RANGE := 40.0
const SPARK_COOLDOWN := 3.0
const SPARK_STUN := 5.0
const SPARK_TERMINATOR_STUN := 2.0
## Ram shield: the least speed that rams, the push and the damage; one ram per RAM_COOLDOWN.
const RAM_MIN_SPEED := 5.5
const RAM_IMPULSE := 14.0
const RAM_DAMAGE := 1
const RAM_COOLDOWN := 0.8
## The spear thrower's spear speed, m/s.
const THROWER_SPEED := 40.0

var _run := 0.0
var cry_wait := 0.0
var spark_wait := 0.0
var ram_wait := 0.0


func tick(delta: float) -> void:
	cry_wait = maxf(0.0, cry_wait - delta)
	spark_wait = maxf(0.0, spark_wait - delta)
	ram_wait = maxf(0.0, ram_wait - delta)


## Speed factor of the booster this frame; running keeps building it, stopping or a wall drops it to 1.
func boost(delta: float, running: bool, blocked: bool) -> float:
	_run = _run + delta if running and not blocked else 0.0
	return lerpf(1.0, BOOST_MAX, minf(1.0, _run / BOOST_SECONDS))


## Seconds a boar (or a terminator, rolled 0..1) stays stunned by a war cry.
static func cry_stun(terminator: bool, roll: float) -> float:
	return TERMINATOR_STUN * roll if terminator else BOAR_STUN


## True once when the cry or spark is ready; starts its cooldown.
func use_cry() -> bool:
	if cry_wait > 0.0:
		return false
	cry_wait = CRY_COOLDOWN
	return true


func use_spark() -> bool:
	if spark_wait > 0.0:
		return false
	spark_wait = SPARK_COOLDOWN
	return true


func use_ram() -> bool:
	if ram_wait > 0.0:
		return false
	ram_wait = RAM_COOLDOWN
	return true
