extends RefCounted

## The clan tent (issue #23): stands apart once a clan is founded; the hunter walks in to the stew cauldron
## and the clan totem (one E window for both), a second chest stands by the door. It grows and its sign
## takes the tier colour as the clan's rating climbs.

const Station = preload("res://game/presentation/camp/props/station.tscn")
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
const TrophyShelf = preload("res://game/presentation/camp/props/trophy_shelf.gd")
## Shelf models by height (tiers = boards): the tent mixes tall and low ones.
const SHELVES: Array = [[preload(FURNITURE + "shelf_4.glb"), 4], [preload(FURNITURE + "shelf_3.glb"), 3], [preload(FURNITURE + "shelf_2.glb"), 2]]
## Stations of the furniture you use with E (issue #50) and what each shows above itself.
const SUPPLIES := {"quiver": "Quiver", "basket": "Stone basket", "weapons": "Weapon stands"}
## Trophies a shelf holds (ASSUMPTION): a shelf more stands when they no longer fit.
const SHELF_TROPHIES := 6
## Furniture ring: angles round the tent from the door (+z) in degrees; the back (totem) and the door are left free.
const RING_FROM := 40.0
const RING_TO := 320.0
const RING_SKIP_BACK := 14.0
## Furniture is this share of the tent's half width (the models are about 2 m tall), standing at RING_RADIUS of the tent.
const FURNITURE_SCALE := 0.13
const RING_RADIUS := 0.72
## Free ground between the campfire, the hunting hut and the tavern; the door faces the campfire.
## Slot 0 of the clan hill (clan_hill.gd, ClanHill.slot(0)); the door faces the trodden square, the chest stands to the right of the door.
const SPOT := Vector3(-16.88, 0.7, 28.30)
const YAW := 2.9709
const CHEST_SPOT := Vector3(-18.32, 0.7, 21.96)
## Inside, in the tent model's units: the cauldron in the middle, the totem at the back.
const CAULDRON_AT := Vector3(-0.3, 0.0, 0.0)
const TOTEM_AT := Vector3(-0.3, 0.0, -1.7)
## Sign colours by clan level: New, Common, Uncommon, Rare, Epic, Legendary.
const TIER_COLORS: Array[Color] = [Color.WHITE, Color(0.85, 0.85, 0.85), Color(0.45, 1.0, 0.4), Color(0.4, 0.65, 1.0),
	Color(0.75, 0.45, 1.0), Color(1.0, 0.65, 0.2)]


## Tent scale by clan level (issue #80): door opening of each model times this is about 2.7 m, so the tallest
## hunter (2.54 m) walks in without his head in the cloth. Measured door heights at scale 1: 1.7, 1.5, 1.7, 1.9, 2.1 m.
const TIER_SCALES: Array[float] = [1.6, 1.6, 1.8, 1.6, 1.45, 1.3]


static func tent_scale(level: int) -> float:
	return TIER_SCALES[level]


## Adds the tent and its chest to stations (once); the tent is the "clan_tent" station.
static func raise(stations: Node3D, clan: RefCounted, trophies: Array = []) -> void:
	var tent: Node3D = stations.get_node_or_null("ClanTent")
	if not tent:
		tent = Station.instantiate()
		tent.name = "ClanTent"
		tent.station_id = "clan_tent"
		tent.model = TIER_TENTS[clan.level()]  # shortcut: a tier change shows on the next camp build, not mid-visit
		tent.solid = true
		tent.walk_in = true
		tent.position = SPOT
		tent.rotation.y = YAW
		stations.add_child(tent)
		for part: Array in [[CAULDRON, CAULDRON_AT, 0.55], [TOTEM, TOTEM_AT, 0.7]]:
			var decor: Node3D = part[0].instantiate()
			decor.position = part[1]
			decor.scale = Vector3.ONE * part[2]
			tent.add_child(decor)
			if part[0] == CAULDRON:
				HearthFire.light(decor, Vector3(0.0, 0.12, -0.28), 1.1, 0.55)
		var chest: Node3D = Station.instantiate()
		chest.name = "ClanChest"
		chest.station_id = "chest"
		chest.title = "Clan chest"
		chest.model = CHEST
		chest.solid = true
		chest.position = CHEST_SPOT
		chest.rotation.y = YAW
		chest.scale = Vector3.ONE * 0.6
		stations.add_child(chest)
		tent.scale = Vector3.ONE * tent_scale(clan.level())
		_furnish(stations, tent, clan, trophies)
	tent.scale = Vector3.ONE * tent_scale(clan.level())
	tent.title = "%s\n%s tent" % [clan.name, clan.tier_name()]
	tent.get_node("Label").text = tent.title
	tent.get_node("Label").modulate = TIER_COLORS[clan.level()]


## Slot angles (radians from the door, round the back) for the furniture, in order.
static func _ring(count: int) -> Array[float]:
	var angles: Array[float] = []
	var valid: Array[float] = []
	for i in 400:
		var a := lerpf(RING_FROM, RING_TO, i / 399.0)
		if absf(a - 180.0) > RING_SKIP_BACK:
			valid.append(a)
	for i in count:
		angles.append(deg_to_rad(valid[roundi(i * (valid.size() - 1) / float(maxi(count - 1, 1)))]))
	return angles


## Quiver, stone basket, the weapon stands and the trophy shelves (issue #50), spread round the tent wall.
## Stations to use sit at the furniture's world spot; shelves are scenery that fill with the trophies won.
static func _furnish(stations: Node3D, tent: Node3D, clan: RefCounted, trophies: Array) -> void:
	var box := AABB()
	for mesh: MeshInstance3D in tent.get_node("Model").find_children("*", "MeshInstance3D", true, false):
		var local := mesh.transform * mesh.get_aabb()
		box = local if box.size == Vector3.ZERO else box.merge(local)
	var size := Vector2(box.size.x, box.size.z) * 0.5 * RING_RADIUS
	var scale := FURNITURE_SCALE * box.size.x * 0.5
	var stands: int = clan.weapon_stands()
	var shelves: Dictionary = clan.shelves()
	var shelf_count: int = clampi(ceili(trophies.size() / float(SHELF_TROPHIES)), shelves["start"], shelves["start"] + shelves["reserved"])
	var parts: Array = [["quiver", QUIVER], ["basket", BASKET]]
	for i in stands:
		parts.append(["weapons" if i == 0 else "", STAND])
	for i in shelf_count:
		parts.append(["", SHELVES[i % SHELVES.size()]])
	var angles := _ring(parts.size())
	var unplaced := trophies.duplicate()
	tent.scale = Vector3.ONE * tent_scale(clan.level())
	for i in parts.size():
		var at := Vector3(sin(angles[i]) * size.x, 0.0, cos(angles[i]) * size.y)  # angle 0: the door side, +z
		var yaw := atan2(-at.x, -at.z)  # faces the middle
		var id: String = parts[i][0]
		if id == "":
			var shelf: bool = parts[i][1] is Array
			var decor: Node3D = (parts[i][1][0] if shelf else parts[i][1]).instantiate()
			if shelf:
				unplaced = TrophyShelf.stock(decor, parts[i][1][1], unplaced)
			decor.position = at
			decor.rotation.y = yaw
			decor.scale = Vector3.ONE * scale
			tent.add_child(decor)
			continue
		var station: Node3D = Station.instantiate()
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
