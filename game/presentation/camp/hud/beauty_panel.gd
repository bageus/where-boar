extends PanelContainer

## Beauty hut window (issue #18): tabs for what to paint, the palette on the left (white and black free,
## other colours bought in packs, one coat used per painted part), the chosen object in a 3D view in the middle
## (click a part to paint it, #143), and Sell resources on top (berries and flowers). Only the look changes.

const Progress = preload("res://game/features/settlement/public/progress.gd")
const ShopCatalog = preload("res://game/features/settlement/public/shop_catalog.gd")
const HunterPaint = preload("res://game/features/hunter/public/hunter_paint.gd")
const Sfx = preload("res://game/core/sfx/public/sfx.gd")
const PartPaint = preload("res://game/core/paint/public/part_paint.gd")
const BoarModel = preload("res://game/features/boar/public/boar_model.gd")
const BoarModelScene = preload("res://game/features/boar/public/boar_model.tscn")
const BoarTypes = preload("res://game/features/boar/public/boar_types.gd")

## Fact: paint was bought or used; the camp repaints and saves.
signal painted
signal sell_requested
signal closed

const TABS := {"hunter": "Hunter", "mount": "Riding boar", "gear": "Gear", "hut": "Hut"}

var progress: Progress
## The player's hunter model (settings "character"), set by the camp.
var hunter_kind := "bearded"
## The player's hut model (its variant), set by the camp.
var hut_scene: PackedScene
var _turn := 0.0
var _tab := "mount"
var _color := "white"
var _body: VBoxContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -300.0
	offset_right = 300.0
	offset_top = -280.0
	offset_bottom = 280.0
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	add_child(_body)
	hide()


func open() -> void:
	if (_tab == "mount" and not BoarTypes.find(progress.riding())) or (_tab == "hut" and not progress.owns("item_hut")):
		_tab = "hunter"
	_refresh()
	show()


func close() -> void:
	hide()
	closed.emit()


func _refresh() -> void:
	for child in _body.get_children():
		child.queue_free()
	var title := Label.new()
	title.text = "Beauty hut"
	title.add_theme_font_size_override("font_size", 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(title)
	_add_button(_body, "Sell resources", sell_requested.emit)
	var tabs := HBoxContainer.new()
	for tab_id: String in TABS:
		var tab := _add_button(tabs, TABS[tab_id], func() -> void:
			_tab = tab_id
			_turn = 0.0
			_refresh())
		tab.toggle_mode = true
		tab.button_pressed = tab_id == _tab
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.disabled = (tab_id == "mount" and not BoarTypes.find(progress.riding())) or (tab_id == "hut" and not progress.owns("item_hut"))
	_body.add_child(tabs)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 16)
	_body.add_child(row)
	row.add_child(_palette())
	var canvas := VBoxContainer.new()
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(canvas)
	_canvas(canvas)
	_add_button(_body, "Close", close)


## One row per colour: its swatch (picks it), coats in stock, and a buy button for paid ones.
func _palette() -> VBoxContainer:
	var list := VBoxContainer.new()
	for color_id: String in ShopCatalog.PAINTS:
		var paint: Dictionary = ShopCatalog.PAINTS[color_id]
		var line := HBoxContainer.new()
		var swatch := _add_button(line, "", func() -> void:
			_color = color_id
			_refresh())
		swatch.custom_minimum_size = Vector2(36, 28)
		swatch.toggle_mode = true
		swatch.button_pressed = color_id == _color
		swatch.add_theme_stylebox_override("normal", _flat(Color(paint["color"])))
		swatch.add_theme_stylebox_override("pressed", _flat(Color(paint["color"]), true))
		swatch.tooltip_text = paint["name"]
		var stock := Label.new()
		stock.text = "free" if paint["price"] == 0 else "x%d" % progress.paints.get(color_id, 0)
		stock.custom_minimum_size.x = 44
		line.add_child(stock)
		if paint["price"] > 0:
			var price := ShopCatalog.price_of_paint(color_id)
			var buy := _add_button(line, "+%d — %d tusks" % [ShopCatalog.PAINT_PACK, price], func() -> void:
				if progress.buy_paint(color_id):
					Sfx.ui(self, "buying")
					painted.emit()
				_refresh())
			buy.disabled = progress.tusks < price
		list.add_child(line)
	return list


## The chosen object in a small 3D view, painted part by part (issue #143, as the hunter in #71).
## The canvas is in the tree already, so the boar's animation and the camera framing work at once.
func _canvas(canvas: VBoxContainer) -> void:
	var info := Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	canvas.add_child(info)
	var kind := hunter_kind if _tab == "hunter" else _tab
	var model := _model()
	if model == null:
		info.text = "You have no hut yet." if _tab == "hut" else "Saddle a riding boar in the pen first."
		return
	info.text = "Click a part of the %s to paint it %s." % [TABS[_tab].to_lower(), ShopCatalog.PAINTS[_color]["name"].to_lower()]
	var view := SubViewportContainer.new()
	view.stretch = true
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.custom_minimum_size = Vector2(0, 360)
	var port := SubViewport.new()
	port.own_world_3d = true
	port.transparent_bg = true
	view.add_child(port)
	canvas.add_child(view)
	port.add_child(model)
	if model.has_method("show_type"):
		model.show_type(BoarTypes.find(progress.riding()))
	if _tab == "hunter":
		HunterPaint.apply(model, progress.spots.get(kind, {}))
	else:
		PartPaint.apply(model, progress.spots.get(kind, {}))
	model.rotation.y = _turn
	var camera := Camera3D.new()
	camera.fov = 40.0
	port.add_child(camera)
	_frame(camera, model)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-30.0, 25.0, 0.0)
	port.add_child(light)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.7)
	port.add_child(env)
	view.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var from := camera.project_ray_origin(event.position)
			var dir := camera.project_ray_normal(event.position)
			var part := ""
			if _tab == "hunter":
				var mesh := HunterPaint.pick(model, from, dir)
				part = String(mesh.name) if mesh else ""
			else:
				part = PartPaint.pick(model, from, dir)
			if part != "" and progress.paint_part(kind, part, _color):
				Sfx.ui(self, "buying")
				painted.emit()
				_refresh())
	var turn := HBoxContainer.new()
	_add_button(turn, "<", func() -> void:
		_turn -= PI / 4.0
		model.rotation.y = _turn)
	_add_button(turn, ">", func() -> void:
		_turn += PI / 4.0
		model.rotation.y = _turn)
	_add_button(turn, "Wash off", func() -> void:
		progress.wash_spots(kind)
		painted.emit()
		_refresh())
	canvas.add_child(turn)


## The model for the open tab, or null when the player has none (no hut, no saddled boar).
func _model() -> Node3D:
	match _tab:
		"hunter":
			return HunterPaint.body(hunter_kind, {})
		"mount":
			return BoarModelScene.instantiate() if BoarTypes.find(progress.riding()) else null
		"gear":
			return BoarModel.Saddle.instantiate()
		"hut":
			return hut_scene.instantiate() if hut_scene and progress.owns("item_hut") else null
	return null


## Points the camera at the model so all of it fits, a little from above.
static func _frame(camera: Camera3D, model: Node3D) -> void:
	var box := AABB()
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var part := mi.global_transform * mi.get_aabb()
		box = box.merge(part) if box.has_volume() else part
	var reach := box.size.length() * 0.5 / tan(deg_to_rad(camera.fov) * 0.5)
	camera.position = box.get_center() + Vector3(0.0, box.size.y * 0.3, reach)
	camera.look_at(box.get_center())


static func _add_button(parent: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	parent.add_child(button)
	return button


static func _flat(color: Color, outlined := false) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(4)
	if outlined:
		box.set_border_width_all(3)
		box.border_color = Color.WHITE
	return box
