extends RefCounted

## Daily quests on the camp board (issue #25): every player gets a random pool (repeats between players are
## fine), renewed every 12 hours. A quest is accepted, then done when its condition holds, then claimed for
## tusks. Hunt quests count hunts finished after accepting; gathering quests are met by the materials carried.
## Plain data in and out (to_dict/from_dict) so the save adapter never sees this class.


const RENEW_SECONDS := 12 * 3600
const POOL_SIZE := 5
## kind -> text (with %d for the amount), amounts to pick from, reward in tusks for each amount.
## ASSUMPTION rewards (D013): a little more than selling the same finds (issue #25).
const KINDS := {
	"catch": {"text": "Catch %d boars alive", "amounts": [2, 4], "rewards": [20, 45]},
	"kill": {"text": "Kill %d boars", "amounts": [3, 6], "rewards": [15, 35]},
	"tusks": {"text": "Earn %d tusks in one hunt", "amounts": [60, 120], "rewards": [20, 40]},
	"bird": {"text": "Catch %d bird", "amounts": [1], "rewards": [15]},
	"kiwi": {"text": "Catch %d kiwi", "amounts": [1], "rewards": [80]},
	"leader_catch": {"text": "Catch the herd leader alive", "amounts": [1], "rewards": [60]},
	"leader_kill": {"text": "Kill the herd leader", "amounts": [1], "rewards": [50]},
	"calm": {"text": "Hunt without a boar escaping", "amounts": [1], "rewards": [40]},
	"melee": {"text": "Hunt with melee weapons only", "amounts": [1], "rewards": [40]},
	"net": {"text": "Hunt with the net only", "amounts": [1], "rewards": [40]},
	"bow": {"text": "Hunt with the bow only", "amounts": [1], "rewards": [45]},
	"stick": {"text": "Bring %d sticks for the fire", "amounts": [12], "rewards": [2]},
	"grass": {"text": "Bring %d grass for the boars", "amounts": [12], "rewards": [2]},
	"stone": {"text": "Bring %d stones for slings", "amounts": [12], "rewards": [2]},
	"feather": {"text": "Bring %d feathers for arrows", "amounts": [12], "rewards": [2]},
	"berry": {"text": "Bring %d berries for paint", "amounts": [10], "rewards": [2]},
	"daisy": {"text": "Bring %d daisies for paint", "amounts": [10], "rewards": [2]},
	"larva": {"text": "Bring %d larvae for the shaman", "amounts": [4], "rewards": [2]},
	"frog": {"text": "Bring %d frogs", "amounts": [6], "rewards": [2]},
	"poison_berry": {"text": "Bring %d poisonous berries", "amounts": [6], "rewards": [2]},
	"mushroom": {"text": "Bring %d mushrooms", "amounts": [10], "rewards": [2]},
	"bait": {"text": "Bring %d baits", "amounts": [5], "rewards": [2]},
}
const HUNT_KINDS := ["catch", "kill", "tusks", "bird", "leader_catch", "leader_kill", "calm", "melee", "net", "bow", "kiwi"]
## Hunt quests in the pool; they are drawn again after every hunt, the gathering ones every 12 hours (#25).
const HUNT_SLOTS := 3
## Boars a hunt must bring in (caught or killed) for the "calm" and "only this weapon" quests (ASSUMPTION).
const MIN_BOARS := 3

## Each: {"kind", "amount", "reward", "have" (hunt quests), "state": "open" | "accepted" | "claimed"}.
var quests: Array[Dictionary] = []
## Unix time when the pool is drawn again.
var renews_at := 0
## A kiwi has shown up for the player once (issue #83); only then may the kiwi quest be drawn.
var kiwi_seen := false


## Draws a new pool when the old one has run out (or there is none yet).
func renew_if_due(now: int, rng := RandomNumberGenerator.new()) -> void:
	if now < renews_at and not quests.is_empty():
		return
	quests.clear()
	_draw(false, POOL_SIZE - HUNT_SLOTS, rng)
	_draw(true, HUNT_SLOTS, rng)
	renews_at = now + RENEW_SECONDS


## After a hunt: new hunt quests replace the open and claimed ones (accepted ones stay until claimed).
func renew_hunt_quests(rng := RandomNumberGenerator.new()) -> void:
	quests = quests.filter(func(q: Dictionary) -> bool: return not q["kind"] in HUNT_KINDS or q["state"] == "accepted")
	var kept := quests.filter(func(q: Dictionary) -> bool: return q["kind"] in HUNT_KINDS).size()
	_draw(true, HUNT_SLOTS - kept, rng)


## Adds count open quests of kinds not on the board yet, hunt kinds or gathering kinds.
func _draw(hunt_kinds: bool, count: int, rng: RandomNumberGenerator) -> void:
	var kinds := KINDS.keys().filter(func(k: String) -> bool:
		return (k in HUNT_KINDS) == hunt_kinds and (k != "kiwi" or kiwi_seen) and not quests.any(func(q: Dictionary) -> bool: return q["kind"] == k))
	for i in mini(count, kinds.size()):
		var kind: String = kinds.pop_at(rng.randi() % kinds.size())
		var pick: int = rng.randi() % KINDS[kind]["amounts"].size()
		quests.append({"kind": kind, "amount": KINDS[kind]["amounts"][pick], "reward": KINDS[kind]["rewards"][pick],
			"have": 0, "state": "open"})


## The first kiwi of the player's life has appeared: a kiwi quest joins the board now, then it is drawn like the others.
func unlock_kiwi() -> void:
	if kiwi_seen:
		return
	kiwi_seen = true
	quests.append({"kind": "kiwi", "amount": 1, "reward": KINDS["kiwi"]["rewards"][0], "have": 0, "state": "open"})


func text(index: int) -> String:
	var line: String = KINDS[quests[index]["kind"]]["text"]
	return line % quests[index]["amount"] if "%d" in line else line


func accept(index: int) -> void:
	if quests[index]["state"] == "open":
		quests[index]["state"] = "accepted"


## How far an accepted quest has got: hunt progress, or the materials carried for a gathering quest.
func have(index: int, materials: Dictionary) -> int:
	var quest := quests[index]
	return quest["have"] if quest["kind"] in HUNT_KINDS else materials.get(quest["kind"], 0)


func can_claim(index: int, materials: Dictionary) -> bool:
	return quests[index]["state"] == "accepted" and have(index, materials) >= quests[index]["amount"]


## Marks the quest claimed and returns its reward (0 when it cannot be claimed); takes gathered materials.
func claim(index: int, materials: Dictionary) -> int:
	if not can_claim(index, materials):
		return 0
	var quest := quests[index]
	if not quest["kind"] in HUNT_KINDS:
		materials[quest["kind"]] -= quest["amount"]
	quest["state"] = "claimed"
	return quest["reward"]


func claimed_count() -> int:
	return quests.filter(func(q: Dictionary) -> bool: return q["state"] == "claimed").size()


## Counts a finished hunt towards the accepted hunt quests.
func add_hunt(hunt: RefCounted) -> void:
	for quest in quests:
		if quest["state"] == "accepted" and quest["kind"] in HUNT_KINDS:
			quest["have"] = progress_with(quest, hunt)


## A hunt quest's count if this hunt (finished or still running) were added to it.
func progress_with(quest: Dictionary, hunt: RefCounted) -> int:
	match quest["kind"]:
		"catch":
			return quest["have"] + hunt.count_all(BoarOutcome.Kind.CAPTURED)
		"kill":
			return quest["have"] + hunt.count_all(BoarOutcome.Kind.DEAD)
		"tusks":
			return maxi(quest["have"], hunt.tusks())
		"bird":
			var birds: int = quest["have"]
			for animal_id in hunt.helpers_caught:
				birds += hunt.helpers_caught[animal_id]
			return birds
		"kiwi":
			return quest["have"] + hunt.helpers_caught.get("kiwi", 0) + hunt.helpers_caught.get("golden_kiwi", 0)
		"leader_catch":
			return 1 if quest["have"] > 0 or hunt.invasion.leader_caught else 0
		"leader_kill":
			return 1 if quest["have"] > 0 or hunt.leader_killed else 0
		"calm", "melee", "net", "bow":
			if quest["have"] > 0:
				return 1
			var boars: int = hunt.count_all(BoarOutcome.Kind.DEAD) + hunt.count_all(BoarOutcome.Kind.CAPTURED)
			var fits: bool = hunt.returned and not hunt.gathering and boars >= MIN_BOARS
			if quest["kind"] == "calm":
				fits = fits and hunt.count_all(BoarOutcome.Kind.ESCAPED) == 0
			else:
				fits = fits and hunt.weapons_used.keys() == [quest["kind"]]
			return 1 if fits else 0
	return quest["have"]


## Accepted, unclaimed quests as {"text", "have", "amount", "hunt" (is a hunt quest)} for the in-hunt list;
## the running hunt's catches and pocket finds count too. Quests of the map's own kind come first.
func active(materials: Dictionary, hunt: RefCounted, hunting: bool) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for i in quests.size():
		var quest := quests[i]
		if quest["state"] != "accepted":
			continue
		var is_hunt: bool = quest["kind"] in HUNT_KINDS
		var got: int = progress_with(quest, hunt) if is_hunt else \
			materials.get(quest["kind"], 0) + hunt.gathered.get(quest["kind"], 0)
		list.append({"text": text(i), "have": mini(got, quest["amount"]), "amount": quest["amount"], "hunt": is_hunt})
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["hunt"] == hunting and b["hunt"] != hunting)
	return list


func to_dict() -> Dictionary:
	return {"quests": quests.duplicate(true), "renews_at": renews_at, "kiwi_seen": kiwi_seen}


## Unknown kinds and malformed entries are dropped instead of failing the load.
static func from_dict(data: Dictionary) -> RefCounted:
	var board := new()
	board.renews_at = int(data.get("renews_at", 0))
	board.kiwi_seen = bool(data.get("kiwi_seen", false))
	var saved: Variant = data.get("quests", [])
	if saved is Array:
		for quest: Variant in saved:
			if quest is Dictionary and KINDS.has(quest.get("kind")):
				board.quests.append({"kind": quest["kind"], "amount": maxi(1, int(quest.get("amount", 1))),
					"reward": maxi(0, int(quest.get("reward", 0))), "have": maxi(0, int(quest.get("have", 0))),
					"state": str(quest.get("state", "open"))})
	return board
