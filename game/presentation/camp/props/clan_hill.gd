extends Node3D

## The clan hill (issue #80): a low rise in front of the totem, on the way to the palisade, with one tent of
## every clan tier on it so each model can be looked at. Tents face the middle of the hill. The real clan
## tent of a founded clan stands in the middle and the test tents are left out (ClanTent.SPOT = CENTRE + HEIGHT).

const Station = preload("res://game/presentation/camp/props/station.gd")
const ClanTent = preload("res://game/presentation/camp/props/clan_tent.gd")

const CENTRE := Vector3(-13.5, 0.0, -4.0)
const TOP_RADIUS := 7.2
const FOOT_RADIUS := 8.6
const HEIGHT := 0.7
const RING := 4.6
## Tent scale on the hill (ASSUMPTION): the real tent grows with level from 1.3 (clan_tent.gd).
const SCALE := 0.6

var tents: Array[Node3D] = []
## False once the player has a clan: the real tent takes the middle of the hill.
var demo_tents := true


func _ready() -> void:
	position = CENTRE
	var hill := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = TOP_RADIUS
	mesh.bottom_radius = FOOT_RADIUS
	mesh.height = HEIGHT
	mesh.radial_segments = 24
	mesh.rings = 1
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.62, 0.5, 0.36)  # trodden dirt
	material.roughness = 1.0
	mesh.material = material
	hill.mesh = mesh
	hill.position.y = HEIGHT * 0.5
	add_child(hill)
	hill.create_convex_collision()
	if not demo_tents:
		return
	var models: Array[PackedScene] = []
	for tent in ClanTent.TIER_TENTS:
		if tent not in models:
			models.append(tent)
	for i in models.size():
		var angle := TAU * (i + 0.5) / models.size() + PI * 0.5
		var tent: Node3D = models[i].instantiate()
		tent.position = Vector3(sin(angle), 0.0, cos(angle)) * RING + Vector3(0.0, HEIGHT, 0.0)
		tent.rotation.y = angle + PI  # the door (+z) looks at the middle
		tent.scale = Vector3.ONE * SCALE
		var body := StaticBody3D.new()
		tent.add_child(body)
		Station.add_mesh_collision(body, tent)
		add_child(tent)
		tents.append(tent)
