extends Node

## A group's sound dropped in at random intervals (issue #107): insects, ritual drums, distant thunder, bird calls.
## `active` (optional, returns bool) is asked before each sound; when it is false the sound is skipped.
## `interval` may be changed at any time (the insects are busier at night).

const Sfx = preload("res://game/core/sfx/public/sfx.gd")
const AudioBuses = preload("res://game/core/sfx/public/audio_buses.gd")

@export var group := "insects"
@export var interval := Vector2(15.0, 30.0)
@export var volume_db := -6.0
@export var bus := "Ambience"

var active := Callable()
var _left := 0.0


func _ready() -> void:
	_left = randf_range(interval.x, interval.y)


func _process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	_left = randf_range(interval.x, interval.y)
	if not active.is_valid() or active.call():
		Sfx.ui(self, group, volume_db, bus)
