extends CanvasLayer

## Tutorial mode (issue #110, #144, #145): a centred card over a dimmed screen for walkthroughs (OK, small skip), a hint box at the left edge for one-offs. `steps` is a walkthrough
## (Enter or the timer moves on); `hint` is a one-off text for an object, shown again only after REPEAT_GAP seconds.
## Does nothing while `enabled` is false (the pause menu's Tutorial mode checkbox, via group "tutorial").

const STEP_SECONDS := 12.0
const HINT_SECONDS := 10.0
const REPEAT_GAP := 25.0

var enabled := true

var _queue: Array[String] = []
var _shown_step := ""  # the walkthrough step on screen, "" when a hint or nothing is
var _panel := PanelContainer.new()  # the one-off hint box at the left edge
var _text := Label.new()
var _foot := Label.new()
var _dim := ColorRect.new()  # walkthrough steps: dimmed screen with the card in its centre
var _card := PanelContainer.new()
var _title := Label.new()
var _body := Label.new()
var _ok := Button.new()
var _skip := Button.new()
var _mouse := Input.MOUSE_MODE_VISIBLE
var _left := 0.0
var _last: Dictionary = {}


func _ready() -> void:
	add_to_group("tutorial")
	layer = 40
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = 20.0
	_panel.offset_right = 420.0
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", 20)
	_foot.add_theme_font_size_override("font_size", 14)
	_foot.modulate = Color(1, 1, 1, 0.6)
	box.add_child(_text)
	box.add_child(_foot)
	_panel.add_child(box)
	add_child(_panel)
	_panel.hide()
	_build_card()


func _build_card() -> void:
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.color = Color(0, 0, 0, 0.7)
	_card.set_anchors_preset(Control.PRESET_CENTER)
	_card.custom_minimum_size = Vector2(640, 0)
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_card.grow_vertical = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	_title.add_theme_font_size_override("font_size", 52)
	_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	_title.add_theme_constant_override("outline_size", 8)
	_title.add_theme_color_override("font_outline_color", Color(0.25, 0.1, 0.0))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_theme_font_size_override("font_size", 24)
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ok.text = "OK"
	_ok.custom_minimum_size = Vector2(220, 64)
	_ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_ok.add_theme_font_size_override("font_size", 32)
	var lit := StyleBoxFlat.new()
	lit.bg_color = Color(0.2, 0.75, 0.25)
	lit.set_corner_radius_all(10)
	lit.set_border_width_all(3)
	lit.border_color = Color(0.85, 1.0, 0.6)
	_ok.add_theme_stylebox_override("normal", lit)
	_ok.add_theme_stylebox_override("hover", lit)
	_ok.add_theme_stylebox_override("pressed", lit)
	_ok.add_theme_stylebox_override("focus", lit)
	_skip.text = "skip"
	_skip.flat = true
	_skip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_skip.add_theme_font_size_override("font_size", 13)
	_skip.modulate = Color(1, 1, 1, 0.45)
	_ok.pressed.connect(_next)
	_skip.pressed.connect(_skip_all)
	for node: Control in [_title, _body, _ok, _skip]:
		box.add_child(node)
	_card.add_child(box)
	_dim.add_child(_card)
	add_child(_dim)
	_dim.hide()


func set_enabled(on: bool) -> void:
	enabled = on
	if not on:
		_queue.clear()
		_shown_step = ""
		_panel.hide()
		_close_card()


## Replaces the walkthrough: each text is one step.
func steps(texts: Array) -> void:
	_queue.clear()
	for text: String in texts:
		_queue.append(text)
	_next()


## A one-off text for an object or event; a list of texts is a walkthrough of its own; a plain text waits while a walkthrough card is up.
func hint(key: String, text) -> void:
	var now := Time.get_ticks_msec()
	if not enabled or text.is_empty() or now - _last.get(key, -1000000) < int(REPEAT_GAP * 1000.0):
		return
	if text is Array:
		_last[key] = now
		steps(text)
		return
	if _dim.visible:  # a walkthrough card is up: the hint can wait
		return
	_last[key] = now
	_show(text, HINT_SECONDS, "Tutorial mode: switch it off in the Esc menu")


func _process(delta: float) -> void:
	if _panel.visible:
		_left -= delta
		if _left <= 0.0:
			_panel.hide()


func _unhandled_input(event: InputEvent) -> void:
	if _dim.visible and event is InputEventKey and event.pressed and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_next()


func _next() -> void:
	_shown_step = ""
	if not enabled or _queue.is_empty():
		_close_card()
		return
	_shown_step = _queue.pop_front()
	_panel.hide()
	var parts := _shown_step.split("\n", true, 1)
	_title.text = parts[0] if parts.size() > 1 else "Tutorial"
	_body.text = parts[parts.size() - 1]
	_ok.text = "OK" if _queue.is_empty() else "Next"
	if not _dim.visible:
		_mouse = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_dim.show()


func _skip_all() -> void:
	_queue.clear()
	_next()


func _close_card() -> void:
	if _dim.visible:
		var hunter := get_parent().get_node_or_null("Hunter")  # a camp window froze it: keep the cursor
		Input.mouse_mode = _mouse if hunter == null or hunter.is_physics_processing() else Input.MOUSE_MODE_VISIBLE
	_dim.hide()


func _show(text: String, seconds: float, foot: String) -> void:
	_text.text = text
	_foot.text = foot
	_left = seconds
	_panel.show()
