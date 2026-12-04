extends Node3D

## The clan hill (issue #80): a low round rise in the south-west with a small trodden square in the middle and the
## five clan tent models round it, doors to the square. Tent slots are cut for the biggest tent at its walk-in scale
## (ClanTent.TIER_SCALES, up to about 11 x 13 m) so a tent can grow without touching its neighbours; the ring angles
## are packed by hand (not 72 degrees apart) to keep the ring at 14 m. A founded clan's real tent takes slot 0
## (ClanTent.SPOT) and the test tent of that slot is left out. The ground material is the camp ground's, so
## the hill's colours run on into the dirt round it.

const Station = preload("res://game/presentation/camp/props/station.gd")
const ClanTent = preload("res://game/presentation/camp/props/clan_tent.gd")
const GROUND_MATERIAL := preload("res://game/presentation/camp/props/ground_material.tres")

const CENTRE := Vector3(-14.5, 0.0, 14.5)
const TOP_RADIUS := 19.7
const FOOT_RADIUS := 21.7
const HEIGHT := 0.7
const RING := 14.0
const SQUARE_RADIUS := 5.0
## Slot angles (from +z round to +x) and footprints (width, depth) of the tents at their walk-in scale.
const ANGLES: Array[float] = [6.1125, 5.148, 3.9538, 2.3109, 1.0325]
const SIZES: Array[Vector2] = [Vector2(12.5, 12.5), Vector2(8.6, 11.2), Vector2(11.0, 12.0), Vector2(11.0, 12.8), Vector2(12.5, 12.5)]

var tents: Array[Node3D] = []
## False once the player has a clan: the real tent takes slot 0.
var demo_tents := true


## Where the tent of slot i stands (ground level).
static func slot(i: int) -> Vector3:
	return CENTRE + Vector3(sin(ANGLES[i]), 0.0, cos(ANGLES[i])) * RING


## True when a ground rect (a rim rock) would stand inside a tent slot; scenery.gd leaves those rocks out.
static func blocks(ground: Rect2) -> bool:
	for i in ANGLES.size():
		var half := maxf(SIZES[i].x, SIZES[i].y) * 0.5 + 1.0
		var at := slot(i)
		if ground.intersects(Rect2(at.x - half, at.z - half, half * 2.0, half * 2.0)):
			return true
	return false


func _ready() -> void:
	position = CENTRE
	var hill := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = TOP_RADIUS
	mesh.bottom_radius = FOOT_RADIUS
	mesh.height = HEIGHT
	mesh.radial_segments = 48
	mesh.rings = 1
	mesh.material = GROUND_MATERIAL
	hill.mesh = mesh
	hill.position.y = HEIGHT * 0.5
	hill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
		var tent: Node3D = models[i].instantiate()
		Station.paint_vertex_colors(tent)
		tent.name = "Tent%d" % i
		tent.position = slot(i) - CENTRE + Vector3(0.0, HEIGHT, 0.0)
		tent.rotation.y = ANGLES[i] + PI  # the door (+z) looks at the square
		tent.scale = Vector3.ONE * ClanTent.tent_scale(levels[i])
		tent.set_meta("level", levels[i])
		var body := StaticBody3D.new()
		tent.add_child(body)
		Station.add_mesh_collision(body, tent)
		ClanTent.furnish_demo(tent, levels[i])
		add_child(tent)
		tents.append(tent)
