extends Node3D

## First-person camp hub (section 07, settlement): the hunter walks between stations and uses them with E.

## Fact: the signpost's countdown ran out with the hunter in its circle (issue #24).
signal hunt_requested
## Fact: the player chose gathering at the signpost.
signal gather_requested
## Fact: something was bought; the game saves (section 18).
signal purchased
## Fact: E opened this station (tutorial mode shows its description).
signal station_used(station_id: String)
signal rebuild_requested  ## a disbanded clan took its tent (#95)

const BakedShadow = preload("res://game/core/baked_shadow/public/baked_shadow.gd")
const LevelLayout = preload("res://game/core/level_layout/public/level_layout.gd")
const BoarTypes = preload("res://game/features/boar/public/boar_types.gd")
const QuestTracker = preload("res://game/core/hud/public/quest_tracker.gd")
const SideLists = preload("res://game/core/hud/public/side_lists.gd")
const Buffs = preload("res://game/features/settlement/public/buffs.gd")
const ItemIcons = preload("res://game/features/settlement/public/item_icons.gd")
const Progress = preload("res://game/features/settlement/public/progress.gd")
const ShopCatalog = preload("res://game/features/settlement/public/shop_catalog.gd")
const ClanPanel = preload("res://game/presentation/camp/hud/clan_panel.gd")
const PenWander = preload("res://game/presentation/camp/props/pen_wander.gd")
const HearthFire = preload("res://game/presentation/camp/props/hearth_fire.gd")
const ClanTent = preload("res://game/presentation/camp/props/clan_tent.gd")
const ClanHill = preload("res://game/presentation/camp/props/clan_hill.gd")
const HutInterior = preload("res://game/presentation/camp/props/hut_interior.gd")
const TrophyShelf = preload("res://game/presentation/camp/props/trophy_shelf.gd")
const Roofed = preload("res://game/presentation/camp/props/roofed.gd")
const ShamanRitual = preload("res://game/presentation/camp/props/shaman_ritual.gd")
const PartPaint = preload("res://game/core/paint/public/part_paint.gd")
const BeautyPanel = preload("res://game/presentation/camp/hud/beauty_panel.gd")
const BoxPanel = preload("res://game/presentation/camp/hud/box_panel.gd")
const SignpostPanel = preload("res://game/presentation/camp/hud/signpost_panel.gd")
const HuntLobby = preload("res://game/features/settlement/public/hunt_lobby.gd")
## The circle around the signpost: who stands in it when the countdown ends goes on the hunt (issue #24).
const HUNT_CIRCLE := 4.0
const BUILDINGS := "res://assets/models/buildings/"
## A free hut shows any of the five looks; a bought one keeps its own (issue #22).
const HUT_VARIANTS: Array[PackedScene] = [
	preload(BUILDINGS + "Burdock_Hut_Variants/01_Coral_High_Peak.glb"),
	preload(BUILDINGS + "Burdock_Hut_Variants/02_Ochre_Wide_Entrance.glb"),
	preload(BUILDINGS + "Burdock_Hut_Variants/03_Russet_Long_Skirt.glb"),
	preload(BUILDINGS + "Burdock_Hut_Variants/04_Sand_Swept_Cap.glb"),
	preload(BUILDINGS + "Burdock_Hut_Variants/05_Prehistoric_Burdock_Tent.glb"),
]
const FORGE_BUILT = preload(BUILDINGS + "Primitive_Blacksmith_Shelter.glb")
## Clan building models for the planning palette (the real clan tent rises with a clan, issue #23).
const CLAN_MODELS := ["Clan tent/01_Prehistoric_Ochre_Clan_Tent", "Chunky_Boar_Log_Totem", "Tripod_Cauldron_and_Hearth"]
const PALETTE := ["Prehistoric_Communal_Longhouse", "Burdock_Hut_Variants/01_Coral_High_Peak",
	"Burdock_Hut_Variants/02_Ochre_Wide_Entrance", "Burdock_Hut_Variants/03_Russet_Long_Skirt",
	"Burdock_Hut_Variants/04_Sand_Swept_Cap", "Burdock_Hut_Variants/05_Prehistoric_Burdock_Tent", "Prehistoric_Stone_Well",
	"Prehistoric_Cauldron_and_Brazier_Set", "Prehistoric_Trail_Signpost", "Prehistoric_Bow_and_Spear_Stall",
	"Prehistoric_Hunting_Stall", "boar_pen", "Prehistoric_Six_Cage_Rack", "Prehistoric_Hide_Canopy_Tavern",
	"Bird_Bear_Boar_Totem", "Primitive_Stick_Chest", "Prehistoric_Quest_Board", "Prehistoric_Beauty_Hut", "Shaman_Hide_Hut",
	"Primitive_Workshop_Construction_Site", "Primitive_Blacksmith_Shelter"]
const LONGHOUSE_SCALE := 1.4
const CAGE_SCALE := 0.7
const CAGE_PUSH := 3.0  # metres the rack moves away from the common tent
const PEN_ANIMALS := {
	"rooster": preload("res://game/features/companions/public/wild_rooster.tscn"),
	"turkey": preload("res://game/features/companions/public/wild_turkey.tscn"),
}
## Cage floors, local to the six-cage rack (cages open towards +z): roosters on the lower shelf, turkeys on
## the upper one. Birds keep their hunt size there (owner, 2026-11-07: a tight fit is fine).
const CAGE_ROW_Y := {"rooster": 0.6, "turkey": 2.07}
const CAGE_X := [-1.08, 0.0, 1.08]
const CAGE_Z := 0.05
## Standing spots inside the pen fence (x, z, yaw), in the pen model's units; clear of shelter, trough and basin.
const PEN_SPOTS: Array[Vector3] = [Vector3(-4.5, 3.0, 0.5), Vector3(1.0, 4.5, 2.2), Vector3(5.0, 0.5, -1.0),
		Vector3(-1.0, -1.0, 2.3), Vector3(2.5, -5.0, -2.4)]
const BoarModel = preload("res://game/features/boar/public/boar_model.gd")
const BoarModelScene = preload("res://game/features/boar/public/boar_model.tscn")
const Helper = preload("res://assets/models/hunter/young_hunter.glb")
## The helper's seat on the tavern's front bench, local to the tavern model, facing the table;
## lowered by his knee height (0.3 m) so he sits on the bench top (0.43).
const HELPER_SEAT := Vector3(-0.1, 0.43 - 0.4, 2.25)
const HunterRig = preload("res://game/features/hunter/public/hunter_rig.gd")
## One of the owner's rigged hunters, picked at random each visit, on the back bench facing the helper
## (owner, 2026-11-23); knees 0.3 m high.
const TAVERN_GUESTS: Array[String] = ["res://assets/models/hunter/prehistoric_hunter.glb", "res://assets/models/hunter/plump_hunter.glb"]
const GUEST_SEAT := Vector3(-0.1, 0.43 - 0.4, 1.1)

const USE_RADIUS := 2.5  # from a point station
const USE_RADIUS_SOLID := 1.5  # from the edge of a solid one
const Sfx = preload("res://game/core/sfx/public/sfx.gd")
const SfxLoop = preload("res://game/core/sfx/public/sfx_loop.gd")
## The tavern hearth's flames, local to the tavern model.
const FORGE_FIRE_AT := Vector3(0.88, 0.55, -0.5)  # at the furnace mouth, not deep inside
const TAVERN_HEARTH := Vector3(1.4, 0.8, -0.9)
## Wind over the drop-off (east side and south-east corner), heard near the rim; follows the hunter along it.
const DROP_EAST := 37.0  # Dressing.HALF
const DROP_SOUTH_FROM := 2.0  # Dressing.SOUTH_SPLIT
## Penned boars grunt now and then, less than wild ones (owner, 2026-10-29).
const PEN_VOICE_SECONDS := Vector2(6.0, 16.0)

## Injected before the camp enters the tree.
var progress: Progress
## Injected: the planned layout (planning mode, issue #29) applied before the camp is dressed.
var layout: Dictionary = {}
## Injected: planning mode shows the camp with no hunter, shops or HUD.
var planning := false
var _roofed: Array[Rect2] = []  # roofed footprints (#100)

## Shop windows' extra line for stations whose own features come later.
## Object texts (#113), English as the rest of the UI; the Russian source is in issue #113.
const INFO := {
	"start_hunt": "Trail sign. Hunts start here: pick a hunt or a gathering. For a group hunt, stay in the circle round the sign until the countdown ends.",
	"quests": "Quest board. Take quests for hunting, catching animals and gathering resources. When a quest is done, come back to the board for the reward.",
	"chest": "Camp chest. Holds supplies and finds brought back from trips. Before you set out, choose what to take. Leave the rest in the chest.",
	"weapon_shop": "Weaponsmith. Buy weapons for tusks. Pick a weapon for the hunt and check you have enough arrows or stones.",
	"hunting_hut": "Hunter's shop. Sells traps, bait and the waterskin. Take a trap to prepare a spot for a catch, or bait to lure a boar.",
	"well": "Well. Fill your waterskin before you leave camp. Water restores stamina on a hunt. Waterskins are bought at the hunter's shop.",
	"campfire": "Campfire. Buy food for the trip here. Eat stew, roast or feast before you set out to raise your stats.",
	"tavern": "Tavern. Hire helpers here. Some work in camp, others can follow you on a hunt. After hiring, pick who to take along.",
	"pens": "Boar pen. Boars you caught alive end up here. Pick a saddled boar to ride.",
	"cages": "Bird cages. Captured birds are kept here. Pick a bird to help on a hunt, or sell it for tusks.",
	"shaman_hut": "Shaman's hut. The ritual starts on the hour; step into the blue circle to get a blessing. It temporarily raises your health on a hunt.",
	"beauty_hut": "Beauty shop. Buy paint to change the colour of your hut or your riding boar. To paint a boar, first select a saddled animal in the pen.",
	"totem": "Clan totem. See the clan's rating, achievements and level. With a clan tent you can found your own clan at the totem.",
	"clan_tent": "Clan tent. Trophies from clan hunts are shown here. The tent grows with the clan's rating. Clan stew gives a bonus on the next hunt.",
}

var _open_station: Node3D
var _clan_panel := ClanPanel.new()
var _beauty := BeautyPanel.new()
@onready var hunter: CharacterBody3D = $Hunter
@onready var _shop: PanelContainer = $Hud/ShopPanel
var _box := BoxPanel.new()
var _signpost := SignpostPanel.new()
var _countdown := Label.new()
## Seconds until the hunt starts, < 0 when no countdown runs; the chosen mode and invited names.
var _hunt_left := -1.0
var _hunt_mode := ""
var _hunt_invited := PackedStringArray()


func _ready() -> void:
	LevelLayout.apply(self, layout)
	_fit_common_tent()
	if planning:
		hunter.free()
		$Hud.hide()
		set_process(false)
		_add_clan_hill()
		_dress()
		return
	add_child(SunFx.new())
	var ambient := AmbientFx.new()
	ambient.campfire = $Stations/Campfire
	HearthFire.dress_campfire($Stations/Campfire, [$Stations/Campfire/Flame, $Stations/Tavern/Flame])
	add_child(ambient)
	add_child(DayNight.new())
	hunter.interacted.connect(_on_interacted)
	$Hud/Minimap.hunter = hunter
	# Same lists as on a hunt (#133 #139): active quests top-left, buffs under the progress block; loot in rows of 3 like on a hunt.
	var tracker := QuestTracker.new()
	tracker.entries = func() -> Array: return progress.quests.active(progress.materials, Hunt.new(), false)
	$Hud.add_child(tracker)
	SideLists.attach($Hud, 390.0, func() -> Array: return ItemIcons.entries(progress.materials), func() -> Array: return Buffs.of(progress, int(Time.get_unix_time_from_system())))
	hunter.equip(progress.hunt_items(), true)
	_shop.progress = progress
	_shop.purchased.connect(_on_purchased)
	_shop.closed.connect(_on_shop_closed)
	_clan_panel.progress = progress
	$Hud.add_child(_clan_panel)
	_clan_panel.purchased.connect(_on_purchased)
	_clan_panel.closed.connect(_on_shop_closed)
	_box.progress = progress
	$Hud.add_child(_box)
	_box.changed.connect(_on_purchased.bind("box"))
	_box.closed.connect(_on_shop_closed)
	_beauty.progress = progress
	$Hud.add_child(_beauty)
	_beauty.painted.connect(_on_painted)
	_beauty.closed.connect(_on_shop_closed)
	_beauty.sell_requested.connect(func() -> void:
		_beauty.hide()
		_shop.open("beauty_hut", "Beauty hut"))
	_add_ritual()
	_signpost.progress = progress
	$Hud.add_child(_signpost)
	_signpost.purchased.connect(_on_purchased)
	_signpost.closed.connect(_on_shop_closed)
	_signpost.launched.connect(_launch)
	_signpost.gather_chosen.connect(func() -> void:
		_on_shop_closed()
		gather_requested.emit())
	_hunt_circle()
	_dress_huts()
	_dress_forge()
	_add_clan_hill()
	if progress.clan:
		ClanTent.raise($Stations, progress.clan, _trophy_items())
	_show_progress()
	_fill_pen()
	_seat_helper()
	_ambience()
	_dress()
	# The camp ground and the forest floor behind the palisade.
	BakedShadow.bake(self, $Sun, [get_node_or_null("Scenery"), get_node_or_null("Dressing"), get_node_or_null("ClanHill"), $Stations, $Longhouse].filter(
			func(n: Node) -> bool: return n != null),
			Vector3(-10.0, 0.0, -20.0), 120.0, -0.3)  # the wall and drop-off rocks reach far below the camp


## Owner 2026-12-02: the common tent is bigger (the hunter's head touched its beam in the doorway; scale is an
## ASSUMPTION) and the cage rack 30 % smaller; the rack moves out so it no longer stands inside the bigger tent.
func _fit_common_tent() -> void:
	var cages: Node3D = $Stations/Cages
	var away: Vector3 = (cages.position - $Longhouse.position) * Vector3(1.0, 0.0, 1.0)
	$Longhouse.scale = Vector3.ONE * LONGHOUSE_SCALE
	cages.scale = Vector3.ONE * CAGE_SCALE
	cages.position += away.normalized() * CAGE_PUSH


func _add_clan_hill() -> void:
	var hill := ClanHill.new()
	hill.name = "ClanHill"
	hill.demo_tents = progress.clan == null
	add_child(hill)
	LevelLayout.apply_moved(self, layout, "ClanHill")


func _dress() -> void:
	var buildings: Array[Node3D] = [$Longhouse]
	if has_node("ClanHill"):
		buildings.append_array($ClanHill.tents)
	for station: Node3D in $Stations.get_children():
		if station.name not in ["StartHunt", "Campfire"]:
			buildings.append(station)
	var scenery := get_node_or_null("Scenery")  # a cleared level has neither
	if scenery and has_node("Dressing"):
		scenery.clear_rocks((buildings + [$Stations/StartHunt, $Stations/Campfire]).map($Dressing.world_footprint))
	if has_node("Dressing"):
		_roofed = Roofed.footprints(buildings, $Dressing, [$Longhouse])
		var keep_clear: Array[Rect2] = []
		if scenery:
			keep_clear.append_array(scenery.rim_rocks)
		if not planning:  # planning frees the hunter
			keep_clear.append(Rect2(hunter.global_position.x - 1.5, hunter.global_position.z - 1.5, 3.0, 3.0))  # no plant on the spawn
		$Dressing.dress($Stations/Campfire.global_position, $Stations/StartHunt.global_position, buildings, keep_clear)
		preload("res://game/presentation/camp/props/night_lights.gd").attach(self, $Dressing, buildings)


## Objects planning mode may move, turn, scale, copy and delete: the longhouse, stations, clan hill and tents, torches and fires.
func planning_targets() -> Array[Node]:
	var nodes: Array[Node] = [$Longhouse]
	nodes.append_array($Stations.get_children())
	if has_node("ClanHill"):
		nodes.append($ClanHill)
		nodes.append_array($ClanHill.tents)
	if has_node("NightLights"):
		nodes.append_array($NightLights.pickable())
	nodes.append_array(get_children().filter(func(n: Node) -> bool: return n.has_meta(LevelLayout.ADDED_META)))
	return nodes


func planning_parent() -> Node3D:
	return self


func planning_centre() -> Vector3:
	return $Stations/Campfire.global_position


## Building models (decoration only: a copied stall sells nothing), then the shared nature models.
func planning_palette() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for model: String in PALETTE + CLAN_MODELS:
		entries.append({"name": model.get_file().capitalize(), "res": BUILDINGS + model + ".glb", "solid": "", "tab": "buildings"})
	entries.append_array(LevelLayout.slot_palette())
	entries.append_array(LevelLayout.nature_palette())
	return entries


## What "Clear level" removes as a whole: the cliffs, palisade and forest, and the plants and props between the huts.
func planning_decor() -> Array[Node]:
	var nodes: Array[Node] = []
	for node_name in ["Scenery", "Dressing"]:
		if has_node(node_name):
			nodes.append(get_node(node_name))
	return nodes


## Tents and stations are used by the camp itself, so only added objects may go.
func planning_removable(node: Node) -> bool:
	return node.has_meta(LevelLayout.ADDED_META)


## Roosters and turkeys caught on hunts stand in the cages, the newest boars (up to five) in the pen.
func _fill_pen() -> void:
	var pens: Node3D = get_node_or_null("Stations/Pens")  # a saved plan may have removed the pen
	var cages: Node3D = get_node_or_null("Stations/Cages")
	for animal_id: String in (PEN_ANIMALS.keys() if cages else []):
		for i in mini(progress.helpers.get(animal_id, 0), CAGE_X.size()):
			var animal: CharacterBody3D = PEN_ANIMALS[animal_id].instantiate()
			animal.process_mode = Node.PROCESS_MODE_DISABLED
			cages.add_child(animal)
			animal.position = Vector3(CAGE_X[i], CAGE_ROW_Y[animal_id], CAGE_Z)
			animal.scale = Vector3.ONE / cages.scale.x  # the rack is scaled, the birds keep their size
			animal.rotation.y = PI  # faces out of the cage
			animal.get_node("Model").process_mode = Node.PROCESS_MODE_ALWAYS  # idles in the cage
	var penned: Array[Node3D] = []
	for i in mini(progress.pen.size(), PEN_SPOTS.size()) if pens else 0:
		var boar: Node3D = BoarModelScene.instantiate()
		pens.add_child(boar)
		penned.append(boar)
		boar.show_type(BoarTypes.find(progress.pen[i]))
		if progress.pen[i] == progress.mount:  # the painted riding boar (issues #18, #143)
			if progress.paint.has("mount"):
				BoarModel.tint(boar, Color(ShopCatalog.PAINTS[progress.paint["mount"]]["color"]))
			PartPaint.apply(boar, progress.spots.get("mount", {}))
		boar.position = Vector3(PEN_SPOTS[i].x, 0.0, PEN_SPOTS[i].y)
		boar.rotation.y = PEN_SPOTS[i].z
		boar.scale = Vector3.ONE / pens.scale.x  # the pen model is scaled down, the boars are not
		var wander := PenWander.new()
		wander.boar = boar
		boar.add_child(wander)
	if not penned.is_empty():
		get_tree().create_timer(randf_range(0.0, PEN_VOICE_SECONDS.y)).timeout.connect(_pen_voice.bind(penned))


## Fire crackle (close by only), jungle all round, wind at the drop-off (owner, 2026-10-29), camp music and insects.
func _ambience() -> void:
	$Stations/Campfire.add_child(SfxLoop.new())
	var hearth := SfxLoop.new()
	hearth.position = TAVERN_HEARTH
	hearth.volume_db = -4.0
	$Stations/Tavern.add_child(hearth)
	var jungle := SfxLoop.new()
	jungle.group = "jungle_sound"
	jungle.max_distance = 0.0
	jungle.volume_db = -10.0
	jungle.paused_boost_db = 8.0
	add_child(jungle)
	var cliff := SfxLoop.new()
	cliff.name = "CliffSound"
	cliff.group = "cliff_sound"
	cliff.single_take = true
	cliff.max_distance = 20.0
	add_child(cliff)
	preload("res://game/presentation/camp/props/camp_sounds.gd").add(self)


func _process(delta: float) -> void:
	var reach: Node3D = null if _window_open() else _station_in_reach()
	var name_line: String = "" if reach == null else (reach.title if reach.title != "" else reach.station_id.capitalize()).split("\n")[0]
	hunter.point_at(reach, name_line, reach != null and _is_my_hut(reach))
	if _hunt_left >= 0.0:
		_hunt_left -= delta
		_countdown.text = "%s hunt starts in %d s: stay in the circle" % [_hunt_mode.capitalize() if _hunt_mode in ["clan", "private", "public"] else "The", ceili(_hunt_left)]
		_countdown.add_theme_color_override("font_color", Color.WHITE)
		if hunter.global_position.distance_to($Stations/StartHunt.global_position) > HUNT_CIRCLE:
			# Leaving the circle cancels the countdown (issue #105); the red notice stays where the timer was.
			_hunt_left = -1.0
			_countdown.text = "Hunt preparation interrupted: stay in the circle"
			_countdown.add_theme_color_override("font_color", Color.RED)
			get_tree().create_timer(4.0).timeout.connect(func() -> void:
				if _hunt_left < 0.0 and _countdown.text.begins_with("Hunt preparation"):
					_countdown.text = "")
		elif _hunt_left <= 0.0:
			_start_hunt()
	var at := hunter.global_position
	hunter.get_node("ShadowBody").visible = not Roofed.inside(_roofed, at)
	var east := Vector3(DROP_EAST, 0.0, clampf(at.z, -DROP_EAST, DROP_EAST))
	var south := Vector3(clampf(at.x, DROP_SOUTH_FROM, DROP_EAST), 0.0, DROP_EAST)
	$CliffSound.position = east if at.distance_to(east) < at.distance_to(south) else south


func _pen_voice(boars: Array[Node3D]) -> void:
	Sfx.play(boars.pick_random(), "boar_voice", -6.0, 30.0)
	get_tree().create_timer(randf_range(PEN_VOICE_SECONDS.x, PEN_VOICE_SECONDS.y)).timeout.connect(_pen_voice.bind(boars))


## The helper for hire sits at the tavern's feast table (owner, 2026-10-29), his hammer put away, a
## hunter across the table.
func _seat_helper() -> void:
	var tavern: Node3D = $Stations/Tavern
	var helper := HunterRig.instance(Helper)
	tavern.add_child(helper)
	helper.set_meta("no_highlight", true)
	helper.position = HELPER_SEAT
	helper.scale /= tavern.scale.x  # the tavern model is scaled, the helper is not (HunterRig sets his own height)
	helper.position.y += 0.9 * (1.0 - helper.scale.x * tavern.scale.x) / tavern.scale.x  # smaller: keep the hips on the bench (ASSUMPTION)
	helper.rotation.y = PI  # faces the table
	helper.find_child("AnimationPlayer").play("sit")
	var guest := HunterRig.instance(load(TAVERN_GUESTS.pick_random()))
	tavern.add_child(guest)
	guest.set_meta("no_highlight", true)
	guest.position = GUEST_SEAT
	guest.scale /= tavern.scale.x
	guest.position.y += 0.9 * (1.0 - guest.scale.x * tavern.scale.x) / tavern.scale.x
	guest.find_child("AnimationPlayer").play("sit")


## Shows the tribe's tusks and the riding boar in the camp HUD.
func _show_progress() -> void:
	var lines := PackedStringArray([ItemIcons.bbcode("tusk") + "Tusks: %d" % progress.tusks])
	var ridden := progress.riding()
	if ridden != "":
		var mount := BoarTypes.find(ridden)
		lines.append(ItemIcons.bbcode("item_saddle_runner_grey") + "%s" % [mount.display_name if mount else ridden])
	if progress.hunts == 0:
		lines.append("First time? Walk to Start hunt (north) and press E.\nShops: Armory and Hunting hut (east), Pens (by the shops), Campfire, Tavern and Cages (south), Shaman and Beauty hut (towards the cliff), Forge and Clan hill (west), Well (water), Quests (by the gate).")
	$Hud/Progress.text = "[right]%s[/right]" % "\n".join(lines)
	# Quests done of all on the board, green once all are done (issue #25).
	progress.quests.renew_if_due(int(Time.get_unix_time_from_system()))
	var board: Label3D = $Stations/QuestBoard/Label
	var done := progress.quests.claimed_count()
	board.text = "Quests %d / %d" % [done, progress.quests.quests.size()]
	board.modulate = Color(0.45, 1.0, 0.4) if done == progress.quests.quests.size() else Color.WHITE


func _on_interacted() -> void:
	var station := _station_in_reach()
	if station and not _window_open():
		_use(station)


func _window_open() -> bool:
	return _shop.visible or _clan_panel.visible or _box.visible or _signpost.visible or _beauty.visible


func _station_in_reach() -> Node3D:
	var best: Node3D = null
	var best_score := INF
	for station: Node3D in $Stations.get_children():
		var distance: float = station.distance_to(hunter.global_position)
		if distance > (USE_RADIUS_SOLID if station.solid else USE_RADIUS):
			continue
		# Nearest wins; standing inside a walk-in tent must not beat the chest by its door.
		var score := distance + (USE_RADIUS if station.walk_in else 0.0)  # tent furniture and the chest beat the tent itself
		if score < best_score:
			best = station
			best_score = score
	return best


## Esc closes the open window (and gives the mouse back to the game) instead of opening the pause menu over it.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and _window_open():
		for panel: Control in [_shop, _clan_panel, _box, _signpost, _beauty]:
			if panel.visible:
				panel.close()
		get_viewport().set_input_as_handled()


func _use(station: Node3D) -> void:
	station_used.emit(station.station_id)
	# Every station opens a window: freeze the hunter and free the mouse while it is open.
	hunter.set_physics_process(false)
	hunter.get_node("Hud").visible = false  # stamina, water and health only confuse inside a window (#92)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.ui(self, "shop")
	_open_station = station
	if station.station_id == "start_hunt":
		_signpost.open()
		return
	if station.station_id in ClanTent.SUPPLIES:
		_use_supply(station)
		return
	if station.station_id in ["totem", "clan_tent"]:
		_clan_panel.open(false, station.station_id == "clan_tent")
		return
	if station.station_id == "chest":
		_box.open()
		return
	if station.station_id == "beauty_hut":
		_beauty.hunter_kind = hunter.get_node("ShadowBody").kind()
		_beauty.hut_scene = HUT_VARIANTS[progress.hut_variant]
		_beauty.open()
		return
	if station.station_id == "hut_bed":  # the lounger starts the clan tent upgrade (issue #75)
		_open_station = $Stations.get_node("Hut%d" % (progress.hut_slot + 1))
		_shop.info = "Your hut. Its clan tent upgrade lets you found a clan at the totem."
		_shop.open("hut", "Hut")
		return
	if station.station_id == "hut_leaf":
		var got := progress.take_leaf_bait(int(Time.get_unix_time_from_system()))
		_shop.info = "Took 1 %s from the leaf." % ShopCatalog.ITEMS[got]["name"] if got != "" else "The leaf has no bait yet; a new one grows in a day."
		if got != "":
			hunter.equip(progress.hunt_items(), true)
			purchased.emit()
		_shop.open("leaf", "Burdock leaf")
		return
	_shop.info = INFO.get(station.station_id, "")
	if station.station_id == "hut" and not _is_my_hut(station) and not (station.get_index() - $Stations/Hut1.get_index()) in ShopCatalog.HUT_OFFERS:
		_shop.info = "This hut is taken by another clansman."
		_shop.open("occupied", "Hut")
		return
	if station.station_id == "hut" and progress.owns("item_hut"):  # #101
		_shop.info = "Your hut. Its clan tent upgrade lets you found a clan at the totem." if _is_my_hut(station) else "You already have a hut. Only one hut per hunter."
	_shop.open(station.station_id, "Hut" if station.station_id == "hut" else station.title)


func _trophy_items() -> Array:
	return TrophyShelf.items(progress.trophies, progress.helpers)


## E at the clan tent's quiver, basket or weapon stand (issue #50): takes what is there and says so in the info window.
func _use_supply(station: Node3D) -> void:
	var now := int(Time.get_unix_time_from_system())
	var said := ""
	match station.station_id:
		"quiver", "basket":
			var got := progress.claim_ammo(station.station_id, now)
			said = "+%d %s" % [got, "arrows" if station.station_id == "quiver" else "stones"] if got > 0 else "Nothing to take"
		_:
			var weapon := progress.borrow_weapon(now)
			said = "Lent for this hunt: %s" % ("a bow" if weapon == "item_bow" else "a spear") if weapon != "" else "Nothing to lend"
	hunter.equip(progress.hunt_items(), true)
	_show_progress()
	ClanTent.refresh($Stations, progress.clan)
	_shop.info = said
	_shop.open(station.station_id, ClanTent.SUPPLIES[station.station_id])


func _on_purchased(item_id: String) -> void:
	if item_id == "item_hut":  # bought at a hut, or at the totem (the first hut then)
		var hut: Node3D = _open_station if _open_station.station_id == "hut" else $Stations/Hut1
		progress.hut_slot = hut.get_index() - $Stations/Hut1.get_index()
		progress.hut_variant = hut.get_meta("variant")
		_dress_huts()
	elif item_id == "item_clan_tent" and _shop.visible:  # upgraded in the hut: go on to founding (issue #27)
		_shop.hide()
		_clan_panel.open(true)
	elif item_id == "clan_disbanded":
		purchased.emit()  # saves
		rebuild_requested.emit()
		return
	elif item_id == "clan":
		ClanTent.raise($Stations, progress.clan, _trophy_items())
	elif item_id.begins_with("item_forge") and progress.forge_built():
		_dress_forge()
	hunter.equip(progress.hunt_items(), true)
	_show_progress()
	purchased.emit()


## Six huts (issue #22): free ones show any look and their price, a bought one keeps its own look.
func _dress_huts() -> void:
	for i in 6:
		var hut: Node3D = get_node("Stations/Hut%d" % (i + 1))
		var mine := progress.hut_slot == i and progress.owns("item_hut")
		if not hut.has_meta("variant") or mine:
			hut.set_meta("variant", progress.hut_variant if mine else randi() % HUT_VARIANTS.size())
			hut.set_model(HUT_VARIANTS[hut.get_meta("variant")])
		if mine and progress.paint.has("hut"):
			BoarModel.tint(hut.get_node("Model"), Color(ShopCatalog.PAINTS[progress.paint["hut"]]["color"]))
		if mine:
			PartPaint.apply(hut.get_node("Model"), progress.spots.get("hut", {}))
		var offered: bool = i in ShopCatalog.HUT_OFFERS and not progress.owns("item_hut")
		hut.title = "Your hut" if mine else ("Not for clan leaders" if progress.owns("item_clan_tent") else (
				"For sale\n%d tusks" % ShopCatalog.ITEMS["item_hut"]["price"] if offered else "Occupied"))
		var label: Label3D = hut.get_node("Label")
		label.text = hut.title
		label.modulate = Color(1.0, 0.85, 0.3) if offered else Color.WHITE  # the huts to buy glow
		HutInterior.build($Stations, hut, mine, _trophy_items())


func _is_my_hut(station: Node3D) -> bool:
	return progress.owns("item_hut") and station == get_node_or_null("Stations/Hut%d" % (progress.hut_slot + 1))


## A building site until the camp has given the forge's cost, then the forge (issue #11).
func _dress_forge() -> void:
	if progress.forge_built():
		$Stations/Forge.set_model(FORGE_BUILT)
		$Stations/Forge.title = "Forge (recipes coming later)"
		$Stations/Forge.get_node("Label").text = $Stations/Forge.title
		if not $Stations/Forge.has_node("HearthFire"):  # the furnace mouth, in the shelter model's units
			HearthFire.light($Stations/Forge, FORGE_FIRE_AT, 0.55, 0.3)


func _on_shop_closed() -> void:
	hunter.get_node("Hud").visible = true
	hunter.set_physics_process(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## A ring on the ground around the signpost and the countdown line at the top of the screen (issue #24).
func _hunt_circle() -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = HUNT_CIRCLE - 0.12
	torus.outer_radius = HUNT_CIRCLE
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.85, 0.3)
	torus.material = glow
	ring.mesh = torus
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.scale.y = 0.2  # flat on the ground
	add_child(ring)
	ring.global_position = $Stations/StartHunt.global_position + Vector3(0.0, 0.03, 0.0)
	_countdown.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_countdown.offset_top = 110.0  # below the weapon bar (issue #105)
	_countdown.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_countdown.add_theme_font_size_override("font_size", 26)
	$Hud.add_child(_countdown)


func _launch(mode: String, seconds: int, invited: PackedStringArray) -> void:
	_on_shop_closed()
	_hunt_mode = mode
	_hunt_invited = invited
	_hunt_left = seconds
	if seconds <= 0:  # tests start at once
		_start_hunt()


## Who stands in the circle goes; a crowd would split into several hunts, one player is one hunt for now.
func _start_hunt() -> void:
	_hunt_left = -1.0
	_countdown.text = ""
	# shortcut: one player, so the circle holds only you; co-op fills it from the network (GAME_SPEC 19).
	var me := {"name": "you", "clan": progress.clan.name if progress.clan else "", "pass": progress.owns(HuntLobby.PASS_ID)}
	var in_circle := [me] if hunter.global_position.distance_to($Stations/StartHunt.global_position) <= HUNT_CIRCLE else []
	var groups := HuntLobby.split(HuntLobby.entrants(_hunt_mode, me, in_circle, _hunt_invited))
	if groups.any(func(group: Array) -> bool: return me in group):
		hunt_requested.emit()
	else:
		hunter.show_gain("You left the circle: no hunt")


## The shaman's ritual circle and countdown (issue #20).
func _add_ritual() -> void:
	ShamanRitual.attach($Stations/Shaman, progress, hunter, func() -> void: purchased.emit())


## Beauty hut paint (issue #18): the bought hut is rebuilt in its new colour; pen boars repaint on the next visit.
func _on_painted() -> void:
	_dress_huts()
	_show_progress()
	purchased.emit()
