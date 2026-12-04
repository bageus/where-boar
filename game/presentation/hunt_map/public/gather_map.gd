extends Node3D

## Gathering woods (owner, 2026-11-23): the hunt map's size with steeper relief (hills rising into crags),
## denser trees and undergrowth and more forest finds; no boars, birds or terminators. E picks up the find
## in front of the hunter; E at the return point goes back to camp with the pockets.

const BakedShadow = preload("res://game/core/baked_shadow/public/baked_shadow.gd")
const SfxLoop = preload("res://game/core/sfx/public/sfx_loop.gd")
const SfxScatter = preload("res://game/core/sfx/public/sfx_scatter.gd")
const AmbientMusic = preload("res://game/core/sfx/public/ambient_music.gd")
const Sfx = preload("res://game/core/sfx/public/sfx.gd")
const QuestTracker = preload("res://game/core/hud/public/quest_tracker.gd")
const SideLists = preload("res://game/core/hud/public/side_lists.gd")
const ItemIcons = preload("res://game/features/settlement/public/item_icons.gd")
const ShopCatalog = preload("res://game/features/settlement/public/shop_catalog.gd")
const BoarScene = preload("res://game/features/boar/public/boar_body.tscn")
const BoarTypes = preload("res://game/features/boar/public/boar_types.gd")
const RareSpawner = preload("res://game/presentation/hunt_map/props/rare_spawner.gd")
const LevelLayout = preload("res://game/core/level_layout/public/level_layout.gd")
const PartPaint = preload("res://game/core/paint/public/part_paint.gd")
const BoarModel = preload("res://game/features/boar/public/boar_model.gd")
const WILD_SCENES := [
	preload("res://game/features/companions/public/wild_rooster.tscn"),
	preload("res://game/features/companions/public/wild_turkey.tscn"),
]

## Fact: the hunter went back to camp or was downed; hunt.gathering is set, so it is not counted as a hunt.
signal hunt_ended(hunt: Hunt)

const RETURN_RADIUS := 3.0
## Same reach as on the hunt (hunt_map.gd, issue #26).
const GATHER_REACH := 1.3
const GATHER_AHEAD := 0.9
## The cliff wind is heard from the nearest slope this steep (rise per metre), looked for every CLIFF_GRID metres.
const CLIFF_SLOPE := 0.9
const CLIFF_GRID := 4.0
const HALF := 80.0
## Flocks of roosters and as many turkeys, each scattered this wide around a free spot, metres (ASSUMPTION, issue #54).
const FLOCKS := 10
const WILD_PER_FLOCK := 3
const WILD_SPREAD := 4.0
## Now and then 1-2 boars wander in (owner, issue #77); none at all on some trips.
const STRAY_MAX := 2

var hunt := Hunt.new()
## Camp gear (item_id -> count), injected before the map enters the tree.
var items: Dictionary = {}
## The ridden boar's paint from the beauty hut (issue #103, transparent for none).
var mount_paint := Color.TRANSPARENT
## Painted parts of the riding boar and its saddle (beauty hut, #143), PartPaint spots.
var mount_spots := {}
var _cliffs: Array[Vector3] = []
## The camp's quest board and materials, injected before the map enters the tree.
var quests: RefCounted
var materials: Dictionary = {}
## Injected: returns the buffs and debuffs to list under the loot (#139).
var buffs := Callable()
## Birds caught over all time (Progress.bird_stats), injected: they decide which rare birds may appear (issues #81-#86).
var bird_stats: Dictionary = {}
## Birds in the camp cages (they use up the room, #134).
var helpers: Dictionary = {}
## Injected: the planned layout (planning mode, issues #29, #45) and planning mode itself (no hunter, no HUD).
var layout: Dictionary = {}
var planning := false

@onready var _hunter: CharacterBody3D = $Hunter
@onready var _terrain: StaticBody3D = $Terrain


## The ground must take its planned heights and paint before it dresses itself in its own _ready.
func _enter_tree() -> void:
	$Terrain.apply_layout(layout, planning)


func _ready() -> void:
	hunt.gathering = true
	add_child(preload("res://game/core/clouds/public/clouds.gd").new())
	add_child(SunFx.new())
	add_child(AmbientFx.new())
	add_child(DayNight.new())
	LevelLayout.apply(self, layout)
	if planning:
		$ReturnPoint.position.y = _terrain.height_at($ReturnPoint.position.x, $ReturnPoint.position.z) + 0.1
		$Hunter.free()
		$Hud.hide()
		set_process(false)
		set_process_unhandled_input(false)
		return
	BakedShadow.bake(self, $Sun, [$Terrain, $Surroundings, $Props], Vector3.ZERO, 240.0)
	for node: Node3D in [_hunter, $ReturnPoint]:
		node.position.y = _terrain.height_at(node.position.x, node.position.z) + 0.1
	_find_cliffs()
	_ambience()
	hunt.stock = materials
	hunt.cages = helpers
	_spawn_birds()
	hunt.rare_seen.append_array(RareSpawner.spawn(self, bird_stats, false, hunt, _on_bird_caught, _on_bird_refused))
	_spawn_strays()
	hunt.pocket_bonus = items.get("item_up_backpack", 0)
	_hunter.equip(items)
	_hunter.start_hunt()
	if _hunter.mount_node() and mount_paint.a > 0.0:
		(func() -> void: BoarModel.tint(_hunter.mount_node(), mount_paint)).call_deferred()
	if _hunter.mount_node():
		(func() -> void: PartPaint.apply(_hunter.mount_node(), mount_spots)).call_deferred()
	_hunter.health.armor = _hunter.loadout.armor
	_hunter.pit_dug.connect(_terrain.dig)
	_hunter.interacted.connect(_on_interacted)
	_hunter.downed.connect(_end)
	$Hud/Minimap.hunter = _hunter
	$Hud/Minimap.return_point = Vector2($ReturnPoint.position.x, $ReturnPoint.position.z)
	_show_goal()
	SideLists.attach($Hud, 226.0, func() -> Array: return ItemIcons.entries(hunt.loot_counts()), buffs)
	if quests != null:
		var tracker := QuestTracker.new()
		tracker.entries = func() -> Array: return quests.active(materials, hunt, false)
		$Hud.add_child(tracker)


## Wild roosters and turkeys in flocks on open grass: caught by net or by hand (E), they go to the camp pen (issue #54).
func _spawn_birds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for _flock in FLOCKS:
		var spot: Variant = _terrain.free_spot(rng)
		if spot == null:
			continue
		for w in WILD_PER_FLOCK * WILD_SCENES.size():
			var animal: CharacterBody3D = WILD_SCENES[w % WILD_SCENES.size()].instantiate()
			animal.hunter = _hunter
			var at := Vector2(spot.x, spot.z) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(1.0, WILD_SPREAD)
			animal.position = Vector3(at.x, _terrain.height_at(at.x, at.y) + 0.3, at.y)
			animal.caught.connect(_on_bird_caught)
			animal.room = hunt.bird_room
			animal.refused.connect(_on_bird_refused)
			animal.killed.connect(func(animal_id: String) -> void: _hunter.show_gain("Killed a %s" % animal_id))
			$Wild.add_child(animal)


func _on_bird_refused(animal_id: String) -> void:
	_hunter.show_gain("No room for more %ss in the cages" % animal_id.replace("_", " "))


func _on_bird_caught(animal_id: String) -> void:
	hunt.helpers_caught[animal_id] = hunt.helpers_caught.get(animal_id, 0) + 1
	_hunter.show_gain("Caught a %s for the pen" % animal_id.replace("_", " "))


## Jungle birds all around, as on the hunt and in camp; the wind near the crags (owner: sounds from both).
func _ambience() -> void:
	var jungle := SfxLoop.new()
	jungle.group = "jungle_sound"
	jungle.max_distance = 0.0
	jungle.volume_db = -4.0  # was -8: the forest was barely heard while gathering (issue #40)
	jungle.paused_boost_db = 8.0
	add_child(jungle)
	var cliff := SfxLoop.new()
	cliff.name = "CliffSound"
	cliff.group = "cliff_sound"
	cliff.single_take = true
	cliff.max_distance = 20.0
	add_child(cliff)
	var music := AmbientMusic.new()  # now and then, so the forest is not dull (issue #107)
	music.gap = Vector2(30.0, 90.0)
	music.volume_db = -14.0
	add_child(music)
	for night in [false, true]:
		var insects := SfxScatter.new()
		insects.interval = Vector2(6.0, 14.0) if night else Vector2(20.0, 50.0)
		insects.active = func() -> bool: return (DayNight.dark >= 0.5) == night
		add_child(insects)


func _find_cliffs() -> void:
	var x := -HALF
	while x <= HALF:
		var z := -HALF
		while z <= HALF:
			var rise := Vector2(_terrain.height_at(x + 1.0, z) - _terrain.height_at(x - 1.0, z),
					_terrain.height_at(x, z + 1.0) - _terrain.height_at(x, z - 1.0)).length() * 0.5
			if rise > CLIFF_SLOPE:
				_cliffs.append(Vector3(x, _terrain.height_at(x, z) + 2.0, z))
			z += CLIFF_GRID
		x += CLIFF_GRID


## 0-2 stray boars on free ground; they flee to the map corners and count like hunt boars when caught or killed.
func _spawn_strays() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var zones: Array[Vector2] = [Vector2(-HALF, -HALF), Vector2(HALF, -HALF), Vector2(-HALF, HALF), Vector2(HALF, HALF)]
	for _i in rng.randi_range(0, STRAY_MAX):
		var spot: Variant = _terrain.free_spot(rng)
		if spot == null:
			continue
		hunt.total += 1
		var boar := BoarScene.instantiate()
		boar.boar_type = BoarTypes.pick(rng.randf())
		boar.hunter = _hunter
		boar.escape_zones = zones
		boar.position = Vector3(spot.x, spot.y + 0.5, spot.z)
		boar.outcome_reached.connect(func(type_id: String, kind: int, wounded: bool) -> void:
			hunt.record(type_id, kind, wounded)
			_hunter.show_gain({BoarOutcome.Kind.DEAD: "Boar killed", BoarOutcome.Kind.CAPTURED: "Boar caught",
				BoarOutcome.Kind.ESCAPED: "The boar ran off"}.get(kind, "")))
		$Wild.add_child(boar)


func _process(_delta: float) -> void:
	var finds: Node3D = _terrain.get_node_or_null("Gatherables")
	if finds != null:
		finds.glow(_hunter.global_position - _hunter.global_basis.z * GATHER_AHEAD, GATHER_REACH)
	var at := _hunter.global_position
	var best := Vector3(0.0, -1000.0, 0.0)
	for spot in _cliffs:
		if spot.distance_squared_to(at) < best.distance_squared_to(at):
			best = spot
	$CliffSound.position = best


func _on_interacted() -> void:
	for animal in $Wild.get_children():
		if animal.has_method("try_grab") and animal.try_grab(_hunter.global_position):
			Sfx.play(_hunter, "pickup_bird")
			return
	if hunt.returned:
		return
	if _hunter.global_position.distance_to($ReturnPoint.global_position) <= RETURN_RADIUS:
		_end()
		return
	var gatherables: Node3D = _terrain.get_node_or_null("Gatherables")
	if gatherables == null:
		return
	var found: Dictionary = gatherables.find(_hunter.global_position - _hunter.global_basis.z * GATHER_AHEAD, GATHER_REACH)
	if found.is_empty():
		return
	var material_id: String = found["material"]
	var name_: String = ShopCatalog.MATERIAL_NAMES[material_id]
	if not hunt.gather(material_id):
		_hunter.show_gain("Can't carry more %s" % name_.to_lower())
		return
	gatherables.remove(found)
	_hunter.show_gain("+1 %s (%d/%d)" % [name_, hunt.carried(material_id), Hunt.pocket_of(material_id, hunt.pocket_bonus)])
	if hunt.carried(material_id) >= Hunt.pocket_of(material_id, hunt.pocket_bonus):
		Sfx.ui(self, "music_ritual", -4.0, "Music")  # a pocket is full: a drum phrase (issue #107)
	Sfx.play(_hunter, "rustle", -6.0)
	_show_goal()


func _end() -> void:
	if hunt.returned:
		return
	hunt.returned = true
	hunt.used_items = _hunter.loadout.used.duplicate()
	hunt.weapons_used = _hunter.loadout.used_classes.duplicate()
	hunt_ended.emit(hunt)


func _show_goal() -> void:
	var total := 0
	for material_id in hunt.gathered:
		total += hunt.gathered[material_id]
	$Hud/Goal.text = "Gathered: %d" % total


## Pocket contents for the pause menu.
func stats_text() -> String:
	var lines := PackedStringArray()
	for material_id: String in Hunt.POCKET:
		lines.append("%s: %d/%d" % [ShopCatalog.MATERIAL_NAMES[material_id], hunt.carried(material_id), Hunt.pocket_of(material_id, hunt.pocket_bonus)])
	return "\n".join(lines)


## Planning mode (issue #45): the props added by hand and the return point move; the woods themselves are
## scattered by the ground (shortcut: single scattered trees and finds cannot be moved, only the ground and added objects).
func planning_targets() -> Array[Node]:
	var nodes: Array[Node] = $Props.get_children()
	nodes.append($ReturnPoint)
	nodes.append_array($Terrain.planning_objects())
	return nodes


func planning_parent() -> Node3D:
	return $Props


func planning_terrain() -> Node3D:
	return _terrain


func planning_centre() -> Vector3:
	return Vector3(0.0, _terrain.height_at(0.0, 0.0), 0.0)


func planning_palette() -> Array[Dictionary]:
	return LevelLayout.nature_palette()


## "Clear level" takes away the cliffs and woods around the grounds.
func planning_decor() -> Array[Node]:
	return [$Surroundings]


func planning_removable(node: Node) -> bool:
	return node.get_parent() in [$Props, $Terrain.get_node_or_null("Scattered")]
