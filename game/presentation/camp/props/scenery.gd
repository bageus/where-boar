extends Node3D

## Camp edges (owner, 2026-10-29): a rock wall rising on the west side and south-west corner, a rocky
## drop-off on the east side and south-east corner (the vista lies below it), and a palisade with an
## ajar gate on the north side by the Start hunt sign, with forest beyond. Lower rocks skirt the rock
## wall and the drop-off so they meet the ground with no seam and spill a little into the camp. The
## camp's StaticBody walls in camp.tscn keep the hunter in; only the rim rocks collide (_skirt_collision).

const Dressing = preload("res://game/presentation/camp/props/dressing.gd")
const ShopDisplay = preload("res://game/presentation/camp/props/shop_display.gd")
const ClanHill = preload("res://game/presentation/camp/props/clan_hill.gd")

## Stylized broadleaves and pines like in PEAK (owner, 2026-11-02), tools/bake_peak_trees.gd.
const TREES_MESHES: Array[Mesh] = [
	preload("res://assets/nature/meshes/peak/PeakTree1.res"), preload("res://assets/nature/meshes/peak/PeakTree2.res"),
	preload("res://assets/nature/meshes/peak/PeakTree3.res"), preload("res://assets/nature/meshes/peak/PeakTree4.res"),
	preload("res://assets/nature/meshes/peak/PeakPine1.res"), preload("res://assets/nature/meshes/peak/PeakPine2.res"),
	preload("res://assets/nature/meshes/peak/PeakPine3.res"),
]
## Layered, faceted cliff chunks (owner, 2026-11-02: rocks like in PEAK), tools/bake_peak_rocks.gd.
const BIG_ROCK_MESHES: Array[Mesh] = [
	preload("res://assets/nature/meshes/peak/PeakCliff1.res"), preload("res://assets/nature/meshes/peak/PeakCliff2.res"),
	preload("res://assets/nature/meshes/peak/PeakCliff3.res"), preload("res://assets/nature/meshes/peak/PeakCliff4.res"),
	preload("res://assets/nature/meshes/peak/PeakCliff5.res"),
]
const GRASS_CLUMP: Mesh = preload("res://assets/grass/peak_grass.res")
const GRASS_MATERIAL := preload("res://assets/grass/grass_material.tres")
const GROUND_MATERIAL := preload("res://game/presentation/camp/props/ground_material.tres")
const HALF := Dressing.HALF  # the camp's dirt square
## The south side splits here: rock wall to the west of it, drop-off to the east.
const SOUTH_SPLIT := Dressing.SOUTH_SPLIT
## The forest behind the palisade: x and z ranges.
const FOREST_X := Vector2(-60.0, 38.0)
const FOREST_Z := Vector2(-85.0, -40.0)
const TREE_COUNT := 150
const GRASS_INSIDE := 2650  # along a border 50 m a side; same density as at 34 m
const GRASS_FOREST := 2500  # mostly hidden behind the palisade
## The wall's rocks reach down to the valley floor (vista.gd BASE_Y) so no sky or valley shows under them.
const WALL_DEPTH := 44.0
## Rocks scattered onto the dirt from the rim: how many per rim spot (one every RIM_STEP metres) and how far in (metres).
const CREEPERS_PER_RIM_SPOT := 0
const RIM_STEP := 6
const CREEP_DEPTH := 3.6
const GATE_HALF := 2.2
const GATE_OPEN := 0.55  # radians each leaf swings out towards the forest
## Warm, bright logs in the colours of the camp buildings (tools/bake_peak_buildings.gd, owner 2026-11-02: PEAK style).
const WOOD: Array[Color] = [Color(0.56, 0.36, 0.2), Color(0.62, 0.42, 0.25), Color(0.48, 0.31, 0.18), Color(0.6, 0.44, 0.3)]

## Ground footprints (world XZ) of the rim rocks that stand on the camp's dirt, for the clearance checks of
## the plants (dressing.gd), the display traps and tests/run_camp_clearance_test.gd.
var rim_rocks: Array[Rect2] = []
## Ground outlines of the big wall rocks that reach onto the camp's dirt (the clearance test).
var wall_rocks: Array[PackedVector2Array] = []
var _rim: Array[Array] = []  # [mesh index, transform] per rim rock, in the order of rim_rocks
var _skirt_node: Node3D


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_forest_floor()
	for n in TREE_COUNT:
		var at := Vector3(rng.randf_range(FOREST_X.x, FOREST_X.y), 0.0, rng.randf_range(FOREST_Z.x, FOREST_Z.y))
		_prop(rng, TREES_MESHES, at, Vector2(7, 12), true)
	_grass(rng, GRASS_INSIDE, func(): return _edge_grass(rng))
	_grass(rng, GRASS_FOREST, func(): return Vector3(rng.randf_range(FOREST_X.x, FOREST_X.y + 2.0), 0.0, rng.randf_range(FOREST_Z.x, -HALF - 0.5)))
	_rock_wall(rng)
	_drop_off(rng)
	_skirt(rng)
	_palisade(rng)
	_batch()


## The trees, wall rocks and palisade logs above as a few draw calls (owner, 2026-10-30: about 18 FPS in
## the web build; their 312 nodes cost ~1100 draw calls with shadows): shared meshes as one MultiMesh
## each, the one-off log and beam meshes merged into one mesh per wood colour.
func _batch() -> void:
	var shared := {}  # mesh -> Array[Transform3D]
	var merged := {}  # material -> SurfaceTool
	var batched: Array[Node] = []
	for node: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var xf := global_transform.affine_inverse() * node.global_transform
		if node.mesh is CylinderMesh:
			var material: Material = node.mesh.material
			if not merged.has(material):
				merged[material] = SurfaceTool.new()
			merged[material].append_from(node.mesh, 0, xf)
		elif node.mesh in TREES_MESHES or node.mesh in BIG_ROCK_MESHES:
			if not shared.has(node.mesh):
				shared[node.mesh] = [] as Array[Transform3D]
			shared[node.mesh].append(xf)
		else:
			continue
		batched.append(node)
	batched.reverse()  # children (log caps) before their parents
	for node in batched:
		node.free()
	for mesh: Mesh in shared:
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = mesh
		multimesh.instance_count = shared[mesh].size()
		for n in shared[mesh].size():
			multimesh.set_instance_transform(n, shared[mesh][n])
		var node := MultiMeshInstance3D.new()
		node.multimesh = multimesh
		add_child(node)
	for material: Material in merged:
		var node := MeshInstance3D.new()
		node.mesh = merged[material].commit()
		node.mesh.surface_set_material(0, material)
		add_child(node)


## A point in the square band between two half-widths (the camp is a square).
func _edge(rng: RandomNumberGenerator, inner: float, outer: float) -> Vector3:
	while true:
		var p := Vector3(rng.randf_range(-outer, outer), 0.0, rng.randf_range(-outer, outer))
		if maxf(absf(p.x), absf(p.z)) > inner:
			return p
	return Vector3.ZERO


## Tall grass in the green border along the palisade and the rock wall (thinning towards its wobbly
## inner edge); kept off the drop-off (it would hide the view) and out of the gateway.
func _edge_grass(rng: RandomNumberGenerator) -> Vector3:
	while true:
		var p := _edge(rng, HALF - 4.8, HALF - 0.6)
		if Dressing.greenness(p) > rng.randf_range(0.5, 1.0) and not _by_drop(p) and not (p.z < -HALF + 3.5 and absf(p.x) < GATE_HALF + 1.0):
			return p
	return Vector3.ZERO


func _by_drop(p: Vector3) -> bool:
	return p.x > HALF - 4.0 or (p.z > HALF - 4.0 and p.x > SOUTH_SPLIT)


## Big rocks in two rows along the west side and the west half of the south side; the back row
## stands higher (all rocks stand on the ground, none hangs in the air), so the wall climbs away from the camp.
func _rock_wall(rng: RandomNumberGenerator) -> void:
	for row in 2:
		var step := 7.0
		var extra := row * 9.0  # the back row's rocks are taller
		var out := 6.0 + row * 9.0
		for z in range(int(FOREST_Z.x), int(HALF + out), int(step)):
			_big_rock(rng, Vector3(-HALF - out, 0.0, z + rng.randf_range(-1.5, 1.5)), Vector2(14, 20) + Vector2.ONE * extra, false, null, WALL_DEPTH)
		# The south end of the wall sinks towards the drop-off instead of ending in a sheer face.
		for x in range(int(-HALF - out), int(SOUTH_SPLIT) + 6, int(step)):
			var low := lerpf(1.0, 0.25, smoothstep(-8.0, SOUTH_SPLIT + 4.0, x))
			_big_rock(rng, Vector3(x + rng.randf_range(-1.5, 1.5), 0.0, HALF + out), (Vector2(14, 20) + Vector2.ONE * extra) * low, false, null, WALL_DEPTH)


## Rocks stepping down from the camp's rim towards the valley along the east side and the east half
## of the south side.
func _drop_off(rng: RandomNumberGenerator) -> void:
	for row in 3:
		var top := 0.4 - row * row * 4.0 - row * 4.0
		var out := 3.0 + row * 8.0
		for z in range(int(FOREST_Z.x), int(HALF + out), 12):
			_big_rock(rng, Vector3(HALF + out, top, z + rng.randf_range(-1.5, 1.5)), Vector2(10, 14) + Vector2.ONE * row * 4.0, true)
		for x in range(int(SOUTH_SPLIT), int(HALF + out), 12):
			_big_rock(rng, Vector3(x + rng.randf_range(-1.5, 1.5), top, HALF + out), Vector2(10, 14) + Vector2.ONE * row * 4.0, true)


## Lower rocks along the camp's rim, some well inside it: on the rock wall side they stand on the
## ground at the foot of the wall; on the drop-off side their tops stand just above the rim and their
## bodies reach down the slope, hiding the ground's edge.
func _skirt(rng: RandomNumberGenerator) -> void:
	var skirt: Array[Array] = []  # [mesh index, transform] per rock, filled by _big_rock
	var rim: Array[Vector3] = []
	# Every RIM_STEP metres, few and big (owner, 2026-11-02: fewer, larger rocks, no chaotic pile).
	for t in range(int(-HALF) - 2, int(HALF) + 3, RIM_STEP):
		rim.append(Vector3(-HALF, 0.0, t))  # west
		rim.append(Vector3(HALF, 0.0, t))  # east
		rim.append(Vector3(t, 0.0, HALF))  # south
	for at in rim:
		var inward := -Vector3(signf(at.x) if absf(at.x) >= HALF else 0.0, 0.0, signf(at.z) if absf(at.z) >= HALF else 0.0)
		var spot := at + Vector3(rng.randf_range(-1.2, 1.2), 0.0, rng.randf_range(-1.2, 1.2)) * (Vector3.ONE - inward.abs())
		# The rocks reach in and out along the rim in slow waves, so the ground's edge is no straight line.
		var t := at.x + at.z
		var reach := 0.9 + 1.0 * sin(t * 0.42) + 0.8 * sin(t * 1.1 + 2.0) + rng.randf_range(-0.4, 0.4)
		if _by_drop(spot):
			_big_rock(rng, spot - inward * (reach + rng.randf_range(-0.6, 1.2)) + Vector3(0.0, rng.randf_range(0.15, 0.8), 0.0), Vector2(6.0, 9.0), true, skirt)
		else:
			_big_rock(rng, spot + inward * (reach + rng.randf_range(-0.8, 0.9)) + Vector3(0.0, 0.6, 0.0), Vector2(2.5, 6.0), false, skirt)
	# Rocks creep onto the dirt along the whole join: thinning and shrinking inwards, so no line
	# is left between the rim and the open ground.
	for at in rim:
		var inward := -Vector3(signf(at.x) if absf(at.x) >= HALF else 0.0, 0.0, signf(at.z) if absf(at.z) >= HALF else 0.0)
		for n in CREEPERS_PER_RIM_SPOT:
			var depth := pow(rng.randf(), 1.7) * CREEP_DEPTH
			var spot := at + inward * depth + (Vector3.ONE - inward.abs()) * Vector3(rng.randf_range(-1.5, 1.5), 0.0, rng.randf_range(-1.5, 1.5))
			var size := lerpf(3.2, 1.0, depth / CREEP_DEPTH) * rng.randf_range(0.7, 1.3)
			_big_rock(rng, spot + Vector3(0.0, 0.25 + size * 0.3, 0.0), Vector2(size * 0.8, size), false, skirt)
	_rim = skirt
	_build_skirt()


## Leaves out the rim rocks that stand on a building's ground footprint (owner: rocks and buildings must never
## overlap) and rebuilds the rest; camp.gd calls it once the buildings stand.
func clear_rocks(solids: Array) -> void:
	for n in range(rim_rocks.size() - 1, -1, -1):
		if solids.any(func(solid: Rect2) -> bool: return solid.intersects(rim_rocks[n])):
			rim_rocks.remove_at(n)
			_rim.remove_at(n)
	_build_skirt()


## The rim rocks as one shadowless MultiMesh per rock mesh (a handful of draw calls) and one solid convex hull per
## rock with its transform baked into the points, since physics shapes do not like the rocks' uneven scale.
func _build_skirt() -> void:
	if _skirt_node:
		_skirt_node.free()
	_skirt_node = Node3D.new()
	add_child(_skirt_node)
	var body := StaticBody3D.new()
	_skirt_node.add_child(body)
	for i in BIG_ROCK_MESHES.size():
		var transforms: Array = _rim.filter(func(rock: Array) -> bool: return rock[0] == i).map(func(rock: Array) -> Transform3D: return rock[1])
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = BIG_ROCK_MESHES[i]
		multimesh.instance_count = transforms.size()
		var hull := BIG_ROCK_MESHES[i].create_convex_shape(true, true).points
		for n in transforms.size():
			multimesh.set_instance_transform(n, transforms[n])
			var shape := ConvexPolygonShape3D.new()
			shape.points = transforms[n] * hull
			var node := CollisionShape3D.new()
			node.shape = shape
			body.add_child(node)
		var mesh_node := MultiMeshInstance3D.new()
		mesh_node.multimesh = multimesh
		mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_skirt_node.add_child(mesh_node)


## A big rock of the given height range; by_top puts its top at `at.y` instead of its base. With
## `into`, [mesh index, transform] goes to that list instead of a node of its own.
func _big_rock(rng: RandomNumberGenerator, at: Vector3, height: Vector2, by_top := false, into: Variant = null, depth := 0.0) -> void:
	var i := rng.randi() % BIG_ROCK_MESHES.size()
	var box := BIG_ROCK_MESHES[i].get_aabb()
	var k := rng.randf_range(height.x, height.y) / box.size.y
	var node := MeshInstance3D.new()
	node.mesh = BIG_ROCK_MESHES[i]
	# As broad as tall (owner, 2026-11-02): squeezed sideways, the stepped cliff meshes turned into towers.
	node.scale = Vector3(k * rng.randf_range(0.95, 1.2), k, k * rng.randf_range(0.95, 1.2))
	node.rotation.y = rng.randf() * TAU
	node.position = at - Vector3(0.0, box.end.y * k if by_top else 1.0 + depth, 0.0)
	node.scale.y *= 1.0 + depth / (box.size.y * k)  # stretched downwards, the top stays put
	var half := box.size * node.scale * 0.4  # the rock's body, a little inside its bounds
	var ground := Rect2(at.x - half.x, at.z - half.z, half.x * 2.0, half.z * 2.0)
	if into == null:
		add_child(node)
		if not by_top and ground.intersects(Rect2(-HALF, -HALF, HALF * 2.0, HALF * 2.0)):
			# Owner: rocks must never stand in buildings, so a wall rock that leans over the camp's edge is moved out.
			var outward := Vector3(signf(at.x), 0.0, 0.0) if absf(at.x) > HALF else Vector3(0.0, 0.0, signf(at.z))
			var cut := _cross_section(node, [0.3, 1.5, 3.0])
			var reach := -INF
			for p in cut:
				reach = maxf(reach, -(p.x * outward.x + p.y * outward.z))
			if reach > -HALF:
				node.position += outward * (reach + HALF)
				cut = _cross_section(node, [0.3, 1.5, 3.0])
			wall_rocks.append(cut)
	else:
		if ground.intersects(ShopDisplay.TRAP_ZONE) or ClanHill.blocks(ground):
			node.free()  # no rim rock in the display traps or inside a clan tent (tests/run_camp_clearance_test.gd)
			return
		rim_rocks.append(ground)
		into.append([i, node.transform])
		node.free()


## Where the rock's surface crosses the given heights, as a ground outline: the part a building beside it could touch.
static func _cross_section(node: MeshInstance3D, heights: Array) -> PackedVector2Array:
	var faces := node.mesh.get_faces()
	var points := PackedVector2Array()
	for f in range(0, faces.size(), 3):
		for e in 3:
			var a := node.transform * faces[f + e]
			var b := node.transform * faces[f + (e + 1) % 3]
			for h: float in heights:
				if (a.y - h) * (b.y - h) <= 0.0 and a.y != b.y:
					var p := a.lerp(b, (h - a.y) / (b.y - a.y))
					points.append(Vector2(p.x, p.z))
	return Geometry2D.convex_hull(points)


## Logs of mixed thickness and height with sharpened tops, two binding rails on the inside, and two
## gate leaves swung slightly out.
func _palisade(rng: RandomNumberGenerator) -> void:
	var materials: Array[StandardMaterial3D] = []
	for color in WOOD:
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 1.0
		materials.append(material)
	var x := -HALF - 1.0
	while x < HALF + 1.0:
		var radius := rng.randf_range(0.16, 0.3)
		x += radius
		if absf(x) > GATE_HALF + radius:
			add_child(_log(rng, materials, Vector3(x, 0.0, -HALF - 0.4), radius, rng.randf_range(3.6, 5.2)))
		x += radius + 0.02
	for y in [1.1, 2.9]:
		for side in [-1.0, 1.0]:
			var rail := _beam(materials[2], HALF + 1.0 - GATE_HALF)
			rail.position = Vector3(side * (GATE_HALF + HALF + 1.0) * 0.5, y, -HALF + 0.05)
			add_child(rail)
	for side in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.position = Vector3(side * GATE_HALF, 0.0, -HALF - 0.4)
		leaf.rotation.y = side * -GATE_OPEN * rng.randf_range(0.7, 1.3)
		var along := 0.0
		while along < GATE_HALF - 0.1:
			var radius := rng.randf_range(0.14, 0.18)
			along += radius
			leaf.add_child(_log(rng, materials, Vector3(-side * along, 0.0, 0.0), radius, rng.randf_range(3.0, 3.4)))
			along += radius + 0.01
		for y in [0.7, 2.4]:
			var brace := _beam(materials[1], GATE_HALF)
			brace.position = Vector3(-side * GATE_HALF * 0.5, y, 0.25)
			leaf.add_child(brace)
		add_child(leaf)


func _log(rng: RandomNumberGenerator, materials: Array[StandardMaterial3D], at: Vector3, radius: float, height: float) -> Node3D:
	var material: StandardMaterial3D = materials[rng.randi() % materials.size()]
	var trunk := CylinderMesh.new()
	trunk.top_radius = radius
	trunk.bottom_radius = radius * rng.randf_range(1.0, 1.15)
	trunk.height = height
	trunk.radial_segments = 6  # chunky, faceted logs
	trunk.material = material
	var tip := CylinderMesh.new()
	tip.top_radius = 0.02
	tip.bottom_radius = radius
	tip.height = radius * rng.randf_range(2.0, 3.5)
	tip.radial_segments = 6
	tip.material = material
	var node := MeshInstance3D.new()
	node.mesh = trunk
	node.position = at + Vector3(0.0, height * 0.5 - 0.3, 0.0)
	node.rotation = Vector3(rng.randf_range(-0.04, 0.04), rng.randf() * TAU, rng.randf_range(-0.04, 0.04))
	var cap := MeshInstance3D.new()
	cap.mesh = tip
	cap.position.y = (height + tip.height) * 0.5
	node.add_child(cap)
	return node


func _beam(material: StandardMaterial3D, length: float) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.1
	mesh.bottom_radius = 0.1
	mesh.height = length
	mesh.radial_segments = 6
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.rotation.z = PI / 2
	return node


func _prop(rng: RandomNumberGenerator, pool: Array[Mesh], at: Vector3, size: Vector2, by_height: bool) -> void:
	var mesh: Mesh = pool[rng.randi() % pool.size()]
	var box := mesh.get_aabb()
	var k := rng.randf_range(size.x, size.y) / (box.size.y if by_height else maxf(box.size.x, box.size.z))
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.scale = Vector3.ONE * k
	node.rotation.y = rng.randf() * TAU
	node.position = at + Vector3(0.0, -box.position.y * k - 0.1 * k, 0.0)
	add_child(node)


## Green ground under the forest beyond the palisade; the camp ground's material, so the grass runs
## on under the palisade without a seam.
func _forest_floor() -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(FOREST_X.y - FOREST_X.x + 8.0, FOREST_Z.y - FOREST_Z.x + 10.0)
	mesh.material = GROUND_MATERIAL
	var lawn := MeshInstance3D.new()
	lawn.mesh = mesh
	lawn.position = Vector3((FOREST_X.x + FOREST_X.y) * 0.5 - 2.0, -0.03, (FOREST_Z.x + FOREST_Z.y) * 0.5 + 1.0)
	add_child(lawn)


func _grass(rng: RandomNumberGenerator, count: int, spot: Callable) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = GRASS_CLUMP
	multimesh.instance_count = count
	for n in count:
		var size := rng.randf_range(0.4, 0.9)
		multimesh.set_instance_transform(n, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), spot.call()))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multimesh
	node.material_override = GRASS_MATERIAL
	add_child(node)
