extends RefCounted

## Camp theme, insects and the shaman's drums (issue #107).

const Shaman = preload("res://game/features/settlement/public/shaman.gd")
const SfxScatter = preload("res://game/core/sfx/public/sfx_scatter.gd")
const AmbientMusic = preload("res://game/core/sfx/public/ambient_music.gd")


static func add(camp: Node) -> void:
	camp.add_child(AmbientMusic.new())  # camp theme: takes of 3-4 repeats (issue #107)
	for night in [false, true]:  # insects: now and then by day, all the time by night
		var insects := SfxScatter.new()
		insects.interval = Vector2(4.0, 9.0) if night else Vector2(20.0, 50.0)
		insects.active = func() -> bool: return (DayNight.dark >= 0.5) == night
		camp.add_child(insects)
	var drums := SfxScatter.new()  # the shaman's ritual drums every 15-30 s while it lasts
	drums.group = "music_ritual"
	drums.interval = Vector2(15.0, 30.0)
	drums.bus = "Music"
	drums.active = func() -> bool: return Shaman.active(int(Time.get_unix_time_from_system()))
	camp.add_child(drums)
