extends CanvasLayer

## Pause menu (section 16): hunt stats, continue, settings (character, FOV, mouse sensitivity, camera motion, effects volume),
## quit to the start screen.
## Runs while the tree is paused.

signal resumed
signal quit_requested
## Fact: the player changed a setting; settings is the whole dictionary.
signal settings_changed(settings: Dictionary)

## The hunters the player can be, in the order of the Character list (owner's references, 2026-11-02).
const CHARACTERS: Array[String] = ["bearded", "plump", "lanky"]

const AudioBuses = preload("res://game/core/sfx/public/audio_buses.gd")

var _settings: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	%Continue.pressed.connect(resumed.emit)
	%Quit.pressed.connect(quit_requested.emit)
	%TimeOfDay.item_selected.connect(func(index: int) -> void: _change("time_of_day", DayNight.TIMES[index]))
	%Quality.item_selected.connect(func(index: int) -> void: _change("quality", SunFx.QUALITIES[index]))
	%Character.item_selected.connect(func(index: int) -> void: _change("character", CHARACTERS[index]))
	%Fov.value_changed.connect(func(value: float) -> void: _change("fov", value))
	%Sensitivity.value_changed.connect(func(value: float) -> void: _change("mouse_sensitivity", value / 1000.0))
	%CameraMotion.toggled.connect(func(on: bool) -> void: _change("camera_motion", on))
	%TutorialMode.toggled.connect(func(on: bool) -> void: _change("tutorial", on))
	for key in AudioBuses.SETTING_BUS:
		_slider(key).value_changed.connect(func(value: float) -> void: _change(key, value / 100.0))


## stats: the hunt's boar counts shown above the buttons (owner, 2026-10-28); "" hides them.
func open(settings: Dictionary, stats := "", show_time := false) -> void:
	_settings = settings.duplicate()
	%Stats.text = stats
	%Stats.visible = stats != ""
	%TimeLabel.visible = show_time  # only where the day can change: camp and gather
	%TimeOfDay.visible = show_time
	%TimeOfDay.select(maxi(0, DayNight.TIMES.find(settings["time_of_day"])))
	%Quality.select(maxi(0, SunFx.QUALITIES.find(settings["quality"])))
	%Character.select(maxi(0, CHARACTERS.find(settings["character"])))
	%Fov.set_value_no_signal(settings["fov"])
	%Sensitivity.set_value_no_signal(settings["mouse_sensitivity"] * 1000.0)
	%CameraMotion.set_pressed_no_signal(settings["camera_motion"])
	%TutorialMode.set_pressed_no_signal(settings["tutorial"])
	for key in AudioBuses.SETTING_BUS:
		_slider(key).set_value_no_signal(settings[key] * 100.0)
	show()


func _slider(key: String) -> HSlider:
	return get_node("%" + key.to_pascal_case())


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		resumed.emit()


func _change(key: String, value: Variant) -> void:
	_settings[key] = value
	settings_changed.emit(_settings.duplicate())
