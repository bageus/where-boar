extends CharacterBody3D

## Skeleton or zombie on a hunt map (issue #55): rises out of the ground, walks at the hunter and strikes him.
## Rules are in the domain UndeadRules; here only the body (the owner's 02_skeleton and 14_green_boar_rigged models),
## its clips and the hunter's hits. Only weapons the hunter has had enchanted at the shaman hut hurt it.
## Spawned by invasion_director.gd.

const UndeadRules = preload("res://game/features/boar/domain/undead.gd")
const Difficulty = preload("res://game/features/boar/public/difficulty.gd")
const BoarHitbox = preload("res://game/features/boar/public/boar_hitbox.gd")
const Sfx = preload("res://game/core/sfx/public/sfx.gd")

const MODELS := {
	UndeadRules.Kind.SKELETON: preload("res://assets/models/boar_new/02_skeleton.glb"),
	UndeadRules.Kind.ZOMBIE: preload("res://assets/models/boar_new/14_green_boar_rigged.glb"),
}
## The models are about 3 m long as imported; this makes them about a large boar's size (ASSUMPTION).
const MODEL_SCALE := 0.6
## Skeleton is 30% smaller (#123); the zombie keeps its size.
const SKELETON_SHRINK := 0.7
## The clips each undead has (the importer drops "_loop"); the skeleton has no wake-up, so it rises by a tween.
const DEATH := {UndeadRules.Kind.SKELETON: "Death_break_apart", UndeadRules.Kind.ZOMBIE: "Death_down"}
const WALK := "Walk"
const ATTACK := "Tusk_attack"
## The walk clip is keyed for this ground speed, m/s (ASSUMPTION).
const WALK_SPEED := 1.5
const RISE_DEPTH := 1.5
const TURN_RATE := 3.0
const KNOCK_FORCE := 6.0
const FALL_LIMIT := -30.0

## Fact: a plain weapon struck it (the scene may tell the hunter only enchanted ones work).
signal shrugged

## Set before add_child: a zombie, else a skeleton.
var zombie := false
var kind: UndeadRules.Kind = UndeadRules.Kind.SKELETON
var hunter: CharacterBody3D
var undead: UndeadRules

var _model: Node3D
var _player: AnimationPlayer
var _hitbox := StaticBody3D.new()


## Health and bite scale from the hunter's finished hunts (#114); set before add_child.
var difficulty := 1.0


func _ready() -> void:
	kind = UndeadRules.Kind.ZOMBIE if zombie else UndeadRules.Kind.SKELETON
	undead = UndeadRules.new(kind, Difficulty.scaled(UndeadRules.STATS[kind]["health"], difficulty))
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
	_model = MODELS[kind].instantiate()
	_model.scale = Vector3.ONE * MODEL_SCALE * (SKELETON_SHRINK if kind == UndeadRules.Kind.SKELETON else 1.0)
	add_child(_model)
	_player = _model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_player.get_animation(WALK).loop_mode = Animation.LOOP_LINEAR
	_rise()


## Climbs out of the ground (also after it was brought down): the walk pose, lifted from below.
func _rise() -> void:
	_player.play(WALK)
	_player.seek(0.0, true)
	_model.position.y = -RISE_DEPTH
	create_tween().tween_property(_model, "position:y", 0.0, UndeadRules.RISE_SECONDS)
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
	_player.speed_scale = 1.0
	_player.play(DEATH[kind])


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
			hunter.knock(to.normalized() * KNOCK_FORCE, Difficulty.scaled(undead.damage(), difficulty))
			Sfx.play(self, "bump", 0.0, 25.0)
			_player.speed_scale = 1.0
			_player.play(ATTACK)
		elif dist > UndeadRules.REACH * 0.8:
			speed = undead.speed()
	var forward := -global_basis.z
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	move_and_slide()
	_animate(speed)


## Walks at its speed and holds still otherwise; a strike plays to its end, death holds its last frame.
func _animate(speed: float) -> void:
	if undead.down or undead.rising() or (_player.current_animation == ATTACK and _player.is_playing()):
		return
	if speed > 0.0:
		_player.play(WALK, 0.2)
		_player.speed_scale = speed / WALK_SPEED
	else:
		_player.pause()
