class_name ForgeGear extends RefCounted

## Forge upgrades at work on a hunt (issue #11): booster, jumper, war cry, ram shield, stun sling.
## Reads the hunter's loadout; the numbers live in ForgeTools.

const Tools = preload("res://game/features/hunter/domain/forge_tools.gd")
const BoarBody = preload("res://game/features/boar/public/boar_body.gd")
const BoarBump = preload("res://game/features/boar/public/boar_bump.gd")

var tools := Tools.new()
var _hunter: CharacterBody3D


func _init(hunter: CharacterBody3D) -> void:
	_hunter = hunter


## Speed factor this frame (the booster).
func boost(delta: float, running: bool) -> float:
	tools.tick(delta)
	if _hunter.loadout.tool != "item_booster":
		return 1.0
	return tools.boost(delta, running, _hunter.is_on_wall())


## The jumper turns a jump into a long one; true when it did.
func long_jump(direction: Vector3) -> bool:
	if _hunter.loadout.tool != "item_jump":
		return false
	var forward := direction if direction != Vector3.ZERO else -_hunter.global_basis.z
	_hunter.velocity = Vector3(forward.x * Tools.JUMP_FORWARD, Tools.JUMP_RISE, forward.z * Tools.JUMP_FORWARD)
	_hunter._steer_in_air = true
	return true


## The shout also stuns boars in earshot when the war cry is carried.
func war_cry() -> void:
	if _hunter.loadout.tool == "item_war_cry" and tools.use_cry():
		for hit in BoarBody.near(_hunter.get_world_3d(), _hunter.global_position, Tools.CRY_RADIUS):
			_stun(hit.get_parent(), true)


## Running into boars with the ram shield knocks them back.
func ram() -> void:
	if _hunter.loadout.tool != "item_ram_shield" or Vector2(_hunter.velocity.x, _hunter.velocity.z).length() < Tools.RAM_MIN_SPEED:
		return
	for i in _hunter.get_slide_collision_count():
		var other := _hunter.get_slide_collision(i).get_collider()
		if other is BoarBody and tools.use_ram():
			other.knock(-_hunter.global_basis.z * Tools.RAM_IMPULSE)
			BoarBump.thud(other, null)
			other.spear_hit(Tools.RAM_DAMAGE)
			return


## The stun sling's spark flies from the eye along the aim; false while it recharges.
func spark(from: Transform3D) -> bool:
	if not tools.use_spark():
		return false
	var query := PhysicsRayQueryParameters3D.create(from.origin, from.origin - from.basis.z * Tools.SPARK_RANGE, 0xFFFFFFFF, [_hunter.get_rid()])
	var hit := _hunter.get_world_3d().direct_space_state.intersect_ray(query)
	if hit:
		# A boar's hitbox passes the hit to its parent; the parent is the one to stun.
		_stun(hit.collider.get_parent() if hit.collider.get_parent() is Node3D and not hit.collider is BoarBody else hit.collider, false)
	return true


## Stuns a boar (it stands frozen) or a terminator (the cry rolls 0..3 s, the spark gives 2 s).
func _stun(target: Node, by_cry: bool) -> void:
	if target is BoarBody:
		target.trip(Tools.BOAR_STUN if by_cry else Tools.SPARK_STUN, false)
	elif target != null and target.has_method("stun"):
		target.stun(Tools.cry_stun(true, randf()) if by_cry else Tools.SPARK_TERMINATOR_STUN)
