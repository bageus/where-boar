extends CanvasLayer

## The hunter's HUD (section 16): health and stamina bars, weapon hotbar; active bait on the left and trap on
## the right (hold the key for a ring menu), water under stamina, trap build bar and "+N" pickups (owner, 2026-10-28).

const Loadout = preload("res://game/features/hunter/domain/loadout.gd")
const BuildSite = preload("res://game/features/hunter/presentation/traps/build_site.gd")
const ItemIcons = preload("res://game/features/settlement/public/item_icons.gd")
const Sfx = preload("res://game/core/sfx/public/sfx.gd")

const SPEAR_NAMES := {"flint": "Flint spear", "bone": "Bone spear", "wood": "Wooden spear", "iron": "Thrower spear"}
const WEAPON_NAMES := ["Spear", "Net", "Club", "Sling", "Bow", "Knife"]
const WEAPON_IDS := ["item_spear", "item_net", "item_club", "item_sling", "item_bow", "item_knife"]
const ICON_SIZE := 36.0

var _slots: Array[HBoxContainer] = []
var _gain_fade: Tween
var _prompt_pulse: Tween
## "bait" or "trap": which ring is open, for its pick sound.
var _menu_key := ""


func _ready() -> void:
	for i in WEAPON_NAMES.size():
		var slot := HBoxContainer.new()
		slot.add_child(_icon_rect(ItemIcons.of(WEAPON_IDS[i])))
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 17)
		slot.add_child(label)
		_slots.append(slot)
	# Weapons and the knife first, the net (a trap, not a weapon) a little apart at the end.
	for i in [0, 2, 3, 4, 5]:
		$Hotbar.add_child(_slots[i])
	var gap := Control.new()
	gap.custom_minimum_size.x = 40
	$Hotbar.add_child(gap)
	$Hotbar.add_child(_slots[1])
	# Bait on the left, trap on the right: an icon beside the text (traps have none yet).
	for label: Label in [$Bait, $Trap]:
		var margin := StyleBoxEmpty.new()
		margin.set("content_margin_" + ("left" if label == $Bait else "right"), ICON_SIZE + 6)
		label.add_theme_stylebox_override("normal", margin)
		var icon := _icon_rect(null)
		var right := label == $Trap
		icon.anchor_left = 1.0 if right else 0.0
		icon.anchor_right = icon.anchor_left
		icon.offset_left = -ICON_SIZE if right else 0.0
		icon.offset_right = 0.0 if right else ICON_SIZE
		icon.offset_top = -4.0
		icon.offset_bottom = ICON_SIZE - 4.0
		icon.name = "Icon"
		label.add_child(icon)


## The "E" keycap above the stamina bar pulses while something in reach can be used.
func show_interact(on: bool, label := "") -> void:
	var prompt: Control = $InteractPrompt
	$InteractName.text = label
	$InteractName.visible = on and label != ""
	if _prompt_pulse:
		_prompt_pulse.kill()
	prompt.visible = on
	if on:
		_prompt_pulse = create_tween().set_loops()
		_prompt_pulse.tween_property(prompt, "scale", Vector2.ONE * 1.18, 0.45).set_trans(Tween.TRANS_SINE)
		_prompt_pulse.tween_property(prompt, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)


func show_health(value: int, top: int) -> void:
	$Health.max_value = top
	# Meals raise the maximum: the bar grows with it (300 px per 100 health) so the buff is visible.
	var half := 1.5 * top
	$Health.offset_left = -half
	$Health.offset_right = half
	$Health.value = value


## Throw power bar under the crosshair, shown only while aiming (playtest 2026-10-27).
func show_throw_power(aiming: bool, power: float) -> void:
	$ThrowPower.visible = aiming
	$ThrowPower.value = power * 100.0


func show_stamina(value: float, max_value: float) -> void:
	# Meals raise the maximum above 100 (e.g. 120%); the label shows the real value.
	$Stamina.max_value = max_value
	$Stamina.offset_left = -1.5 * max_value  # grows with the buff like the health bar (300 px per 100)
	$Stamina.offset_right = 1.5 * max_value
	$Stamina.value = value
	$Stamina/Value.text = "Stamina %d%%" % roundi(value)


func show_loadout(loadout: Loadout, weapon: Loadout.Weapon) -> void:
	# Ammo shows what is carried now / the carry cap (owner, 2026-10-27).
	var extras := [
		" %d/%d" % [loadout.spears, loadout.max_spears],
		" %d/%d" % [loadout.nets, loadout.net_cap],
		"",
		" (spark)" if loadout.stun_sling else " %d/%d" % [loadout.stones, loadout.stone_cap],
		" %d/%d" % [loadout.arrows, loadout.arrow_cap],
		"",
	]
	for i in WEAPON_NAMES.size():
		var slot := _slots[i]
		var label: Label = slot.get_child(1)
		slot.visible = loadout.in_hotbar(i)
		label.text = "[%d] %s%s" % [i + 1, SPEAR_NAMES.get(loadout.spear_kind, "Spear") if i == 0 else ("Stun sling" if i == 3 and loadout.stun_sling else WEAPON_NAMES[i]), extras[i]]
		slot.modulate = Color.YELLOW if weapon == i else Color.WHITE
	$Bait/Icon.texture = ItemIcons.of(loadout.bait_id)
	$Trap/Icon.texture = ItemIcons.of(loadout.trap_id)
	$Bait.text = "[F] %s x%d" % [_name(loadout.bait_id), loadout.baits.get(loadout.bait_id, 0)]
	$Trap.text = "[T] %s x%d" % [_name(loadout.trap_id), loadout.traps.get(loadout.trap_id, 0)]
	$Water.text = "[Q] Water %d/%d" % [loadout.water_sips, Loadout.WATER_SIPS]


## Opens the bait ("bait") or trap ("trap") ring with what is carried of each.
func open_menu(loadout: Loadout, key: String) -> void:
	_menu_key = key
	Sfx.ui(self, "inventory_" + key)
	var ids: Array = Loadout.BAIT_IDS if key == "bait" else Loadout.TRAP_IDS
	var stock: Dictionary = loadout.baits if key == "bait" else loadout.traps
	$Menu.open(ids, ids.map(func(item_id: String) -> String: return "%s x%d" % [_name(item_id), stock.get(item_id, 0)]),
		ids.map(ItemIcons.of))


func menu_open() -> bool:
	return $Menu.visible


## Closes the ring; the picked item id or "".
func close_menu() -> String:
	var picked: String = $Menu.close()
	if picked != "":
		Sfx.ui(self, "select_" + _menu_key)
	return picked


## Build bar for the trap ghost in reach (null hides it).
func show_build(site: Node3D) -> void:
	$Build.visible = site != null and BuildSite.is_ghost(site)
	if $Build.visible:
		$Build.value = BuildSite.progress(site) * 100.0
		$Build/Value.text = "Hold E: build %s %d%%" % [_name(site.get_meta("item_id", "")), roundi($Build.value)]


## "+N ..." in the middle of the screen, fading out.
func show_gain(text: String) -> void:
	$Gain.text = text
	$Gain.modulate.a = 1.0
	if _gain_fade:
		_gain_fade.kill()
	_gain_fade = create_tween()
	_gain_fade.tween_property($Gain, "modulate:a", 0.0, 1.0).set_delay(1.0)


func show_helper(text: String) -> void:
	$Helper.text = text


static func _icon_rect(texture: Texture2D) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.custom_minimum_size = Vector2.ONE * ICON_SIZE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return rect


static func _name(item_id: String) -> String:
	return item_id.trim_prefix("item_").capitalize()
