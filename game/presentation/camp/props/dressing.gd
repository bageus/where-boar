extends Node3D

## Camp ground dressing (owner, 2026-10-29): trodden ground at the campfire, in front of every
## entrance and along the paths to them and to the gate; ferns and bushes along the sides and backs of
## the buildings; pebbles scattered round the perimeter. The ground colours live in ground.gdshader.

const ShopDisplay = preload("res://game/presentation/camp/props/shop_display.gd")
const GROUND_MATERIAL := preload("res://game/presentation/camp/props/ground_material.tres")
const FERN_MESHES: Array[Mesh] = [
	preload("res://assets/nature/meshes/peak/PeakShrub1.res"), preload("res://assets/nature/meshes/peak/PeakShrub2.res"),
	preload("res://assets/nature/meshes/peak/PeakShrub3.res"),
]  # undergrowth like in PEAK (owner, 2026-11-02), tools/bake_peak_trees.gd, 60-100 triangles each
const BUSH_MESHES: Array[Mesh] = [
	preload("res://assets/nature/meshes/peak/PeakBush1.res"), preload("res://assets/nature/meshes/peak/PeakBush2.res"),
	preload("res://assets/nature/meshes/peak/PeakBush3.res"),
]
const PEBBLE_MESHES: Array[Mesh] = [
	preload("res://assets/nature/meshes/peak/PeakRock1.res"), preload("res://assets/nature/meshes/peak/PeakRock3.res"),
	preload("res://assets/nature/meshes/peak/PeakRock4.res"), preload("res://assets/nature/meshes/peak/PeakRock6.res"),
	preload("res://assets/nature/meshes/peak/PeakRock8.res"),
]
const HALF := 37.0  # the camp's dirt square, as in ground.tscn and ground.gdshader (owner 2026-12-02: was 25, 74 m for the new layout, issue #80)
const SOUTH_SPLIT := 2.0
const GATE := Vector2(0.0, -HALF)
const PEBBLES := 90
const PLANTS_PER_BUILDING := 6
const FIRE_WORN_RADIUS := 4.2
const DOOR_WORN_RADIUS := 2.4
const PATH_WORN_RADIUS := 1.3
const MAX_WORN := 48
## The huts stand in two rows facing each other along z = HUT_PATH_Z, x from HUT_PATH_X (issue #80).
## The totem, the middle of the buildings (camp.tscn); the ground is trodden hardest round it.
const TOTEM := Vector3(6.0, 0.0, -6.0)
const HUT_PATH_Z := -15.25
## The middle of the clan hill's trodden square (ClanHill.CENTRE).
const CLAN_SQUARE := Vector3(-14.5, 0.0, 14.5)
const HUT_PATH_X := Vector2(-31.0, -7.0)  # the shader's array size


## World XZ boxes of every plant placed by dress(), for tests/run_camp_clearance_test.gd.
var plant_boxes: Array[Rect2] = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var pebbles: Array[Transform3D] = []
	while pebbles.size() < PEBBLES:
		var p := Vector3(rng.randf_range(-HALF, HALF), 0.0, rng.randf_range(-HALF, HALF))
		var inset := HALF - maxf(absf(p.x), absf(p.z))
		if inset < rng.randf_range(0.2, 3.0) and not (p.z < -HALF + 3.0 and absf(p.x) < 2.5):
			pebbles.append(_flat(rng, p, rng.randf_range(0.12, 0.5)))
	var groups: Array[Array] = [[], [], [], [], []]
	for t in pebbles:
		groups[rng.randi() % groups.size()].append(t)
	_scatter(PEBBLE_MESHES, groups, false)


## Wears the ground at the fire, the entrances and the gate, and plants greenery round each building.
## Each building's entrance faces its local +z.
func dress(fire: Vector3, gate_sign: Vector3, buildings: Array[Node3D], rocks: Array[Rect2] = []) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	# Trodden hardest round the totem, the chest, the fire and the common tent (issue #80), then a path to the gate.
	var worn := PackedVector4Array([_strip(fire, fire), _strip(gate_sign, Vector3(GATE.x, 0.0, GATE.y)),
			_strip(TOTEM, fire), _strip(TOTEM, TOTEM),
			_strip(Vector3(HUT_PATH_X.x, 0.0, HUT_PATH_Z), Vector3(HUT_PATH_X.y, 0.0, HUT_PATH_Z)),
			_strip(Vector3(HUT_PATH_X.y, 0.0, HUT_PATH_Z), gate_sign),
			_strip(CLAN_SQUARE, TOTEM), _strip(TOTEM, gate_sign), _strip(TOTEM, Vector3(HUT_PATH_X.y, 0.0, HUT_PATH_Z))])
	var radii := PackedFloat32Array([FIRE_WORN_RADIUS, PATH_WORN_RADIUS * 1.4, FIRE_WORN_RADIUS, FIRE_WORN_RADIUS,
			PATH_WORN_RADIUS * 1.3, PATH_WORN_RADIUS, PATH_WORN_RADIUS * 1.3, PATH_WORN_RADIUS * 1.3, PATH_WORN_RADIUS * 1.3])
	var ferns: Array[Array] = [[], [], []]
	var bushes: Array[Array] = [[], [], []]
	var solids: Array[Rect2] = []
	for building in buildings:
		solids.append(world_footprint(building))
	solids.append(ShopDisplay.TRAP_ZONE)
	solids.append(Rect2(fire.x - 2.4, fire.z - 1.8, 5.4, 3.6))  # the campfire's stones and logs
	var plaza_done := false
	for building in buildings:
		var box := _footprint(building)
		var centre := box.get_center() * Vector3(1, 0, 1)
		var door := building.global_transform * ((centre + Vector3(0.0, 0.0, box.size.z * 0.5 + 0.8)) / building.scale)
		var target := TOTEM
		var on_hill: bool = building.get_parent() != null and building.get_parent().name == "ClanHill"
		if building.name.begins_with("Hut"):
			target = Vector3(door.x, 0.0, HUT_PATH_Z)  # a branch from the huts' path to each door
		elif on_hill:
			target = building.get_parent().position  # the hill's trodden square
			if not plaza_done and worn.size() + 1 <= MAX_WORN:
				plaza_done = true
				worn.append(_strip(target, target))
				radii.append(5.0)
		if worn.size() + 2 <= MAX_WORN:
			worn.append_array([_strip(door, door), _strip(door, target)])
			radii.append_array([DOOR_WORN_RADIUS, PATH_WORN_RADIUS])
		for n in PLANTS_PER_BUILDING:
			# Round the sides and the back only: angle 0 is straight out of the door.
			var angle := rng.randf_range(0.8, TAU - 0.8)
			var out := Vector3(sin(angle) * box.size.x, 0.0, cos(angle) * box.size.z) * 0.5
			var is_bush := rng.randf() < 0.4
			var index := rng.randi() % (BUSH_MESHES if is_bush else FERN_MESHES).size()
			var size := rng.randf_range(1.0, 1.5)  # as on the hunt: the mesh's own size times 1-1.5
			var mesh: Mesh = (BUSH_MESHES if is_bush else FERN_MESHES)[index]
			var radius := maxf(mesh.get_aabb().size.x, mesh.get_aabb().size.z) * size * 0.5
			# Stand clear of every building (and rock and display trap), pushing outwards until it fits.
			var pushed := 0.0
			var at := Vector3.ZERO
			var clear := false
			while pushed < 6.0 and not clear:
				var spot := out + out.normalized() * (radius * 0.6 + pushed)
				at = building.global_transform * ((centre + spot) / building.scale)
				var patch := Rect2(at.x - radius * 0.6, at.z - radius * 0.6, radius * 1.2, radius * 1.2)
				clear = absf(at.x) < HALF - 0.4 and absf(at.z) < HALF - 0.4 and _is_clear(patch, solids, rocks)
				pushed += 0.4
			if clear:
				plant_boxes.append(Rect2(at.x - radius * 0.6, at.z - radius * 0.6, radius * 1.2, radius * 1.2))
				(bushes if is_bush else ferns)[index].append(_flat(rng, at, size))
	GROUND_MATERIAL.set_shader_parameter("worn_count", worn.size())
	GROUND_MATERIAL.set_shader_parameter("worn_from_to", worn)
	GROUND_MATERIAL.set_shader_parameter("worn_radius", radii)


## 1 deep in the grass border along the rock wall, the palisade and the south-west, 0 on bare dirt;
## the same wobbly band as greenness() in ground.gdshader.
static func greenness(p: Vector3) -> float:
	var g := maxf(_band(p.x + HALF, p.z), _band(p.z + HALF, p.x + 7.0))
	return maxf(g, _band(HALF - p.z, p.x + 3.0) * (1.0 - smoothstep(SOUTH_SPLIT - 4.0, SOUTH_SPLIT, p.x)))


static func _band(d: float, t: float) -> float:
	var w := 3.0 + 1.1 * sin(t * 0.37) + 0.6 * sin(t * 1.21 + 1.7)
	return 1.0 - smoothstep(w - 1.4, w + 0.4, d)


func _strip(from: Vector3, to: Vector3) -> Vector4:
	return Vector4(from.x, from.z, to.x, to.z)


## The building's mesh bounds in its own space, scale left out.
func _footprint(building: Node3D) -> AABB:
	var box := AABB()
	var inverse := building.global_transform.affine_inverse()
	for mesh: MeshInstance3D in building.find_children("*", "MeshInstance3D", true, false):
		var local := inverse * mesh.global_transform * mesh.get_aabb()
		box = local if box.size == Vector3.ZERO else box.merge(local)
	return AABB(box.position * building.scale, box.size * building.scale)


## The building's mesh bounds on the ground in world space; the goods of a shop display do not count.
func world_footprint(building: Node3D) -> Rect2:
	var box := Rect2()
	var first := true
	for mesh: MeshInstance3D in building.find_children("*", "MeshInstance3D", true, false):
		if _in_display(mesh, building):
			continue
		var world := mesh.global_transform * mesh.get_aabb()
		var rect := Rect2(world.position.x, world.position.z, world.size.x, world.size.z)
		box = rect if first else box.merge(rect)
		first = false
	return box


static func _in_display(node: Node, root: Node) -> bool:
	while node != root and node != null:
		if node.get_script() == ShopDisplay:
			return true
		node = node.get_parent()
	return false


func _is_clear(patch: Rect2, solids: Array[Rect2], rocks: Array[Rect2]) -> bool:
	for rect in solids:
		if rect.intersects(patch):
			return false
	for rect in rocks:
		if rect.intersects(patch):
			return false
	return true


func _flat(rng: RandomNumberGenerator, at: Vector3, size: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), at)


## One MultiMesh per mesh: `groups` holds each mesh's transforms, a transform's scale read as the
## wanted width, or with `natural` as a plain scale of the mesh. Pebbles and ferns cast no shadow
## (cheap); bushes do.
func _scatter(pool: Array[Mesh], groups: Array[Array], shadows: bool, natural := false) -> void:
	for i in pool.size():
		var box := pool[i].get_aabb()
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = pool[i]
		multimesh.instance_count = groups[i].size()
		for n in groups[i].size():
			var t: Transform3D = groups[i][n]
			var k := t.basis.get_scale().x / (1.0 if natural else maxf(box.size.x, box.size.z))
			multimesh.set_instance_transform(n, Transform3D(t.basis.orthonormalized().scaled(Vector3.ONE * k), t.origin - Vector3(0.0, box.position.y * k + 0.05, 0.0)))
		var node := MultiMeshInstance3D.new()
		node.multimesh = multimesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
