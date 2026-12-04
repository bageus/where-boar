extends VBoxContainer

## Under the minimap, the same in camp, hunt and gathering: loot by type (3 to a row, #136 #138), then the
## buffs (green) and debuffs (maroon) with their time left (#139). Both fill from callables, polled twice a second.

const PER_ROW := 3
const BUFF := Color(0.45, 0.95, 0.45)
const DEBUFF := Color(0.75, 0.15, 0.25)

## Returns [{"icon": Texture2D or null, "text": String}].
var loot: Callable
## Returns [{"text": String, "until": unix time or 0 for no end, "bad": bool}].
var buffs: Callable

var _grid := GridContainer.new()
var _buff_box := VBoxContainer.new()
var _tip_box := VBoxContainer.new()
## Tutorial mode: a description of each loot type under the loot (issue #144), switched through group "tutorial".
var _tips := false
var _left := 0.0


## Puts the lists into `hud`, `top` pixels from the top edge.
static func attach(hud: Node, top: float, loot_source: Callable, buff_source: Callable) -> void:
	var lists := new()
	lists.loot = loot_source
	lists.buffs = buff_source
	lists.offset_top = top
	hud.add_child(lists)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_left = 1.0
	anchor_right = 1.0
	offset_left = -300.0
	offset_right = -20.0
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_grid.columns = PER_ROW
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_END
	add_child(_grid)
	add_child(_tip_box)
	add_child(_buff_box)
	add_to_group("tutorial")
	_refresh()


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_left = 0.5
		_refresh()


func set_enabled(_on: bool) -> void:
	_tips = false  # loot descriptions are not shown (owner decision)
	_refresh()


func _refresh() -> void:
	for box: Node in [_grid, _tip_box, _buff_box]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	for entry: Dictionary in loot.call() if loot.is_valid() else []:
		var cell := HBoxContainer.new()
		if entry["icon"] != null:
			var icon := TextureRect.new()
			icon.texture = entry["icon"]
			icon.custom_minimum_size = Vector2.ONE * 26.0
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			cell.add_child(icon)
		cell.add_child(_label(entry["text"], Color.WHITE))
		_grid.add_child(cell)
		if _tips and entry.has("tip"):
			var tip := _label(entry["tip"], Color(0.85, 0.85, 0.85))
			tip.add_theme_font_size_override("font_size", 14)
			tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_tip_box.add_child(tip)
	var now := int(Time.get_unix_time_from_system())
	for entry: Dictionary in buffs.call() if buffs.is_valid() else []:
		var text: String = entry["text"]
		if entry["until"] > 0:
			text += " " + _clock(entry["until"] - now)
		_buff_box.add_child(_label(text, DEBUFF if entry["bad"] else BUFF))


func _label(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	return label


static func _clock(seconds: int) -> String:
	seconds = maxi(seconds, 0)
	return "%d:%02d:%02d" % [seconds / 3600, seconds / 60 % 60, seconds % 60] if seconds >= 3600 else "%d:%02d" % [seconds / 60, seconds % 60]
