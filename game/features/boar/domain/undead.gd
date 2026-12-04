class_name Undead
extends RefCounted

## Skeleton or zombie raised by the invasion (issue #55): it hunts the hunter on foot and cannot be killed for good.
## Only an enchanted weapon (bought at the shaman hut) hurts it; at zero health a skeleton crumbles to bones and a
## zombie falls, and after a few seconds it rises again with full health. Engine-light: the scene feeds time and hits.

enum Kind { SKELETON, ZOMBIE }

## ASSUMPTION (D013): hits an enchanted weapon needs, walking speed (m/s), bite damage and the pause before it rises.
const STATS := {
	Kind.SKELETON: {"health": 4, "speed": 3.2, "damage": 8, "revive": 3.0},
	Kind.ZOMBIE: {"health": 6, "speed": 2.0, "damage": 12, "revive": 5.0},
}
## Strike reach and the pause between strikes, metres and seconds (ASSUMPTION).
const REACH := 1.8
const STRIKE_GAP := 1.2
## Seconds spent climbing out of the ground before it can strike or be hit.
const RISE_SECONDS := 1.5

var kind: Kind
var health: int
var down := false
var _revive_left := 0.0
var _full := 0
var _rise_left := RISE_SECONDS
var _strike_wait := 0.0


## p_health: full health when scaled up by difficulty (-1 keeps the table value).
func _init(p_kind: Kind, p_health := -1) -> void:
	kind = p_kind
	_full = p_health if p_health > 0 else STATS[kind]["health"]
	health = _full


func rising() -> bool:
	return _rise_left > 0.0


## A hit: plain weapons do nothing. True when it brought the undead down.
func take_hit(damage: int, enchanted: bool) -> bool:
	if down or rising() or not enchanted:
		return false
	health = maxi(0, health - damage)
	down = health == 0
	_revive_left = STATS[kind]["revive"]
	return down


## One step of time. Returns true on the step it rises again.
func tick(delta: float) -> bool:
	_rise_left = maxf(0.0, _rise_left - delta)
	_strike_wait = maxf(0.0, _strike_wait - delta)
	if not down:
		return false
	_revive_left -= delta
	if _revive_left > 0.0:
		return false
	down = false
	health = _full
	_rise_left = RISE_SECONDS
	return true


## True when it is close enough to strike and ready to; starts the pause.
func strike(distance: float) -> bool:
	if down or rising() or _strike_wait > 0.0 or distance > REACH:
		return false
	_strike_wait = STRIKE_GAP
	return true


func speed() -> float:
	return STATS[kind]["speed"]


func damage() -> int:
	return STATS[kind]["damage"]
