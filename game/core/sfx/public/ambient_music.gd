extends Node

## Background music from a group's takes (issue #107): one take plays REPEATS times in a row (3-4), then another
## take is picked; `gap` seconds of silence between takes (0 = none). `blocked` (optional, returns bool) holds the
## music back while true, e.g. the hunt music is playing.

const Sfx = preload("res://game/core/sfx/public/sfx.gd")
const AudioBuses = preload("res://game/core/sfx/public/audio_buses.gd")
const REPEATS := Vector2i(3, 4)

@export var group := "music_camp"
@export var volume_db := -10.0
@export var gap := Vector2.ZERO

var blocked := Callable()
var _player := AudioStreamPlayer.new()
var _take: AudioStream
var _left := 0
var _wait := 0.0


func _ready() -> void:
	AudioBuses.ensure()
	_player.bus = AudioBuses.MUSIC
	_player.volume_db = volume_db
	_player.finished.connect(_next)
	add_child(_player)
	_next()


func _process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_next()
	elif blocked.is_valid() and blocked.call() and _player.playing:
		_player.stop()  # rest of this take is dropped; the next one starts when free
		_left = 0
		_wait = 1.0


func _next() -> void:
	if blocked.is_valid() and blocked.call():
		_wait = 1.0
		return
	if _left <= 0:
		var takes := Sfx.stream(group)
		var pick := takes.get_stream(randi() % takes.streams_count)
		if takes.streams_count > 1:
			while pick == _take:
				pick = takes.get_stream(randi() % takes.streams_count)
		_take = pick
		_left = randi_range(REPEATS.x, REPEATS.y)
		_wait = randf_range(gap.x, gap.y) if gap.y > 0.0 and _player.stream != null else 0.0
		if _wait > 0.0:
			return  # _process starts the take after the gap
	_left -= 1
	_player.stream = _take
	_player.play()
