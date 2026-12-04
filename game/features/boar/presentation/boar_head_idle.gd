extends SkeletonModifier3D

## Idle head play for a standing boar (owner, 2026-11-23): the head turns a little left or right, now and then
## dips or lifts, and sometimes sniffs (quick small nods); the tail swishes and an ear flicks now and then
## (owner, 2026-12-04: standing boars looked frozen). Added on top of the playing clip's pose.

const BONES: Array[String] = ["neck", "Neck", "head", "Head"]
const MAX_YAW := 18.0  # degrees (ASSUMPTION)
const MAX_PITCH := 12.0
const HOLD_SECONDS := Vector2(1.2, 3.5)
const SNIFF_SECONDS := 1.0
const SNIFF_CHANCE := 0.3
const EASE := 4.0
const TAIL_SWISH := 20.0  # degrees either side (ASSUMPTION)
const TAIL_SPEED := 3.0  # radians per second of the swish
const EAR_FLICK := 25.0  # degrees
const EAR_SECONDS := Vector2(1.5, 5.0)  # between flicks
const EAR_FLICK_SECONDS := 0.25

var _yaw := 0.0
var _pitch := 0.0
var _target := Vector2.ZERO  # yaw, pitch in degrees
var _hold := 0.0
var _sniff := 0.0
var _time := randf() * 10.0
var _ear_wait := randf_range(EAR_SECONDS.x, EAR_SECONDS.y)
var _ear_flick := 0.0
var _ear := "Ear_L"


func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	var delta := get_process_delta_time()
	_time += delta
	_hold -= delta
	if _hold <= 0.0:
		_hold = randf_range(HOLD_SECONDS.x, HOLD_SECONDS.y)
		_target = Vector2(randf_range(-MAX_YAW, MAX_YAW), randf_range(-MAX_PITCH, MAX_PITCH))
		if randf() < SNIFF_CHANCE:
			_sniff = SNIFF_SECONDS
			_target.y = MAX_PITCH * 0.5
	_sniff = maxf(_sniff - delta, 0.0)
	_yaw = lerpf(_yaw, _target.x, minf(EASE * delta, 1.0))
	_pitch = lerpf(_pitch, _target.y, minf(EASE * delta, 1.0))
	var nod := sin(_time * 22.0) * 4.0 * (_sniff / SNIFF_SECONDS)
	var turn := Quaternion(Vector3.UP, deg_to_rad(_yaw)) * Quaternion(Vector3.RIGHT, deg_to_rad(_pitch + nod))
	for bone in BONES:
		var i := skeleton.find_bone(bone)
		if i < 0:
			continue
		var global := skeleton.get_bone_global_rest(i).basis.get_rotation_quaternion()
		var part := Quaternion.IDENTITY.slerp(turn, 0.5)  # neck and head each take half
		skeleton.set_bone_pose_rotation(i, skeleton.get_bone_pose_rotation(i) * (global.inverse() * part * global))
	_turn_bone(skeleton, "Tail", Quaternion(Vector3.UP, deg_to_rad(sin(_time * TAIL_SPEED) * TAIL_SWISH)))
	_ear_wait -= delta
	if _ear_wait <= 0.0:
		_ear_wait = randf_range(EAR_SECONDS.x, EAR_SECONDS.y)
		_ear_flick = EAR_FLICK_SECONDS
		_ear = "Ear_L" if randf() < 0.5 else "Ear_R"
	_ear_flick = maxf(_ear_flick - delta, 0.0)
	var flick := sin(PI * (1.0 - _ear_flick / EAR_FLICK_SECONDS)) * EAR_FLICK if _ear_flick > 0.0 else 0.0
	_turn_bone(skeleton, _ear, Quaternion(Vector3.RIGHT, deg_to_rad(flick)))


## Rotates a bone by turn (in skeleton axes) on top of its current pose; missing bones are skipped.
func _turn_bone(skeleton: Skeleton3D, bone: String, turn: Quaternion) -> void:
	var i := skeleton.find_bone(bone)
	if i < 0:
		return
	var global := skeleton.get_bone_global_rest(i).basis.get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(i, skeleton.get_bone_pose_rotation(i) * (global.inverse() * turn * global))
