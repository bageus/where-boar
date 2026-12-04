extends PanelContainer

## Camp shop window: lists a shop's catalog items and buys them with tusks (M013). Shops that buy forest
## finds have a Sell resources button in the same place (issues #18, #21, #28); the quest board lists its
## quests here too (issue #25).

const Progress = preload("res://game/features/settlement/public/progress.gd")
const ShopCatalog = preload("res://game/features/settlement/public/shop_catalog.gd")
const ItemIcons = preload("res://game/features/settlement/public/item_icons.gd")
const Sfx = preload("res://game/core/sfx/public/sfx.gd")

## Fact: an item was bought (or resources sold, a quest claimed); the camp passes it on so the game saves.
signal purchased(item_id: String)
signal closed

## Bait icons are 128 px wide; a third of that (owner, 2026-10-30).
const ICON_WIDTH := 43

var progress: Progress
## Extra line under the tusks: the forge's build, a hut's state.
var info := ""
var _shop_id := ""
var _selling := false
## Shown tab of a shop whose items have tabs: the forge's recipes (issue #11), the hunting hut's baits and
## traps (issue #13).
var _tab: String = ShopCatalog.FORGE_TABS[0]


func _ready() -> void:
	%Close.pressed.connect(close)
	%Sell.pressed.connect(func() -> void:
		_selling = not _selling
		_refresh())
	hide()


func open(shop_id: String, title: String) -> void:
	_shop_id = shop_id
	_selling = false
	_tab = ShopCatalog.FORGE_TABS[0] if shop_id == "forge" else ""
	%Title.text = title
	_refresh()
	show()


func close() -> void:
	hide()
	closed.emit()


func _process(_delta: float) -> void:
	if visible and _shop_id == "quests":
		%Info.text = "New quests in %s" % _clock(progress.quests.renews_at - int(Time.get_unix_time_from_system()))


func _refresh() -> void:
	for child in %Items.get_children():
		child.queue_free()
	%Tusks.text = "Tusks: %d" % progress.tusks
	if _shop_id == "forge":
		_forge_header()
	if _shop_id == "tavern":
		var team := progress.team()
		info = "In your team: %s" % (", ".join(team) if not team.is_empty() else "nobody yet")
	%Info.text = info
	%Info.visible = info != "" or _shop_id == "quests"
	%Sell.visible = ShopCatalog.SELL.has(_shop_id)
	%Sell.text = "Back to the shop" if _selling else "Sell resources"
	if _selling:
		_sell_rows()
	elif _shop_id == "quests":
		_quest_rows()
	else:
		_item_rows()


## The building site shows its bar and givers (one player for now, so just you); the built forge its recipe
## tabs and the metal in stock (issue #11).
func _forge_header() -> void:
	if not progress.forge_built():
		info = "Built: %d / %d tusks\nGivers:\n  You — %d tusks" % [progress.forge, ShopCatalog.FORGE_COST, progress.forge]
		var bar := ProgressBar.new()
		bar.max_value = ShopCatalog.FORGE_COST
		bar.value = progress.forge
		%Items.add_child(bar)
		return
	var stock := HBoxContainer.new()
	stock.alignment = BoxContainer.ALIGNMENT_CENTER
	stock.add_theme_constant_override("separation", 18)
	for part_id in ShopCatalog.PART_NAMES:
		var icon := TextureRect.new()
		icon.texture = ItemIcons.of(part_id)
		icon.custom_minimum_size = Vector2.ONE * 32.0
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.tooltip_text = ShopCatalog.PART_NAMES[part_id]
		stock.add_child(icon)
		var count := Label.new()
		count.text = str(progress.items.get(part_id, 0))
		stock.add_child(count)
	%Items.add_child(stock)
	var tabs := HBoxContainer.new()
	for tab in ShopCatalog.FORGE_TABS:
		var button := Button.new()
		button.text = tab
		button.toggle_mode = true
		button.button_pressed = tab == _tab
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void:
			_tab = tab
			_refresh())
		tabs.add_child(button)
	%Items.add_child(tabs)


func _item_rows() -> void:
	var ids := ShopCatalog.for_shop(_shop_id)
	if _shop_id != "forge":  # the forge draws its own tabs in its header
		_tab_buttons(ids)
	for item_id in ids:
		var item: Dictionary = ShopCatalog.ITEMS[item_id]
		var is_hidden: bool = (item.get("tab", "") != _tab if progress.forge_built() else not item.has("donate")) \
				if _shop_id == "forge" else item.get("tab", _tab) != _tab
		if is_hidden:
			continue
		var button := Button.new()
		var owned: bool = progress.sold_out(item_id)
		var have: int = progress.helpers.get(item["bird"], 0) if item.has("bird") else progress.items.get(item_id, 0)
		var count: String = "" if (item["unique"] and item_id != "item_water_bag") or item.has("donate") else "  (have %d)" % have
		if (item.has("requires_item") or item.has("pick")) and not progress.unlocked(item_id):
			continue  # the clan tent upgrade shows once the hut is bought, a crewman's pick once he is hired
		var locked := "" if progress.unlocked(item_id) else ("  (saddle it first)" if item.has("mount") else "  (catch one first)")
		if item_id == "item_water" and not progress.owns("item_water_bag"):
			locked = "  (needs the Water bag: sips show 0 without it)"
		var taken := "taken" if item.has("companion") or item.has("pick") else ("riding" if item.has("mount") else ("owned" if item["unique"] and item_id != "item_water_bag" else "max"))
		var price_text: String = taken if owned else ("free" if ShopCatalog.price(item_id) == 0 else "%d tusks" % ShopCatalog.price(item_id))
		var short := "" if owned or progress.tusks >= ShopCatalog.price(item_id) else "  (not enough tusks)"
		if short == "" and not owned and not progress.has_parts(item_id):
			short = "  (not enough metal)"
		var parts := ShopCatalog.parts(item_id)
		for part_id in parts:
			price_text += ", %d %s" % [parts[part_id], ShopCatalog.PART_NAMES[part_id]]
		if item.has("donate"):
			price_text = "%d tusks" % item["donate"]
		var icon: Texture2D = ItemIcons.of(item_id) if item.has("icon") or _shop_id == "tavern" else null
		if icon:
			button.icon = icon
			button.add_theme_constant_override("icon_max_width", ICON_WIDTH)
		if item.has("icon"):
			var pull := "" if not item.has("pull") else ", pulls from %d m, lasts %d s" % [item["pull"], item["lasts"]]  # what the dearer baits do better (#142)
			button.text = "%s%s%s" % [price_text, count, pull]
		else:
			button.text = "%s — %s%s%s%s" % [item["name"], price_text, count, locked, short]
		button.disabled = owned or short != "" or (locked != "" and item_id != "item_water") or (item.has("donate") and progress.forge_built())
		button.pressed.connect(_buy.bind(item_id))
		%Items.add_child(button)


## A row of tab buttons when the shop's items have tabs; the first tab shows at first.
func _tab_buttons(ids: Array[String]) -> void:
	var tabs: Array[String] = []
	for item_id in ids:
		var tab: String = ShopCatalog.ITEMS[item_id].get("tab", "")
		if tab != "" and tab not in tabs:
			tabs.append(tab)
	if tabs.is_empty():
		return
	if _tab not in tabs:
		_tab = tabs[0]
	var row := HBoxContainer.new()
	for tab in tabs:
		var button := Button.new()
		button.text = tab
		button.toggle_mode = true
		button.button_pressed = tab == _tab
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void:
			_tab = tab
			_refresh())
		row.add_child(button)
	%Items.add_child(row)


## Materials the shop buys: a slider in whole tusks' worth and a sell button showing the pay, three to a row.
## Birds go last on one row and show their icon instead of a name (issue #93).
func _sell_rows() -> void:
	var total := 0
	var prices: Dictionary = ShopCatalog.SELL[_shop_id]
	var plain: Array = prices.keys().filter(func(id: String) -> bool: return id not in ShopCatalog.BIRD_IDS)
	var birds: Array = prices.keys().filter(func(id: String) -> bool: return id in ShopCatalog.BIRD_IDS)
	var row: HBoxContainer
	for i in plain.size():
		if i % 3 == 0:
			row = _sell_row()
		total += _sell_cell(row, plain[i])
	row = _sell_row()
	for material_id: String in birds:
		total += _sell_cell(row, material_id)
	var all := Button.new()
	all.text = "Sell all — %d tusks" % total
	all.disabled = total == 0
	var everything := {}
	for material_id: String in prices:
		everything[material_id] = progress.stock(material_id).get(material_id, 0)
	all.pressed.connect(_sell.bind(everything))
	%Items.add_child(all)


func _sell_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	%Items.add_child(row)
	return row


## One material's cell in row; returns what selling all of it pays.
func _sell_cell(row: HBoxContainer, material_id: String) -> int:
	var rate := ShopCatalog.sell_rate(_shop_id, material_id)
	var units := rate.x
	var have: int = progress.stock(material_id).get(material_id, 0)
	var cell := VBoxContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := HBoxContainer.new()
	var icon: Texture2D = ItemIcons.of(material_id) if material_id in ShopCatalog.BIRD_IDS else null
	var label := Label.new()
	var detail := "%d  (%d for %d tusk%s)" % [have, units, rate.y, "" if rate.y == 1 else "s"]
	label.text = detail if icon else "%s: %s" % [ShopCatalog.sell_name(material_id), detail]
	if icon:
		var picture := TextureRect.new()
		picture.texture = icon
		picture.custom_minimum_size = Vector2(32, 32)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		head.add_child(picture)
	head.add_child(label)
	var slider := HSlider.new()
	slider.step = units
	slider.max_value = have / units * units
	slider.value = slider.max_value
	var button := Button.new()
	var show_pay := func(value: float) -> void:
		button.text = "Sell %d — %d tusks" % [int(value), int(value) / units * rate.y]
		button.disabled = value < units
	show_pay.call(slider.value)
	slider.value_changed.connect(show_pay)
	button.pressed.connect(func() -> void: _sell({material_id: int(slider.value)}))
	cell.add_child(head)
	cell.add_child(slider)
	cell.add_child(button)
	row.add_child(cell)
	return have / units * rate.y


func _quest_rows() -> void:
	var board := progress.quests
	board.renew_if_due(int(Time.get_unix_time_from_system()))
	for i in board.quests.size():
		var quest: Dictionary = board.quests[i]
		var button := Button.new()
		var line := "%s (%d tusks)" % [board.text(i), quest["reward"]]
		match quest["state"]:
			"open":
				button.text = "%s — accept" % line
				button.pressed.connect(func() -> void:
					board.accept(i)
					purchased.emit("quest")
					_refresh())
			"accepted":
				var claimable := board.can_claim(i, progress.materials)
				button.text = "%s — %s" % [line, "claim" if claimable else "%d / %d" % [mini(board.have(i, progress.materials), quest["amount"]), quest["amount"]]]
				button.disabled = not claimable
				button.pressed.connect(func() -> void:
					if progress.claim_quest(i):
						Sfx.ui(self, "goal_complete")
						Sfx.ui(self, "tusk")
						purchased.emit("quest")
					_refresh())
			_:
				button.text = "%s — done" % line
				button.disabled = true
		%Items.add_child(button)


## Caught birds stay in the cages as helpers, so selling them asks first (issue #21).
func _sell(counts: Dictionary) -> void:
	for id: String in counts:
		if id in ShopCatalog.BIRD_IDS and counts[id] > 0:
			var ask := ConfirmationDialog.new()
			ask.dialog_text = "Sell your caught birds? You will lose these helpers."
			ask.confirmed.connect(_do_sell.bind(counts))
			ask.canceled.connect(ask.queue_free)
			ask.confirmed.connect(ask.queue_free)
			add_child(ask)
			ask.popup_centered()
			return
	_do_sell(counts)


func _do_sell(counts: Dictionary) -> void:
	var earned := 0
	for material_id: String in counts:
		var rate := ShopCatalog.sell_rate(_shop_id, material_id)
		earned += progress.sell(material_id, counts[material_id], rate.x, rate.y)
	if earned > 0:
		Sfx.ui(self, "tusk")
		purchased.emit("sell")
	_refresh()


func _buy(item_id: String) -> void:
	if progress.buy(item_id):
		Sfx.ui(self, "buying")
		if _shop_id == "campfire":  # food is eaten on the spot (owner, 2026-12-01)
			Sfx.ui(self, "eating")
		purchased.emit(item_id)
	_refresh()
	if progress.chest_notice != "":
		%Info.text = progress.chest_notice
		%Info.show()
		progress.chest_notice = ""


static func _clock(seconds: int) -> String:
	seconds = maxi(seconds, 0)
	return "%d:%02d:%02d" % [seconds / 3600, seconds / 60 % 60, seconds % 60]
