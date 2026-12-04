extends RefCounted

## The hunter's clan (issues #27, #23), founded at the totem once the hut and its clan tent are bought.
## Single player until co-op (GAME_SPEC 19), so the chief is the only member and the join rules are kept
## for later; the rating counts the clan's deeds since it was founded. Plain data in and out (to_dict/from_dict).

const ShopCatalog = preload("res://game/features/settlement/public/shop_catalog.gd")

## Emblems a chief can pick (issue #96): white shapes in assets/icon/items/, tinted by the chosen colours.
const ICONS: Array[String] = ["emblem_1", "emblem_2", "emblem_3", "emblem_4", "emblem_5", "emblem_6", "emblem_7", "emblem_8", "emblem_9", "emblem_10"]
## Join rules a chief can set (issue #27): rule id -> label; 0 means no such rule.
const RULES := {"fee": "Entry fee, tusks", "hunts": "Hunts done", "kills": "Boars killed", "captures": "Boars caught",
	"terminators": "Terminators killed"}
## Rating each deed brings (issue #23 asks for the maths; ASSUMPTION, D013). A hunt counts when a boar was
## killed or caught on it.
const POINTS := {"hunts": 100, "kills": 20, "captures": 50, "terminators": 200}
## Clan levels by rating, shown by the clan tent (issue #23).
const TIERS: Array[int] = [0, 10000, 100000, 1000000, 10000000, 100000000]
const TIER_NAMES: Array[String] = ["New", "Common", "Uncommon", "Rare", "Epic", "Legendary"]
## Places in a clan (ASSUMPTION): shown next to the members list.
const SLOTS := 10
## Deed id -> how many it takes, for the clan page's achievements (ASSUMPTION).
const ACHIEVEMENTS := [["hunts", 1, "First hunt"], ["hunts", 10, "10 hunts"], ["hunts", 100, "100 hunts"],
	["captures", 1, "First boar caught"], ["captures", 100, "100 boars caught"], ["kills", 100, "100 boars killed"],
	["terminators", 1, "First terminator"], ["terminators", 100, "100 terminators"]]

var name := ""
var icon: String = ICONS[0]
## Emblem colour and its background, html strings.
var icon_color := "ffffff"
var bg_color := "3b2a1a"
var motto := ""
## rule id -> amount a new member needs.
var rules: Dictionary = {}
## Deeds since founding: rule ids hunts, kills, captures, terminators -> count.
var deeds := {"hunts": 0, "kills": 0, "captures": 0, "terminators": 0}
## Unix time the clan stew's buff wears off (issue #23).
var stew_until := 0
## Tent supplies (issue #50): id -> {"n": stock when last touched, "t": unix time of that}.
var supplies: Dictionary = {}

## The free clan stew in the tent (issue #23): 2 h plus 1 h a level; each level adds to the buff (ASSUMPTION).
const STEW_HOURS := 2


## Shares added to stamina, damage and speed while the stew lasts.
func stew_bonus() -> Dictionary:
	var at := level()
	return {"stamina": 0.15 + 0.05 * at, "damage": 0.10 + 0.02 * at, "speed": 0.05 + 0.01 * at}


func stew_active(now: int) -> bool:
	return now < stew_until


## Eats the stew; false while the last bowl still works.
func eat_stew(now: int) -> bool:
	if stew_active(now):
		return false
	stew_until = now + (STEW_HOURS + level()) * 3600
	return true


## Counts a finished hunt's deeds.
func add_hunt(hunt: RefCounted) -> void:
	if not hunt.clan:  # only clan hunts are rated (#116)
		return
	var kills: int = hunt.count_all(BoarOutcome.Kind.DEAD)
	var captures: int = hunt.count_all(BoarOutcome.Kind.CAPTURED)
	deeds["hunts"] += 1 if kills + captures > 0 else 0
	deeds["kills"] += kills
	deeds["captures"] += captures
	deeds["terminators"] += hunt.invasion.killed


func rating() -> int:
	var sum := 0
	for deed in POINTS:
		sum += deeds[deed] * POINTS[deed]
	return sum


## 0 (New) .. 5 (Legendary).
func level() -> int:
	var at := 0
	for i in TIERS.size():
		if rating() >= TIERS[i]:
			at = i
	return at


func tier_name() -> String:
	return TIER_NAMES[level()]


## Tent furniture by clan level 1..5 (the rating's first tier, 10000, is level 1; issue #50): the quiver and the
## stone basket hold CAP and make one piece every MINUTES; stands and shelves are counted below.
const CAP := [12, 24, 36, 48, 96]
const MINUTES := [10, 9, 8, 7, 6]
const WEAPON_STAND_CAP := 4
const WEAPON_MINUTES := 60


func furniture_level() -> int:
	return clampi(level(), 1, 5)


## Weapon stands in the tent, one more a level.
func weapon_stands() -> int:
	return furniture_level()


## Trophy shelves standing from the start (level + 1) and as many more places reserved for when they fill.
func shelves() -> Dictionary:
	return {"start": furniture_level() + 1, "reserved": furniture_level() + 1}


## What a supply holds now: it refills while untouched, up to its cap.
func supply(id: String, now: int) -> int:
	var cap: int = WEAPON_STAND_CAP * weapon_stands() if id == "weapons" else CAP[furniture_level() - 1]
	var minutes: int = WEAPON_MINUTES if id == "weapons" else MINUTES[furniture_level() - 1]
	var saved: Dictionary = supplies.get(id, {"n": cap, "t": now})  # a new supply starts full
	return mini(cap, saved["n"] + maxi(0, now - saved["t"]) / (minutes * 60))


## Takes up to want pieces from a supply; returns how many. The refill clock restarts only from what is left.
func take(id: String, want: int, now: int) -> int:
	var got := mini(want, supply(id, now))
	if got > 0:
		supplies[id] = {"n": supply(id, now) - got, "t": now}
	return got


## Names of the achievements reached.
func achievements() -> Array[String]:
	var earned: Array[String] = []
	for entry: Array in ACHIEVEMENTS:
		if deeds[entry[0]] >= entry[1]:
			earned.append(entry[2])
	return earned


func to_dict() -> Dictionary:
	return {"name": name, "icon": icon, "icon_color": icon_color, "bg_color": bg_color, "motto": motto, "rules": rules.duplicate(), "deeds": deeds.duplicate(),
		"stew_until": stew_until, "supplies": supplies.duplicate(true)}


## Malformed fields fall back to defaults; an empty name means no clan (null).
static func from_dict(data: Dictionary) -> RefCounted:
	if str(data.get("name", "")).strip_edges() == "":
		return null
	var clan := new()
	clan.name = str(data["name"])
	clan.icon = str(data.get("icon", "")) if str(data.get("icon", "")) in ICONS else ICONS[0]
	clan.icon_color = str(data.get("icon_color", clan.icon_color)) if str(data.get("icon_color", "")).is_valid_html_color() else clan.icon_color
	clan.bg_color = str(data.get("bg_color", clan.bg_color)) if str(data.get("bg_color", "")).is_valid_html_color() else clan.bg_color
	clan.motto = str(data.get("motto", ""))
	clan.rules = _counts(data.get("rules", {}), RULES)
	var saved := _counts(data.get("deeds", {}), POINTS)
	for deed in clan.deeds:
		clan.deeds[deed] = saved.get(deed, 0)
	clan.stew_until = maxi(0, int(data.get("stew_until", 0)))
	var saved_supplies: Variant = data.get("supplies")
	if saved_supplies is Dictionary:
		for id in ["quiver", "basket", "weapons"]:
			var entry: Variant = saved_supplies.get(id)
			if entry is Dictionary:
				clan.supplies[id] = {"n": maxi(0, int(entry.get("n", 0))), "t": maxi(0, int(entry.get("t", 0)))}
	return clan


static func _counts(saved: Variant, known: Dictionary) -> Dictionary:
	var counts := {}
	if saved is Dictionary:
		for key in saved:
			if known.has(str(key)):
				counts[str(key)] = maxi(0, int(saved[key]))
	return counts
