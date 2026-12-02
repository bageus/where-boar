extends RefCounted

## Terminator invasion (owner, issue 8): killing the herd leader calls terminators down in teleport eggs on any
## hunt (owner, issue #87); from the 11th hunt on, 30-40 kills call them (or the dead) too. Catching the leader
## alive calls them off for the hunt.
## Each terminator killed drops metal tusks, plates and components (kept as camp items).

const MIN_HUNTS := 10
const KILLS_MIN := 30
const KILLS_MAX := 40
const COUNT_MIN := 2
const COUNT_MAX := 30
## ASSUMPTION: the most terminators grows by this many per hunt past the 10th, up to COUNT_MAX.
const COUNT_STEP := 2
## ASSUMPTION: loot per terminator killed.
const LOOT := {"item_metal_tusk": 2, "item_metal_plate": 2, "item_component": 1}

## ASSUMPTION (issue #55): half of the invasions are terminators, the rest skeletons or zombies; the dead
## cannot be killed for good, so their number is capped and they stay until the hunter goes back to camp.
const UNDEAD_SHARE := 0.5
const UNDEAD_MAX := 8

## "terminators", "skeletons" or "zombies".
var mode := "terminators"

## False before the 11th hunt: only the leader's death calls the terminators.
var allowed := false
## Terminators the leader's death calls (never undead, issue #87).
var _terminators := 0
var kill_target := 0
## Terminators that come when the invasion starts.
var size := 0
var started := false
var leader_caught := false
var kills := 0
## Terminators still on the map.
var left := 0
## Terminators killed this hunt (clan rating, issue #27).
var killed := 0
## item_id -> count dropped by killed terminators.
var loot: Dictionary = {}


## hunts_done: hunts finished before this one. Rolls are uniform in [0, 1).
func _init(hunts_done: int = 0, kills_roll: float = 0.0, size_roll: float = 0.0, mode_roll: float = 0.0) -> void:
	allowed = hunts_done >= MIN_HUNTS
	kill_target = KILLS_MIN + mini(int(kills_roll * (KILLS_MAX - KILLS_MIN + 1)), KILLS_MAX - KILLS_MIN)
	var most := mini(COUNT_MAX, COUNT_MIN + maxi(0, hunts_done - MIN_HUNTS + 1) * COUNT_STEP)
	_terminators = COUNT_MIN + mini(int(size_roll * (most - COUNT_MIN + 1)), most - COUNT_MIN)
	size = _terminators if allowed else 0
	if mode_roll >= UNDEAD_SHARE:
		mode = "skeletons" if mode_roll < (1.0 + UNDEAD_SHARE) / 2.0 else "zombies"
		size = mini(size, UNDEAD_MAX)


func undead() -> bool:
	return mode != "terminators"


## A boar's hunt ended (kind: BoarOutcome.Kind). True when this starts the invasion.
func record_boar(dead: bool, captured: bool, leader: bool) -> bool:
	if leader and captured:
		leader_caught = true
	if dead:
		kills += 1
	if started or leader_caught or not dead or not (leader or (allowed and kills >= kill_target)):
		return false
	if leader:
		mode = "terminators"
		size = _terminators
	started = true
	left = size
	return true


## A terminator is gone; killed ones drop their loot.
func record_terminator(was_killed: bool) -> void:
	left = maxi(0, left - 1)
	if was_killed:
		self.killed += 1
		for item_id in LOOT:
			loot[item_id] = loot.get(item_id, 0) + LOOT[item_id]
