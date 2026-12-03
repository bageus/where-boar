extends Node

## Interface sounds on every button and slider in the tree (issue #107): hover, click, slider right / left,
## and a low grunt (not enough tusks) or a sold-out click on a disabled shop button. Add once under the root.

const Sfx = preload("res://game/core/sfx/public/sfx.gd")
const SOLD_OUT_WORDS := ["owned", "max", "taken", "riding"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_wire)
	for node in get_parent().find_children("*", "", true, false):
		_wire(node)


## node_added fires for every node of an added subtree, so each node is wired alone.
func _wire(node: Node) -> void:
	if node is BaseButton:
		node.mouse_entered.connect(_hover.bind(node))
		node.pressed.connect(Sfx.ui.bind(self, "ui_click"))
		node.gui_input.connect(_disabled_click.bind(node))
	elif node is HSlider:
		var last := [node.value]
		node.value_changed.connect(func(value: float) -> void:
			Sfx.ui(self, "ui_slider_right" if value > last[0] else "ui_slider_left")
			last[0] = value)


func _hover(button: BaseButton) -> void:
	if not button.disabled:
		Sfx.ui(self, "ui_hover")


func _disabled_click(event: InputEvent, button: BaseButton) -> void:
	if not (button.disabled and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var text: String = button.text.to_lower()
	if "not enough" in text:
		Sfx.ui(self, "ui_fail")
	else:
		for word in SOLD_OUT_WORDS:
			if text.ends_with(word):
				Sfx.ui(self, "ui_sold_out")
				return
