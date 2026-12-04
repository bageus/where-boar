extends CharacterBody3D

## A wild rooster or turkey on the hunt map (D024): wanders, runs from a close hunter crying out,
## caught by a net or by hand (E) when the hunter gets close enough. Shows the owner's rigged bird model
## (tools/rig_birds.py) that idles, pecks, walks and runs.

const Sfx = preload("res://game/core/sfx/public/sfx.gd")

## Fact: a net caught this animal; it goes to the camp pen.
signal caught(animal_id: String)
## Fact: a weapon killed this animal (owner, 2026-10-27); nothing goes to the pen.
signal killed(animal_id: String)
## Fact: the net or a hand reached it but the cages have no room for its kind (#135).
signal refused(animal_id: String)

# ASSUMPTION numbers (D013): slower than a sprinting hunter (7 m/s).
const WANDER_SPEED := 1.0
const RUN_SPEED := 5.0
const SHY_RADIUS := 6.0
const TURN_SECONDS := 2.0
## How close the hunter must be to grab it with E (playtest 2026-10-27, ASSUMPTION).
const CATCH_RADIUS := 1.8
const CALL_SECONDS := 1.2
## A calm bird clucks or gobbles quietly this often (ASSUMPTION).
const IDLE_MIN_SECONDS := 6.0
const IDLE_MAX_SECONDS := 15.0
## The peck clip dips the beak and chest under the floor; the model is lifted this much while pecking, metres.
const PECK_LIFT := 0.06
## Share of wander turns spent standing and pecking the ground (ASSUMPTION).
const PECK_CHANCE := 0.4
const MODEL_WALK_SPEED := 1.0  # ground speed the walk cycle was keyed for, m/s (ASSUMPTION)
const MODEL_RUN_SPEED := 4.0

## Logical clip -> the names it may have in a model (first one found is used).
const ALIASES := {"idle": ["idle", "Perch"], "walk": ["walk", "Walk", "Fly"], "run": ["run", "Run", "Fly"],
	"peck": ["peck", "Peck"], "fly": ["Fly", "run"]}  # raven/falcon never walk: perched ones fly off when scared

@export var animal_id := "rooster"
## Model scenes; one is picked when the animal is made.
@export var models: Array[PackedScene] = []

## Injected by the map: animal_id -> whether the cages have room for one more.
var room := func(_id: String) -> bool: return true
## Injected by the map.
var hunter: Node3D
## Rare birds (RareBirds): speed factor, sound of the plain bird, model look, a perched bird sits still until the
## hunter comes within SHY_RADIUS (or `fly_radius`, then it flies away for good), `seek` is a spot a calm bird runs to.
var speed_mult := 1.0
var voice := ""
## Sound group of the bird's own calls (kiwi, crow, falcon: the owner's recordings), "" for the rooster/turkey call and idle sets.
var sound := ""
var look: Dictionary = {}
var perched := false
var fly_radius := 0.0
var seek: Variant = null

var _heading := Vector2.ZERO
var _turn_left := 0.0
var _call_left := 0.0
var _idle_left := randf_range(0.0, IDLE_MAX_SECONDS)
var _pecking := false
var _player: AnimationPlayer
var _clips := {}


func _ready() -> void:
	voice = voice if voice != "" else animal_id
	$Call.stream = Sfx.stream(_call_group())
	var model: Node3D = models.pick_random().instantiate()
	model.name = "Model"
	if look.has("golden"):  # shortcut: flat tint over the plain model, until the rare birds have art
		model.scale = Vector3.ONE * look["scale"]
		var paint := StandardMaterial3D.new()
		paint.albedo_color = look["tint"]
		paint.roughness = 0.6
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = paint
	add_child(model)
	_player = model.find_child("AnimationPlayer") as AnimationPlayer
	for anim in ALIASES:  # the rigged kiwi, raven and falcon keep their own clip names
		for alias: String in ALIASES[anim]:
			if _player.has_animation(alias):
				_clips[anim] = alias
				break
		if _clips.has(anim) and anim != "fly":
			_player.get_animation(_clips[anim]).loop_mode = Animation.LOOP_LINEAR
	if not _clips.has("idle"):
		_clips["idle"] = _clips["peck"]  # the kiwi's rest is pecking (owner, 2026-12-03)
	_player.play(_clips["idle"])
	_player.seek(randf() * _player.current_animation_length)  # birds in a group do not move in step


## The hunter pressed E nearby; true when it was close enough to grab.
func try_grab(hunter_pos: Vector3) -> bool:
	if global_position.distance_to(hunter_pos) > CATCH_RADIUS:
		return false
	net_hit()
	return true


## Any weapon hit kills a bird.
func spear_hit(_amount: int) -> void:
	killed.emit(animal_id)
	queue_free()


## Same entry point the net uses on boars.
func net_hit() -> void:
	if not room.call(animal_id):
		refused.emit(animal_id)
		return
	caught.emit(animal_id)
	queue_free()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	var pos := Vector2(global_position.x, global_position.z)
	var away := pos - Vector2(hunter.global_position.x, hunter.global_position.z)
	var speed := WANDER_SPEED * speed_mult
	if perched:
		if away.length() < maxf(SHY_RADIUS, fly_radius):
			perched = false
			if fly_radius > 0.0:
				_fly_off()
				return
		else:
			_animate(0.0)
			return
	if away.length() < SHY_RADIUS:
		_heading = away.normalized()
		speed = RUN_SPEED * speed_mult
		_pecking = false
		_call_left -= delta
		if _call_left <= 0.0:
			_call_left = CALL_SECONDS
			$Call.play()
			if randf() < 0.3:  # a second voice over the first now and then
				Sfx.play(self, _call_group(), -4.0, 30.0, randf_range(0.1, 0.3))
	else:
		_idle_left -= delta
		if _idle_left <= 0.0:
			_idle_left = randf_range(IDLE_MIN_SECONDS, IDLE_MAX_SECONDS)
			if randf() < 0.6:  # not every time (owner, 2026-10-29)
				Sfx.play(self, sound if sound != "" else voice + "_idle", -10.0, 20.0)
		_turn_left -= delta
		if seek != null:
			_heading = Vector2(seek.x - global_position.x, seek.z - global_position.z).normalized()
			speed = RUN_SPEED * speed_mult
			_pecking = false
		elif _turn_left <= 0.0:
			_heading = Vector2.from_angle(randf() * TAU)
			_turn_left = TURN_SECONDS
			_pecking = randf() < PECK_CHANCE
		if _pecking and seek == null:
			speed = 0.0
	velocity.x = _heading.x * speed
	velocity.z = _heading.y * speed
	move_and_slide()
	_animate(speed)


## A perched bird that saw the hunter rises and is gone.
func _fly_off() -> void:
	set_physics_process(false)
	$Collision.disabled = true
	Sfx.play(self, _call_group(), -2.0, 30.0)
	_player.play(_clips["fly"], 0.1)
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "position:y", position.y + 14.0, 1.6)
	tween.tween_property(self, "scale", Vector3.ONE * 0.4, 1.6)
	tween.chain().tween_callback(queue_free)


func _call_group() -> String:
	return sound if sound != "" else voice + "_call"


## Faces the heading (models look along -Z) and plays the animation for the ground speed.
func _animate(speed: float) -> void:
	if speed > 0.0:
		rotation.y = atan2(-_heading.x, -_heading.y)
	var anim := ("peck" if _pecking else "idle") if speed == 0.0 else ("walk" if speed < RUN_SPEED else "run")
	_player.play(_clips[anim], 0.2)
	var model: Node3D = $Model
	model.position.y = move_toward(model.position.y, PECK_LIFT if _clips[anim] == _clips["peck"] else 0.0, 0.5 * get_physics_process_delta_time())
	_player.speed_scale = 1.0 if speed == 0.0 else speed / (MODEL_WALK_SPEED if anim == "walk" else MODEL_RUN_SPEED)
