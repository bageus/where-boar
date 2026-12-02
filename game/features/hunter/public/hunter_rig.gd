extends RefCounted

## The owner's rigged hunters (assets/models/hunter/*.glb, owner 2026-11-23) come without animations: this
## gives each instance an AnimationPlayer with idle, walk, run, sneak, ride, sit, jump, attack (spear throw),
## net_throw, strong_attack (two-handed smash), club_swing, club_heavy, thrust (spear or knife), spear_heavy,
## spear_rearm (a new spear from behind the back), bow_shot and sling_shot, built from poses on their 24-bone rig (root, pelvis,
## spine, chest, neck, head, clavicle/upper_arm/forearm/hand/thumb.L|R, thigh/shin/foot/toe.L|R).
## Poses are rotations in the model's rest frame (+X the left hand, +Y up, +Z the front), each applied
## before the parent's: a bone's local rotation is parent_rest⁻¹ · pose · rest. Right side mirrors left.

const LOOPS: Array[String] = ["idle", "walk", "run", "sneak", "ride", "sit"]
const LOOSE_TIME := 34.0 / 30.0  # bow_shot: string released, as the cavemen's (tools/rig_cavemen.py)
## Attack arm poses solved so the arms do not twist (#44, tools/solve_arm_poses.py).
const Arm = preload("res://game/features/hunter/public/hunter_arm_poses.gd")
## Re-arming the spear after a throw takes this long (#31, Loadout.rearm).
const REARM_TIME := 0.9
const ARM_DOWN := -72.0  # T-pose arms lowered to the sides
## Heavy blows (owner, 2026-11-23): the swing's wind-up is held this long, as while the attack is charged.
const CHARGE_HOLD := 0.8
## Every weapon's attach point: the middle of the fist in either hand bone's space (both hunters' hand meshes
## centre there; the bone runs wrist -> fingers along +Y).
const PALM := Vector3(0.0, 0.15, 0.0)
## A held item's frame in the hand bone: its +Y out of the thumb side of the fist, its -X toward the fingers.
const FIST := {"L": Basis(Vector3.DOWN, Vector3.RIGHT, Vector3.BACK), "R": Basis(Vector3.DOWN, Vector3.LEFT, Vector3.FORWARD)}

## Model scene path -> its AnimationLibrary, shared by every instance.
static var _libraries := {}
## Source mesh -> its copy with the belly freed from the arms (see _free_belly).
static var _freed := {}
## Arm bones the Meshy auto-weights also gave the plump hunter's belly sides (spikes when an arm went up).
const ARM_BONES: Array[String] = ["clavicle", "upper_arm", "forearm", "hand", "thumb"]
const BELOW_ARM := 0.18  # m under the T-pose arm: no arm vertex is that low


## Height scale per model file (owner, 2026-11-23): the raw models stand 2.37 (prehistoric), 2.44 (lanky), 2.46 (plump)
## and 2.53 m (young). Wanted: prehistoric 2.37, lanky half a head taller (2.54), plump a little shorter (2.32),
## young a head (0.35 m) below plump (1.97).
const HEIGHT_SCALE := {"lanky_hunter": 1.04, "plump_hunter": 0.943, "young_hunter": 0.78}


static func instance(scene: PackedScene) -> Node3D:
	var model: Node3D = scene.instantiate()
	model.scale = Vector3.ONE * HEIGHT_SCALE.get(scene.resource_path.get_file().get_basename(), 1.0)
	var skeleton: Skeleton3D = model.find_child("Skeleton3D")
	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	model.add_child(player)  # root_node ".." is the model
	player.owner = model  # find_child() only finds owned nodes
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.mesh = _free_belly(mesh, skeleton)
	if not _libraries.has(scene.resource_path):
		_libraries[scene.resource_path] = _build(skeleton, String(model.get_path_to(skeleton)))
	player.add_animation_library("", _libraries[scene.resource_path])
	return model


## Puts item in the fist of hand bone ("hand.R", "hand_l"...): grip is where the fist closes on it in the
## item's own frame, turn the item's rotation and scale in the fist.
static func hold(skeleton: Skeleton3D, bone: String, item: Node3D, grip := Vector3.ZERO, turn := Basis.IDENTITY) -> BoneAttachment3D:
	var socket := BoneAttachment3D.new()
	socket.bone_name = bone
	skeleton.add_child(socket)
	var basis: Basis = FIST["R" if bone.to_upper().ends_with("R") else "L"] * turn
	item.transform = Transform3D(basis, PALM - basis * grip)
	socket.add_child(item)
	return socket


## Vertices well below the T-pose arms lose their arm weights to the chest: raising an arm then no longer
## pulls the belly out after it.
static func _free_belly(mi: MeshInstance3D, skeleton: Skeleton3D) -> Mesh:
	var mesh := mi.mesh as ArrayMesh
	if mesh == null or mi.skin == null:
		return mi.mesh
	if _freed.has(mesh):
		return _freed[mesh]
	var shoulder := skeleton.get_bone_global_rest(skeleton.find_bone("upper_arm.L")).origin.y
	var chest := -1
	var arm := {}
	for bind in mi.skin.get_bind_count():
		var bone_name := String(mi.skin.get_bind_name(bind))
		if bone_name == "chest":
			chest = bind
		if bone_name.get_basename() in ARM_BONES:
			arm[bind] = true
	var freed := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		@warning_ignore("integer_division")
		var per := bones.size() / vertices.size()
		for v in vertices.size():
			if chest < 0 or (mi.transform * vertices[v]).y > shoulder - BELOW_ARM:
				continue
			for k in per:
				if arm.has(bones[v * per + k]):
					bones[v * per + k] = chest
		arrays[Mesh.ARRAY_BONES] = bones
		freed.add_surface_from_arrays(mesh.surface_get_primitive_type(s), arrays, [], {},
				mesh.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		freed.surface_set_material(s, mesh.surface_get_material(s))
	_freed[mesh] = freed
	return freed


static func _build(skeleton: Skeleton3D, path: String) -> AnimationLibrary:
	var library := AnimationLibrary.new()
	var sit_drop := skeleton.get_bone_global_rest(skeleton.find_bone("thigh.L")).origin.y \
			- skeleton.get_bone_global_rest(skeleton.find_bone("shin.L")).origin.y
	var clips := {
		"idle": [3.0, [[0.0, _stand()], [1.5, _stand({"chest": rx(3.0), "head": rx(-2.0)})], [3.0, _stand()]]],
		"walk": [1.1, _gait(1.1, 25.0, 35.0, 20.0, 15.0, 0.03, 3.0, 0.0, 0.0, 5.0)],
		"run": [0.65, _gait(0.65, 45.0, 75.0, 40.0, 80.0, 0.06, 12.0, -0.03, -8.0, 10.0)],
		"sneak": [1.3, _gait(1.3, 18.0, 25.0, 10.0, 40.0, 0.02, 25.0, -0.16, -45.0, 70.0)],
		"ride": [0.8, _ride()],
		"sit": [4.0, _sit(sit_drop)],
		"jump": [0.8, _jump()],
		"attack": [1.0, _throw()],
		"net_throw": [1.0, _net()],
		"sling_shot": [1.2, _sling()],
		"spear_rearm": [REARM_TIME, _rearm()],
		"strong_attack": [1.2, _smash()],
		"bow_shot": [1.6, _bow()],
		"club_swing": [1.0, _club()],
		"club_heavy": [1.0 + CHARGE_HOLD, _held(_club(), 1)],
		"thrust": [0.9, _thrust()],
		"spear_heavy": [1.0 + CHARGE_HOLD, _held(_spear_swing(), 1)],
	}
	for clip: String in clips:
		library.add_animation(clip, _clip(skeleton, path, clips[clip][0], clips[clip][1], clip in LOOPS))
	library.get_animation("jump").loop_mode = Animation.LOOP_NONE  # stays tucked while airborne
	return library


static func rx(degrees: float) -> Quaternion:
	return Quaternion(Vector3.RIGHT, deg_to_rad(degrees))


static func ry(degrees: float) -> Quaternion:
	return Quaternion(Vector3.UP, deg_to_rad(degrees))


static func rz(degrees: float) -> Quaternion:
	return Quaternion(Vector3.BACK, deg_to_rad(degrees))


## The right side's rotation for a left side one: mirrored across the body's middle plane.
static func mirror(q: Quaternion) -> Quaternion:
	return Quaternion(q.x, -q.y, -q.z, q.w)


## Arms down, elbows a little bent; extra overrides bones (".L" entries also set ".R" mirrored unless given).
static func _stand(extra := {}) -> Dictionary:
	# Legs, spine and pelvis keyed at rest too: a clip without their tracks left them frozen mid-stride
	# after walking (owner, 2026-12-02: the helper stood in a half step).
	var pose := {"upper_arm.L": rz(ARM_DOWN), "forearm.L": ry(-12.0), "thigh.L": Quaternion.IDENTITY,
			"shin.L": Quaternion.IDENTITY, "foot.L": Quaternion.IDENTITY, "spine": Quaternion.IDENTITY,
			"chest": Quaternion.IDENTITY, "head": Quaternion.IDENTITY, "pelvis": 0.0}
	pose.merge(extra, true)
	for bone: String in pose.keys():
		if bone.ends_with(".L") and not pose.has(bone.trim_suffix(".L") + ".R"):
			pose[bone.trim_suffix(".L") + ".R"] = mirror(pose[bone])
	return pose


## A walking cycle as 8 keys: legs swing by swing degrees, knees bend while a leg swings forward, arms
## swing against the legs; lean bends the spine forward, crouch lowers the pelvis (m), thigh/knee are the
## base bends (sneak).
static func _gait(length: float, swing: float, knee: float, arm: float, elbow: float, bob: float,
		lean: float, crouch: float, thigh: float, base_knee: float) -> Array:
	var keys := []
	for i in 9:
		var phase := TAU * i / 8.0
		var s := sin(phase)
		var c := cos(phase)
		keys.append([length * i / 8.0, {
			"thigh.L": rx(thigh - swing * s), "thigh.R": rx(thigh + swing * s),
			"shin.L": rx(base_knee + knee * maxf(0.0, c)), "shin.R": rx(base_knee + knee * maxf(0.0, -c)),
			"foot.L": rx(-base_knee * 0.5), "foot.R": rx(-base_knee * 0.5),
			"upper_arm.L": rx(arm * s) * rz(ARM_DOWN), "upper_arm.R": rx(-arm * s) * mirror(rz(ARM_DOWN)),
			"forearm.L": ry(-elbow), "forearm.R": ry(elbow),
			"spine": rx(lean * 0.6), "chest": rx(lean * 0.4) * ry(arm * 0.15 * s),
			"pelvis": crouch - bob * (1.0 - cos(phase * 2.0)) * 0.5,
		}])
	return keys


## Astride a boar: legs forward and apart, hands forward on the bristles, rocking with the gallop.
static func _ride() -> Array:
	var keys := []
	for i in 3:
		var dip := 0.03 if i == 1 else 0.0
		keys.append([0.4 * i, _stand({
			"thigh.L": rx(-70.0) * rz(25.0), "shin.L": rx(85.0),
			"upper_arm.L": rx(-50.0 - dip * 200.0) * rz(ARM_DOWN), "forearm.L": ry(-35.0),
			"spine": rx(15.0 + dip * 100.0), "pelvis": -dip,
		})])
	return keys


## On a bench at a table: thighs level, shins down, upper arms raised and out, elbows on the table, now and then looking about.
static func _sit(drop: float) -> Array:
	var base := {"thigh.L": rx(-88.0), "shin.L": rx(88.0), "upper_arm.L": rx(-45.0) * rz(-50.0),
			"forearm.L": ry(-60.0), "spine": rx(6.0), "pelvis": -drop}
	var keys := []
	for k: Array in [[0.0, 0.0, 0.0], [1.2, 3.0, 25.0], [2.4, 0.0, -20.0], [4.0, 0.0, 0.0]]:
		var pose := base.duplicate()
		pose["chest"] = rx(k[1])
		pose["head"] = ry(k[2])
		keys.append([k[0], _stand(pose)])
	return keys


## A solved arm key (tools/solve_arm_poses.py) with the torso it was solved for and any other bones.
static func _arm(key: String, extra := {}) -> Dictionary:
	var pose: Dictionary = Arm.POSES[key].duplicate()
	pose.merge(extra, true)
	return pose


## Takeoff crouch with the arms back, spring up with the arms forward, knees tucked in the air.
static func _jump() -> Array:
	var tuck := {"thigh.L": rx(-70.0), "shin.L": rx(95.0), "thigh.R": rx(-45.0), "shin.R": rx(75.0),
			"foot.L": rx(-15.0), "foot.R": rx(-10.0), "upper_arm.L": rx(-25.0) * rz(ARM_DOWN + 45.0), "forearm.L": ry(-30.0),
			"spine": rx(8.0)}
	return [
		[0.0, _stand({"thigh.L": rx(-30.0), "shin.L": rx(55.0), "foot.L": rx(-25.0), "thigh.R": rx(-30.0),
				"shin.R": rx(55.0), "foot.R": rx(-25.0), "pelvis": -0.08, "spine": rx(15.0),
				"upper_arm.L": rx(35.0) * rz(ARM_DOWN), "forearm.L": ry(-20.0)})],
		[0.18, _stand({"foot.L": rx(25.0), "foot.R": rx(25.0), "upper_arm.L": rx(-70.0) * rz(ARM_DOWN + 20.0),
				"forearm.L": ry(-15.0), "spine": rx(-4.0)})],
		[0.45, _stand(tuck)],
		[0.8, _stand(tuck)],
	]


## Spear thrown with the right hand: held back over the shoulder pointing forward, hurled from above the
## shoulder, follow-through; the left arm points ahead for balance.
static func _throw() -> Array:
	var left := {"upper_arm.L": rx(-50.0) * rz(ARM_DOWN + 30.0), "forearm.L": ry(-20.0)}
	return [
		[0.0, _stand()],
		[0.35, _stand(_arm("throw_back", left.merged({"spine": rx(-8.0), "chest": ry(-25.0)})))],
		[0.55, _stand(_arm("throw_release", {"spine": rx(10.0), "chest": ry(10.0), "upper_arm.L": rx(-20.0) * rz(ARM_DOWN + 15.0)}))],
		[0.8, _stand(_arm("throw_follow", {"spine": rx(18.0), "chest": ry(15.0)}))],
		[1.0, _stand()],
	]


## Net in the right hand: swung back low, tossed up and forward underhand, the hand following it up.
static func _net() -> Array:
	var release := _arm("net_release", {"spine": rx(-4.0), "chest": ry(12.0)})
	return [
		[0.0, _stand()],
		[0.3, _stand(_arm("net_back", {"spine": rx(8.0), "chest": ry(-20.0), "upper_arm.L": rx(-30.0) * rz(ARM_DOWN + 10.0)}))],
		[0.55, _stand(release)], [0.75, _stand(release)], [1.0, _stand()],
	]


## Two-handed smash: both arms up over the head, then down in front, bending forward. The wind-up stays
## above the head instead of going far back (#44).
static func _smash() -> Array:
	return [
		[0.0, _stand()],
		# Up through the sides and kept wide over the head: straight up, the arms went through head and belly.
		[0.2, _stand({"upper_arm.L": rx(-10.0) * rz(-5.0), "forearm.L": ry(-10.0), "spine": rx(-3.0)})],
		[0.45, _stand({"upper_arm.L": rx(-15.0) * rz(50.0), "forearm.L": ry(-20.0), "spine": rx(-5.0)})],
		[0.7, _stand({"upper_arm.L": rx(-75.0) * rz(-40.0), "forearm.L": ry(-10.0), "spine": rx(30.0),
				"pelvis": -0.08, "thigh.L": rx(-15.0), "shin.L": rx(25.0)})],
		[0.95, _stand({"upper_arm.L": rx(-70.0) * rz(-40.0), "forearm.L": ry(-10.0), "spine": rx(28.0),
				"pelvis": -0.08, "thigh.L": rx(-15.0), "shin.L": rx(25.0)})],
		[1.2, _stand()],
	]


## Body turned right and the head back to the target; bow arm out front with the bow upright (#44: turned
## round, the string toward the hunter), the right fist draws past the right cheek, not through the head,
## and lets go at LOOSE_TIME.
static func _bow() -> Array:
	var aim := _arm("bow_aim", {"chest": ry(-40.0), "head": ry(40.0)})
	var nock := _arm("bow_nock", aim)
	var drawn := _arm("bow_drawn", aim)
	var loose := _arm("bow_loose", aim)
	return [
		[0.0, _stand()], [0.3, _stand(nock)], [0.55, _stand(nock)], [1.0, _stand(drawn)],
		[LOOSE_TIME - 0.03, _stand(drawn)], [LOOSE_TIME + 0.05, _stand(loose)], [1.4, _stand(loose)],
		[1.6, _stand()],
	]


## Slingshot: the fork out front in the left fist, the right fist pulls the bands back under the right
## cheek, holds, lets go.
static func _sling() -> Array:
	var aim := _arm("sling_aim", {"chest": ry(-25.0), "head": ry(25.0)})
	var drawn := _arm("sling_drawn", aim)
	var loose := _arm("sling_loose", aim)
	return [[0.0, _stand()], [0.3, _stand(drawn)], [0.75, _stand(drawn)], [0.82, _stand(loose)],
			[1.0, _stand(loose)], [1.2, _stand()]]


## Club in the right hand: raised beside the head, club up and a little back, then brought down hard in
## front of the middle of the body (#44: not off to the side).
static func _club() -> Array:
	var raised := _arm("club_raised", {"chest": ry(-15.0), "spine": rx(-5.0)})
	var struck := _arm("club_struck", {"chest": ry(18.0), "spine": rx(16.0), "pelvis": -0.04})
	return [[0.0, _stand()], [0.35, _stand(raised)], [0.5, _stand(struck)], [0.75, _stand(struck)], [1.0, _stand()]]


## Spear or knife in the right hand, held low: drawn back by the hip, then jabbed straight forward in front
## of the middle of the body (#44).
static func _thrust() -> Array:
	var low := _arm("thrust_low")
	var jab := _arm("thrust_jab", {"chest": ry(15.0), "spine": rx(10.0)})
	return [[0.0, _stand()], [0.2, _stand(low)], [0.4, _stand(jab)], [0.6, _stand(jab)], [0.9, _stand()]]


## Charged spear: gripped overhand above the shoulder with the point forward, then driven down and forward.
static func _spear_swing() -> Array:
	var raised := _arm("spear_raised", {"chest": ry(-15.0), "spine": rx(-4.0)})
	var struck := _arm("spear_struck", {"chest": ry(18.0), "spine": rx(16.0), "pelvis": -0.04})
	return [[0.0, _stand()], [0.35, _stand(raised)], [0.5, _stand(struck)], [0.75, _stand(struck)], [1.0, _stand()]]


## A fresh spear after a throw (#31): the right hand reaches over the shoulder behind the back, draws the
## spear forward and down to the ready.
static func _rearm() -> Array:
	var reach := _arm("rearm_reach", {"chest": ry(-20.0), "spine": rx(-4.0), "head": ry(-15.0)})
	return [[0.0, _stand()], [0.3, _stand(reach)], [0.4, _stand(reach)], [0.7, _stand(_arm("rearm_ready"))],
			[REARM_TIME, _stand()]]


## keys with key index held for CHARGE_HOLD: the later keys move that much later.
static func _held(keys: Array, index: int) -> Array:
	var held := keys.slice(0, index + 1)
	for key: Array in keys.slice(index):
		held.append([key[0] + CHARGE_HOLD, key[1]])
	return held


## One clip from [time, pose] keys; a bone missing from a key is at rest then, "pelvis" is its drop (m).
static func _clip(skeleton: Skeleton3D, path: String, length: float, keys: Array, loop: bool) -> Animation:
	var anim := Animation.new()
	anim.length = length
	anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var bones := {}
	for key: Array in keys:
		for bone: String in key[1]:
			bones[bone] = true
	for bone: String in bones:
		var b := skeleton.find_bone(bone)
		var track := anim.add_track(Animation.TYPE_POSITION_3D if bone == "pelvis" else Animation.TYPE_ROTATION_3D)
		anim.track_set_path(track, NodePath("%s:%s" % [path, bone]))
		anim.track_set_interpolation_type(track, Animation.INTERPOLATION_CUBIC)
		var rest := skeleton.get_bone_global_rest(b).basis.get_rotation_quaternion()
		var parent := skeleton.get_bone_parent(b)
		var parent_rest := skeleton.get_bone_global_rest(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
		for key: Array in keys:
			if bone == "pelvis":
				anim.position_track_insert_key(track, key[0], skeleton.get_bone_rest(b).origin + Vector3(0.0, key[1].get(bone, 0.0), 0.0))
			else:
				anim.rotation_track_insert_key(track, key[0], (parent_rest.inverse() * key[1].get(bone, Quaternion.IDENTITY) * rest).normalized())
	return anim
