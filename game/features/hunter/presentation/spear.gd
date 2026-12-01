extends RigidBody3D

## Thrown spear: damages the first boar it touches and sticks in it, or stays where it landed (M003).

const BoarBody = preload("res://game/features/boar/public/boar_body.gd")
const Loadout = preload("res://game/features/hunter/domain/loadout.gd")
const Landing = preload("res://game/features/hunter/presentation/landing.gd")
const Sfx = preload("res://game/core/sfx/public/sfx.gd")

var pickup_kind := "spear"

## Flint, bone or wood: sets the model and the damage (a thrown spear hits as hard as a stab, D013).
var kind := "flint":
	set(value):
		kind = value
		if has_node("Mesh"):
			var old: Node3D = $Mesh
			var model: Node3D = load("res://assets/models/weapon_new/%s.tscn" % SCENES[kind]).instantiate()
			model.transform = old.transform
			remove_child(old)
			old.free()
			add_child(model)
			model.name = "Mesh"

const SCENES := {"flint": "spear", "bone": "spear_bone", "wood": "spear_wood", "iron": "spear"}

## The boar this spear is stuck in, if any.
var holder: Node3D
var _landed := false
var _fly_velocity := Vector3.ZERO


func _physics_process(_delta: float) -> void:
	if not _landed:
		_fly_velocity = linear_velocity


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if _landed:
		return
	_landed = true
	# A boar or its larger hitbox (playtest 2026-10-27); it thuds into the carcass (owner, 2026-11-05).
	var hits := body is BoarBody or body.has_method("spear_hit")
	Sfx.play(self, "spear_hit" if hits else "spear_fell", 0.0, 20.0)
	if hits:
		body.spear_hit(Loadout.SPEAR_DAMAGE[kind])
	Landing.land(self, body, _fly_velocity)
