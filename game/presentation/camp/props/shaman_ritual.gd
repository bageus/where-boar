extends Node3D

## The shaman's ritual round the shaman hut (issue #20): the hut's sign counts down to the next ritual; while
## it lasts a glowing circle and mist lie round the hut and the hunter standing in the circle is blessed.

const Shaman = preload("res://game/features/settlement/public/shaman.gd")

## Fact: the hunter was blessed (the camp saves).
signal blessed

## Injected before entering the tree.
var progress: RefCounted
var hunter: Node3D
var label: Label3D
var _circle := MeshInstance3D.new()
var _mist := MeshInstance3D.new()
var _wait := 0.0
var _smoke: GPUParticles3D
const MIST_HEIGHT := 9.0  # well above the hut (issue #89)


func _ready() -> void:
	var ring := CylinderMesh.new()
	ring.top_radius = Shaman.RADIUS
	ring.bottom_radius = Shaman.RADIUS
	ring.height = 0.04
	_circle.mesh = ring
	_circle.material_override = _glow(Color(0.55, 1.0, 0.75, 0.35))
	_circle.position.y = 0.03
	var mist := CylinderMesh.new()
	mist.top_radius = Shaman.RADIUS * 0.9
	mist.bottom_radius = Shaman.RADIUS
	mist.height = MIST_HEIGHT
	mist.cap_top = false
	mist.cap_bottom = false
	_mist.mesh = mist
	_mist.material_override = _glow(Color(0.8, 0.85, 0.9, 0.3))
	_mist.position.y = MIST_HEIGHT / 2.0
	var smoke := GPUParticles3D.new()  # smoke drifting up inside the column
	smoke.amount = 40
	smoke.lifetime = 5.0
	smoke.visibility_aabb = AABB(Vector3(-4, 0, -4), Vector3(8, MIST_HEIGHT, 8))
	var puff := ParticleProcessMaterial.new()
	puff.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	puff.emission_sphere_radius = Shaman.RADIUS * 0.5
	puff.direction = Vector3.UP
	puff.spread = 5.0
	puff.initial_velocity_min = 1.4
	puff.initial_velocity_max = 1.9
	puff.gravity = Vector3.ZERO
	puff.scale_min = 1.5
	puff.scale_max = 3.0
	smoke.process_material = puff
	var quad := SphereMesh.new()
	quad.radius = 0.5
	quad.height = 1.0
	quad.material = _glow(Color(0.9, 0.95, 1.0, 0.12))
	smoke.draw_pass_1 = quad
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.emitting = false
	_smoke = smoke
	add_child(smoke)
	for node: MeshInstance3D in [_circle, _mist]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.5
	var now := int(Time.get_unix_time_from_system())
	var on := Shaman.active(now)
	_circle.visible = true  # the zone is always marked (issue #80); brighter while the ritual lasts
	_circle.material_override.albedo_color = Color(0.55, 1.0, 0.75, 0.35 if on else 0.22)
	_mist.visible = on
	_smoke.emitting = on
	var left := Shaman.seconds_left(now)
	var blessed_for: int = progress.blessed_until - now
	label.text = "Shaman hut\n%s %d:%02d%s" % ["Ritual!" if on else "Ritual in", left / 60, left % 60,
		"\nBlessed %d min" % (blessed_for / 60) if blessed_for > 0 else ""]
	var at := hunter.global_position - global_position
	if on and Vector2(at.x, at.z).length() <= Shaman.RADIUS and blessed_for < Shaman.BLESSING - 60:
		progress.blessed_until = now + Shaman.BLESSING
		progress.stats["ritual"] = progress.stats.get("ritual", 0) + 1
		blessed.emit()


static func _glow(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color
	return material


## Issue #99: the hide panels leave gaps and the inside showed through; a dark hide cone just inside them (model
## units: the hide is 1.35 m wide at the ground, 0.8 at 1 m and 0.1 at the top) closes the hut.
static func line_hut(model: Node3D) -> void:
	var cone := CylinderMesh.new()
	cone.height = 2.3
	cone.bottom_radius = 1.25
	cone.top_radius = 0.1
	cone.radial_segments = 16
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.32, 0.22, 0.14)
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var liner := MeshInstance3D.new()
	liner.mesh = cone
	liner.material_override = material
	liner.position.y = 1.15
	model.add_child(liner)


## Puts the ritual circle on the shaman hut and closes the hut's hide (issue #99).
static func attach(shaman: Node3D, player_progress: RefCounted, player: Node3D, on_blessed: Callable) -> void:
	var ritual := new()
	ritual.progress = player_progress
	ritual.hunter = player
	ritual.label = shaman.get_node("Label")
	ritual.label.pixel_size *= 3.0  # readable from anywhere in camp
	ritual.label.no_depth_test = true
	ritual.label.position.y += 2.0
	ritual.top_level = true
	ritual.blessed.connect(on_blessed)
	shaman.add_child(ritual)
	ritual.global_position = shaman.global_position
	line_hut(shaman.get_node("Model"))
