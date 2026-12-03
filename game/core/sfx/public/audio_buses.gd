extends RefCounted

## The mixer (P3-081): Music, SFX, Ambience and UI buses under Master, each with its own saved volume.
## Buses are made in code, once (no layout file to keep in step); PausedAmbience feeds Ambience so
## the pause boost (sfx_loop.gd) still respects the Ambience slider.

const MUSIC := "Music"
const SFX := "SFX"
const AMBIENCE := "Ambience"
const UI := "UI"
const PAUSED_AMBIENCE := "PausedAmbience"

## Settings key -> bus it sets (sliders in the pause menu, values 0..1).
const SETTING_BUS := {"music_volume": MUSIC, "sfx_volume": SFX, "ambience_volume": AMBIENCE, "ui_volume": UI}


## Makes any missing bus; safe to call again.
static func ensure() -> void:
	for bus in [MUSIC, SFX, AMBIENCE, UI]:
		_add(bus, "Master")
	_add(PAUSED_AMBIENCE, AMBIENCE)


static func _add(bus: String, send: String) -> void:
	if AudioServer.get_bus_index(bus) != -1:
		return
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus)
	AudioServer.set_bus_send(index, send)


## Sets every bus from settings (missing keys leave the bus at full volume).
static func apply(settings: Dictionary) -> void:
	ensure()
	for key in SETTING_BUS:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(SETTING_BUS[key]), linear_to_db(settings.get(key, 1.0)))
