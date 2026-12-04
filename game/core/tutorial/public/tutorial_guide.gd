extends CanvasLayer

## Tutorial mode (issue #110, #144, #145): a hint box at the left edge, the same in every mode. `steps` is a walkthrough
## (Enter or the timer moves on); `hint` is a one-off text for an object, shown again only after REPEAT_GAP seconds.
## Does nothing while `enabled` is false (the pause menu's Tutorial mode checkbox, via group "tutorial").

const STEP_SECONDS := 12.0
const HINT_SECONDS := 10.0
const REPEAT_GAP := 25.0

var enabled := true

var _queue: Array[String] = []
var _shown_step := ""  # the walkthrough step on screen, "" when a hint or nothing is
var _panel := PanelContainer.new()
var _text := Label.new()
var _foot := Label.new()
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


func set_enabled(on: bool) -> void:
	enabled = on
	if not on:
		_queue.clear()
		_shown_step = ""
		_panel.hide()


## Replaces the walkthrough: each text is one step.
func steps(texts: Array) -> void:
	_queue.clear()
	for text: String in texts:
		_queue.append(text)
	_next()


## A one-off text for an object or event; it cuts in, and a walkthrough step it hides comes back after it.
func hint(key: String, text: String) -> void:
	var now := Time.get_ticks_msec()
	if not enabled or text == "" or now - _last.get(key, -1000000) < int(REPEAT_GAP * 1000.0):
		return
	_last[key] = now
	if _shown_step != "":
		_queue.push_front(_shown_step)
		_shown_step = ""
	_show(text, HINT_SECONDS, "Tutorial mode: switch it off in the Esc menu")


func _process(delta: float) -> void:
	if _panel.visible:
		_left -= delta
		if _left <= 0.0:
			_next()


func _unhandled_input(event: InputEvent) -> void:
	if _panel.visible and _shown_step != "" and event is InputEventKey and event.pressed and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_next()


func _next() -> void:
	_shown_step = ""
	if not enabled or _queue.is_empty():
		_panel.hide()
		return
	_shown_step = _queue.pop_front()
	_show(_shown_step, STEP_SECONDS, "Enter: %s" % ("next" if not _queue.is_empty() else "got it"))


func _show(text: String, seconds: float, foot: String) -> void:
	_text.text = text
	_foot.text = foot
	_left = seconds
	_panel.show()
