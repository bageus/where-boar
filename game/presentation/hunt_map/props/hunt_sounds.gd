extends RefCounted

## Thunder in the invasion fight, insects and the quiet-phase music of the hunt map (issue #107).

const SfxScatter = preload("res://game/core/sfx/public/sfx_scatter.gd")
const AmbientMusic = preload("res://game/core/sfx/public/ambient_music.gd")


static func add(map: Node, hunt: RefCounted, music_busy: Callable) -> void:
	var thunder := SfxScatter.new()
	thunder.group = "thunder_battle"
	thunder.interval = Vector2(20.0, 40.0)
	thunder.active = func() -> bool: return hunt != null and hunt.invasion != null and hunt.invasion.started and hunt.invasion.left > 0
	map.add_child(thunder)
	var insects := SfxScatter.new()  # the hunt is always day: chirps in the grass now and then
	insects.interval = Vector2(20.0, 50.0)
	map.add_child(insects)
	var music := AmbientMusic.new()  # in the quiet phase only: the hunt music takes over after the first hit
	music.gap = Vector2(20.0, 50.0)
	music.volume_db = -14.0
	music.blocked = music_busy
	map.add_child(music)
