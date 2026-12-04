extends Node3D

## Torches and fires of the camp (issue #109): the owner's torch and campfire models, lit only at night
## (DayNight.dark) and put out by day. Torches stand beside entrances (left and right), along the paths and
## round the totem; campfires burn on the clan square and in the shaman's ritual circle.
## Nothing is placed on a building, another torch or the fire: a spot that does not fit is nudged outwards, then dropped.

const LevelLayout = preload("res://game/core/level_layout/public/level_layout.gd")
const Dressing = preload("res://game/presentation/camp/props/dressing.gd")
const ClanHill = preload("res://game/presentation/camp/props/clan_hill.gd")
const Shaman = preload("res://game/features/settlement/public/shaman.gd")
const ShamanRitual = preload("res://game/presentation/camp/props/shaman_ritual.gd")
const ClanTent = preload("res://game/presentation/camp/props/clan_tent.gd")
const HearthFire = preload("res://game/presentation/camp/props/hearth_fire.gd")
const TORCH = preload("res://assets/models/furniture/torch.glb")
const CAMPFIRE = preload("res://assets/models/furniture/campfire.glb")

const TORCH_SCALE := 2.2
const TORCH_TIP := 0.73  # the model's height before scaling
const FLAME_SIZE := 0.22
const CAMPFIRE_SCALE := 2.2
const CAMPFIRE_FLAME := 1.1
## Torches keep this far from each other and from buildings, metres.
const SPACING := 1.4
const CLEARANCE := 0.45
## Door-side torches stand this far out of the wall and this far off the door's middle (shops, tents).
const OUT := 1.3
const SIDE := 2.0
const SHOPS := ["WeaponShop", "HuntingHut", "Forge", "Beauty"]
const TOTEM_TORCHES := 5
const TOTEM_RING := 6.5

var _solids: Array[Rect2] = []
var _hulls: Array[PackedVector2Array] = []
var _torches: Array[Vector2] = []
var _fires: Array[Node3D] = []
var _lights: Array[OmniLight3D] = []
var _lit := false
var _dressing: Node3D


## Adds the lights to camp; buildings are those of Camp._dress (the longhouse, clan tents, stations except the signpost and hearth).
static func attach(camp: Node3D, dressing: Node3D, buildings: Array[Node3D]) -> void:
	var lights := new()
	lights.name = "NightLights"
	lights._dressing = dressing
	camp.add_child(lights)
	lights.build(camp, buildings)
	LevelLayout.apply_moved(camp, camp.layout, "NightLights/")


func build(camp: Node3D, buildings: Array[Node3D]) -> void:
	var stations: Node3D = camp.get_node("Stations")
	for b in buildings + stations.get_children():  # every station is solid, even those Camp leaves out of the dressing
		if b.has_meta("level"):
			_hulls.append(_hull(b))  # clan tents are turned: their loose boxes would swallow the torches
		else:
			_solids.append(_rect(b))
	var square := _clan_square()
	_solids.append(Rect2(square.x - 1.0, square.z - 1.0, 2.0, 2.0))
	for b in buildings:
		var on_hill: bool = b.get_parent() != null and b.get_parent().name == "ClanHill"
		if b.has_meta("level"):
			_tent(b)
		elif on_hill:
			_door_pair(b, 0.3)
		elif b.name.begins_with("Hut"):
			_door(b, 1.0)
		elif b.name == "Longhouse":
			_longhouse(b)
		elif b.name in SHOPS or b.name == "Tavern":
			_door_pair(b)
		elif b.name in ["Well", "QuestBoard", "Cages"]:
			_door(b, 1.0)
	_door(stations.get_node("StartHunt"), 1.0)
	_totem_ring(stations.get_node("Totem").global_position)
	var start: Vector3 = stations.get_node("StartHunt").global_position
	var totem: Vector3 = stations.get_node("Totem").global_position
	var hearth: Vector3 = stations.get_node("Campfire").global_position
	_beside_path(start, totem)
	_beside_path(totem, hearth)
	_campfire(square)
	var shaman: Node3D = stations.get_node("Shaman")
	_campfire(_ritual_spot(shaman))
	set_process(true)
	_apply(DayNight.dark >= 0.5, true)


## Torches and campfires, which planning mode picks and moves (their lights and flames ride along).
func pickable() -> Array[Node]:
	return get_children().filter(func(n: Node) -> bool: return n.has_meta("pick_first"))


func _process(_delta: float) -> void:
	_apply(DayNight.dark >= 0.5, false)


func _apply(night: bool, force: bool) -> void:
	if night == _lit and not force:
		return
	_lit = night
	for fire in _fires:
		fire.visible = night
	for light in _lights:
		light.visible = night


## One torch at the door of b (side: -1 left, 1 right, as seen from outside).
func _door(b: Node3D, side: float, share := 0.0) -> void:
	var box := _footprint(b)
	var off := side * (SIDE if share == 0.0 else clampf(box.size.x * share, 1.5, 3.0))
	_torch(_front(b, box, off, OUT))


func _door_pair(b: Node3D, share := 0.0) -> void:
	_door(b, -1.0, share)
	_door(b, 1.0, share)


## A clan tent: a torch each side of the door (pushed out until clear) and two inside, between the door
## furniture and the stands (ClanTent.plan puts those at 50 and 85+ degrees from the door).
func _tent(b: Node3D) -> void:
	var box := _footprint(b)
	for side in [-1.0, 1.0]:
		for out in [OUT, 2.0, 2.8, 3.6, 4.6, 5.6]:
			var spot := _front(b, box, side * clampf(box.size.x * 0.3, 1.5, 3.0), out)
			spot.y = _ground(spot)
			if _fits(spot, CLEARANCE, SPACING):
				_place_torch(spot)
				break
	var room: Dictionary = ClanTent.INTERIORS[b.get_meta("level")]
	for side in [-1.0, 1.0]:
		var inside := Vector3(side * sin(deg_to_rad(67.5)) * room["rx"], room["floor"], cos(deg_to_rad(67.5)) * room["rz"] + room["cz"])
		_place_torch(b.global_transform * (inside * 0.62 + Vector3(0.0, room["floor"] * 0.38, 0.0)), true)


## The common tent has two entrances at its ends: two torches at each.
func _longhouse(b: Node3D) -> void:
	var box := _footprint(b)
	var along_x := box.size.x >= box.size.z
	var half := (box.size.x if along_x else box.size.z) * 0.5
	var centre := box.get_center() * Vector3(1, 0, 1)
	for end in [-1.0, 1.0]:
		for side in [-1.0, 1.0]:
			var local := centre + (Vector3(end * (half + OUT), 0.0, side * SIDE) if along_x else Vector3(side * SIDE, 0.0, end * (half + OUT)))
			_torch(b.global_transform * (local / b.scale))


## Point off the door of b: local +z is the way out; off sideways, out metres beyond the wall.
func _front(b: Node3D, box: AABB, off: float, out: float) -> Vector3:
	var centre := box.get_center() * Vector3(1, 0, 1)
	return b.global_transform * ((centre + Vector3(off, 0.0, box.size.z * 0.5 + out)) / b.scale)


func _totem_ring(totem: Vector3) -> void:
	for i in TOTEM_TORCHES:
		var angle := TAU * (i + 0.5) / TOTEM_TORCHES
		_torch(totem + Vector3(sin(angle), 0.0, cos(angle)) * TOTEM_RING)


## One torch half way along the path a to b, a little to the side.
func _beside_path(a: Vector3, b: Vector3) -> void:
	var dir := (b - a) * Vector3(1, 0, 1)
	var side := dir.normalized().cross(Vector3.UP) * 1.6
	_torch((a + b) * 0.5 + side)


func _clan_square() -> Vector3:
	return ClanHill.CENTRE + Vector3(0.0, ClanHill.HEIGHT, 0.0)


## Inside the ritual circle, right in front of the hut's entrance (its +z side), clear of the hut.
func _ritual_spot(shaman: Node3D) -> Vector3:
	var door := (shaman.global_basis.z * Vector3(1, 0, 1)).normalized()
	for metres: float in [4.6, 5.0, 5.4, 4.2, 6.0]:
		var spot := shaman.global_position + door * metres
		if _fits(spot, 1.1, 0.0):
			return spot
	return shaman.global_position + door * 5.0


## A torch at spot (ground level; the hill's height inside the hill), if it fits; pushed away from a building
## in the way a few times, then dropped.
func _torch(spot: Vector3) -> void:
	spot.y = _ground(spot)
	for push in 4:
		if _fits(spot, CLEARANCE, SPACING):
			_place_torch(spot)
			return
		var patch := Rect2(spot.x - CLEARANCE, spot.z - CLEARANCE, CLEARANCE * 2.0, CLEARANCE * 2.0)
		var away := Vector2.ZERO
		for rect in _solids:
			if rect.intersects(patch):
				away = Vector2(spot.x, spot.z) - rect.get_center()
				break
		if away == Vector2.ZERO:
			return  # too close to another torch
		spot += Vector3(away.x, 0.0, away.y).normalized() * 0.8


func _place_torch(spot: Vector3, inside := false) -> void:
	var torch: Node3D = TORCH.instantiate()
	torch.scale = Vector3.ONE * TORCH_SCALE
	torch.position = spot
	if inside:
		torch.set_meta("inner", true)
	torch.name = "Torch%d" % _torches.size()
	torch.set_meta("pick_first", true)
	add_child(torch)
	var flame: Node3D = HearthFire.FLAME.instantiate()
	flame.position = Vector3(0.0, TORCH_TIP, 0.0)
	flame.scale = Vector3.ONE * (FLAME_SIZE / TORCH_SCALE)
	torch.add_child(flame)
	_fires.append(flame)
	_add_light(torch, Vector3(0.0, TORCH_TIP + 0.2 / TORCH_SCALE, 0.0), 1.2, 6.5)
	_torches.append(Vector2(spot.x, spot.z))


## A campfire model with flame, coals and light at spot.
func _campfire(spot: Vector3) -> void:
	spot.y = _ground(spot)
	var fire: Node3D = CAMPFIRE.instantiate()
	fire.scale = Vector3.ONE * CAMPFIRE_SCALE
	fire.position = spot
	fire.name = "Fire%d" % _solids.size()
	fire.set_meta("pick_first", true)
	add_child(fire)
	_solids.append(Rect2(spot.x - 1.0, spot.z - 1.0, 2.0, 2.0))
	var flame: Node3D = HearthFire.FLAME.instantiate()
	flame.position = Vector3(0.0, 0.1, 0.0)
	flame.scale = Vector3.ONE * (CAMPFIRE_FLAME / CAMPFIRE_SCALE)
	fire.add_child(flame)
	_fires.append(flame)
	_add_light(fire, Vector3(0.0, 1.4 / CAMPFIRE_SCALE, 0.0), 1.6, 11.0)


## Warm point light on owner_node, shown only at night (see _apply).
func _add_light(owner_node: Node3D, pos: Vector3, energy: float, light_range: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.62, 0.3)
	light.light_energy = energy
	light.omni_range = light_range
	light.shadow_enabled = false
	light.position = pos  # local to the torch or fire, so it moves with it
	owner_node.add_child(light)
	_lights.append(light)


func _ground(spot: Vector3) -> float:
	var in_hill := Vector2(spot.x - ClanHill.CENTRE.x, spot.z - ClanHill.CENTRE.z).length() < ClanHill.TOP_RADIUS
	return ClanHill.HEIGHT if in_hill else 0.0


func _fits(spot: Vector3, clearance: float, spacing: float) -> bool:
	if absf(spot.x) > Dressing.HALF - 0.5 or absf(spot.z) > Dressing.HALF - 0.5:
		return false
	var patch := Rect2(spot.x - clearance, spot.z - clearance, clearance * 2.0, clearance * 2.0)
	for rect in _solids:
		if rect.intersects(patch):
			return false
	for hull in _hulls:
		for corner in [patch.position, patch.end, Vector2(patch.position.x, patch.end.y), Vector2(patch.end.x, patch.position.y), patch.get_center()]:
			if Geometry2D.is_point_in_polygon(corner, hull):
				return false
	for torch in _torches:
		if torch.distance_to(Vector2(spot.x, spot.z)) < spacing:
			return false
	return true


## Mesh bounds of b in its own axes with its scale applied (as Dressing does).
func _footprint(b: Node3D) -> AABB:
	return _dressing._footprint(b)


## Turned ground outline of b's meshes (convex hull of their corners) shrunk to 80 %: the round pavilions do not
## fill the corners of their boxes.
func _hull(b: Node3D) -> PackedVector2Array:
	var points := PackedVector2Array()
	for mesh: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		var box := mesh.get_aabb()
		for c in 8:
			var corner := mesh.global_transform * (box.position + box.size * Vector3(c & 1, (c >> 1) & 1, (c >> 2) & 1))
			points.append(Vector2(corner.x, corner.z))
	var hull := Geometry2D.convex_hull(points)
	var middle := Vector2.ZERO
	for p in hull:
		middle += p / hull.size()
	for i in hull.size():
		hull[i] = middle + (hull[i] - middle) * 0.8
	return hull


## World XZ box of b's meshes, the ritual circle's disc and mist (which are as wide as the circle) left out.
func _rect(b: Node3D) -> Rect2:
	var box := Rect2()
	var first := true
	for mesh: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		var node: Node = mesh
		var ritual := false
		while node != b and node != null:
			ritual = ritual or node.get_script() == ShamanRitual
			node = node.get_parent()
		if ritual:
			continue
		var world := mesh.global_transform * mesh.get_aabb()
		var rect := Rect2(world.position.x, world.position.z, world.size.x, world.size.z)
		box = rect if first else box.merge(rect)
		first = false
	return box
