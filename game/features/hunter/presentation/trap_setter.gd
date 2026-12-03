extends Node3D

## The hired helper (M013, owner 2026-10-29): the tavern's tribesman follows the hunter, walking or
## running to keep up, and at every trap ghost crouches and hammers the ground until it is built.
## Boars sense only the hunter, so they never notice him. The warrior and the healer extend him (issue #12):
## they swap the model, the goal and what he does there.

const BuildSite = preload("res://game/features/hunter/presentation/traps/build_site.gd")
const HunterRig = preload("res://game/features/hunter/public/hunter_rig.gd")
const Helper = preload("res://assets/models/hunter/young_hunter.glb")
const Hammer = preload("res://assets/models/weapon_new/Stone_Hammer.glb")
const Backpack = preload("res://assets/models/weapon_new/wooden_frame_backpack.glb")
## Backpack in the chest bone's space (owner, 2026-12-02: it sat badly). Its frame's wearer side is at z 0.18
## and the straps reach z 0.46 and y 0.70; the helper's chest spans z -0.17..0.12 and the shoulder tops are at
## y 1.64 (chest bone at y 1.395, z -0.013, all before the model's height scale): the frame touches the back,
## the straps lie over the shoulders and the chest.
const BACKPACK_ON_CHEST := Transform3D(Basis(Vector3.RIGHT, 0.09) * Basis(Vector3(0.65, 0.0, 0.0), Vector3(0.0, 0.8, 0.0), Vector3(0.0, 0.0, 0.8)), Vector3(0.0, -0.175, -0.365))
## Hammer in the fist (HunterRig.hold): its handle runs along x with the head at +x, so a quarter turn puts the
## handle out of the thumb side; held near the handle's end.
const HAMMER_GRIP := Vector3(0.36, 0.0, 0.0)
const HAMMER_TURN := Basis(Vector3.BACK, -PI / 2.0) * Basis(Vector3.UP, PI) * 0.8
const Footsteps = preload("res://game/core/sfx/public/footsteps.gd")

const WALK_SPEED := 3.5
const RUN_SPEED := 7.5  # a little over the hunter's sprint so he catches up
## Farther than this from where he is going, he runs.
const RUN_DISTANCE := 6.0
const BUILD_REACH := 1.0
## Distance kept from the hunter while there is nothing to build.
const FOLLOW_DISTANCE := 3.0

var hunter: CharacterBody3D

var _player: AnimationPlayer


func _ready() -> void:
	var scene := _body()
	var body: Node3D = HunterRig.instance(scene)
	body.rotation.y = PI  # the model faces +z, look_at points -z at the goal
	add_child(body)
	if scene == Helper:
		_wear(body, "chest", Backpack, BACKPACK_ON_CHEST)
		HunterRig.hold(body.find_child("Skeleton3D"), "hand.R", Hammer.instantiate(), HAMMER_GRIP, HAMMER_TURN)
	_player = body.find_child("AnimationPlayer") as AnimationPlayer
	_player.animation_finished.connect(func(anim: StringName) -> void: _player.play(anim))
	var steps := Footsteps.new()
	steps.grass = "steps_grass"
	steps.volume_db = -10.0
	add_child(steps)


func _wear(body: Node3D, bone: String, scene: PackedScene, offset: Transform3D) -> void:
	var skeleton: Skeleton3D = body.find_child("Skeleton3D")
	var mount := BoneAttachment3D.new()
	mount.bone_name = bone
	skeleton.add_child(mount)
	var item: Node3D = scene.instantiate()
	item.transform = offset
	mount.add_child(item)


# shortcut: walks straight over the ground with no collision or pathing, so it can pass through rocks;
# give it a NavigationAgent3D if playtest shows it.
func _physics_process(delta: float) -> void:
	var site := _target()
	var goal := site.global_position if site else hunter.global_position
	var to_goal := Vector3(goal.x - global_position.x, 0.0, goal.z - global_position.z)
	var stop := _stop_at(site, to_goal.length())
	var anim := "idle"
	if to_goal.length() > stop:
		var running := to_goal.length() > RUN_DISTANCE
		var speed := RUN_SPEED if running else WALK_SPEED
		var step := to_goal.normalized() * minf(speed * delta, to_goal.length() - stop)
		global_position = hunter.ground_at(global_position + step)
		look_at(global_position + to_goal, Vector3.UP)
		anim = "run" if running else "walk"
	elif site:
		if to_goal.length() > 0.1:
			look_at(global_position + to_goal, Vector3.UP)
		anim = _work(site, delta)
	if _player.current_animation != anim:
		_player.play(anim, 0.2)


func _body() -> PackedScene:
	return Helper


## Where he goes; null follows the hunter.
func _target() -> Node3D:
	return _nearest_ghost()


## How far from the target (or the hunter) he stops, given how far it is now.
func _stop_at(site: Node3D, distance: float) -> float:
	if not site:
		return FOLLOW_DISTANCE
	# At a ghost he stops at its nearest edge, whichever side he comes from, not at the middle;
	# measured to the trap's footprint edge, so every side (the snare's loop too) is a build spot.
	return maxf(distance - BuildSite.edge_distance(site, global_position) + BUILD_REACH * 0.8, 0.0)


## Works at the target once there; returns the animation to play.
func _work(site: Node3D, delta: float) -> String:
	BuildSite.build(site, delta)
	return "hammer" if _player.has_animation("hammer") else "strong_attack"


func _nearest_ghost() -> Node3D:
	var best: Node3D = null
	for trap: Node3D in get_tree().get_nodes_in_group(hunter.PLACED_TRAPS_GROUP):
		if BuildSite.is_ghost(trap) and (best == null \
				or trap.global_position.distance_to(global_position) < best.global_position.distance_to(global_position)):
			best = trap
	return best
