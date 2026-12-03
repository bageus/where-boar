extends Node3D

## Terminator teleport egg (issue 8, owner issue #87): a big white egg, big enough to hide the terminator,
## swells on the ground and stands HOLD_SECONDS with lightning crackling round it, then emits opened
## (the terminator is placed inside) and shrinks away, leaving the terminator. The origin is on the ground.

signal opened

const Sfx = preload("res://game/core/sfx/public/sfx.gd")

## Egg radius and height, metres: the cyborg is ~2.5 m long and ~1.5 m high (cyborg_body.gd MODEL_SCALE).
const RADIUS := 1.7
const HEIGHT := 3.2
## Sunk this far so the egg sits in the ground rather than on a point.
const SINK := 0.25
const GROW_SECONDS := 0.35
## Owner: the egg stays in view about 2-3 s.
const HOLD_SECONDS := 2.5
const FADE_SECONDS := 0.3
const BOLTS := 4
const BOLT_SEGMENTS := 7
const BOLT_WIDTH := 0.07
## Bolts jump to a new shape this often, seconds.
const FLICKER := 0.07

var _bolts := ImmediateMesh.new()
var _bolt_material := StandardMaterial3D.new()
var _light := OmniLight3D.new()
var _flicker_left := 0.0
var _crackling := false


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.97, 0.97, 0.95)
	material.emission_enabled = true
	material.emission = Color(0.85, 0.9, 1.0)
	material.emission_energy_multiplier = 0.25
	material.roughness = 0.35
	var egg := SphereMesh.new()
	egg.radius = RADIUS
	egg.height = HEIGHT
	egg.material = material
	var shell := MeshInstance3D.new()
	shell.mesh = egg
	shell.position.y = HEIGHT / 2.0 - SINK
	add_child(shell)
	_bolt_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bolt_material.albedo_color = Color(0.75, 0.88, 1.0)
	_bolt_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var bolts := MeshInstance3D.new()
	bolts.mesh = _bolts
	bolts.material_override = _bolt_material
	bolts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bolts)
	_light.light_color = Color(0.7, 0.85, 1.0)
	_light.omni_range = 10.0
	_light.position.y = HEIGHT / 2.0
	add_child(_light)
	Sfx.play(self, "electric", 0.0, 50.0)  # crackling while the egg stands (issue #107)
	scale = Vector3.ONE * 0.01
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ONE, GROW_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: _crackling = true)
	tween.tween_interval(HOLD_SECONDS)
	tween.tween_callback(_open)
	tween.tween_property(self, "scale", Vector3(0.01, 0.01, 0.01), FADE_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)


func _process(delta: float) -> void:
	_flicker_left -= delta
	if not _crackling or _flicker_left > 0.0:
		return
	_flicker_left = FLICKER
	_light.light_energy = randf_range(1.0, 6.0)
	_draw_bolts()


func _open() -> void:
	_crackling = false
	_bolts.clear_surfaces()
	_light.light_energy = 0.0
	opened.emit()


## Each bolt jags from a point on the shell out to the ground beside the egg, drawn as flat strips turned to the camera.
func _draw_bolts() -> void:
	_bolts.clear_surfaces()
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := to_local(camera.global_position)
	_bolts.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in BOLTS:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		var start := dir * RADIUS * 0.9 + Vector3.UP * randf_range(0.6, HEIGHT - 0.6)
		var end := dir * randf_range(RADIUS + 0.8, RADIUS + 2.5)
		var from := start
		for s in BOLT_SEGMENTS:
			var to := start.lerp(end, float(s + 1) / BOLT_SEGMENTS)
			if s < BOLT_SEGMENTS - 1:
				to += Vector3(randf_range(-0.35, 0.35), randf_range(-0.25, 0.25), randf_range(-0.35, 0.35))
			var side := (to - from).cross(eye - from).normalized() * BOLT_WIDTH
			for v in [from - side, from + side, to + side, from - side, to + side, to - side]:
				_bolts.surface_add_vertex(v)
			from = to
	_bolts.surface_end()
