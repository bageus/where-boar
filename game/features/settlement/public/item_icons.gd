extends RefCounted

## Inventory icons (owner atlases cut by tools/slice_icons.py). Baits use their catalog icon.

const ShopCatalog = preload("res://game/features/settlement/public/shop_catalog.gd")
const LootTips = preload("res://game/features/settlement/public/loot_tips.gd")

const DIR := "res://assets/icon/items/"
## item id (or animal id) -> file in DIR.
const FILES := {
	"item_spear": "spear", "item_spear_bone": "spear", "item_spear_wood": "spear", "item_spear_iron": "spear", "item_net": "net", "item_club": "club",
	"item_sling": "sling", "item_bow": "bow", "item_knife": "knife", "item_arrow": "arrow", "item_stone": "stone",
	"kiwi": "kiwi", "golden_kiwi": "kiwi", "crow": "crow", "golden_crow": "crow", "falcon": "falcon", "golden_falcon": "falcon",
	"item_saddle_runner_grey": "saddle", "item_saddle_aggressive_red": "saddle", "item_saddle_armored_black": "saddle",
	"rooster": "rooster", "turkey": "turkey", "tusk": "tusk",
	"item_metal_tusk": "metal_tusk", "item_metal_plate": "metal_plate", "item_component": "component",
	# forest finds (material ids, shop_catalog.gd MATERIAL_NAMES)
	"grass": "grass", "stick": "sticks", "feather": "feather", "berry": "berries", "poison_berry": "dark_berries",
	"daisy": "flower", "mushroom": "mushroom", "frog": "frog", "larva": "grub", "stone": "stone",
	# survival atlas (issue #62) and the feast sheet; the token medallion is the team pass for group hunts
	"item_water_bag": "water_bag", "item_water": "water", "item_stew": "stew", "item_roast": "roast",
	"item_feast": "feast", "item_team_pass": "token",
	# tavern helpers (#120, tools/make_tavern_icons.py); the pick buttons share them
	"item_warrior": "helper_warrior", "item_take_warrior": "helper_warrior", "item_healer": "helper_healer", "item_take_healer": "helper_healer",
	"item_trap_setter": "helper_builder", "item_take_trap_setter": "helper_builder", "item_porter": "helper_porter",
}


## The icon of item_id, or null when it has none (traps, water, food).
static func of(item_id: String) -> Texture2D:
	var path: String = ShopCatalog.ITEMS.get(item_id, {}).get("icon", "")
	if path == "" and FILES.has(item_id):
		path = DIR + FILES[item_id] + ".png"
	return load(path) if path != "" else null


## id -> count as the loot list rows [{"icon", "text"}]; ids without an icon show their name.
static func entries(counts: Dictionary) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for id: String in counts:
		if counts[id] > 0:
			var name_: String = ShopCatalog.MATERIAL_NAMES.get(id, id.trim_prefix("item_").replace("_", " ").capitalize())
			rows.append({"icon": of(id), "text": "%d" % counts[id] if of(id) else "%s %d" % [name_, counts[id]], "tip": LootTips.of(id, name_)})
	return rows


## "[img]" for a RichTextLabel, empty when item_id has no icon.
static func bbcode(item_id: String, size := 28) -> String:
	var icon := of(item_id)
	return "[img=%d]%s[/img]" % [size, icon.resource_path] if icon else ""
