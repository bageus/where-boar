extends Node3D

## First-person view of what the hunter holds (playtest 2026-10-27): one model per weapon, no arms (owner,
## 2026-11-23), a quick strike, and the spear raised over the shoulder while aiming a throw. The bow and the
## slingshot stay in view when out of ammo and draw their own string and bands.

const Loadout = preload("res://game/features/hunter/domain/loadout.gd")
const REST := Vector3(0.3, -0.35, -0.5)
## Aiming: raised as for a swing; pulled further back the stronger the throw.
const RAISED := Vector3(0.3, -0.05, -0.3)
const PULL_BACK := 0.25
## Drawing the bow or slingshot: held up near the middle of the view; the string or bands pull back, not the hands.
const DRAWN := Vector3(0.12, -0.3, -0.55)
## The bow sits right of and higher than the other weapons so the arrow tip meets the crosshair's height and lies
## to its right (#33).
const BOW_REST := Vector3(0.4, -0.15, -0.5)
const BOW_DRAWN := Vector3(0.46, -0.06, -0.55)
const RAISED_TILT := 0.25
const STAB_REACH := 0.45
const STAB_SECONDS := 0.4
const FOLLOW_RATE := 14.0

var _striking := false
var _was_armed := true
var _spear_kind := "flint"

## Children in Loadout.Weapon order: spear, net, club, sling, bow, knife.
@onready var _models: Array[Node] = [$Spear, $Net, $Club, $Sling, $Bow, $Knife]


func _ready() -> void:
	_no_shadows()


## The first-person weapons are virtual: only the shadow body's copy casts the shadow.
func _no_shadows() -> void:
	for mesh: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Swaps the spear model in hand to the kind carried (flint, bone, wood).
func set_spear_kind(kind: String) -> void:
	if kind == "" or kind == _spear_kind:
		return
	_spear_kind = kind
	var old: Node = $Spear/Model
	var model: Node3D = load("res://assets/models/weapon_new/%s.tscn" % {"flint": "spear", "bone": "spear_bone", "wood": "spear_wood", "iron": "spear"}[kind]).instantiate()
	var parent := old.get_parent()
	var index := old.get_index()
	parent.remove_child(old)
	old.free()
	parent.add_child(model)
	parent.move_child(model, index)
	model.name = "Model"
	_no_shadows()


## weapon: the selected Loadout.Weapon; armed: false when it is spent (spear thrown, no nets, stones or arrows).
## Aiming with power 0..1 raises the spear and draws the bow or slingshot.
func pose(weapon: int, armed: bool, aiming: bool, power: float, delta: float) -> void:
	# A fresh spear is drawn up from behind the back after a throw (#31).
	if weapon == Loadout.Weapon.SPEAR and armed and not _was_armed:
		position = REST + Vector3(0.1, -0.5, 0.35)
	_was_armed = armed
	for i in _models.size():
		_models[i].visible = i == weapon and (armed or i in [Loadout.Weapon.SLING, Loadout.Weapon.BOW])
	$Sling/Model.pose(armed, aiming and weapon == Loadout.Weapon.SLING, power, delta)
	$Bow/Model.pose(armed, aiming and weapon == Loadout.Weapon.BOW, power, delta)
	if _striking:
		return
	var target := RAISED + Vector3(0.0, 0.0, PULL_BACK * power) if aiming else REST
	if aiming and weapon in [Loadout.Weapon.SLING, Loadout.Weapon.BOW]:
		target = DRAWN
	if weapon == Loadout.Weapon.BOW:
		target = BOW_DRAWN if aiming else BOW_REST
	var t := minf(1.0, FOLLOW_RATE * delta)
	position = position.lerp(target, t)
	rotation.x = lerpf(rotation.x, RAISED_TILT if aiming and target not in [DRAWN, BOW_DRAWN] else 0.0, t)


## A clearly visible blow: wound up back and up, then thrown forward and down, and back (#97).
func strike() -> void:
	_striking = true
	var jab := create_tween()
	jab.tween_property(self, "position", REST + Vector3(0.0, 0.12, 0.1), STAB_SECONDS * 0.25)
	jab.parallel().tween_property(self, "rotation:x", 0.5, STAB_SECONDS * 0.25)
	jab.tween_property(self, "position", REST + Vector3(0.0, -0.1, -STAB_REACH), STAB_SECONDS * 0.25)
	jab.parallel().tween_property(self, "rotation:x", -0.6, STAB_SECONDS * 0.25)
	jab.tween_property(self, "position", REST, STAB_SECONDS * 0.5)
	jab.parallel().tween_property(self, "rotation:x", 0.0, STAB_SECONDS * 0.5)
	jab.finished.connect(func() -> void: _striking = false)
