extends Node3D

## The hunter's body, seen only through its shadow (owner, 2026-10-29: the hunter cast no shadow on
## the buildings): a caveman that never renders but casts a shadow, playing idle, walk, run, sneak or
## ride to match its parent hunter, jump while airborne and draw a new spear after a throw. Child of the
## hunter; reads its parent. The first-person view shows only its right arm (hands.gd). Which caveman
## is the player's choice (hunter_looks.gd).

const Looks = preload("res://game/features/hunter/presentation/hunter_looks.gd")
const HunterRig = preload("res://game/features/hunter/public/hunter_rig.gd")
## Weapon scene, hand bone, grip and turn per held weapon (same as the animation viewer's).
const HELD := {
	"spear": ["res://assets/models/weapon_new/spear.tscn", "hand.R", Vector3.ZERO, Basis.IDENTITY],
	"spear_bone": ["res://assets/models/weapon_new/spear_bone.tscn", "hand.R", Vector3.ZERO, Basis.IDENTITY],
	"spear_wood": ["res://assets/models/weapon_new/spear_wood.tscn", "hand.R", Vector3.ZERO, Basis.IDENTITY],
	"club": ["res://assets/models/weapon_new/club.tscn", "hand.R", Vector3(0, -0.06, 0), Basis.IDENTITY],
	"knife": ["res://assets/models/weapon_new/knife.tscn", "hand.R", Vector3(0, -0.04, 0), Basis.IDENTITY],
	"bow": ["res://assets/models/weapon_new/Bow_No_String.glb", "hand.L", Vector3.ZERO, Basis.IDENTITY * 0.7],
	"sling": ["res://assets/models/weapon_new/Slingshot_No_Bands.glb", "hand.L", Vector3(0, -0.08, 0),
			Basis(Vector3(0, 0, -0.6), Vector3(0, 0.6, 0), Vector3(0.6, 0, 0))],
}
const RUN_SPEED := 5.0  # between the hunter's walk and sprint speeds
const MOVING_SPEED := 0.3

var _player: AnimationPlayer
var _body: Node3D
var _kind := ""
var _held: Node3D
var _held_key := ""
var _spear_spent := false

@onready var _hunter: CharacterBody3D = get_parent()


func _ready() -> void:
	if _body == null:
		set_kind(Looks.DEFAULT)


## The kind worn now (for the beauty hut's painting preview).
func kind() -> String:
	return _kind


## Puts on the body of this kind of hunter (bearded, plump, lanky).
func set_kind(new_kind: String) -> void:
	new_kind = Looks.known(new_kind)
	if new_kind == _kind:
		return
	_kind = new_kind
	if _body:
		_body.queue_free()
	_held = null
	_held_key = ""
	_body = Looks.body(new_kind)
	_body.rotation.y = PI  # the model faces +z, the hunter looks along -z
	add_child(_body)
	_shadow_only(_body)
	_player = _body.find_child("AnimationPlayer") as AnimationPlayer
	_player.animation_finished.connect(func(anim: StringName) -> void:
		if anim in HunterRig.LOOPS:
			_player.play(anim))


## Puts the selected weapon in the shadow's hand (#30); empty when spent (or a net).
func hold(weapon: int, armed: bool, spear_kind: String) -> void:
	var key: String = {0: "spear", 2: "club", 3: "sling", 4: "bow", 5: "knife"}.get(weapon, "")  # Loadout.Weapon order
	if key == "spear":
		key = "spear_" + spear_kind if spear_kind in ["bone", "wood"] else "spear"
	if not armed:
		key = ""
	# A fresh spear drawn from behind the back after a throw (#31).
	if weapon == 0 and armed and _spear_spent:
		_player.play("spear_rearm", 0.1)
	_spear_spent = weapon == 0 and not armed
	if key == _held_key:
		return
	_held_key = key
	if _held:
		_held.get_parent().queue_free()
		_held = null
	if not HELD.has(key):
		return
	var spec: Array = HELD[key]
	_held = load(spec[0]).instantiate()
	HunterRig.hold(_body.find_child("Skeleton3D") as Skeleton3D, spec[1], _held, spec[2], spec[3])
	_shadow_only(_held)


func _process(_delta: float) -> void:
	var speed := Vector2(_hunter.velocity.x, _hunter.velocity.z).length()
	if _player.current_animation == "spear_rearm":
		return  # plays out
	var anim := "idle"
	if _hunter.ride.is_riding():
		anim = "ride"
	elif not _hunter.is_on_floor():
		anim = "jump"
	elif speed > MOVING_SPEED:
		anim = "sneak" if _hunter.crouching else ("run" if speed > RUN_SPEED else "walk")
	if _player.assigned_animation != anim:  # a finished jump stays tucked until landing
		_player.play(anim, 0.2)


func _shadow_only(model: Node3D) -> void:
	for mesh: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
