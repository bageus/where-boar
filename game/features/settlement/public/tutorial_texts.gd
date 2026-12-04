extends RefCounted

## Tutorial mode texts (issues #110, #144, #145): the walkthrough of each mode and one description per camp object.
## A shop that buys loot also gets the Sell resources sentence (ShopCatalog.SELL).

const ShopCatalog = preload("res://game/features/settlement/public/shop_catalog.gd")

const SELL_LINE := " Press 'Sell resources' in its window: the loot you gathered sells for tusks."

const WELCOME := "Welcome\nWelcome to the tribe! Your goal is to hunt boars and gather finds, then trade them for tusks in camp."
const BAG := "Everything you gather or catch, on a hunt or in the woods, stays in your bag until you sell it or hand it in for a quest."

const INTRO := {
	"camp": [
		"Your camp\nThis is your camp. Walk with W A S D, look with the mouse, jump with Space. Press E at an object to use it.",
		"Buildings\nEach building does something different. Stand next to one: its name shows and E opens it. Tutorial mode explains each one as you use it.",
		"Quests and hunts\nQuests are on the quest board. Sell finds at the shops for tusks, buy weapons and traps, then go to the hunt pointer to set out.",
	],
	"hunt": [
		"The hunt\nCatch the boars of your goal (top right) with weapons, nets and traps. Your health, stamina and weapons are shown on the HUD, the same as everywhere.",
		"Controls\nLeft mouse attacks, right mouse aims the spear, 1-6 pick a weapon, F holds the bait menu, T the trap menu, Q drinks water, R shouts.",
		"Your bag\n" + BAG + " The loot list is at the right, under the minimap.",
		"Done?\nWhen you are done, go back to the return point and press E.",
	],
	"gather": [
		"Gathering\nWalk the woods and press E at berries, mushrooms, sticks and other finds to put them in your pockets.",
		"Your bag\n" + BAG,
		"Loot list\nThe loot list at the right shows what you hold. Press E at the return point to go back to camp.",
	],
}

## The main zone of a building's window, shown after the Sell resources step.
const ZONES := {
	"beauty_hut": "The paint zone\nThis is the main zone: pick a colour on the left, then click a part of the model to repaint your hunter, riding boar, hut or weapons. Without a riding boar or a hut their tabs stay greyed out and cannot be pressed.",
}

const STATIONS := {
	"start_hunt": "Hunt pointer. Trips start here: pick a hunt or gathering. For a group hunt stay inside the pointer's circle until the timer runs out.",
	"quests": "Quest board. Take hunting, catching and gathering quests. When one is done, come back to the board for the reward.",
	"chest": "Camp chest. It keeps the supplies and finds you bring from trips. Before leaving, choose what to take along and leave the rest in the chest.",
	"weapon_shop": "Armory. Buy weapons and ammunition for tusks. Pick your hunting weapon and check you have enough arrows or stones.",
	"hunting_hut": "Hunter's shop. It sells traps, bait and the water bag. Take a trap to prepare a catching spot, or bait to draw a boar.",
	"well": "Well. Fill the water bag before you leave camp. Water restores stamina on the hunt. The bag is bought at the hunter's shop.",
	"campfire": "Campfire. Take food for the trip: stew, roast or a feast, and eat it before the hunt.",
	"tavern": "Tavern. Hire helpers: some work in camp, others can follow you on a trip. After hiring, choose who comes with you.",
	"pens": "Animal pens. Boars you caught alive end up here. A fitting boar can be saddled and chosen as your mount.",
	"cages": "Bird cages. Caught birds are kept here. Choose a bird to help you on the hunt, or sell it for tusks.",
	"shaman_hut": "Shaman's hut. A ritual happens here: when it starts, step into the blue circle for a blessing that raises your health on the hunt.",
	"beauty_hut": "Beauty hut. Buy paint to recolour your hunter, your hut or your mount. To paint a boar, first pick the saddled animal in the pens.",
	"hut": "Huts. Your own hut is your place in camp: personal trophies from hunts appear on its shelves automatically. A hut for sale can be bought with tusks; it stores trophies, grows a free meal once a day and can be upgraded to a clan tent.",
	"hut_bed": "Your hut. Its upgrade to a clan tent lets you found a clan at the totem.",
	"totem": "Clan totem. See the ranking, achievements and clan level. With a clan tent you can found your clan here.",
	"clan_tent": "Clan tent. Trophies of clan hunts are shown here. Its level grows with the clan rating. Clan stew gives a bonus on the next hunt.",
	"forge": "Forge. It is built with tusks: contribute to move the building on. Once built, craft advanced gear from components and metal plates to hunt stronger enemies.",
}


## The walkthrough steps of mode "camp", "hunt" or "gather"; the first ever entry to camp starts with a welcome.
static func intro(mode: String, first_time := false) -> Array:
	var steps: Array = INTRO[mode].duplicate()
	if first_time and mode == "camp":
		steps.push_front(WELCOME)
	return steps


## The description of a camp object, "" for one with none.
static func station(id: String) -> String:
	var text: String = STATIONS.get(id, "")
	return text + SELL_LINE if text != "" and ShopCatalog.SELL.has(id) else text


## A walkthrough for an object: its description, then (for a shop that buys loot) the Sell resources button, then the main zone.
static func station_steps(id: String) -> Array:
	var text: String = STATIONS.get(id, "")
	if text == "":
		return []
	var cut := text.find(". ")
	var out: Array = [text.substr(0, cut) + "\n" + text.substr(cut + 2)]
	if ShopCatalog.SELL.has(id):
		out.append("Sell resources\n" + SELL_LINE.strip_edges().replace("Press 'Sell resources' in its window: the", "The button at the top of the window: press it and the"))
	if ZONES.has(id):
		out.append(ZONES[id])
	return out


## What the hunt and gathering show for an event: "bait", "shout", "pit", "downed" or "find".
static func event(topic: String) -> String:
	return {
		"bait": "Bait draws boars to its spot. Set a trap beside it and wait out of sight.",
		"shout": "A shout scares boars away from you. It needs a pause before the next one.",
		"pit": "A pit catches the boar that falls in. Come back and pick it up.",
		"downed": "At zero health you are carried back to camp with what you caught.",
		"find": BAG + " Sell finds at the camp shops for tusks.",
	}.get(topic, "")
