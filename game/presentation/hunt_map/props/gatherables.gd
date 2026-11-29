extends Node3D

## Things to gather, scattered over the map (issues #21, #26; owner 2026-11-22): grass tufts, daisies, berries,
## poisonous berries, mushrooms, feathers and sticks, plus hopping frogs and crawling grubs. Counts are random
## per map load. Still things are merged into one mesh per 40 m cell and material, drawn within RANGE metres;
## picking one up (find + remove) rebuilds that cell's mesh without it.

const Trunk = preload("res://game/presentation/hunt_map/props/trunk.gd")
const Highlight = preload("res://game/features/hunter/public/highlight.gd")
const DIR := "res://assets/models/props/"
const CELL := 40.0
const RANGE := 60.0
## glb: [ground count, scale range]. Counts vary 0.6-1.4x per load; grass is by far the most common.
const GROUND := {
	"Grass_Tufts": [650, Vector2(0.5, 0.9)],
	"Daisies_6_Colors": [140, Vector2(0.5, 0.9)],
	"Berries_6_Colors": [90, Vector2(0.25, 0.4)],
	"Mushrooms": [80, Vector2(0.4, 0.8)],
	"Poisonous_Berries": [35, Vector2(0.35, 0.55)],
	"Feather": [70, Vector2(0.25, 0.55)],
	"Stone": [130, Vector2(0.8, 1.3)],
	"Bait": [26, Vector2(1.0, 1.5)],
}
## Finds that are not an atlas glb in DIR: meshes picked at random.
const MODEL_FILES := {
	"Stone": ["res://assets/models/weapon_new/stone_visual.tscn"],
	"Bait": ["res://assets/models/fruit/01_acorns.glb", "res://assets/models/fruit/04_apple.glb",
		"res://assets/models/fruit/05_pear.glb", "res://assets/models/fruit/02_red_berries.glb"],
}
## Batch group (one material each) of a find; the rest share the atlas.
const GROUP := {"Poisonous_Berries": "poison", "Stone": "stone", "Bait": "bait"}
## glb (or "frog", "grub") -> material id the find becomes in the pockets (shop_catalog.gd MATERIAL_NAMES).
const MATERIAL := {
	"Grass_Tufts": "grass", "Daisies_6_Colors": "daisy", "Berries_6_Colors": "berry", "Mushrooms": "mushroom",
	"Poisonous_Berries": "poison_berry", "Feather": "feather", "Stone": "stone", "Bait": "bait", "Sticks_3_Variants": "stick", "frog": "frog", "grub": "larva",
}
## Berries on a bush hang up to this high over the hunter's feet and can still be reached.
const REACH_UP := 2.5
const BERRIES_ON_SHRUBS := 70
const POISON_ON_SHRUBS := 15
const MUSHROOMS_ON_WOOD := 45
const STICKS := 140
const STICK_RING := Vector2(1.5, 5.0)
const FROGS := 12
const GRUBS := 30
const FROG_SCALE := 0.28
const GRUB_SCALE := 0.22
## Wood tops are sampled on a TOP_N x TOP_N grid; a spot is flat when its four neighbours are within FLAT_TOL (model units).
const TOP_N := 20
const FLAT_TOL := 0.05
const FROG_ANIMS := ["Jump", "Jump_001", "Jump_002"]
const GRUB_ANIMS := ["Crawl", "Crawl_001"]
const Frog = preload("res://game/presentation/hunt_map/props/frog.gd")
const Grub = preload("res://game/presentation/hunt_map/props/grub.gd")

var _terrain: Node3D
var _rng := RandomNumberGenerator.new()
var _meshes := {}  # glb name -> Array[Mesh]
var _batches := {}  # [material group, cell] -> Array of [Mesh, Transform3D, material id]
var _nodes := {}  # same key -> its baked MeshInstance3D
var _critters: Array[Node3D] = []  # frogs and grubs, with meta "material"
var _tops := {}  # Mesh -> PackedFloat32Array of the highest upward surface per grid cell (-INF: none)
var _glow: Node3D  # outline copy of the still find in reach
var _glit: Node3D  # the critter outlined now


## `hosts` holds [mesh, Transform3D] lists for "stumps", "logs", "trees" and "shrubs" the terrain placed;
## every count is times `amount`.
func populate(terrain: Node3D, hosts: Dictionary, amount := 1.0) -> void:
	_terrain = terrain
	_rng.randomize()
	for glb: String in GROUND:
		var range_: Vector2 = GROUND[glb][1]
		for _n in roundi(GROUND[glb][0] * _rng.randf_range(0.6, 1.4) * amount):
			var at: Variant = terrain.free_spot(_rng)
			if at != null:
				_still(glb, at, range_)
	for _n in roundi(BERRIES_ON_SHRUBS * _rng.randf_range(0.6, 1.4) * amount):
		_on_shrub("Berries_6_Colors", hosts.shrubs)
	for _n in roundi(POISON_ON_SHRUBS * _rng.randf_range(0.6, 1.4) * amount):
		_on_shrub("Poisonous_Berries", hosts.shrubs)
	var wood: Array = hosts.stumps + hosts.logs
	for _n in roundi(MUSHROOMS_ON_WOOD * _rng.randf_range(0.6, 1.4) * amount):
		var top: Variant = _wood_top(wood)
		if top != null:
			_still("Mushrooms", top, Vector2(0.3, 0.6))
	for _n in roundi(STICKS * _rng.randf_range(0.6, 1.4) * amount):
		var tree: Array = hosts.trees[_rng.randi() % hosts.trees.size()]
		var at: Vector3 = (tree[1] as Transform3D).origin + _ring(_rng.randf_range(STICK_RING.x, STICK_RING.y))
		if terrain.grassy_at(at.x, at.z):
			at.y = terrain.height_at(at.x, at.z)
			_still("Sticks_3_Variants", at, Vector2(0.4, 0.9))
	_bake()
	for _n in roundi(FROGS * amount):
		var at: Variant = terrain.free_spot(_rng)
		if at != null:
			_frog(at)
	for _n in roundi(GRUBS * amount):
		_grub(wood, hosts.trees)


func _still(glb: String, at: Vector3, scale_range: Vector2, tilt := 0.0) -> void:
	var meshes := _load_meshes(glb)
	var tilt_basis := Basis.from_euler(Vector3(_rng.randf_range(-tilt, tilt), _rng.randf() * TAU, _rng.randf_range(-tilt, tilt)))
	var spot := Transform3D(tilt_basis.scaled(Vector3.ONE * _rng.randf_range(scale_range.x, scale_range.y)), at - Vector3.UP * 0.02)
	var key := [GROUP.get(glb, "atlas"), Vector2i(floori(at.x / CELL), floori(at.z / CELL))]
	if not _batches.has(key):
		_batches[key] = []
	_batches[key].append([meshes[_rng.randi() % meshes.size()], spot, MATERIAL[glb]])


## Berries hang on the outside of a bush, in its upper two thirds.
func _on_shrub(glb: String, shrubs: Array) -> void:
	var shrub: Array = shrubs[_rng.randi() % shrubs.size()]
	var box := (shrub[0] as Mesh).get_aabb()
	var angle := _rng.randf() * TAU
	var local := box.get_center() + Vector3(cos(angle) * box.size.x * 0.4, _rng.randf_range(0.3, 0.8) * box.size.y - box.size.y * 0.5, sin(angle) * box.size.z * 0.4)
	_still(glb, (shrub[1] as Transform3D) * local, Vector2(0.25, 0.4))


## A random flat point on the real top surface of a stump or log (not a branch tip), or null after a few misses.
func _wood_top(wood: Array) -> Variant:
	for _try in 12:
		var host: Array = wood[_rng.randi() % wood.size()]
		var mesh: Mesh = host[0]
		var grid := _top_grid(mesh)
		var box := mesh.get_aabb()
		var i := _rng.randi_range(2, TOP_N - 3)
		var j := _rng.randi_range(2, TOP_N - 3)
		var y := grid[j * TOP_N + i]
		if y == -INF:
			continue
		if [grid[j * TOP_N + i - 1], grid[j * TOP_N + i + 1], grid[(j - 1) * TOP_N + i], grid[(j + 1) * TOP_N + i]].any(func(n: float) -> bool: return absf(n - y) > FLAT_TOL):
			continue
		var local := Vector3(box.position.x + (i + 0.5) * box.size.x / TOP_N, y, box.position.z + (j + 0.5) * box.size.z / TOP_N)
		return (host[1] as Transform3D) * local
	return null


## Height of the highest surface facing up or down in each grid cell of mesh's footprint.
func _top_grid(mesh: Mesh) -> PackedFloat32Array:
	if _tops.has(mesh):
		return _tops[mesh]
	var grid := PackedFloat32Array()
	grid.resize(TOP_N * TOP_N)
	grid.fill(-INF)
	var box := mesh.get_aabb()
	var step := Vector2(box.size.x, box.size.z) / TOP_N
	var f := mesh.get_faces()
	for t in range(0, f.size(), 3):
		var a := f[t]
		var b := f[t + 1]
		var c := f[t + 2]
		var n := (b - a).cross(c - a)
		if absf(n.y) < 0.5 * n.length():
			continue
		var lo := Vector2(minf(a.x, minf(b.x, c.x)) - box.position.x, minf(a.z, minf(b.z, c.z)) - box.position.z) / step
		var hi := Vector2(maxf(a.x, maxf(b.x, c.x)) - box.position.x, maxf(a.z, maxf(b.z, c.z)) - box.position.z) / step
		for j in range(clampi(floori(lo.y), 0, TOP_N - 1), clampi(floori(hi.y), 0, TOP_N - 1) + 1):
			for i in range(clampi(floori(lo.x), 0, TOP_N - 1), clampi(floori(hi.x), 0, TOP_N - 1) + 1):
				var px := box.position.x + (i + 0.5) * step.x
				var pz := box.position.z + (j + 0.5) * step.y
				var d1 := (px - b.x) * (a.z - b.z) - (a.x - b.x) * (pz - b.z)
				var d2 := (px - c.x) * (b.z - c.z) - (b.x - c.x) * (pz - c.z)
				var d3 := (px - a.x) * (c.z - a.z) - (c.x - a.x) * (pz - a.z)
				if (d1 < 0 or d2 < 0 or d3 < 0) and (d1 > 0 or d2 > 0 or d3 > 0):
					continue
				grid[j * TOP_N + i] = maxf(grid[j * TOP_N + i], a.y - (n.x * (px - a.x) + n.z * (pz - a.z)) / n.y)
	_tops[mesh] = grid
	return grid


func _load_meshes(glb: String) -> Array:
	if MODEL_FILES.has(glb) and not _meshes.has(glb):
		var meshes: Array[Mesh] = []
		for path: String in MODEL_FILES[glb]:
			var scene: Node3D = load(path).instantiate()
			for instance: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
				var mesh := ArrayMesh.new()
				for surface in instance.mesh.get_surface_count():
					var tool := SurfaceTool.new()
					tool.begin(Mesh.PRIMITIVE_TRIANGLES)
					tool.append_from(instance.mesh, surface, instance.transform)
					tool.set_material(instance.get_active_material(surface))
					tool.commit(mesh)
				meshes.append(mesh)
			scene.free()
		_meshes[glb] = meshes
	if not _meshes.has(glb):
		var scene: Node = load(DIR + glb + ".glb").instantiate()
		_meshes[glb] = scene.find_children("*", "MeshInstance3D", true, false).map(func(m: Node) -> Mesh: return (m as MeshInstance3D).mesh)
		scene.free()
	return _meshes[glb]


## The find nearest to `near` (global) within `reach` metres across, or {} when there is none:
## {"material", "node"} for a frog or grub, {"material", "key", "index"} for a still thing.
func find(near: Vector3, reach: float) -> Dictionary:
	var at := to_local(near)
	var best := {}
	var best_d := reach
	for critter in _critters:
		var d := _flat_distance(critter.position, at)
		if d < best_d:
			best_d = d
			best = {"material": critter.get_meta("material"), "node": critter}
	var cell := Vector2i(floori(at.x / CELL), floori(at.z / CELL))
	for key: Array in _batches:
		if absi(key[1].x - cell.x) > 1 or absi(key[1].y - cell.y) > 1:
			continue
		var items: Array = _batches[key]
		for i in items.size():
			var d := _flat_distance((items[i][1] as Transform3D).origin, at)
			if d < best_d:
				best_d = d
				best = {"material": items[i][2], "key": key, "index": i}
	return best


## Outlines the find find() would return (and only it), as arrows, nets and stones are; call every frame.
func glow(near: Vector3, reach: float) -> void:
	var found := find(near, reach)
	var node: Node3D = found.get("node")
	if _glit != null and is_instance_valid(_glit) and _glit != node:
		Highlight.set_on(_glit, false)
	_glit = node
	if node != null:
		Highlight.set_on(node, true)
	if _glow == null:
		_glow = Node3D.new()
		_glow.add_child(MeshInstance3D.new())
		add_child(_glow)
		Highlight.set_on(_glow, true)
	_glow.visible = found.has("key")
	if _glow.visible:
		var item: Array = _batches[found["key"]][found["index"]]
		(_glow.get_child(0) as MeshInstance3D).mesh = item[0]
		_glow.transform = (item[1] as Transform3D) * Transform3D(Basis.from_scale(Vector3.ONE * 1.03), Vector3.ZERO)


## Takes a find returned by find() off the map.
func remove(found: Dictionary) -> void:
	if found.has("node"):
		_critters.erase(found["node"])
		found["node"].queue_free()
		return
	_batches[found["key"]].remove_at(found["index"])
	_bake_cell(found["key"])


func _flat_distance(p: Vector3, at: Vector3) -> float:
	return INF if p.y - at.y > REACH_UP or at.y - p.y > 1.0 else Vector2(p.x - at.x, p.z - at.z).length()


func _bake() -> void:
	for key: Array in _batches:
		_bake_cell(key)


func _bake_cell(key: Array) -> void:
	if _nodes.has(key):
		_nodes[key].queue_free()
		_nodes.erase(key)
	if _batches[key].is_empty():
		return
	var tools := {}
	for item: Array in _batches[key]:
		var source: Mesh = item[0]
		for surface in source.get_surface_count():
			var material := source.surface_get_material(surface)
			if not tools.has(material):
				var tool := SurfaceTool.new()
				tool.begin(Mesh.PRIMITIVE_TRIANGLES)
				tool.set_material(material)
				tools[material] = tool
			(tools[material] as SurfaceTool).append_from(source, surface, item[1])
	var baked := ArrayMesh.new()
	for tool: SurfaceTool in tools.values():
		tool.commit(baked)
	var node := MeshInstance3D.new()
	node.mesh = baked
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = RANGE
	add_child(node)
	_nodes[key] = node


## A rigged model with only variant `n` of its rigs left, its animation `anim` ready on the returned player.
func _variant(glb: String, n: int, anim_names: Array, scale_: float) -> Array:
	var model: Node3D = load(DIR + glb + ".glb").instantiate()
	var rigs := model.get_children().filter(func(c: Node) -> bool: return c.name.ends_with("rig"))
	for i in rigs.size():
		if i != n:
			rigs[i].free()
	(rigs[n] as Node3D).position = Vector3.ZERO
	model.scale = Vector3.ONE * scale_
	model.rotation.y = PI  # the models face +Z; frog.gd and grub.gd walk along -Z
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = RANGE * 0.6
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var player: AnimationPlayer = model.get_node("AnimationPlayer")
	var source := player.get_animation(anim_names[n])
	var clip: Animation = source.duplicate()
	var track_root := player.get_node(player.root_node)
	for track in range(clip.get_track_count() - 1, -1, -1):
		var path := clip.track_get_path(track)
		if not track_root.has_node(NodePath(path.get_concatenated_names())):
			clip.remove_track(track)
	var library := AnimationLibrary.new()
	library.add_animation(anim_names[n], clip)
	player.remove_animation_library("")
	player.add_animation_library("", library)
	return [model, player, anim_names[n]]


func _frog(at: Vector3) -> void:
	var v := _variant("Frogs_3_Colors_Rigged", _rng.randi() % 3, FROG_ANIMS, FROG_SCALE)
	var frog := Frog.new()
	frog.terrain = _terrain
	frog.anim = v[1]
	frog.anim_name = v[2]
	frog.add_child(v[0])
	frog.set_meta("material", MATERIAL["frog"])
	_critters.append(frog)
	add_child(frog)
	frog.position = at
	frog.rotation.y = _rng.randf() * TAU


## A grub on a stump or log top (any heading), or low on a tree trunk (heading up).
func _grub(wood: Array, trees: Array) -> void:
	var v := _variant("Larvae_2_Variants_Rigged", _rng.randi() % 2, GRUB_ANIMS, GRUB_SCALE)
	(v[1] as AnimationPlayer).get_animation(v[2]).loop_mode = Animation.LOOP_LINEAR
	var grub := Grub.new()
	grub.anim = v[1]
	grub.anim_name = v[2]
	grub.add_child(v[0])
	grub.set_meta("material", MATERIAL["grub"])
	_critters.append(grub)
	add_child(grub)
	var top: Variant = _wood_top(wood) if _rng.randf() < 0.5 else null
	if top != null:
		grub.position = top
		grub.rotation.y = _rng.randf() * TAU
	else:
		var tree: Array = trees[_rng.randi() % trees.size()]
		var spot: Transform3D = tree[1]
		var base := _trunk_base(tree[0])
		var out := _ring(1.0)
		var size := spot.basis.get_scale().x
		var foot := spot * Vector3(base.x, 0.0, base.z)
		grub.position = foot + out * base.y * size * 0.9 + Vector3.UP * _rng.randf_range(0.4, 1.4)
		grub.basis = Basis.looking_at(Vector3.UP, out)
	grub.home = grub.position


func _ring(radius: float) -> Vector3:
	var a := _rng.randf() * TAU
	return Vector3(cos(a), 0.0, sin(a)) * radius


func _trunk_base(mesh: Mesh) -> Vector3:
	if not _meshes.has(mesh):
		_meshes[mesh] = Trunk.base(mesh)
	return _meshes[mesh]
