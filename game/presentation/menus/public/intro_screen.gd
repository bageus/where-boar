extends CanvasLayer

## First entry into the game (issue #110): a welcome page about the game, then the choice of the hunter,
## three rotating 3D previews to click. `chosen` carries the kind; the caller saves it and starts the camp tutorial.

signal chosen(kind: String)

const HunterLooks = preload("res://game/features/hunter/presentation/hunter_looks.gd")

const TITLE := "Where Boar"
const ABOUT := "You are a hunter of a small stone-age tribe. The boars here are very fast and unpredictable: they turn on a coin, run in herds and ram anyone in the way.\n\nTrack them, kill them with spears, clubs and slings, or net them alive. Young boars grow into riding mounts, and the tusks you bring home build up your camp: huts, shops, a tavern and a clan.\n\nThe hunt is fast and chaotic, the camp is calm. The boars are quick, the weapons are primitive, and your friends will surely get in the way of a ram."
const NAMES := {"bearded": "Bearded", "plump": "Plump", "lanky": "Lanky"}

var _page := VBoxContainer.new()
var _models: Array[Node3D] = []


func _ready() -> void:
	layer = 50
	var back := ColorRect.new()
	back.color = Color(0.12, 0.09, 0.06)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	_page.set_anchors_preset(Control.PRESET_CENTER)
	_page.custom_minimum_size = Vector2(900, 0)
	_page.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_page.grow_vertical = Control.GROW_DIRECTION_BOTH
	_page.add_theme_constant_override("separation", 24)
	add_child(_page)
	_welcome()


func _process(delta: float) -> void:
	for model in _models:
		model.rotation.y += delta * 0.6


func _label(text: String, size: int, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	_page.add_child(label)
	return label


func _clear() -> void:
	_models.clear()
	for child in _page.get_children():
		child.queue_free()


func _welcome() -> void:
	_clear()
	_label("Welcome to " + TITLE, 56)
	_label(ABOUT, 24, HORIZONTAL_ALIGNMENT_LEFT)
	var next := Button.new()
	next.text = "Choose your hunter"
	next.add_theme_font_size_override("font_size", 28)
	next.pressed.connect(_pick)
	_page.add_child(next)
	next.grab_focus()


func _pick() -> void:
	_clear()
	_label("Choose your hunter", 48)
	_label("Click a hunter to pick them. You can change it later in the pause menu.", 20)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	for kind in HunterLooks.KINDS:
		row.add_child(_card(kind))
	_page.add_child(row)


func _card(kind: String) -> Control:
	var box := VBoxContainer.new()
	var view := SubViewportContainer.new()
	view.stretch = true
	view.custom_minimum_size = Vector2(280, 380)
	view.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var port := SubViewport.new()
	port.own_world_3d = true
	port.transparent_bg = true
	view.add_child(port)
	var model := HunterLooks.body(kind)
	port.add_child(model)
	_models.append(model)
	var camera := Camera3D.new()
	camera.fov = 40.0
	port.add_child(camera)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-30.0, 25.0, 0.0)
	port.add_child(light)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.7)
	port.add_child(env)
	_frame(camera, model)
	view.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			chosen.emit(kind))
	box.add_child(view)
	var pick := Button.new()
	pick.text = NAMES[kind]
	pick.add_theme_font_size_override("font_size", 26)
	pick.pressed.connect(func() -> void: chosen.emit(kind))
	box.add_child(pick)
	return box


## Points the camera at the model so all of it fits, a little from above (as the beauty hut's view).
static func _frame(camera: Camera3D, model: Node3D) -> void:
	var box := AABB()
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var part := mi.global_transform * mi.get_aabb()
		box = box.merge(part) if box.has_volume() else part
	var reach := box.size.length() * 0.5 / tan(deg_to_rad(camera.fov) * 0.5)
	camera.position = box.get_center() + Vector3(0.0, box.size.y * 0.3, reach)
	camera.look_at(box.get_center())
