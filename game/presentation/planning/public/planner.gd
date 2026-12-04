extends Node3D

## Planning mode (issue #29): a free camera over a level. Click an object to pick it, drag it over the ground,
## raise, turn, scale, copy or delete it with keys, add new ones from the palette, then save the layout:
## the level applies it whenever it is played. The level (injected) answers planning_targets(),
## planning_parent(), planning_centre(), planning_palette(), planning_decor() and planning_removable(node); a level with
## planning_terrain() also gets the ground brush (raise, lower, flatten, paint), saved with the layout.

const LevelLayout = preload("res://game/core/level_layout/public/level_layout.gd")
const WorldTools = preload("res://game/presentation/planning/tools/world_tools.gd")

## Fact: the player saved; data is the layout to store.
signal saved(data: Dictionary)
## Fact: the player asked to throw the stored layout away.
signal reset_requested
## Fact: the player applied scatter changes, which show only when the level loads (it has been saved first).
signal reload_requested
signal closed

const SPEED := 15.0
const FAST := 5.0
const LOOK := 0.003
const STEP := 0.25
const TURN := PI / 12.0
const GROW := 1.1
## An object without a collision (fern, zone) is picked within this many metres of the clicked ground.
const PICK_REACH := 2.5
## Tall-grass and bush cover (terrain.gd COVER_LAYER) is not ground and holds nothing to pick.
const RAY_MASK := 0xFFFFFFFF & ~(1 << 4)
## Palette tabs: id -> [title, brushes [title, brush, radius]]. Objects go on the tab named by their "tab" entry key.
## Brushes need the level's ground (planning_terrain); radius is the size picked with the brush.
const TABS := {
	"buildings": ["Buildings", []],
	"trees": ["Trees, bushes", []],
	"landscape": ["Landscape", [["Raise", "raise", 6.0], ["Lower", "lower", 6.0], ["Flatten", "flatten", 6.0]]],
	"stones": ["Stones, cliffs", []],
	"loot": ["Loot", []],
	"procedural": ["Procedural", []],
	"grass": ["Grass", [["Grass", "paint:grass", 6.0]]],
	"ground": ["Ground", [["Draw river", "river", 6.0], ["Sand", "paint:sand", 6.0], ["Mud", "paint:mud", 6.0], ["Rock", "paint:rock", 6.0],
			["Path", "paint:path", 1.5], ["Trampled trail", "paint:trail", 2.0], ["Bare patch", "paint:patch", 6.0]]],
}
## Ground brush: metres a second at the centre, share a second for flatten, radius range and redraw period.
const SCULPT_RATE := 2.0
const FLATTEN_RATE := 3.0
const RADIUS_RANGE := Vector2(2.0, 30.0)
const REDRAW_SECONDS := 0.15
## Scatter button: how many objects (the spin box, this many at first) go on the ground, within this many metres of the level centre.
const SCATTER_COUNT := 30
const SCATTER_RADIUS := 60.0
const HELP := "Fly: WASD, Q/E down/up, Shift faster, hold RMB (MMB with a ground brush) to look.  LMB: pick and drag over the ground.\n" \
		+ "Up/Down: raise/lower.  Left/Right: turn (Shift: 90°).  +/-: size.  Ctrl+D: copy.  Del: delete.  Esc: drop.  Ctrl+S: save.\n" \
		+ "Ground brush: hold LMB to shape (Raise/Lower: RMB does the opposite), wheel or [ / ] brush size; objects under it ride along.\n" \
		+ "River: LMB adds a point, Enter digs it (brush size = half width), Backspace takes a point back."

var level: Node3D

var _camera := Camera3D.new()
var _yaw := 0.0
var _pitch := -0.6
var _targets: Array[Node] = []
var _removed: Array = []
var _selected: Node3D
var _box := MeshInstance3D.new()
var _dragging := false
## The picked object's height over the ground under it, kept while dragging.
var _lift := 0.0
var _all_entries: Array[Dictionary] = []
## The entries of the open tab, in list order.
var _palette_entries: Array[Dictionary] = []
var _palette := ItemList.new()
var _tabs := TabBar.new()
var _brushes := HBoxContainer.new()
var _status := Label.new()
var _scatter_button := Button.new()
var _scatter_count := SpinBox.new()
## Procedural tab: More, Fewer, None, Reroll and Apply act on the kind picked in the list.
var _ops := HBoxContainer.new()
## The river being drawn: ground points (x, z) and the line showing them.
var _river_points: Array[Vector2] = []
var _river_mesh := ImmediateMesh.new()
var _terrain: Node3D
## "" picks objects; else "raise", "lower", "flatten" or "paint:<kind>" (terrain.gd PAINT).
var _brush := ""
var _radius := 6.0
var _ring := MeshInstance3D.new()
var _sculpting := false
## RMB held with the Raise or Lower brush: it shapes the other way.
var _inverted := false
## Flatten pulls the ground to the height first clicked.
var _flat_y := 0.0
var _redraw_left := 0.0
## Colliders the brush looks through, gathered when a brush is chosen.
var _see_through: Array[RID] = []


func _ready() -> void:
	_targets = level.planning_targets()
	_removed.assign(level.layout.get("removed", []) if "layout" in level else [])  # earlier deletions stay on re-save
	for node in _targets:
		if node is Node3D and not node.has_meta(LevelLayout.START_META):
			node.set_meta(LevelLayout.START_META, node.transform)
	_camera.far = 2000.0
	add_child(_camera)
	_camera.make_current()
	to_centre()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(1.0, 0.85, 0.2, 0.25)
	material.no_depth_test = true
	_box.mesh = BoxMesh.new()
	_box.material_override = material
	_box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_box.top_level = true
	_box.visible = false
	add_child(_box)
	_terrain = level.planning_terrain() if level.has_method("planning_terrain") else null
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.2
	_ring.mesh = disc
	_ring.material_override = material
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.top_level = true
	_ring.visible = false
	add_child(_ring)
	_show_slots()
	var line := MeshInstance3D.new()
	line.mesh = _river_mesh
	line.material_override = material
	line.top_level = true
	add_child(line)
	_build_ui()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	var bar := HBoxContainer.new()
	bar.position = Vector2(8, 8)
	ui.add_child(bar)
	for pair in [["Save", save], ["Export (copy JSON)", _export], ["Reset level", reset_requested.emit],
			["Clear level", _clear], ["To centre", to_centre], ["Objects", _use_brush.bind("")], ["Exit", closed.emit]]:
		var button := Button.new()
		button.text = pair[0]
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(pair[1])
		bar.add_child(button)
	_status.position = Vector2(8, 48)
	ui.add_child(_status)
	_all_entries = level.planning_palette()
	if _terrain:
		_all_entries.append_array(WorldTools.entries(_terrain))
	_tabs.position = Vector2(8, 80)
	_tabs.focus_mode = Control.FOCUS_NONE
	for id: String in TABS:
		_tabs.add_tab(TABS[id][0])
	_tabs.tab_changed.connect(_open_tab)
	ui.add_child(_tabs)
	_brushes.position = Vector2(8, 112)
	ui.add_child(_brushes)
	_palette.position = Vector2(8, 144)
	_palette.size = Vector2(220, 456)
	_palette.focus_mode = Control.FOCUS_NONE
	ui.add_child(_palette)
	_scatter_button.text = "Scatter on this tab"
	_scatter_button.position = Vector2(100, 604)
	_scatter_count.min_value = 1
	_scatter_count.max_value = 300
	_scatter_count.value = SCATTER_COUNT
	_scatter_count.position = Vector2(8, 604)
	ui.add_child(_scatter_count)
	_ops.position = Vector2(8, 112)
	ui.add_child(_ops)
	for pair in [["More", "more"], ["Fewer", "fewer"], ["None", "none"], ["Reroll", "reroll"]]:
		_op_button(pair[0], _scatter_op.bind(pair[1]))
	_op_button("Apply (save, reload)", _apply_scatter)
	_scatter_button.focus_mode = Control.FOCUS_NONE
	_scatter_button.pressed.connect(_scatter)
	ui.add_child(_scatter_button)
	_open_tab(0)
	var help := Label.new()
	help.text = HELP
	help.anchor_top = 1.0
	help.anchor_bottom = 1.0
	help.offset_left = 8.0
	help.offset_top = -80.0
	ui.add_child(help)
	_say("Pick an object, or choose one in the list and click the ground to add it.")


## Fills the list with the tab's objects and the row above it with the tab's ground brushes.
func _open_tab(index: int) -> void:
	var id: String = TABS.keys()[index]
	_palette.clear()
	_palette_entries.clear()
	for entry in _all_entries:
		if entry.get("tab", "buildings") == id:
			_palette_entries.append(entry)
			_palette.add_item(entry["name"])
	var scatterable := not _palette_entries.is_empty() and id != "procedural"
	_scatter_button.visible = scatterable
	_scatter_count.visible = scatterable
	_ops.visible = id == "procedural"
	for button in _brushes.get_children():
		button.queue_free()
	if not _terrain:
		return
	for brush: Array in TABS[id][1]:
		var button := Button.new()
		button.text = brush[0]
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_use_brush.bind(brush[1], brush[2]))
		_brushes.add_child(button)


func _op_button(title: String, action: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	_ops.add_child(button)


## Changes the scattering of the kind picked in the Procedural list.
func _scatter_op(op: String) -> void:
	var chosen := _palette.get_selected_items()
	if chosen.is_empty():
		_say("Pick a kind in the list first.")
		return
	var entry := _palette_entries[chosen[0]]
	WorldTools.change(_terrain, entry["kind"], op)
	entry["name"] = "%s: %d" % [WorldTools.KINDS[entry["kind"]], _terrain.scatter_count(entry["kind"])]
	_palette.set_item_text(chosen[0], entry["name"])
	_say("Changed: it shows after Apply (the layout is saved and the level reloads).")


func _apply_scatter() -> void:
	save()
	reload_requested.emit()


func _say(text: String) -> void:
	_status.text = text


func to_centre() -> void:
	var centre: Vector3 = level.planning_centre()
	_yaw = 0.0
	_pitch = -0.6
	_camera.rotation = Vector3(_pitch, _yaw, 0.0)
	_camera.global_position = centre + _camera.global_basis.z * 30.0


func _use_brush(brush: String, radius := 0.0) -> void:
	_brush = brush
	_radius = radius if radius > 0.0 else _radius
	_see_through.clear()
	if brush != "":
		_see_through.assign(_target_bodies())
	_pick(null)
	_palette.deselect_all()
	_river_points.clear()
	WorldTools.draw_line(_river_mesh, _river_points, _terrain)
	_say("Ground brush: %s. Hold LMB on the ground." % brush if brush != "" else "Pick an object.")


func _layout() -> Dictionary:
	var data := LevelLayout.capture(level, _targets, _removed)
	if _terrain:
		data["heights"] = _terrain.height_edits.duplicate()
		data["paint"] = _terrain.ground_paint.duplicate()
		data["scatter"] = _terrain.scatter_edits.duplicate(true)
		data["river"] = _terrain.river.duplicate(true)
	return data


func save() -> void:
	saved.emit(_layout())
	_say("Saved: the level now plays with this layout.")


func _export() -> void:
	DisplayServer.clipboard_set(JSON.stringify(_layout(), "\t"))
	_say("Layout copied to the clipboard as JSON.")


func _process(delta: float) -> void:
	var move := Vector3.ZERO
	for pair in [[KEY_W, Vector3.FORWARD], [KEY_S, Vector3.BACK], [KEY_A, Vector3.LEFT], [KEY_D, Vector3.RIGHT]]:
		if Input.is_physical_key_pressed(pair[0]):
			move += _camera.global_basis * pair[1]
	move.y += float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))
	if not Input.is_key_pressed(KEY_CTRL) and move != Vector3.ZERO:
		_camera.global_position += move.normalized() * SPEED * (FAST if Input.is_key_pressed(KEY_SHIFT) else 1.0) * delta
	if is_instance_valid(_selected):
		var bounds := _bounds(_selected)
		_box.global_transform = Transform3D(Basis.from_scale(bounds.size), bounds.get_center())
	_box.visible = is_instance_valid(_selected)
	_brush_tick(delta)


## Moves the brush disc to the ground under the mouse and shapes the ground while LMB is held.
func _brush_tick(delta: float) -> void:
	var hit := _ray(get_viewport().get_mouse_position(), _see_through) if _brush != "" else {}
	_ring.visible = not hit.is_empty()
	if hit.is_empty():
		return
	_ring.global_transform = Transform3D(Basis.from_scale(Vector3(_radius, 1.0, _radius)), hit.position)
	_redraw_left -= delta
	if not _sculpting:
		return
	sculpt(hit.position, delta)
	if _redraw_left <= 0.0:
		_redraw_left = REDRAW_SECONDS
		_terrain.rebuild()


## One brush step at a ground point; objects under the brush keep their height over the ground.
func sculpt(at: Vector3, delta: float) -> void:
	var riders := {}
	for target in _targets:
		if is_instance_valid(target) and target is Node3D \
				and Vector2(target.global_position.x - at.x, target.global_position.z - at.z).length() < _radius + 1.0:
			riders[target] = _terrain.height_at(target.global_position.x, target.global_position.z)
	match _brush:
		"raise": _terrain.sculpt(at, _radius, SCULPT_RATE * delta * (-1.0 if _inverted else 1.0))
		"lower": _terrain.sculpt(at, _radius, -SCULPT_RATE * delta * (-1.0 if _inverted else 1.0))
		"flatten": _terrain.sculpt(Vector3(at.x, _flat_y, at.z), _radius, FLATTEN_RATE * delta, true)
		_: _terrain.paint(at, _radius, _brush.trim_prefix("paint:"))
	for target: Node3D in riders:
		target.global_position.y += _terrain.height_at(target.global_position.x, target.global_position.z) - riders[target]


## Colliders of the level's objects: the brush looks through them to the ground.
func _target_bodies() -> Array[RID]:
	var rids: Array[RID] = []
	for target in _targets:
		if is_instance_valid(target):
			rids.append_array(_bodies(target))
	return rids


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		var shaping := _brush in ["raise", "lower"]
		if button.button_index == MOUSE_BUTTON_RIGHT and shaping:
			_inverted = button.pressed
			_sculpting = button.pressed
			_flat_y = 0.0
			if not button.pressed:
				_terrain.rebuild()
		elif button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and _brush != "":
			_resize(1.25 if button.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8)
		elif button.button_index == (MOUSE_BUTTON_MIDDLE if shaping else MOUSE_BUTTON_RIGHT):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if button.pressed else Input.MOUSE_MODE_VISIBLE
		elif button.button_index == MOUSE_BUTTON_LEFT:
			_dragging = false
			if _brush == "river":
				var spot := _ray(button.position, _see_through) if button.pressed else {}
				if spot:
					_river_points.append(Vector2(spot.position.x, spot.position.z))
					WorldTools.draw_line(_river_mesh, _river_points, _terrain)
			elif _brush != "":
				_inverted = false
				_sculpting = button.pressed
				var hit := _ray(button.position, _see_through) if button.pressed else {}
				_flat_y = hit.position.y if hit else _flat_y
				if not button.pressed:
					_terrain.rebuild()
			elif button.pressed:
				_click(button.position)
	elif event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_yaw -= event.relative.x * LOOK
			_pitch = clampf(_pitch - event.relative.y * LOOK, -1.5, 1.5)
			_camera.rotation = Vector3(_pitch, _yaw, 0.0)
		elif _dragging and is_instance_valid(_selected):
			var hit := _ray(event.position, _bodies(_selected))
			if hit:
				_selected.global_position = hit.position + Vector3.UP * _lift
	elif event is InputEventKey and event.pressed:
		_key(event as InputEventKey)


func _resize(factor: float) -> void:
	_radius = clampf(_radius * factor, RADIUS_RANGE.x, RADIUS_RANGE.y)
	_say("Brush size %.0f m" % _radius)


## Digs the river along the points clicked (brush size is its half width); things in the new bed sink with the ground.
func _dig_river() -> void:
	if _river_points.size() < 2:
		_say("A river needs two points at least.")
		return
	var before := {}
	for target in _targets:
		if is_instance_valid(target) and target is Node3D:
			before[target] = _terrain.height_at(target.global_position.x, target.global_position.z)
	_terrain.draw_river(_river_points, _radius)
	for target: Node3D in before:
		target.global_position.y += _terrain.height_at(target.global_position.x, target.global_position.z) - before[target]
	_river_points.clear()
	WorldTools.draw_line(_river_mesh, _river_points, _terrain)
	_say("River dug. Save to keep it; the old bed stays as a hollow (fill it with the ground brush).")


## Drops the spin box's count of objects on the ground around the level centre: the picked entry, else random ones of the open tab.
func _scatter() -> void:
	var centre: Vector3 = level.planning_centre()
	var chosen := _palette.get_selected_items()
	var count := int(_scatter_count.value)
	for i in count:
		var at := centre + Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)).normalized() * sqrt(randf()) * SCATTER_RADIUS
		var top := at + Vector3.UP * 300.0
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 600.0, RAY_MASK))
		if hit and not (_terrain and hit.position.y < _terrain.WATER_Y + 0.1):
			_add(_palette_entries[chosen[0]] if not chosen.is_empty() else _palette_entries.pick_random(), hit.position)
			_selected.rotation.y = randf() * TAU
	_pick(null)
	_say("Scattered up to %d objects." % count)


## Placement slots are hidden in play; here their footprints show.
func _show_slots() -> void:
	for slot in get_tree().get_nodes_in_group("placement_slots"):
		if level.is_ancestor_of(slot):
			slot.show_footprint()


func _click(at: Vector2) -> void:
	var hit := _ray(at)
	var chosen := _palette.get_selected_items()
	if not chosen.is_empty() and _palette_entries[chosen[0]].has("kind"):
		return  # a Procedural row is picked for the buttons, not placed
	if not chosen.is_empty():
		_palette.deselect_all()
		if hit:
			_add(_palette_entries[chosen[0]], hit.position)
		return
	_pick(_find(hit))
	if _selected:
		_dragging = true
		var below := _ray_down(_selected)
		_lift = _selected.global_position.y - below.position.y if below else 0.0


func _key(key: InputEventKey) -> void:
	var shift := key.shift_pressed
	if key.ctrl_pressed and key.keycode == KEY_S:
		save()
	elif key.keycode in [KEY_BRACKETLEFT, KEY_BRACKETRIGHT]:
		_resize(0.8 if key.keycode == KEY_BRACKETLEFT else 1.25)
	elif _brush == "river" and key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_dig_river()
	elif _brush == "river" and key.keycode == KEY_BACKSPACE:
		_river_points.pop_back()
		WorldTools.draw_line(_river_mesh, _river_points, _terrain)
	elif key.keycode == KEY_ESCAPE:
		_river_points.clear()
		WorldTools.draw_line(_river_mesh, _river_points, _terrain)
		_pick(null)
		_palette.deselect_all()
	elif not is_instance_valid(_selected):
		return
	elif key.ctrl_pressed and key.keycode == KEY_D:
		_copy()
	elif key.keycode in [KEY_UP, KEY_PAGEUP]:
		_selected.global_position.y += STEP * (4.0 if shift else 1.0)
	elif key.keycode in [KEY_DOWN, KEY_PAGEDOWN]:
		_selected.global_position.y -= STEP * (4.0 if shift else 1.0)
	elif key.keycode in [KEY_LEFT, KEY_RIGHT]:
		_selected.global_rotate(Vector3.UP, (PI / 2.0 if shift else TURN) * (1.0 if key.keycode == KEY_LEFT else -1.0))
	elif key.keycode in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD]:
		_selected.scale *= GROW
	elif key.keycode in [KEY_MINUS, KEY_KP_SUBTRACT]:
		_selected.scale /= GROW
	elif key.keycode in [KEY_DELETE, KEY_BACKSPACE]:
		_delete()


func _pick(node: Node3D) -> void:
	_selected = node
	_say("Picked %s" % node.name if node else "")


## The object a ray hit belongs to, else the nearest object to the hit point (things with no collision).
func _find(hit: Dictionary) -> Node3D:
	if hit.is_empty():
		return null
	for target in _targets:  # small props (torches, fires) stand on collidable ground: they win near the hit
		if is_instance_valid(target) and target.has_meta("pick_first") and target is Node3D \
				and Vector2(target.global_position.x - hit.position.x, target.global_position.z - hit.position.z).length() < 1.2:
			return target
	var node: Node = hit.collider
	while node and node != level:
		if node in _targets:
			return node
		node = node.get_parent()
	var best: Node3D = null
	var best_d := PICK_REACH
	for target in _targets:
		if is_instance_valid(target) and target is Node3D:
			var d := Vector2(target.global_position.x - hit.position.x, target.global_position.z - hit.position.z).length()
			if d < best_d:
				best_d = d
				best = target
	return best


func _add(entry: Dictionary, at: Vector3) -> void:
	var node := LevelLayout.make(entry["res"], entry["solid"])
	if node == null:
		_say("Cannot load %s" % entry["res"])
		return
	node.name = "Planned%d" % (Time.get_ticks_usec() % 100000000)  # unique; a map tree picks its model by name
	var parent: Node = level.get_node(entry["parent"]) if entry.has("parent") else level.planning_parent()
	parent.add_child(node)
	node.global_position = at
	_targets.append(node)
	_show_slots()
	_pick(node)


func _copy() -> void:
	var res: String = _selected.get_meta(LevelLayout.ADDED_META)["res"] if _selected.has_meta(LevelLayout.ADDED_META) \
			else _selected.scene_file_path
	var solid: String = _selected.get_meta(LevelLayout.ADDED_META, {}).get("solid", "")
	var node := LevelLayout.make(res, solid) if res != "" else null
	if node == null:
		_say("%s cannot be copied" % _selected.name)
		return
	node.name = "Planned%d" % (Time.get_ticks_usec() % 100000000)
	_selected.get_parent().add_child(node)
	node.global_transform = _selected.global_transform.translated(_camera.global_basis.x * 2.0)
	_targets.append(node)
	_show_slots()
	_pick(node)


func _delete() -> void:
	if not level.planning_removable(_selected):
		_say("%s is part of the level: move it instead" % _selected.name)
		return
	_remove(_selected)


func _remove(node: Node3D) -> void:
	if not node.has_meta(LevelLayout.ADDED_META):
		_removed.append(String(level.get_path_to(node)))
	_targets.erase(node)
	node.queue_free()
	_pick(null)


## Empties the level for planning from scratch: every object that may go, then the cliffs and woods around it.
## Reset level brings the original back.
func _clear() -> void:
	for target in _targets.duplicate():
		if is_instance_valid(target) and level.planning_removable(target):
			_remove(target)
	for node: Node in level.planning_decor():
		if not node.is_queued_for_deletion():
			_removed.append(String(level.get_path_to(node)))
			node.queue_free()
	_say("Level cleared (cliffs and woods included). Save to keep it, Reset level to undo.")


func _ray(at: Vector2, exclude: Array[RID] = []) -> Dictionary:
	var from := _camera.project_ray_origin(at)
	var query := PhysicsRayQueryParameters3D.create(from, from + _camera.project_ray_normal(at) * 2000.0, RAY_MASK, exclude)
	return get_world_3d().direct_space_state.intersect_ray(query)


func _ray_down(node: Node3D) -> Dictionary:
	var top := node.global_position + Vector3.UP * 200.0
	var query := PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 400.0, RAY_MASK, _bodies(node))
	return get_world_3d().direct_space_state.intersect_ray(query)


## Collision bodies of node and its children, so a ray from the camera finds the ground behind it.
func _bodies(node: Node) -> Array[RID]:
	var rids: Array[RID] = []
	for body in [node] + node.find_children("*", "CollisionObject3D", true, false):
		if body is CollisionObject3D:
			rids.append((body as CollisionObject3D).get_rid())
	return rids


func _bounds(node: Node3D) -> AABB:
	var box := AABB(node.global_position, Vector3.ZERO)
	for visual in [node] + node.find_children("*", "VisualInstance3D", true, false):
		if visual is VisualInstance3D:
			box = box.merge(visual.global_transform * (visual as VisualInstance3D).get_aabb())
	return box.grow(0.1)
