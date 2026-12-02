extends Node3D

## The clan hill (issue #80): a low rise with a small trodden square in the middle and one tent of every clan
## model round it, doors to the square. Every slot is cut for the legendary tent (the biggest, at its own
## scale) so a tent can grow without touching its neighbours. A founded clan's real tent takes slot 0
## (ClanTent.SPOT) and the test tent of that slot is left out.

const Station = preload("res://game/presentation/camp/props/station.gd")
const ClanTent = preload("res://game/presentation/camp/props/clan_tent.gd")

const CENTRE := Vector3(-12.0, 0.0, 12.0)
const TOP_RADIUS := 11.0
const FOOT_RADIUS := 12.5
const HEIGHT := 0.7
## Slot distance from the middle: the legendary tent is 8.4 m wide at scale 1.05 (about 8.8 m), so slots are 8.8 m apart.
const RING := 7.5
const SQUARE_RADIUS := 3.0

var tents: Array[Node3D] = []
## False once the player has a clan: the real tent takes slot 0.
var demo_tents := true


func _ready() -> void:
	position = CENTRE
	var hill := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = TOP_RADIUS
	mesh.bottom_radius = FOOT_RADIUS
	mesh.height = HEIGHT
	mesh.radial_segments = 32
	mesh.rings = 1
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.62, 0.5, 0.36)  # trodden dirt
	material.roughness = 1.0
	mesh.material = material
	hill.mesh = mesh
	hill.position.y = HEIGHT * 0.5
	add_child(hill)
	hill.create_convex_collision()
	var models: Array[PackedScene] = []
	var levels: Array[int] = []
	for level in ClanTent.TIER_TENTS.size():
		if ClanTent.TIER_TENTS[level] not in models:
			models.append(ClanTent.TIER_TENTS[level])
			levels.append(level)
	for i in models.size():
		if i == 0 and not demo_tents:
			continue
		var angle := TAU * (i + 0.5) / models.size() + PI * 0.5
		var tent: Node3D = models[i].instantiate()
		tent.position = Vector3(sin(angle), 0.0, cos(angle)) * RING + Vector3(0.0, HEIGHT, 0.0)
		tent.rotation.y = angle + PI  # the door (+z) looks at the square
		tent.scale = Vector3.ONE * ClanTent.tent_scale(levels[i])
		var body := StaticBody3D.new()
		tent.add_child(body)
		Station.add_mesh_collision(body, tent)
		add_child(tent)
		tents.append(tent)
