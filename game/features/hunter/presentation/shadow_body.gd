extends Node3D

## The hunter's body, seen only through its shadow (owner, 2026-10-29: the hunter cast no shadow on
## the buildings): a caveman that never renders but casts a shadow, playing idle, walk, run, sneak or
## ride to match its parent hunter. Child of the hunter; reads its parent. The first-person view
## shows only its right arm (hands.gd). Which caveman is the player's choice (hunter_looks.gd).

const Looks = preload("res://game/features/hunter/presentation/hunter_looks.gd")
const HunterRig = preload("res://game/features/hunter/public/hunter_rig.gd")
## Weapon scene, hand bone, grip and turn per held weapon (same as the animation viewer's).
const HELD := {
	"spear": ["res://assets/models/weapon_new/spear.tscn", "hand.R", Vector3.ZERO, Basis.IDENTITY],
	"spear_bone": ["res://assets/models/weapon_new/spear_bone.tscn", "hand.R", Vector3.ZERO, Basis.IDENTITY],
	"spear_wood": ["res://assets/models/weapon_new/spear_wood.tscn", "hand.R", Vector3.ZERO, Basis.IDENTITY],
	"club": ["res://assets/models/weapon_new/club.tscn", "hand.R", Vector3(0, -0.06, 0), Basis.IDENTITY],
	"knife": ["res://assets/models/weapon_new/knife.tscn", "hand.R", Vector3(0, -0.04, 0), Basis.IDENTITY],
	"bow": ["res://assets/models/weapon_new/Bow_No_String.glb", "hand.L", Vector3.ZERO,
			Basis(Vector3(-0.7, 0, 0), Vector3(0, 0.7, 0), Vector3(0, 0, -0.7))],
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

@onready var _hunter: CharacterBody3D = get_parent()


func _ready() -> void:
	if _body == null:
		set_kind(Looks.DEFAULT)


## Puts on the body of this kind of hunter (bearded, plump, lanky).
func set_kind(kind: String) -> void:
	kind = Looks.known(kind)
	if kind == _kind:
		return
	_kind = kind
	if _body:
		_body.queue_free()
	_held = null
	_held_key = ""
	_body = Looks.body(kind)
	_body.rotation.y = PI  # the model faces +z, the hunter looks along -z
	add_child(_body)
	_shadow_only(_body)
	_player = _body.find_child("AnimationPlayer") as AnimationPlayer
	_player.animation_finished.connect(func(anim: StringName) -> void: _player.play(anim))


## Puts the selected weapon in the shadow's hand (#30); empty when spent (or a net).
func hold(weapon: int, armed: bool, spear_kind: String) -> void:
	var key: String = {0: "spear", 2: "club", 3: "sling", 4: "bow", 5: "knife"}.get(weapon, "")  # Loadout.Weapon order
	if key == "spear":
		key = "spear" if spear_kind == "flint" else "spear_" + spear_kind
	if not armed:
		key = ""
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
	var anim := "idle"
	if _hunter.ride.is_riding():
		anim = "ride"
	elif speed > MOVING_SPEED:
		anim = "sneak" if _hunter.crouching else ("run" if speed > RUN_SPEED else "walk")
	if _player.current_animation != anim:
		_player.play(anim, 0.2)


func _shadow_only(model: Node3D) -> void:
	for mesh: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
