extends RefCounted

## The clan tent (issue #23): stands apart once a clan is founded; the hunter walks in to the stew cauldron
## and the clan totem (one E window for both), a second chest stands by the door. It grows and its sign
## takes the tier colour as the clan's rating climbs.

const StationScene = preload("res://game/presentation/camp/props/station.tscn")
const Station = preload("res://game/presentation/camp/props/station.gd")
const BUILDINGS := "res://assets/models/buildings/"
## One tent per clan level: New and Common use the first model, then Uncommon to Legendary (issue #51).
const TIER_TENTS: Array[PackedScene] = [
	preload(BUILDINGS + "Clan tent/01_Prehistoric_Ochre_Clan_Tent.glb"),
	preload(BUILDINGS + "Clan tent/01_Prehistoric_Ochre_Clan_Tent.glb"),
	preload(BUILDINGS + "Clan tent/02_ochre_teal_clan_tent.glb"),
	preload(BUILDINGS + "Clan tent/03_cobalt_clan_pavilion.glb"),
	preload(BUILDINGS + "Clan tent/04_burgundy_two_tier_pavilion.glb"),
	preload(BUILDINGS + "Clan tent/05_golden_boarcrest.glb"),
]
const CAULDRON = preload(BUILDINGS + "Tripod_Cauldron_and_Hearth.glb")
const HearthFire = preload("res://game/presentation/camp/props/hearth_fire.gd")
const TOTEM = preload(BUILDINGS + "Chunky_Boar_Log_Totem.glb")
const CHEST = preload(BUILDINGS + "Primitive_Stick_Chest.glb")
const FURNITURE := "res://assets/models/furniture/"
const QUIVER = preload(FURNITURE + "large_quiver.glb")
const BASKET = preload(FURNITURE + "stone_basket.glb")
const STAND = preload(FURNITURE + "weapon_display.glb")
const ClanEmblem = preload("res://game/presentation/camp/props/clan_emblem.gd")
const TrophyShelf = preload("res://game/presentation/camp/props/trophy_shelf.gd")
## Shelf models by height (tiers = boards): the tent mixes tall and low ones.
const SHELVES: Array = [[preload(FURNITURE + "shelf_4.glb"), 4], [preload(FURNITURE + "shelf_3.glb"), 3], [preload(FURNITURE + "shelf_2.glb"), 2]]
## Stations of the furniture you use with E (issue #50) and what each shows above itself.
const SUPPLIES := {"quiver": "Quiver", "basket": "Stone basket", "weapons": "Weapon stands"}
## Trophies a shelf holds (ASSUMPTION): a shelf more stands when they no longer fit.
const SHELF_TROPHIES := 6
## Slot 0 of the clan hill (clan_hill.gd, ClanHill.slot(0)): the founded clan's tent; the door faces the trodden square.
const SPOT := Vector3(-16.88, 0.7, 28.30)
const YAW := 2.9709
## Furniture is this share of the free floor's half width (the models are about 2 m tall), then fitted so pieces do not touch.
## Furniture world size (m) is the same in every tent: the smallest tent's share, so all tiers match (#118).
const FURNITURE_WORLD := 0.456
## Inside each tent, in its model's units, by clan level (the first two levels share a model): `floor` the walking
## height (the pavilions have a raised deck), `rx`/`rz` the free half sizes of the floor, `cz` its centre, `hearth` the
## hearth's scale (the epic deck has a round opening in the middle, the hearth stands in it), `chest` the spot beside
## the entrance outside (right of it, seen from outside, +x; epic and legendary stand on the left, -x, past the left torch).
const INTERIORS: Array[Dictionary] = [
	{"floor": 0.03, "rx": 1.5, "rz": 1.55, "cz": 0.0, "hearth": 0.4, "chest": Vector2(2.1, 3.0)},
	{"floor": 0.03, "rx": 1.5, "rz": 1.55, "cz": 0.0, "hearth": 0.4, "chest": Vector2(2.1, 3.0)},
	{"floor": 0.05, "rx": 1.45, "rz": 1.9, "cz": -0.15, "hearth": 0.4, "chest": Vector2(1.8, 4.1)},
	{"floor": 0.05, "rx": 2.3, "rz": 2.3, "cz": -0.1, "hearth": 0.45, "chest": Vector2(2.5, 4.2)},
	{"floor": 0.61, "rx": 2.9, "rz": 2.9, "cz": 0.0, "hearth": 0.5, "chest": Vector2(-5.2, 4.3)},
	{"floor": 0.40, "rx": 3.1, "rz": 3.1, "cz": 0.0, "hearth": 0.5, "chest": Vector2(-5.0, 3.3)},
]
## Where the hearth's centre is in the cauldron model's units.
const HEARTH_CENTRE := Vector3(0.0, 0.0, -0.28)
const INNER := 0.85  # furniture stands at this share of the free floor
const DOOR_ANGLE := 50.0  # quiver and basket flank the entrance at this angle from the door (+z), degrees
## Angle ranges (from the door, degrees) for the other furniture: right and left of the totem at the back.
const SIDE_ARCS := [Vector2(85.0, 140.0), Vector2(220.0, 275.0)]
## Sign colours by clan level: New, Common, Uncommon, Rare, Epic, Legendary.
const TIER_COLORS: Array[Color] = [Color.WHITE, Color(0.85, 0.85, 0.85), Color(0.45, 1.0, 0.4), Color(0.4, 0.65, 1.0),
	Color(0.75, 0.45, 1.0), Color(1.0, 0.65, 0.2)]


## Height of the name label above each tent model, in model units (a bit over the roof and flags).
const LABEL_Y: Array[float] = [5.0, 5.0, 4.7, 5.5, 6.7, 7.4]


## Tent scale by clan level (issue #80): door opening of each model times this is about 2.7 m, so the tallest
## hunter (2.54 m) walks in without his head in the cloth. Measured door heights at scale 1: 1.7, 1.5, 1.7, 1.9, 2.1 m.
const TIER_SCALES: Array[float] = [1.6, 1.6, 1.8, 1.6, 1.45, 1.72]


static func tent_scale(level: int) -> float:
	return TIER_SCALES[level]


## Furniture spots inside the tent of this level, in the tent model's units: a dictionary of `scale` (of every piece)
## and `spots`, one Vector3(x, z, yaw) for the quiver, the basket and then `extra` more pieces (stands, shelves).
## Quiver left and basket right of the entrance, the rest right and left of the totem at the back, all facing the
## middle and spaced so the pieces do not touch.
static func plan(level: int, extra: int) -> Dictionary:
	var room: Dictionary = INTERIORS[level]
	var rx: float = room["rx"] * INNER
	var rz: float = room["rz"] * INNER
	var angles: Array[float] = [-DOOR_ANGLE, DOOR_ANGLE]
	var right := ceili(extra / 2.0)
	for side in 2:
		var count := right if side == 0 else extra - right
		var arc: Vector2 = SIDE_ARCS[side]
		for j in count:
			angles.append(lerpf(arc.x, arc.y, (j + 0.5) / count))
	var spots: Array[Vector3] = []
	var gap := INF  # the closest two pieces, as the crow flies
	var points: Array[Vector2] = []
	for a in angles:
		var at := Vector2(sin(deg_to_rad(a)) * rx, cos(deg_to_rad(a)) * rz + room["cz"])
		for other in points:
			gap = minf(gap, at.distance_to(other))
		points.append(at)
		spots.append(Vector3(at.x, at.y, atan2(-at.x, -(at.y - room["cz"]))))
	var world := minf(FURNITURE_WORLD, gap * tent_scale(level) / 2.4)
	return {"scale": world / tent_scale(level), "spots": spots}


## Hearth (in the deck's opening on the epic tent) and totem, standing on the floor of the tent.
static func _core(tent: Node3D, level: int) -> void:
	var room: Dictionary = INTERIORS[level]
	var hearth_scale: float = room["hearth"]
	var decor: Node3D = CAULDRON.instantiate()
	Station.paint_vertex_colors(decor)
	decor.scale = Vector3.ONE * hearth_scale
	decor.position = Vector3(0.0, room["floor"], room["cz"]) - HEARTH_CENTRE * hearth_scale
	if level == 4:
		decor.position.y = 0.0  # on the ground at the bottom of the deck's opening
	tent.add_child(decor)
	HearthFire.light(decor, Vector3(0.0, 0.12, HEARTH_CENTRE.z), 1.1, 0.55)
	var totem: Node3D = TOTEM.instantiate()
	Station.paint_vertex_colors(totem)
	totem.scale = Vector3.ONE * 0.7
	totem.position = Vector3(0.0, room["floor"], room["cz"] - room["rz"] * 0.95)
	tent.add_child(totem)


## Adds the tent and its chest to stations (once); the tent is the "clan_tent" station.
static func raise(stations: Node3D, clan: RefCounted, trophies: Array = []) -> void:
	var tent: Node3D = stations.get_node_or_null("ClanTent")
	if not tent:
		var level: int = clan.level()
		tent = StationScene.instantiate()
		tent.name = "ClanTent"
		tent.station_id = "clan_tent"
		tent.model = TIER_TENTS[level]  # shortcut: a tier change shows on the next camp build, not mid-visit
		tent.solid = true
		tent.walk_in = true
		tent.position = SPOT
		tent.set_meta("level", level)
		tent.rotation.y = YAW
		stations.add_child(tent)
		_core(tent, level)
		var chest: Node3D = StationScene.instantiate()
		chest.name = "ClanChest"
		chest.station_id = "chest"
		chest.title = "Clan chest"
		chest.model = CHEST
		chest.solid = true
		chest.scale = Vector3.ONE * 0.6
		stations.add_child(chest)
		tent.scale = Vector3.ONE * tent_scale(level)
		chest.position = SPOT + Basis(Vector3.UP, YAW) * (_chest_at(level) * tent_scale(level))
		chest.rotation.y = tent.rotation.y
		_furnish(stations, tent, clan, trophies)
	tent.scale = Vector3.ONE * tent_scale(clan.level())
	tent.title = "%s\n%s tent" % [clan.name, clan.tier_name()]
	var label: Label3D = tent.get_node("Label")
	label.text = "%s\nYour clan" % clan.name  # #117
	label.modulate = TIER_COLORS[clan.level()]
	label.font_size = 140  # the clan name must read from afar
	label.outline_size = 28
	label.position.y = LABEL_Y[clan.level()]
	ClanEmblem.apply(tent, clan.level(), clan)


static func _chest_at(level: int) -> Vector3:
	var at: Vector2 = INTERIORS[level]["chest"]
	return Vector3(at.x, 0.0, at.y)


## A tent of the hill that nobody owns: the same furniture as a real one, as plain scenery (one stand, one shelf).
static func furnish_demo(tent: Node3D, level: int) -> void:
	_core(tent, level)
	var layout := plan(level, 2)
	var pieces: Array = [QUIVER, BASKET, STAND, SHELVES[1][0]]
	for i in pieces.size():
		var spot: Vector3 = layout["spots"][i]
		var decor: Node3D = pieces[i].instantiate()
		Station.paint_vertex_colors(decor)
		decor.position = Vector3(spot.x, INTERIORS[level]["floor"], spot.y)
		decor.rotation.y = spot.z
		decor.scale = Vector3.ONE * layout["scale"]
		tent.add_child(decor)
	var chest: Node3D = CHEST.instantiate()
	Station.paint_vertex_colors(chest)
	chest.position = _chest_at(level)
	chest.scale = Vector3.ONE * 0.6 / tent_scale(level)
	tent.add_child(chest)


## Quiver, stone basket, the weapon stands and the trophy shelves (issue #50), spaced round the tent wall.
## Stations to use sit at the furniture's world spot; shelves are scenery that fill with the trophies won.
static func _furnish(stations: Node3D, tent: Node3D, clan: RefCounted, trophies: Array) -> void:
	var level: int = clan.level()
	var floor_y: float = INTERIORS[level]["floor"]
	var stands: int = clan.weapon_stands()
	var shelves: Dictionary = clan.shelves()
	var shelf_count: int = clampi(ceili(trophies.size() / float(SHELF_TROPHIES)), shelves["start"], shelves["start"] + shelves["reserved"])
	var parts: Array = [["quiver", QUIVER], ["basket", BASKET]]
	for i in stands:
		parts.append(["weapons" if i == 0 else "", STAND])
	for i in shelf_count:
		parts.append(["", SHELVES[i % SHELVES.size()]])
	var layout := plan(level, parts.size() - 2)
	var scale: float = layout["scale"]
	var unplaced := trophies.duplicate()
	tent.scale = Vector3.ONE * tent_scale(level)
	for i in parts.size():
		var spot: Vector3 = layout["spots"][i]
		var at := Vector3(spot.x, floor_y, spot.y)
		var yaw := spot.z
		var id: String = parts[i][0]
		if id == "":
			var shelf: bool = parts[i][1] is Array
			var decor: Node3D = (parts[i][1][0] if shelf else parts[i][1]).instantiate()
			Station.paint_vertex_colors(decor)
			if shelf:
				unplaced = TrophyShelf.stock(decor, parts[i][1][1], unplaced)
			decor.position = at
			decor.rotation.y = yaw
			decor.scale = Vector3.ONE * scale
			tent.add_child(decor)
			continue
		var station: Node3D = StationScene.instantiate()
		station.name = "Clan" + id.capitalize()
		station.station_id = id
		station.model = parts[i][1]
		station.position = tent.position + tent.basis * at
		station.rotation.y = tent.rotation.y + yaw
		station.scale = tent.scale * scale
		stations.add_child(station)
		var label: Label3D = station.get_node("Label")
		label.scale = Vector3.ONE / station.scale.x
		label.position = Vector3(0.0, 2.8, 0.0)  # above the furniture's top (about 2.2) in its own units
	if not unplaced.is_empty():  # no shelf room left: the rest hangs high on the back wall
		var room: Dictionary = INTERIORS[level]
		var rx: float = room["rx"] * 0.93
		var rz: float = room["rz"] * 0.93
		var back: float = room["cz"] - rz
		TrophyShelf.hang(tent, unplaced, Vector2(-rx * 0.6, back), Vector2(rx * 0.6, back), floor_y + 2.4, 0.0, 0.45)
	var timer := Timer.new()  # supplies fill while the camp is open
	timer.wait_time = 5.0
	timer.autostart = true
	timer.timeout.connect(func() -> void: refresh(stations, clan))
	tent.add_child(timer)
	refresh(stations, clan)


## Shows what each supply holds now above its furniture.
static func refresh(stations: Node3D, clan: RefCounted) -> void:
	var now := int(Time.get_unix_time_from_system())
	for id: String in SUPPLIES:
		var station: Node3D = stations.get_node_or_null("Clan" + id.capitalize())
		if station:
			var cap: int = clan.WEAPON_STAND_CAP * clan.weapon_stands() if id == "weapons" else clan.CAP[clan.furniture_level() - 1]
			station.get_node("Label").text = "%s\n%d / %d" % [SUPPLIES[id], clan.supply(id, now), cap]
