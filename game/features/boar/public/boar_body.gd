extends CharacterBody3D

## Boar agent on a hunt map: holds the domain Boar and steers by its state (M002).

const BoarAlert = preload("res://game/features/boar/domain/boar_alert.gd")
const BoarIdle = preload("res://game/features/boar/domain/boar_idle.gd")
const BoarHide = preload("res://game/features/boar/domain/boar_hide.gd")
const Surroundings = preload("res://game/features/boar/presentation/boar_surroundings.gd")
const StunStars = preload("res://game/features/boar/presentation/stun_stars.gd")
const BoarFlight = preload("res://game/features/boar/presentation/boar_flight.gd")
const BoarDash = preload("res://game/features/boar/presentation/boar_dash.gd")
const BoarBump = preload("res://game/features/boar/public/boar_bump.gd")

# ASSUMPTION numbers (D013); per-type speeds and senses live in BoarType.
const WANDER_SPEED := 1.5
const ESCAPE_RADIUS := 3.0
const WANDER_TURN_SECONDS := 2.0
const PANIC_TURN_SECONDS := 0.6
const PANIC_TURN_MAX := PI / 3.0
const CORPSE_SECONDS := 3.0
const LYING_LIFT := 0.45
# Ram (M005): exaggerated knockback by speed, ASSUMPTION numbers (D013).
const RAM_MIN_SPEED := 6.0
const RAM_IMPULSE := 14.0
const RAM_COOLDOWN := 1.0
const KNOCK_DECAY := 6.0
# Charge after an attack (D018), ASSUMPTION numbers (D013).
const PANIC_SECONDS := 2.5
const CHARGE_SECONDS := 4.0
## How long a shout or a fence steers a boar before it runs normally again.
const SHOUT_SECONDS := 2.0
const FENCE_TURN_SECONDS := 1.5
# Herds (M009), ASSUMPTION numbers (D013).
const HERD_ALARM_RADIUS := 8.0
## Beyond this many metres (past the widest perception, 22 m x 1.5 mounted) a calm boar thinks every THINK_EVERY ticks.
const THINK_FAR := 40.0
const THINK_EVERY := 4
const HERD_SPREAD := 6.0
## Split-off groups and loners rejoin mates within this reach once calm (playtest 2026-10-27).
const HERD_REJOIN_RADIUS := 30.0
## How far a wall or fence turns a boar away from its normal, radians.
const WALL_TURN_SPREAD := PI / 4.0
## Physics layer 6: the boar's hitbox (weapons and the hunter's E look for it).
const HITBOX_LAYER := 1 << 5
## Physics layer 5: bushes and other cover that block a boar's sight but not movement.
const COVER_LAYER := 1 << 4
## Boar eye and hunter body heights for the line of sight, metres (ASSUMPTION).
const EYE_RISE := 0.5
const HUNTER_RISE := 0.8
## Speed share left while wading through a river (ASSUMPTION).
const WADE_SPEED_SCALE := 0.5
# Alert and flight (playtest 2026-10-27), ASSUMPTION numbers (D013).
## A flight lasts this long, then the boar calms down; twice as long after it saw a boar killed.
const FLIGHT_SECONDS := 10.0
const WITNESS_FLIGHT_SCALE := 2.0
## Chance an alarmed calm boar attacks instead of fleeing, times its type's aggression.
const ALERT_ATTACK_SHARE := 0.5
const ALERT_MARKS := ["", "?", "!", "!!"]
const ALERT_COLORS := [Color.WHITE, Color.YELLOW, Color.ORANGE, Color.RED]
## Hunter health lost per point of boar damage (hunter health 100, boar damage 1–2).
const HP_PER_DAMAGE := 20
const Difficulty = preload("res://game/features/boar/public/difficulty.gd")
var difficulty := 1.0  # health and ram damage scale with finished hunts (#114); set before add_child
var _max_health := 1
## A free boar running this close to a snared one frees it (owner, 2026-10-30; distance ASSUMPTION).
const RESCUE_RADIUS := 2.0
const RESCUE_MIN_SPEED := 1.0
const PIT_FALL_SECONDS := 0.3

## Fact: the boar's hunt ended (DEAD, CAPTURED or ESCAPED); kind is a BoarOutcome.Kind.
## wounded: the boar was hurt before it was caught (pays less).
signal outcome_reached(type_id: String, kind: int, wounded: bool)
## Fact: a trap started (true) or stopped (false) holding the boar. Held boars count as caught at hunt end.
signal held_changed(held: bool)

@export var boar_type: BoarType = preload("res://game/features/boar/content/boar_common_brown.tres")

## Injected by the scene that spawns the boar.
var hunter: Node3D
var escape_zones: Array[Vector2] = []
## Bait nodes on the map (shared array owned by the map); each has attract_radius.
var baits: Array[Node3D] = []
## Herd mates including this boar (shared array); empty for a loner.
var herd: Array[Node3D] = []

var boar: Boar
var alert := BoarAlert.new()
var idle := BoarIdle.new()
var hideout := BoarHide.new()
var flight := BoarFlight.new()
var _heading := Vector2.ZERO
## Wander angle or panic deflection, re-rolled when _turn_left runs out.
var _turn := 0.0
var _turn_left := 0.0
var _knock := Vector3.ZERO
var _ram_cooldown := 0.0
## Flight deflection rolled when the boar gets scared, so a herd scatters.
var _scatter := 0.0
var dash := BoarDash.new()
var _calm_left := 0.0
var _was_fleeing := false
## Set when the boar saw another boar killed; makes the current flight longer.
var _flight_scale := 1.0
var _reported := false
## River segments the boar is standing in; rivers call wade().
var _wading := 0
## Seconds in the current domain state.
var _state_time := 0.0
var _charge_rolled := false
var _forced_heading := Vector2.ZERO
var _forced_left := 0.0
var _stun_left := 0.0
var _stars: Node3D
## Held by a snare: another boar running past can free it.
var _snared := false
## Standing at a bait and eating it.
var _eating := false
## Seconds since the boar last thought (see THINK_FAR).
var _unthought := 0.0
var _leaving := false

@onready var _label: Label3D = $Label
@onready var _alert_mark: Label3D = $AlertMark
@onready var _health_fill: MeshInstance3D = $HealthBar/Fill


func _ready() -> void:
	_max_health = Difficulty.scaled(boar_type.max_health, difficulty); boar = Boar.new(boar_type.id, _max_health)
	$Model.show_type(boar_type)
	_show_state()


func spear_hit(amount: int) -> void:
	if boar.state == Boar.State.DEAD: return  # a corpse takes no more hits
	var was_charging := boar.state == Boar.State.CHARGE
	boar.take_hit(amount); $Sounds.squeal(); $Model.flash()
	if boar.state == Boar.State.CHARGE:
		# Mid-ram: the hit hurts but does not stop it.
		_after_change()
		return
	_calm_left = FLIGHT_SECONDS * _flight_scale
	alert.alarm()
	hideout.stop()
	if was_charging and boar.state == Boar.State.FLEE:
		# Scared off: runs any way that leads away from the hunter.
		var away := Vector2(global_position.x - hunter.global_position.x, global_position.z - hunter.global_position.z).normalized()
		_forced_heading = away.rotated(randf_range(-PI / 2.0, PI / 2.0))
		_forced_left = SHOUT_SECONDS
	_turn_left = 0.0
	_state_time = 0.0
	_charge_rolled = false
	_after_change()


## A hunter shouted at shout_pos (M014): a free boar runs off at an angle, never panics.
func hear_shout(shout_pos: Vector3) -> void:
	if boar.state not in [Boar.State.WANDER, Boar.State.FLEE]:
		return
	_forced_heading = BoarSenses.shout_heading(boar, Vector2(global_position.x, global_position.z),
			Vector2(shout_pos.x, shout_pos.z), 1 if randf() < 0.5 else -1)
	_forced_left = SHOUT_SECONDS
	hideout.stop()
	_show_state()


## A rooster crowed at pos (M016): a calm or fleeing boar runs straight away from it.
func driven_from(pos: Vector3) -> void:
	if boar.state not in [Boar.State.WANDER, Boar.State.FLEE]:
		return
	boar.flee()
	_forced_heading = Vector2(global_position.x - pos.x, global_position.z - pos.z).normalized()
	_forced_left = SHOUT_SECONDS
	hideout.stop()
	_show_state()


func net_hit() -> void:
	var was_held := boar.state == Boar.State.TRAPPED
	var unaware := boar.state == Boar.State.WANDER
	boar.net_capture()
	if unaware and boar.state == Boar.State.CAPTURED:
		_warn_herd_of_capture()
	if was_held:
		held_changed.emit(false)
	_after_change()


## Pit with leaves: the boar drops to the bottom of the pit at center and stays until the hunt ends.
func fall_in_pit(center: Vector3, depth: float) -> void:
	if not boar.is_free():
		return
	_hold()
	global_position = Vector3(center.x, global_position.y, center.z)
	create_tween().tween_property($Model, "position:y", -depth, PIT_FALL_SECONDS) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## Snare: holds the boar until another boar runs past it or the hunter takes it (owner, 2026-10-30).
func snare() -> void:
	if boar.is_free():
		_hold()
		_snared = true


## Tripwire: the boar falls and lies stunned for a while, stars circling over it (owner, 2026-10-30).
func trip(seconds: float, lie := true) -> void:
	if boar.is_free():
		_stun_left = seconds
		_lie(lie)
		$Sounds.trapped(seconds)
		_stars = StunStars.new()
		_stars.position.y = 1.0
		add_child(_stars)


## Boars whose hitbox is within radius of point.
static func near(world: World3D, point: Vector3, radius: float) -> Array[Node]:
	return Surroundings.hitboxes_near(world, point, radius, HITBOX_LAYER)


## The hunter's E: a boar held by a snare or a pit, or lying stunned, is caught for good. False if it is neither.
func take_held() -> bool:
	if boar.state != Boar.State.TRAPPED and not (_stun_left > 0.0 and boar.is_free() and $Model.rotation.z != 0.0):
		return false
	net_hit()
	return true


func _end_stun() -> void:
	_stun_left = 0.0
	_lie(false)
	if _stars:
		_stars.queue_free(); _stars = null


## Lays only the model on its side, lifted by half its width so it rests on the ground; turning the physics
## body sank corpses into the terrain (playtest 2026-10-28).
func _lie(down: bool) -> void:
	$Model.rotation.z = PI / 2.0 if down else 0.0
	$Model.position.y = LYING_LIFT if down else 0.0


## The cage gate drops behind the boar: caught, it stands in the cage till the hunt ends.
func cage_capture() -> void:
	net_hit()
	$Model.stand()


func _hold() -> void:
	boar.trap()
	_show_state()
	held_changed.emit(true)


## Knocked by a ram or another boar: pushed along `impulse` for a moment.
func knock(impulse: Vector3, _damage: int = 0, _rammer: Resource = null) -> void:
	_knock = impulse * boar_type.knock_scale


func _after_change() -> void:
	if not boar.is_free() and _stun_left > 0.0:
		_end_stun()
	_show_state()
	_show_alert()
	_report_outcome()
	if boar.state == Boar.State.DEAD:
		$Model.die(); $Sounds.silent = true
		get_tree().create_timer(CORPSE_SECONDS).timeout.connect(_remove_corpse)
		# Boars that see this one die run in panic twice as long (playtest 2026-10-27).
		for other in Surroundings.witnesses(self):
			other.saw_kill()
	elif boar.state == Boar.State.CAPTURED:
		$Model.net_fall()


## A corpse with spears, arrows or nets stuck in it stays until all of them are taken back, then disappears.
func _remove_corpse() -> void:
	var stuck := not find_children("*", "RigidBody3D", true, false).is_empty()  # stuck items ride bone sockets in the model
	if stuck:
		get_tree().create_timer(1.0).timeout.connect(_remove_corpse)
	else:
		queue_free()


## Caught from ambush: nearby herd mates turn wary, or run if they already were (owner, 2026-10-27).
func _warn_herd_of_capture() -> void:
	for mate in herd:
		if mate != self and is_instance_valid(mate) and mate.global_position.distance_to(global_position) <= HERD_ALARM_RADIUS:
			mate.witness_capture()


func witness_capture() -> void:
	if boar.state != Boar.State.WANDER:
		return
	if alert.witness_capture():
		boar.flee()
	_show_alert()


## Terminators landed (issue 8): every free boar leaves the map through the nearest escape zone.
func leave() -> void:
	if not boar.is_free(): return
	_leaving = true; boar.flee(); hideout.stop(); _show_state()  # runs for the nearest zone, never calms down


func saw_kill() -> void:
	if not boar.is_free():
		return
	boar.flee()
	alert.alarm()
	_flight_scale = WITNESS_FLIGHT_SCALE
	_calm_left = FLIGHT_SECONDS * WITNESS_FLIGHT_SCALE


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	if _snared and boar.state == Boar.State.TRAPPED and Surroundings.rescued(self, RESCUE_RADIUS, RESCUE_MIN_SPEED):
		_snared = false
		boar.break_free()
		_state_time = 0.0
		_show_state()
		held_changed.emit(false)
	if _stun_left > 0.0:
		_stun_left -= delta
		if _stun_left <= 0.0:
			_end_stun()
	if not boar.is_free() or _stun_left > 0.0:
		velocity.x = 0.0
		velocity.z = 0.0
		_move(delta, false)
		return
	var pos := Vector2(global_position.x, global_position.z)
	var hunter_pos := Vector2(hunter.global_position.x, hunter.global_position.z)
	# Calm boars far from the hunter think every few ticks, in turn, and keep going meanwhile (owner, 2026-11-07: 8 FPS).
	_unthought += delta
	if boar.state == Boar.State.WANDER and pos.distance_squared_to(hunter_pos) > THINK_FAR * THINK_FAR \
			and (Engine.get_physics_frames() + get_instance_id()) % THINK_EVERY != 0:
		_move(delta, true)
		return
	var tick := delta
	delta = _unthought
	_unthought = 0.0
	var before := boar.state
	_perceive(delta, pos, hunter_pos)
	if boar.state == Boar.State.WANDER and not herd.is_empty():
		BoarSenses.hear_herd(boar, pos, Surroundings.herd_positions(self, true), HERD_ALARM_RADIUS)
	for zone in escape_zones:
		BoarSenses.enter_zone(boar, pos, zone, ESCAPE_RADIUS)
	if boar.state == Boar.State.ESCAPED:
		_report_outcome()
		queue_free()
		return
	_state_time += delta
	_maybe_charge()
	_track_flight(delta, pos, hunter_pos)
	if boar.state != before:
		_state_time = 0.0
		if before == Boar.State.WANDER:
			_scatter = BoarSenses.scatter_angle(randf(), randf())
			$Sounds.cry()
		_show_state()
	_steer(delta, pos, hunter_pos)
	_move(tick, true)


## Knock, slide and animate; a free boar standing on the ground (grazing, resting) skips the slide.
func _move(delta: float, free: bool) -> void:
	_apply_knock(delta)
	if free and is_on_floor() and velocity.x == 0.0 and velocity.z == 0.0:
		$Model.move(0.0, _eating)
		return
	move_and_slide()
	$Model.move(Vector2(velocity.x, velocity.z).length() if free else 0.0, _eating and free)
	if free:
		_ram(delta)


## A calm boar that keeps noticing the hunter grows alarmed in three stages, then flees or attacks;
## a sneaking hunter is only noticed in front of the boar and not behind cover (M002).
func _perceive(delta: float, pos: Vector2, hunter_pos: Vector2) -> void:
	if boar.state != Boar.State.WANDER:
		_show_alert()
		return
	var facing := Vector2(-global_basis.z.x, -global_basis.z.z)
	var sneaking: bool = hunter.get("crouching") == true
	var mounted: bool = hunter.get("ride") != null and hunter.ride.is_riding()
	var radius := boar_type.perception_radius * (BoarSenses.MOUNTED_RADIUS_SCALE if mounted else 1.0)
	var distance := pos.distance_to(hunter_pos)
	var clear := true
	if sneaking and distance <= radius and BoarSenses.in_view(pos, facing, hunter_pos):
		clear = Surroundings.sight_clear(self, hunter, EYE_RISE, HUNTER_RISE, COVER_LAYER)  # cover hides even in the same patch
	var noticed := BoarSenses.notices(pos, hunter_pos, radius, facing, sneaking, clear, hunter.global_position.y - global_position.y)
	alert.tick(delta, noticed, radius / maxf(distance, 0.1) * (BoarSenses.MOUNTED_ALARM_RATE_SCALE if mounted else 1.0))
	if alert.alarmed():
		if not mounted and randf() < boar_type.aggression * ALERT_ATTACK_SHARE:
			boar.attack()
			_charge_rolled = true
		else:
			boar.flee()
	_show_alert()


## Flights end after a while (playtest 2026-10-27): the boar calms down but stays wary.
## On the way it may hide in tall grass and calm down there instead (owner, 2026-11-01).
func _track_flight(delta: float, pos: Vector2, hunter_pos: Vector2) -> void:
	var fleeing := boar.state in [Boar.State.FLEE, Boar.State.PANIC]
	if fleeing and not _was_fleeing:
		_calm_left = FLIGHT_SECONDS * _flight_scale
		alert.alarm()
		hideout.start_flight()
	_was_fleeing = fleeing
	if not fleeing or _leaving:
		return
	if hideout.active():
		var was_hidden := hideout.hidden()
		var result := hideout.tick(delta, pos, pos.distance_to(hunter_pos))
		if hideout.hidden() != was_hidden:
			_show_state()  # silent while hidden; calmed it comes out, flushed out it runs on for a full flight
			_calm_left = 0.0 if result == BoarHide.Result.CALMED else FLIGHT_SECONDS * _flight_scale
		if hideout.hidden():
			return
	elif hideout.wants() and Engine.get_physics_frames() % 15 == 0:
		hideout.consider(pos, Surroundings.tall_grass_near(self, BoarHide.SEEK_RADIUS + 8.0, COVER_LAYER))
	_calm_left -= delta
	if _calm_left <= 0.0:
		_calm_down()


## The flight is over: the boar roams off out of the grass it hid in; a stray heads back to its herd (owner, 2026-11-01).
func _calm_down() -> void:
	boar.calm()
	alert.settle()
	_flight_scale = 1.0
	_charge_rolled = false
	_was_fleeing = false
	idle.start(BoarIdle.Activity.ROAM, 1.0)
	_turn = (Vector2(global_position.x, global_position.z) - hideout.spot).angle() if hideout.radius > 0.0 else randf() * TAU
	_turn_left = idle.time_left
	hideout.stop()
	_show_state()


func is_hiding() -> bool:
	return hideout.hidden()


## Alert mark over the boar: ? heard something, ! wary, !! alarmed or running; none when hidden, dead or caught (owner, 2026-11-01).
func _show_alert() -> void:
	var level := 0 if hideout.hidden() else (alert.level() if boar.state == Boar.State.WANDER else (BoarAlert.MAX_LEVEL if boar.is_free() else 0))
	if _alert_mark.text != ALERT_MARKS[level]:
		_alert_mark.text = ALERT_MARKS[level]
		_alert_mark.modulate = ALERT_COLORS[level]


## A river calls this when the boar steps in (true) or out (false).
func wade(entered: bool) -> void:
	_wading += 1 if entered else -1


## A panicking boar rolls once whether to charge; a charge that hits nothing gives up.
## Cornered (or cunning, met head-on) a fleeing boar turns on the hunter (owner, 2026-11-02).
func _maybe_charge() -> void:
	if flight.turned_on and boar.state in [Boar.State.FLEE, Boar.State.PANIC]:
		boar.turn_on()
		_charge_rolled = true
		flight.turned_on = false
	elif boar.state == Boar.State.PANIC and _state_time >= PANIC_SECONDS and not _charge_rolled and not hideout.active():
		_charge_rolled = true
		if randf() < boar_type.aggression:
			boar.charge()
	elif boar.state == Boar.State.CHARGE and _state_time >= CHARGE_SECONDS and not boar.ramming:
		boar.end_charge()


func _steer(delta: float, pos: Vector2, hunter_pos: Vector2) -> void:
	_turn_left -= delta
	_forced_left -= delta
	var speed := WANDER_SPEED
	_eating = false
	match boar.state:
		Boar.State.WANDER:
			var live := baits.filter(is_instance_valid) + get_tree().get_nodes_in_group("baits")  # bait and baited cages
			var spots := Surroundings.bait_spots(live)
			var bait := BoarSenses.bait_target(pos, spots)
			if bait != -1:
				# Walk up to the bait, then stand and eat it up (owner 2026-11-01: 10 s, then it is gone).
				var to_bait := Vector2(spots[bait].x, spots[bait].y) - pos
				# Only real bait is eaten; a trap's built-in bait is walked into.
				_eating = to_bait.length() <= BoarSenses.EAT_DISTANCE and live[bait].has_method("eat")
				_heading = Vector2.ZERO if _eating else to_bait.normalized()
				if _eating and live[bait].has_method("eat"):
					live[bait].eat(delta)
			else:
				_idle(delta, pos)
		Boar.State.CHARGE:
			_heading = dash.heading(self, delta, pos, hunter_pos, RAM_IMPULSE, Difficulty.scaled(boar_type.damage * HP_PER_DAMAGE, difficulty))
			if boar.state != Boar.State.CHARGE:
				_state_time = 0.0
				_show_state()
			speed = boar_type.flee_speed
		_:
			var panic := boar.state == Boar.State.PANIC
			if panic and _turn_left <= 0.0:
				_turn = randf_range(-PANIC_TURN_MAX, PANIC_TURN_MAX)
				_turn_left = PANIC_TURN_SECONDS
			var away := BoarSenses.flee_heading(pos, hunter_pos, escape_zones).rotated((_turn if panic else 0.0) + _scatter)
			if _leaving and not escape_zones.is_empty(): away = (escape_zones[BoarSenses.nearest_zone(pos, escape_zones)] - pos).normalized()
			_heading = flight.heading(self, delta, _heading, pos, hunter_pos, away, EYE_RISE)
			speed = boar_type.panic_speed if panic else boar_type.flee_speed
	if hideout.active() and boar.state in [Boar.State.FLEE, Boar.State.PANIC]:
		_heading = hideout.heading(pos)
	if _forced_left > 0.0 and boar.state != Boar.State.CHARGE:
		_heading = _forced_heading
	if _wading > 0:
		speed *= WADE_SPEED_SCALE
	velocity.x = _heading.x * speed
	velocity.z = _heading.y * speed
	if _heading != Vector2.ZERO:
		rotation.y = atan2(-_heading.x, -_heading.y)


## Calm routine without bait (owner 2026-11-01): graze or stand on the spot, walk over to a herd mate, sometimes roam.
func _idle(delta: float, pos: Vector2) -> void:
	var mate := Surroundings.nearest_mate(self, pos, HERD_REJOIN_RADIUS)
	# Away from the herd (scattered by an attack): it goes back to the herd centre once it finds it in reach.
	var back := Surroundings.herd_cohesion(self, pos, HERD_SPREAD, HERD_REJOIN_RADIUS)
	idle.tick(delta, mate != Vector2.INF, randf(), back != Vector2.ZERO)
	match idle.activity:
		BoarIdle.Activity.JOIN:
			if back != Vector2.ZERO:
				_heading = back
			elif mate == Vector2.INF or pos.distance_to(mate) <= BoarIdle.MATE_DISTANCE:
				idle.arrived()
				_heading = Vector2.ZERO
			else:
				_heading = (mate - pos).normalized()
		BoarIdle.Activity.ROAM:
			if _turn_left <= 0.0:
				_turn = randf() * TAU
				_turn_left = WANDER_TURN_SECONDS
			_heading = Vector2.from_angle(_turn)
			if back != Vector2.ZERO:
				_heading = back
		_:
			_heading = Vector2.ZERO
	_eating = idle.activity == BoarIdle.Activity.GRAZE


func _apply_knock(delta: float) -> void:
	velocity.x += _knock.x
	velocity.z += _knock.z
	_knock = _knock.move_toward(Vector3.ZERO, KNOCK_DECAY * RAM_IMPULSE * delta)


## A fast boar that touches the hunter or another boar knocks it back (M005); walls and fences turn it round.
func _ram(delta: float) -> void:
	_ram_cooldown -= delta
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var other := hit.get_collider()
		if other.has_method("knock") and _ram_cooldown <= 0.0 and Vector2(velocity.x, velocity.z).length() >= RAM_MIN_SPEED:
			var push := Vector3(velocity.x, 0.0, velocity.z).normalized()
			var charging := boar.state == Boar.State.CHARGE
			other.knock(push * RAM_IMPULSE + Vector3.UP * 3.0, Difficulty.scaled(boar_type.damage * HP_PER_DAMAGE, difficulty) if charging else 0, boar_type)
			_ram_cooldown = RAM_COOLDOWN
			BoarBump.thud(self, other)
			if charging:
				boar.end_charge()
				_state_time = 0.0
				_show_state()
		elif absf(hit.get_normal().y) < 0.5 and not boar.ramming:
			# Fence (D024) or wall (playtest 2026-10-27): turn round and run off roughly along its normal.
			var normal := Vector2(hit.get_normal().x, hit.get_normal().z).normalized()
			if _forced_left <= 0.0 or _forced_heading.dot(normal) < 0.0:
				if $Sounds.running: BoarBump.into_object(self, hit)
				_forced_heading = normal.rotated(randf_range(-WALL_TURN_SPREAD, WALL_TURN_SPREAD))
				_forced_left = FENCE_TURN_SECONDS
				if boar.state == Boar.State.WANDER:
					_turn = _forced_heading.angle()


## Name of the current domain state, e.g. "FLEE".
func state_name() -> String:
	return Boar.State.keys()[boar.state]


## Final outcomes only; a trapped boar is counted by the map when the hunt ends.
func _report_outcome() -> void:
	var kind := boar.outcome_kind()
	if kind != BoarOutcome.Kind.NONE and not _reported and boar.state != Boar.State.TRAPPED:
		_reported = true
		outcome_reached.emit(boar_type.id, kind, boar.is_wounded())


func _show_state() -> void:
	_label.text = state_name()
	$Sounds.running = boar.state in [Boar.State.FLEE, Boar.State.PANIC, Boar.State.CHARGE] and not hideout.hidden()
	$Sounds.panicking = (boar.state == Boar.State.PANIC and not hideout.hidden()) or boar.state in [Boar.State.TRAPPED, Boar.State.CAPTURED]
	$HealthBar.visible = boar.state != Boar.State.DEAD
	var ratio := float(boar.health) / _max_health
	_health_fill.scale.x = maxf(ratio, 0.001)
	(_health_fill.material_override as StandardMaterial3D).albedo_color = Color.RED.lerp(Color.GREEN, ratio)
