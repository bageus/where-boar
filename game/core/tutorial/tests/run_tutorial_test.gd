extends SceneTree

## Tutorial mode (#110 #144 #145): walkthrough steps, hints, the off switch, and a text for every camp station.

const TutorialGuide = preload("res://game/core/tutorial/public/tutorial_guide.gd")
const TutorialTexts = preload("res://game/features/settlement/public/tutorial_texts.gd")
const ShopCatalog = preload("res://game/features/settlement/public/shop_catalog.gd")
const ItemIcons = preload("res://game/features/settlement/public/item_icons.gd")


func _init() -> void:
	process_frame.connect(_run, CONNECT_ONE_SHOT)


func _run() -> void:
	var failures := 0
	var guide := TutorialGuide.new()
	root.add_child(guide)
	guide.steps(["one", "two"])
	failures += _check(guide._body.text == "one" and guide._dim.visible, "walkthrough shows its first step")
	failures += _check(guide._dim.visible and guide._title.text == "Tutorial", "a step shows on the dimmed card")
	guide.hint("a", "hint a")
	failures += _check(guide._body.text == "one" and not guide._panel.visible, "a plain hint waits behind a card")
	guide._skip_all()
	failures += _check(not guide._dim.visible, "skip closes the walkthrough")
	guide.hint("a", "hint a")
	failures += _check(guide._text.text == "hint a" and guide._panel.visible, "a hint shows in the side box")
	guide.hint("w", ["Title\nbody", "two"])
	failures += _check(guide._title.text == "Title" and guide._body.text == "body", "a list is a walkthrough with titles")
	failures += _check(TutorialTexts.station_steps("beauty_hut").size() == 3, "beauty hut: intro, sell, zone")
	guide.set_enabled(false)
	guide.hint("b", "hint b")
	failures += _check(not guide._panel.visible and not guide._dim.visible, "nothing shows while tutorial mode is off")
	for id in ["start_hunt", "quests", "chest", "weapon_shop", "hunting_hut", "well", "campfire", "tavern", "pens", "cages", "shaman_hut", "beauty_hut", "hut", "totem", "clan_tent", "forge"]:
		failures += _check(TutorialTexts.station(id) != "", "station text for " + id)
	for id: String in ShopCatalog.SELL:
		if TutorialTexts.STATIONS.has(id):
			failures += _check("Sell resources" in TutorialTexts.station(id), "selling shop %s explains selling" % id)
	failures += _check(TutorialTexts.intro("camp", true).size() == TutorialTexts.intro("camp").size() + 1, "first visit adds a welcome")
	failures += _check(not ItemIcons.entries({"grass": 2})[0]["tip"].is_empty(), "loot rows carry a description")
	print("tutorial tests: %d failure(s)" % failures)
	quit(1 if failures else 0)


func _check(ok: bool, name: String) -> int:
	if not ok:
		push_error("FAIL: " + name)
	return 0 if ok else 1
