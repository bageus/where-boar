extends Node3D

## Green Valley grey-box hunt map (section 11): spawns boars at random markers, counts their outcomes and ends the hunt (M007).

const BakedShadow = preload("res://game/core/baked_shadow/public/baked_shadow.gd")
const BoarScene = preload("res://game/features/boar/public/boar_body.tscn")
const BoarTypes = preload("res://game/features/boar/public/boar_types.gd")
const PartPaint = preload("res://game/core/paint/public/part_paint.gd")
const BoarModel = preload("res://game/features/boar/public/boar_model.gd")
const CompanionRules = preload("res://game/features/companions/public/companion_rules.gd")
const RoosterScene = preload("res://game/features/companions/public/rooster_driver.tscn")
const Difficulty = preload("res://game/features/boar/public/difficulty.gd")
const Sfx = preload("res://game/core/sfx/public/sfx.gd")
const QuestTracker = preload("res://game/core/hud/public/quest_tracker.gd")
const SideLists = preload("res://game/core/hud/public/side_lists.gd")
const ItemIcons = preload("res://game/features/settlement/public/item_icons.gd")
const SfxLoop = preload("res://game/core/sfx/public/sfx_loop.gd")
const HuntMusic = preload("res://game/presentation/hunt_map/props/hunt_music.gd")
const ShoutWaveScene = preload("res://game/presentation/hunt_map/props/shout_wave.tscn")
const InvasionDirector = preload("res://game/presentation/hunt_map/props/invasion_director.gd")
const LevelLayout = preload("res://game/core/level_layout/public/level_layout.gd")
const ShopCatalog = preload("res://game/features/settlement/public/shop_catalog.gd")
const RareSpawner = preload("res://game/presentation/hunt_map/props/rare_spawner.gd")
const DeathScreen = preload("res://game/presentation/hunt_map/props/death_screen.gd")
const WILD_SCENES := [
	preload("res://game/features/companions/public/wild_rooster.tscn"),
	preload("res://game/features/companions/public/wild_turkey.tscn"),
]

## Fact: the hunter returned to camp, was downed, or no free boars are left.
signal hunt_ended(hunt: Hunt)

const LINGER_TIME := 20.0

## ASSUMPTION (D013, section 11): two herds, six groups and loners. The first boar of the biggest herd leads it (issue 8).
const GROUP_SIZES := [15, 12, 4, 4, 3, 3, 3, 1, 1, 1]
const RETURN_RADIUS := 3.0
## Forest finds are picked up within this many metres of a point this far ahead of the hunter (issue #26).
const GATHER_REACH := 1.3
const GATHER_AHEAD := 0.9
## ASSUMPTION (D013): how far a shout carries, metres.
const SHOUT_RADIUS := 15.0
## The hired trap setter covers this many escape zones, this far in front of each (ASSUMPTION).
const SETTER_TRAPS := 2
const SETTER_OFFSET := 5.0
## Roosters and as many turkeys at each spare spawn point, scattered this far around it, metres (ASSUMPTION).
const WILD_PER_SPOT := 3
const WILD_SPREAD := 4.0
const TIP_SECONDS := 8.0
const SCOUT_CHECK_SECONDS := 0.5
## Props are drawn as one MultiMesh per model and square this wide, metres (80: the map's four quadrants) (owner, 2026-10-29: low FPS; 169 bushes alone cost about 1100 draw calls). Stone piles stay separate: they get outlined and picked up.
const BATCH_CELL := 80.0
## Stone piles (pebbles 0.2 m across) are drawn within this many metres (owner, 2026-11-07: 8 FPS on the hunt).
const PILE_RANGE := 45.0
const TIPS := [
	"Boars flee when you get close. Caps Lock toggles sneaking.",
	"Hit a boar with the spear (LMB), or hold RMB and click to throw it. Press E to pick it up.",
	"Switch to the net (2) and throw it to catch a boar alive: caught boars pay more tusks.",
	"Fleeing boars escape through the red zones shown on the minimap.",
	"A hurt boar may turn and ram you. Keep moving!",
	"Walk back to the green camp zone and press E to end the hunt with your loot.",
]

var hunt: Hunt
## Camp gear (item_id -> count), injected before the map enters the tree.
var items: Dictionary = {}
## Helper animals in the camp pen (animal_id -> count), injected like items. Each kind helps once per hunt.
var helpers: Dictionary = {}
var _helpers_used: Array[String] = []
## Birds caught over all time (Progress.bird_stats), injected: they decide which rare birds may appear (issues #81-#86).
var bird_stats: Dictionary = {}
## The one helper animal taken on this hunt (owner, 2026-10-27); "" means the first one in the pen.
var companion := ""
## The turkey keeps a group marked and looks for another when it scatters or is gone.
var _scouting := false
var _scout_left := 0.0
## Injected: the player's first hunt shows tips (section 16).
var first_hunt := false
## Injected: hunts finished before this one; 30-40 kills call terminators from the 11th on, the leader's death always (issues 8, #87).
var hunts_done := 0
## Injected: the clan stew's shares while it lasts (issue #23), {} otherwise.
var stew: Dictionary = {}
## Injected: the shaman's blessing share of max health (issue #20) and the ridden boar's paint (issue #18, transparent for none).
var blessing := 0.0
## Injected: the shaman enchanted the weapons (issue #55); only they hurt skeletons and zombies.
var enchanted := false
var _ward_told := false
var mount_paint := Color.TRANSPARENT
## Painted parts of the riding boar and its saddle (beauty hut, #143), PartPaint spots.
var mount_spots := {}
var _tip := 0
var _tip_left := 0.0
## Bait on the ground; the same array is shared with every boar.
var _baits: Array[Node3D] = []
var _music: HuntMusic
var _invasion: InvasionDirector
## Seconds left of the loot countdown after the last terminator dies; 0 when not running.
var _linger_left := 0.0
## Injected: the planned layout (planning mode, issue #29) applied before anything reads the props.
var layout: Dictionary = {}
## Injected: planning mode shows the map with no hunter, boars or HUD; props stay separate so they can be picked.
var planning := false

@onready var _hunter: CharacterBody3D = $Hunter
@onready var _terrain: StaticBody3D = $Terrain
@onready var _goal: Label = $Hud/Goal


## The ground must take its planned heights before it dresses itself in its own _ready.
func _enter_tree() -> void:
	$Terrain.apply_layout(layout, planning)


## The camp's quest board and materials, injected before the map enters the tree (null: no list).
var quests: RefCounted
var materials: Dictionary = {}
## Injected: returns the buffs and debuffs to list under the loot (#139).
var buffs := Callable()


func _ready() -> void:
	add_child(preload("res://game/core/clouds/public/clouds.gd").new())
	add_child(SunFx.new())
	add_child(AmbientFx.new())  # always day on the hunt: no DayNight
	LevelLayout.apply(self, layout)
	if planning:
		$Hunter.free()
		$Hud.hide()
		set_process(false)
		set_process_unhandled_input(false)
		return
	_batch_props()
	BakedShadow.bake(self, $Sun, [$Terrain, get_node_or_null("Surroundings"), $Props, $Bridge].filter(
			func(n: Node) -> bool: return n != null), Vector3.ZERO, 240.0)
	_ambience()
	_music = HuntMusic.new()
	_music.boars = $Boars
	add_child(_music)
	var zones: Array[Vector2] = []
	for zone: Node3D in $EscapeZones.get_children():
		zones.append(Vector2(zone.position.x, zone.position.z))
	var spawns := $BoarSpawns.get_children()
	spawns.shuffle()
	var groups := mini(GROUP_SIZES.size(), spawns.size())
	var total := 0
	for g in groups:
		total += GROUP_SIZES[g]
	hunt = Hunt.new(total)
	hunt.stock = materials
	hunt.cages = helpers
	hunt.invasion = Hunt.Invasion.new(hunts_done if InvasionDirector.available() else 0, randf(), randf(), randf())
	for g in groups:
		_spawn_group(GROUP_SIZES[g], spawns[g].position, zones, g == 0)
	_show_quests()  # needs `hunt`
	_invasion = InvasionDirector.new()
	_invasion.name = "Invasion"
	_invasion.hunter = _hunter
	_invasion.difficulty = Difficulty.scale(hunts_done)
	_invasion.terrain = _terrain
	_invasion.boars = $Boars
	_invasion.world = $Environment
	_invasion.sun = $Sun
	_invasion.terminator_gone.connect(_on_terminator_gone)
	_invasion.undead_shrugged.connect(_on_undead_shrugged)
	add_child(_invasion)
	# Spare spawn points get a small flock of wild roosters and turkeys to catch (D024; owner 2026-10-29: more birds).
	for spot in spawns.slice(groups):
		for w in WILD_PER_SPOT * WILD_SCENES.size():
			var animal: CharacterBody3D = WILD_SCENES[w % WILD_SCENES.size()].instantiate()
			animal.hunter = _hunter
			var at := Vector2(spot.position.x, spot.position.z) + Vector2.from_angle(randf() * TAU) * randf_range(1.0, WILD_SPREAD)
			animal.position = Vector3(at.x, _terrain.height_at(at.x, at.y) + 0.3, at.y)
			_add_wild(animal)
	hunt.rare_seen.append_array(RareSpawner.spawn(self, bird_stats, false, hunt, _on_helper_caught, _on_bird_refused))
	hunt.pocket_bonus = items.get("item_up_backpack", 0)
	_hunter.equip(items)
	_hunter.health.blessing = blessing
	_hunter.set_meta("enchanted", enchanted)  # read by skeletons and zombies (hunter.gd is at its size limit)
	_hunter.start_hunt()
	if _hunter.mount_node() and mount_paint.a > 0.0:
		(func() -> void: BoarModel.tint(_hunter.mount_node(), mount_paint)).call_deferred()
	if _hunter.mount_node():
		(func() -> void: PartPaint.apply(_hunter.mount_node(), mount_spots)).call_deferred()
	_hunter.health.armor = _hunter.loadout.armor
	_hunter.stamina.boost(stew.get("stamina", 0.0))
	_hunter.ride.foot_scale = 1.0 + stew.get("speed", 0.0)
	_hunter.pit_dug.connect(_terrain.dig)  # before the trap setter digs any
	if items.get("item_trap_setter", 0) > 0:
		_set_traps_at_zones(zones)
	_hunter.bring_crew(items)
	_hunter.interacted.connect(_on_interacted)
	_hunter.downed.connect(_on_downed)
	_hunter.shouted.connect(_on_shouted)
	_hunter.bait_placed.connect(_on_bait_placed)
	var minimap := $Hud/Minimap
	minimap.hunter = _hunter
	minimap.escape_zones = zones
	minimap.return_point = Vector2($ReturnPoint.position.x, $ReturnPoint.position.z)
	_show_goal()
	$Hud/Tip.visible = first_hunt


## Objects planning mode may move, turn, scale, copy and delete.
func planning_targets() -> Array[Node]:
	var nodes: Array[Node] = $Props.get_children() + $EscapeZones.get_children()
	nodes.append_array([$ReturnPoint, $Bridge])
	nodes.append_array($Terrain.planning_objects())
	return nodes


## Where planning mode puts new objects: with the props, so they are batched in play.
func planning_parent() -> Node3D:
	return $Props


## The ground the planning brush shapes.
func planning_terrain() -> Node3D:
	return _terrain


func planning_centre() -> Vector3:
	return Vector3(0.0, _terrain.height_at(0.0, 0.0), 0.0)


## The map's own props (a tree or bush picks its model by name; a bush hides the hunter), then the shared nature models.
func planning_palette() -> Array[Dictionary]:
	var entries: Array[Dictionary] = [
		{"name": "Map tree", "res": "res://game/presentation/hunt_map/props/tree.tscn", "solid": "", "tab": "trees"},
		{"name": "Map bush (cover)", "res": "res://game/presentation/hunt_map/props/bush.tscn", "solid": "", "tab": "trees"},
		{"name": "Map rock", "res": "res://game/presentation/hunt_map/props/rock.tscn", "solid": "", "tab": "stones"},
		{"name": "Stone pile (loot)", "res": "res://game/presentation/hunt_map/props/stone_pile.tscn", "solid": "", "tab": "loot"},
	]
	entries.append({"name": "Escape zone", "res": "res://game/presentation/hunt_map/props/escape_zone.tscn", "solid": "", "tab": "buildings",
			"parent": "EscapeZones"})
	entries.append_array(LevelLayout.nature_palette())
	return entries


## What "Clear level" removes as a whole: the cliffs, hills and woods around the grounds.
func planning_decor() -> Array[Node]:
	return [$Surroundings] if has_node("Surroundings") else []


## Props and escape zones may go; the return point and the bridge only move.
func planning_removable(node: Node) -> bool:
	return node.get_parent() in [$Props, $EscapeZones, $Terrain.get_node_or_null("Scattered")]


func _batch_props() -> void:
	var batches := {}  # [mesh, cell, cast_shadow] -> Array[Transform3D]
	var trees := []  # [tree, key, index]: a boar running into a tree shakes its copy (boar_bump.gd)
	for prop in $Props.get_children():
		var piles: bool = prop.is_in_group("stone_piles")
		for mesh_node: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
			if piles:  # a few pebbles: their shadow is not worth a draw call each, nor are they far off (126 draw calls)
				mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mesh_node.visibility_range_end = PILE_RANGE
				continue
			var at := mesh_node.global_position
			var key := [mesh_node.mesh, Vector2i(floori(at.x / BATCH_CELL), floori(at.z / BATCH_CELL)), mesh_node.cast_shadow]
			if not batches.has(key):
				batches[key] = [] as Array[Transform3D]
			batches[key].append($Props.global_transform.affine_inverse() * mesh_node.global_transform)
			if prop.scene_file_path.ends_with("tree.tscn"):
				trees.append([prop, key, batches[key].size() - 1])
			mesh_node.queue_free()
	var made := {}
	for key: Array in batches:
		var multimesh := MultiMesh.new()
		made[key] = multimesh
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = key[0]
		multimesh.instance_count = batches[key].size()
		for n in batches[key].size():
			multimesh.set_instance_transform(n, batches[key][n])
		var node := MultiMeshInstance3D.new()
		node.multimesh = multimesh
		node.cast_shadow = key[2]
		$Props.add_child(node)
	for tree: Array in trees:
		tree[0].set_meta("shake", [made[tree[1]], tree[2]])


func _add_wild(animal: CharacterBody3D) -> void:
	animal.caught.connect(_on_helper_caught)
	animal.room = hunt.bird_room
	animal.refused.connect(_on_bird_refused)
	animal.killed.connect(func(animal_id: String) -> void: _announce("Killed a %s" % animal_id))
	$Wild.add_child(animal)


## First-hunt tips, one every TIP_SECONDS; the turkey re-checks its marks.
## Jungle all around, always on; the river heard only near the water (owner, 2026-10-29).
func _ambience() -> void:
	var jungle := SfxLoop.new()
	jungle.group = "jungle_sound"
	jungle.max_distance = 0.0
	jungle.volume_db = -8.0
	jungle.paused_boost_db = 8.0
	add_child(jungle)
	var river := SfxLoop.new()
	river.name = "RiverSound"
	river.group = "river_sound"
	river.max_distance = 25.0
	add_child(river)
	add_child(SfxLoop.wind())  # wind over the heights (P3-090)
	preload("res://game/presentation/hunt_map/props/hunt_sounds.gd").add(self, hunt, func() -> bool: return _music != null and _music.playing)
	# Trees creak in the wind now and then (owner, 2026-12-01, #40).
	var creak := Timer.new()
	creak.one_shot = true
	creak.timeout.connect(func() -> void:
		Sfx.ui(self, "trees_cracking", -8.0)
		creak.start(randf_range(5.0, 14.0)))
	add_child(creak)
	creak.start(randf_range(3.0, 8.0))


## Puts the river sound on the point of the river nearest the hunter (each segment is a box, river_segment.tscn).
func _place_river_sound() -> void:
	var best := Vector3.INF
	for segment: Node3D in $River.get_children():
		var local := segment.to_local(_hunter.global_position)
		var near := segment.to_global(Vector3(clampf(local.x, -3.0, 3.0), 0.5, clampf(local.z, -4.5, 4.5)))
		if near.distance_to(_hunter.global_position) < best.distance_to(_hunter.global_position):
			best = near
	$RiverSound.global_position = best


func _process(delta: float) -> void:
	if _linger_left > 0.0:
		_linger_left -= delta
		_goal.text = "Hunt ends in %d s: collect the loot!" % ceili(maxf(_linger_left, 0.0))
		if _linger_left <= 0.0:
			_end()
		elif hunt.returned:
			_linger_left = 0.0
	var finds: Node3D = _terrain.get_node_or_null("Gatherables")
	if finds != null:
		finds.glow(_hunter.global_position - _hunter.global_basis.z * GATHER_AHEAD, GATHER_REACH)
	_place_river_sound()
	_scout_left -= delta
	if _scouting and _scout_left <= 0.0:
		_scout_left = SCOUT_CHECK_SECONDS
		_scout()
	if not first_hunt:
		return
	_tip_left -= delta
	if _tip_left > 0.0:
		return
	_tip_left = TIP_SECONDS
	$Hud/Tip.text = TIPS[_tip] if _tip < TIPS.size() else ""
	_tip += 1


## Spawns size boars in a ring around centre; a group of two or more shares one herd array. With leader, its first boar is the herd leader: bigger, crowned, and killing it calls the terminators (issues 8, #87).
func _spawn_group(size: int, centre: Vector3, zones: Array[Vector2], leader := false) -> void:
	var herd: Array[Node3D] = []
	for i in size:
		var boar := BoarScene.instantiate()
		boar.boar_type = BoarTypes.pick(randf())
		boar.hunter = _hunter
		boar.escape_zones = zones
		boar.baits = _baits
		boar.difficulty = Difficulty.scale(hunts_done)
		if size > 1:
			boar.herd = herd
			herd.append(boar)
		var ring := 1.2 * sqrt(size)
		boar.position = centre + Vector3(cos(TAU * i / size) * ring, 0.0, sin(TAU * i / size) * ring)
		boar.position.y = _terrain.height_at(boar.position.x, boar.position.z) + 0.5
		boar.outcome_reached.connect(_on_outcome.bind(leader and i == 0))
		if leader and i == 0:
			boar.add_child(preload("res://game/presentation/hunt_map/props/leader_mark.gd").new())
		boar.held_changed.connect(_on_held_changed)
		boar.get_node("Sounds").hit.connect(_music.engage)
		$Boars.add_child(boar)


## Trap setter (M013): traps from stock go on the way into the first escape zones, towards the map centre.
func _set_traps_at_zones(zones: Array[Vector2]) -> void:
	for zone: Vector2 in zones.slice(0, SETTER_TRAPS):
		var spot := zone - zone.normalized() * SETTER_OFFSET
		var facing := Basis(Vector3.UP, atan2(zone.x, zone.y))
		if not _hunter.set_trap_for_hunter(Transform3D(facing, Vector3(spot.x, _terrain.height_at(spot.x, spot.y), spot.y))):
			return


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("release_helper"):
		summon(_companion())


## The helper taken on this hunt: the one chosen in the pens, else the first one the pen has.
func _companion() -> String:
	if helpers.get(companion, 0) > 0:
		return companion
	for animal_id in [CompanionRules.ROOSTER, CompanionRules.TURKEY]:
		if helpers.get(animal_id, 0) > 0:
			return animal_id
	return ""


## Releases the helper taken from the camp pen (M016, M017), once per hunt: the rooster drives the nearest group at the hunter, the turkey keeps a herd, group or loner marked on the minimap.
func summon(animal_id: String) -> void:
	if helpers.get(animal_id, 0) == 0 or not _helpers_used.is_empty() or hunt.is_over():
		return
	_helpers_used.append(animal_id)
	if animal_id == CompanionRules.TURKEY:
		_scouting = true
		hunt.scouted = true
		_scout()
	else:
		var hunter_pos := Vector2(_hunter.global_position.x, _hunter.global_position.z)
		var spots: Array[Vector2] = []
		for boar in $Boars.get_children():
			spots.append(Vector2(boar.global_position.x, boar.global_position.z))
		var centre := CompanionRules.target_group_centre(spots, hunter_pos, 10.0)
		var land := CompanionRules.drive_point(centre, hunter_pos)
		var rooster: Node3D = RoosterScene.instantiate()
		rooster.target = Vector3(land.x, _terrain.height_at(land.x, land.y) + 0.5, land.y)
		rooster.boars = $Boars.get_children()
		rooster.position = _hunter.position + Vector3.UP * 3.0
		add_child(rooster)
	_show_goal()


func _on_bird_refused(animal_id: String) -> void:
	_announce("No room for more %ss in the cages" % animal_id.replace("_", " "))


func _on_helper_caught(animal_id: String) -> void:
	hunt.helpers_caught[animal_id] = hunt.helpers_caught.get(animal_id, 0) + 1
	_announce("Caught a %s for the pen" % animal_id.replace("_", " "))
	_show_goal()


func _on_outcome(type_id: String, kind: int, wounded: bool, leader := false) -> void:
	if hunt.is_over():
		return
	var tusks_before := hunt.tusks()
	var invaded := hunt.record(type_id, kind, wounded, leader)
	if kind == BoarOutcome.Kind.DEAD and _hunter.loadout.last_weapon != "":
		hunt.kills_by[_hunter.loadout.last_weapon] = hunt.kills_by.get(_hunter.loadout.last_weapon, 0) + 1
	if hunt.tusks() > tusks_before:
		_hunter.show_gain("+%d tusks" % (hunt.tusks() - tusks_before))
		Sfx.ui(self, "tusk")
	if kind == BoarOutcome.Kind.ESCAPED and hunt.invasion.started and not invaded:
		_show_goal()  # boars running from terminators leave quietly
		if hunt.is_over():
			_end()
		return
	if kind == BoarOutcome.Kind.ESCAPED:
		Sfx.ui(self, "boar_escaped", -4.0)
	var type := BoarTypes.find(type_id)
	var verb: String = {BoarOutcome.Kind.DEAD: "killed", BoarOutcome.Kind.CAPTURED: "caught", BoarOutcome.Kind.ESCAPED: "escaped!"}[kind]
	if wounded and kind == BoarOutcome.Kind.CAPTURED:
		verb = "caught wounded (pays less)"
	_announce("%s %s" % [type.display_name if type else type_id, verb])
	if invaded:
		_invasion.start(hunt.invasion.size, hunt.invasion.mode)
		hunt.rare_seen.append_array(RareSpawner.spawn(self, bird_stats, true, hunt, _on_helper_caught, _on_bird_refused) if hunt.invasion.undead() else [])  # crows, #85
		_announce("Terminators are coming! Fight, or run back to camp" if not hunt.invasion.undead() else
				"The dead rise from the earth! Only enchanted weapons hurt them: run back to camp")
	elif leader and kind == BoarOutcome.Kind.CAPTURED and not hunt.invasion.started:
		_announce("The leader is caught: no terminators this hunt")
	_show_goal()
	if hunt.is_over():
		if hunt.returned:
			_end()
		else:
			_start_linger("Hunt complete! It ends in 20 s: collect the loot and arrows")  # #122


## Keeps the map open LINGER_TIME seconds after the last boar so loot and arrows can be picked up.
func _start_linger(message: String) -> void:
	hunt.lingering = true
	_linger_left = LINGER_TIME
	_announce(message)


func _on_undead_shrugged() -> void:
	if not _ward_told and not enchanted:
		_ward_told = true
		_announce("Plain weapons cannot hurt the dead: get them enchanted at the shaman hut")


func _on_terminator_gone(killed: bool) -> void:
	if hunt.is_over():
		return
	hunt.invasion.record_terminator(killed)
	if killed:
		_hunter.show_gain("+metal tusks, plates, components")
		_announce("Terminator destroyed")
	_show_goal()
	if hunt.is_over():
		if killed and not hunt.invasion.undead():
			_start_linger("All terminators down! The hunt ends in 20 s: collect the loot")
		else:
			_end()


func _on_held_changed(held: bool) -> void:
	if hunt.is_over():
		return
	hunt.held += 1 if held else -1
	_show_goal()
	if hunt.is_over():
		_end()


func _on_interacted() -> void:
	# A wild rooster or turkey within reach is grabbed by hand (playtest 2026-10-27).
	for animal in $Wild.get_children():
		if animal.try_grab(_hunter.global_position):
			Sfx.play(_hunter, "pickup_bird")
			return
	if hunt.is_over():
		return
	if _hunter.global_position.distance_to($ReturnPoint.global_position) > RETURN_RADIUS:
		_gather()  # at the return point E goes back to camp, so a find there never blocks leaving
		return
	hunt.returned = true
	_end()


## Picks up the forest find in front of the hunter into the pockets, if there is one in reach.
func _gather() -> void:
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
	Sfx.play(_hunter, "rustle", -6.0)


## Zero health: back to camp with what was caught, no defeat screen (section 10).
func _on_downed() -> void:
	if hunt.is_over():
		return
	hunt.returned = true
	hunt.down()
	_hunter.set_physics_process(false)
	_hunter.set_process_unhandled_input(false)
	var screen := DeathScreen.new()
	add_child(screen)
	await screen.play()
	_end()


func _end() -> void:
	_linger_left = 0.0
	hunt.lingering = false
	hunt.used_items = _hunter.loadout.used.duplicate()
	hunt.weapons_used = _hunter.loadout.used_classes.duplicate()
	var held_types := []
	for boar in $Boars.get_children():
		if boar.state_name() == "TRAPPED":
			held_types.append(boar.boar_type.id)
	hunt.trap_catches = held_types.size()
	hunt.close_traps(held_types)
	hunt_ended.emit(hunt)


func _on_shouted(at: Vector3) -> void:
	for boar in $Boars.get_children():
		if boar.global_position.distance_to(at) <= SHOUT_RADIUS:
			boar.hear_shout(at)
	# A wave shows the shout's reach, and the minimap points out where the saddled boar waits (owner, 2026-10-27).
	var wave: Node3D = ShoutWaveScene.instantiate()
	wave.radius = SHOUT_RADIUS
	wave.surfaces.assign([$Terrain, get_node_or_null("Surroundings"), $Props].filter(func(n: Node) -> bool: return n != null))
	wave.position = at
	add_child(wave)
	$Hud/Minimap.show_mount(_hunter.mount_node())


func _on_bait_placed(bait: Node3D) -> void:
	# Drop eaten bait; boars skip freed entries in between.
	_baits.assign(_baits.filter(is_instance_valid))
	_baits.append(bait)


## Short HUD message for an outcome (M006 feedback), fading out.
func _announce(text: String) -> void:
	var label: Label = $Hud/Message
	label.text = text
	label.modulate.a = 1.0
	create_tween().tween_property(label, "modulate:a", 0.0, 2.5).set_delay(1.0)


## Keeps the turkey's group marked; when every marked boar is gone, caught or one of them runs, it picks the calm group nearest the hunter instead.
func _scout() -> void:
	var minimap := $Hud/Minimap
	var calm := 0
	var running := false
	for boar in minimap.marked:
		if is_instance_valid(boar) and boar.boar.is_free():
			if boar.state_name() == "WANDER":
				calm += 1
			else:
				running = true
	if calm > 0 and not running:
		return
	var best: Node3D = null
	for boar in $Boars.get_children():
		if boar.state_name() == "WANDER" and boar not in minimap.marked \
				and (best == null or boar.global_position.distance_to(_hunter.global_position) < best.global_position.distance_to(_hunter.global_position)):
			best = boar
	var group: Array[Node3D] = []
	if best:
		for mate in (best.herd if not best.herd.is_empty() else [best]):
			if is_instance_valid(mate) and mate.boar.is_free():
				group.append(mate)
	minimap.marked = group


## Tusks under the minimap; the helpers line sits above the trap slot (owner, 2026-10-28).
func _show_goal() -> void:
	_goal.text = "Tusks: %s" % Hunt.tusk_bracket(hunt.tusks())
	var lines := PackedStringArray()
	for item_id in ["item_trap_setter", "item_warrior", "item_healer"]:
		if items.get(item_id, 0) > 0:
			lines.append("Helper: %s" % item_id.trim_prefix("item_").replace("_", " "))
	var animal_id := _companion()
	if animal_id != "" and _helpers_used.is_empty():
		lines.append("[Z] release %s" % animal_id)
	_hunter.show_helper("\n".join(lines))


## Boar counts for the pause menu (owner, 2026-10-28: stats on Esc, not on screen).
func stats_text() -> String:
	return "Boars left: %d\nIn traps: %d\nKilled: %d\nCaught: %d\nEscaped: %d\n%s: %d" % [
		hunt.remaining(),
		hunt.held,
		hunt.count_all(BoarOutcome.Kind.DEAD),
		hunt.count_all(BoarOutcome.Kind.CAPTURED),
		hunt.count_all(BoarOutcome.Kind.ESCAPED),
		"Undead" if hunt.invasion.undead() else "Terminators left",
		hunt.invasion.left,
	]


func _show_quests() -> void:
	SideLists.attach($Hud, 226.0, func() -> Array: return ItemIcons.entries(hunt.loot_counts()), buffs)
	if quests == null:
		return
	var tracker := QuestTracker.new()
	tracker.entries = func() -> Array: return quests.active(materials, hunt, true)
	$Hud.add_child(tracker)
