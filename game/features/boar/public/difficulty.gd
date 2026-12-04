extends RefCounted

## Difficulty from the hunter's finished hunts (issue #114): every 50 hunts boars, cyborgs and undead get tougher
## and hit harder. +10% per step is an ASSUMPTION. Matching players of equal difficulty needs a server (none yet).

const HUNTS_PER_STEP := 50
const STEP := 0.1


static func scale(hunts: int) -> float:
	return 1.0 + STEP * (maxi(0, hunts) / HUNTS_PER_STEP)


## A stat times the scale, rounded up so a step always counts; the unscaled stat stays whole.
static func scaled(base: int, factor: float) -> int:
	return ceili(base * factor - 0.0001)
