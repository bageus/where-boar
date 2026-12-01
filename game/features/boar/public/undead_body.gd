extends CharacterBody3D

## Skeleton or zombie on a hunt map (issue #55): rises out of the ground, walks at the hunter and strikes him.
## Rules are in the domain Undead; here only the body, a simple blocky model, and the hunter's hits. Only
## weapons the hunter has had enchanted at the shaman hut hurt it. Spawned by invasion_director.gd.

const Undead = preload("res://game/features/boar/domain/undead.gd")
const BoarHitbox = preload("res://game/features/boar/public/boar_hitbox.gd")
const Sfx = preload("res://game/core/sfx/public/sfx.gd")

const SKIN := {Undead.Kind.SKELETON: Color(0.9, 0.88, 0.78), Undead.Kind.ZOMBIE: Color(0.42, 0.58, 0.38)}
const RAGS := {Undead.Kind.SKELETON: Color(0.8, 0.78, 0.68), Undead.Kind.ZOMBIE: Color(0.25, 0.2, 0.15)}
const TURN_RATE := 3.0
const KNOCK_FORCE := 6.0
const FALL_LIMIT := -30.0
## The model's height scale: a skeleton is lean, a zombie stocky (ASSUMPTION).
const WIDTH := {Undead.Kind.SKELETON: 0.7, Undead.Kind.ZOMBIE: 1.1}

## Fact: a plain weapon struck it (the scene may tell the hunter only enchanted ones work).
signal shrugged

## Set before add_child: a zombie, else a skeleton.
var zombie := false
var kind: Undead.Kind = Undead.Kind.SKELETON
var hunter: CharacterBody3D
var undead: Undead

var _model := Node3D.new()
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _hitbox := StaticBody3D.new()
var _walk := 0.0


func _ready() -> void:
	kind = Undead.Kind.ZOMBIE if zombie else Undead.Kind.SKELETON
	undead = Undead.new(kind)
	var body := CollisionShape3D.new()
	body.shape = CapsuleShape3D.new()
	(body.shape as CapsuleShape3D).radius = 0.4
	(body.shape as CapsuleShape3D).height = 2.0
	body.position.y = 1.0
	add_child(body)
	_hitbox.set_script(BoarHitbox)
	_hitbox.collision_layer = 32
	_hitbox.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	(shape.shape as CapsuleShape3D).radius = 0.6
	(shape.shape as CapsuleShape3D).height = 2.3
	shape.position.y = 1.15
	_hitbox.add_child(shape)
	add_child(_hitbox)
	_build()
	add_child(_model)
	_rise()


func _build() -> void:
	var w: float = WIDTH[kind]
	var skin := _material(SKIN[kind])
	var rags := _material(RAGS[kind])
	_part(Vector3(0.2 * w, 0.9, 0.0), Vector3(0.18 * w, 0.9, 0.18 * w), skin, _legs, 0.9)
	_part(Vector3(-0.2 * w, 0.9, 0.0), Vector3(0.18 * w, 0.9, 0.18 * w), skin, _legs, 0.9)
	var torso := MeshInstance3D.new()
	torso.mesh = BoxMesh.new()
	(torso.mesh as BoxMesh).size = Vector3(0.7 * w, 0.8, 0.35 * w)
	torso.position.y = 1.35
	torso.material_override = rags
	_model.add_child(torso)
	_part(Vector3(0.5 * w, 1.7, 0.0), Vector3(0.14 * w, 0.8, 0.14 * w), skin, _arms, 0.8, -1.2)
	_part(Vector3(-0.5 * w, 1.7, 0.0), Vector3(0.14 * w, 0.8, 0.14 * w), skin, _arms, 0.8, -1.2)
	var head := MeshInstance3D.new()
	head.mesh = SphereMesh.new()
	(head.mesh as SphereMesh).radius = 0.24
	(head.mesh as SphereMesh).height = 0.48
	head.position.y = 2.0
	head.material_override = skin
	_model.add_child(head)
	for side in [-1.0, 1.0]:  # dark eye sockets
		var eye := MeshInstance3D.new()
		eye.mesh = SphereMesh.new()
		(eye.mesh as SphereMesh).radius = 0.05
		(eye.mesh as SphereMesh).height = 0.1
		eye.position = Vector3(0.09 * side, 2.04, -0.2)
		eye.material_override = _material(Color(0.05, 0.02, 0.02) if kind == Undead.Kind.SKELETON else Color(0.9, 0.1, 0.05))
		_model.add_child(eye)


## A limb hinged at its top: pivot at pos, box hanging down; arms start raised forward.
func _part(pos: Vector3, size: Vector3, material: Material, into: Array[Node3D], drop: float, tilt := 0.0) -> void:
	var pivot := Node3D.new()
	pivot.position = pos
	pivot.rotation.x = tilt
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	(mesh.mesh as BoxMesh).size = size
	mesh.position.y = -drop / 2.0
	mesh.material_override = material
	pivot.add_child(mesh)
	_model.add_child(pivot)
	into.append(pivot)


static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	return material


## Climbs out of the ground (also after it was brought down).
func _rise() -> void:
	_model.rotation.x = 0.0
	_model.scale = Vector3.ONE
	_model.position.y = -2.4
	create_tween().tween_property(_model, "position:y", 0.0, Undead.RISE_SECONDS)
	_hitbox.collision_layer = 32
	Sfx.play(self, "bump", 0.0, 30.0)


## Weapons come here through the hitbox (the hunter's reach ray, thrown spears, arrows).
func spear_hit(amount: int) -> void:
	if undead.down or undead.rising():
		return
	var enchanted: bool = hunter != null and hunter.get_meta("enchanted", false)
	if not enchanted:
		shrugged.emit()
	Sfx.play(self, "bump", 0.0, 25.0)
	if undead.take_hit(amount, enchanted):
		_fall()


func net_hit() -> void:
	pass


## Too heavy to be pushed by a club or a ram.
func knock(_impulse: Vector3, _damage: int = 0, _rammer: Resource = null) -> void:
	pass


## The skeleton crumbles to a heap of bones, the zombie drops; both lie still until they rise again.
func _fall() -> void:
	_hitbox.collision_layer = 0
	var fall := create_tween()
	if kind == Undead.Kind.SKELETON:
		fall.tween_property(_model, "scale:y", 0.12, 0.4)
	else:
		fall.tween_property(_model, "rotation:x", -PI / 2.0, 0.6)
		fall.parallel().tween_property(_model, "position:y", 0.3, 0.6)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	if global_position.y < FALL_LIMIT:
		queue_free()
		return
	if undead.tick(delta):
		_rise()
	var speed := 0.0
	if hunter != null and not undead.down and not undead.rising():
		var to := hunter.global_position - global_position
		to.y = 0.0
		rotation.y = rotate_toward(rotation.y, atan2(-to.x, -to.z), TURN_RATE * delta)
		var dist := to.length()
		if undead.strike(dist):
			hunter.knock(to.normalized() * KNOCK_FORCE, undead.damage())
			Sfx.play(self, "bump", 0.0, 25.0)
		elif dist > Undead.REACH * 0.8:
			speed = undead.speed()
	var forward := -global_basis.z
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	move_and_slide()
	_swing(delta, speed)


## Legs scissor while it walks; arms hang forward, reaching.
func _swing(delta: float, speed: float) -> void:
	if undead.down:
		return
	_walk += delta * speed * 2.5
	for i in _legs.size():
		_legs[i].rotation.x = sin(_walk + PI * i) * 0.6 * minf(speed, 1.0)
	for arm in _arms:
		arm.rotation.x = -1.3 + sin(_walk * 0.5) * 0.15
