extends Node3D

## Marks the herd leader (owner issue #87): its model grows LEADER_SCALE and a gold crown floats over it,
## turning slowly; the crown goes once the leader's hunt ends. Add it as a child of the leader's boar body.

const LEADER_SCALE := 1.3
## Above the boar's alert mark (boar_body.tscn AlertMark at 2.05 m).
const HEIGHT := 2.6
const SPIN := 1.5
const BOB := 0.12
const TEETH := 5

var _time := 0.0


func _ready() -> void:
	position.y = HEIGHT
	get_parent().get_node("Model").scale *= LEADER_SCALE
	var gold := StandardMaterial3D.new()
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.albedo_color = Color(1.0, 0.8, 0.15)
	gold.no_depth_test = true  # seen through tall grass
	var band := CylinderMesh.new()
	band.top_radius = 0.22
	band.bottom_radius = 0.2
	band.height = 0.14
	band.material = gold
	_part(band, Vector3.ZERO)
	var tooth := CylinderMesh.new()
	tooth.top_radius = 0.0
	tooth.bottom_radius = 0.07
	tooth.height = 0.2
	tooth.material = gold
	for n in TEETH:
		_part(tooth, Vector3(0.2, 0.17, 0.0).rotated(Vector3.UP, TAU * n / TEETH))
	get_parent().outcome_reached.connect(queue_free.unbind(3))


func _process(delta: float) -> void:
	_time += delta
	rotation.y = _time * SPIN
	position.y = HEIGHT + sin(_time * 3.0) * BOB


func _part(mesh: Mesh, at: Vector3) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
