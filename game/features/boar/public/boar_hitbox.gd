extends StaticBody3D

## Generous hit volume around a boar (playtest 2026-10-27): weapons hit it, nothing moves against it
## (physics layer 6 only). Passes hits on to the boar.


## The clan stew's share of extra damage this hunt (issue #23, P3-125). Hits are whole numbers, so the share is
## the chance of one extra point per point of the hit (expected +10 % for 0.10).
static var stew_damage := 0.0


func spear_hit(amount: int) -> void:
	var extra := 1 if randf() < amount * stew_damage else 0
	get_parent().spear_hit(amount + extra)


func net_hit() -> void:
	get_parent().net_hit()


func knock(impulse: Vector3, damage: int = 0) -> void:
	get_parent().knock(impulse, damage)
