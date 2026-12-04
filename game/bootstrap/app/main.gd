extends Node

## Composition root: start screen -> camp -> hunt map -> results -> camp (section 07).

const AudioBuses = preload("res://game/core/sfx/public/audio_buses.gd")
const StartScene = preload("res://game/presentation/menus/public/start_screen.tscn")
const ResultsScene = preload("res://game/presentation/menus/public/results_screen.tscn")
const PauseScene = preload("res://game/presentation/menus/public/pause_menu.tscn")
const ViewerScene = preload("res://game/presentation/menus/public/animation_viewer.tscn")
const MapScene = preload("res://game/presentation/hunt_map/public/hunt_map.tscn")
const GatherScene = preload("res://game/presentation/hunt_map/public/gather_map.tscn")
const CampScene = preload("res://game/presentation/camp/public/camp.tscn")
const BoarHitbox = preload("res://game/features/boar/public/boar_hitbox.gd")
const Sfx = preload("res://game/core/sfx/public/sfx.gd")
const UiSounds = preload("res://game/core/sfx/public/ui_sounds.gd")
const Progress = preload("res://game/features/settlement/public/progress.gd")
const Buffs = preload("res://game/features/settlement/public/buffs.gd")
const Shaman = preload("res://game/features/settlement/public/shaman.gd")
const ShopCatalog = preload("res://game/features/settlement/public/shop_catalog.gd")
const SaveStore = preload("res://game/infrastructure/save/public/save_store.gd")
const IntroScene = preload("res://game/presentation/menus/public/intro_screen.gd")
const TutorialGuide = preload("res://game/core/tutorial/public/tutorial_guide.gd")
const TutorialTexts = preload("res://game/features/settlement/public/tutorial_texts.gd")
const Planner = preload("res://game/presentation/planning/public/planner.gd")
## A layout committed with the game (Export in planning mode), used when this machine has none saved.
const SHIPPED_LAYOUT := "res://content/layouts/%s.json"

## The one screen or map shown now.
var current: Node
var save_store := SaveStore.new()
var progress: Progress
## Settings live in their own file, apart from progress (section 18).
var settings_store := _settings_store()
var settings := {"quality": "high", "fov": 80.0, "mouse_sensitivity": 0.002, "camera_motion": true, "sfx_volume": 1.0, "music_volume": 1.0, "ambience_volume": 1.0, "ui_volume": 1.0, "character": "bearded", "time_of_day": "day", "brightness": 1.0, "tutorial": true, "intro_done": false}
var _pause: CanvasLayer
## Full-screen tint over everything: black below brightness 1, additive white above.
var _dim := ColorRect.new()


static func _settings_store() -> SaveStore:
	var store := SaveStore.new()
	store.path = "user://settings.json"
	return store


func _ready() -> void:
	# Main keeps running while paused so it can unpause; screens it shows are pausable.
	process_mode = Node.PROCESS_MODE_ALWAYS
	progress = Progress.from_dict(save_store.load_data())
	var saved := settings_store.load_data()
	for key in settings:
		if saved.has(key) and typeof(saved[key]) == typeof(settings[key]):  # JSON numbers load as floats
			settings[key] = saved[key]
	SunFx.set_quality(settings["quality"])
	DayNight.set_time(settings["time_of_day"])
	Sfx.preload_all()
	_apply_volume()
	var overlay := CanvasLayer.new()
	overlay.layer = 100
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.material = CanvasItemMaterial.new()
	overlay.add_child(_dim)
	add_child(overlay)
	_apply_brightness()
	add_child(UiSounds.new())
	_pause = PauseScene.instantiate()
	add_child(_pause)
	_pause.resumed.connect(_resume)
	_pause.quit_requested.connect(_quit_to_title)
	_pause.settings_changed.connect(_on_settings_changed)
	show_start()


## Frame rate in the top-right corner (owner, 2026-10-28).
func _process(_delta: float) -> void:
	$FpsLayer/Fps.text = "FPS %d" % Engine.get_frames_per_second()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not get_tree().paused and current and current.has_node("Hunter"):
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_pause.open(settings, current.stats_text() if current.has_method("stats_text") else "", get_tree().has_group(DayNight.GROUP))


func _resume() -> void:
	_pause.hide()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _quit_to_title() -> void:
	_pause.hide()
	get_tree().paused = false
	show_start()


func _apply_volume() -> void:
	AudioBuses.apply(settings)


func _apply_brightness() -> void:
	var b: float = settings["brightness"]
	_dim.color = Color(0, 0, 0, 1.0 - b) if b < 1.0 else Color(1, 1, 1, (b - 1.0) * 0.5)
	(_dim.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_MIX if b < 1.0 else CanvasItemMaterial.BLEND_MODE_ADD


func _on_settings_changed(changed: Dictionary) -> void:
	settings = changed
	settings_store.save_data(settings)
	_apply_volume()
	_apply_brightness()
	get_tree().call_group("tutorial", "set_enabled", settings["tutorial"])
	SunFx.set_quality(settings["quality"], get_tree())
	DayNight.set_time(settings["time_of_day"], get_tree())
	if current and current.has_node("Hunter"):
		current.get_node("Hunter").apply_settings(settings)


func show_start() -> void:
	var start := StartScene.instantiate()
	_swap(start)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var slider: HSlider = start.get_node("%Brightness")
	slider.value = settings["brightness"] * 100.0
	slider.value_changed.connect(func(value: float) -> void:
		settings["brightness"] = value / 100.0
		settings_store.save_data(settings)
		_apply_brightness())
	start.get_node("%Start").pressed.connect(show_intro_or_camp)
	start.get_node("%Animations").pressed.connect(show_viewer)
	start.get_node("%PlanHunt").pressed.connect(show_planning.bind("hunt"))
	start.get_node("%PlanGather").pressed.connect(show_planning.bind("gather"))
	start.get_node("%PlanCamp").pressed.connect(show_planning.bind("camp"))


func show_viewer() -> void:
	var viewer := ViewerScene.instantiate()
	_swap(viewer)
	viewer.closed.connect(show_start)


## Planning mode (issue #29): the level with no hunter, under a free camera; Save stores its layout.
func show_planning(level_id: String) -> void:
	var level: Node3D = {"hunt": MapScene, "gather": GatherScene}.get(level_id, CampScene).instantiate()
	level.planning = true
	level.layout = _layout(level_id)
	if level_id == "camp":
		level.progress = progress
	_swap(level)
	var planner := Planner.new()
	planner.level = level
	planner.saved.connect(func(data: Dictionary) -> void:
		_layout_store(level_id).save_data(data)
		_save_shipped_layout(level_id, data))
	planner.reset_requested.connect(func() -> void:
		var store := _layout_store(level_id)
		for file_path in [store.path, store.backup_path()]:
			DirAccess.remove_absolute(file_path)
		show_planning(level_id))
	planner.reload_requested.connect(show_planning.bind(level_id))
	planner.closed.connect(show_start)
	level.add_child(planner)


## In an editor run, Save also writes the layout the game ships with (res://), so git sees it.
static func _save_shipped_layout(level_id: String, data: Dictionary) -> void:
	if not OS.has_feature("editor"):
		return
	DirAccess.make_dir_recursive_absolute(SHIPPED_LAYOUT.get_base_dir())
	var file := FileAccess.open(SHIPPED_LAYOUT % level_id, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "\t"))


static func _layout_store(level_id: String) -> SaveStore:
	var store := SaveStore.new()
	store.path = "user://layout_%s.json" % level_id
	return store


## The layout saved on this machine, else the one shipped with the game, else none.
func _layout(level_id: String) -> Dictionary:
	var data := _layout_store(level_id).load_data()
	if data.is_empty() and FileAccess.file_exists(SHIPPED_LAYOUT % level_id):
		var shipped = JSON.parse_string(FileAccess.get_file_as_string(SHIPPED_LAYOUT % level_id))
		data = shipped if shipped is Dictionary else {}
	return data


## First entry (setting "intro_done" unset): welcome and hunter choice, then the camp with its tutorial.
func show_intro_or_camp() -> void:
	if settings["intro_done"] or progress.hunts > 0:
		show_camp()
		return
	var intro := IntroScene.new()
	_swap(intro)
	intro.chosen.connect(func(kind: String) -> void:
		settings["character"] = kind
		settings["intro_done"] = true
		settings_store.save_data(settings)
		show_camp(), CONNECT_DEFERRED)


func show_camp() -> void:
	var camp := CampScene.instantiate()
	camp.progress = progress
	camp.layout = _layout("camp")
	_swap(camp)
	camp.hunter.apply_settings(settings)
	var guide := _guide(camp, "camp")
	camp.station_used.connect(func(id: String) -> void: guide.hint("station_" + id, TutorialTexts.station_steps(id)))
	camp.purchased.connect(_save)
	camp.rebuild_requested.connect(show_camp, CONNECT_DEFERRED)
	camp.hunt_requested.connect(start_hunt)
	camp.gather_requested.connect(start_gather)


func _save() -> void:
	save_store.save_data(progress.to_dict())


func _buffs() -> Array:
	return Buffs.of(progress, int(Time.get_unix_time_from_system()))


func start_hunt() -> void:
	var map := MapScene.instantiate()
	map.layout = _layout("hunt")
	map.items = progress.hunt_items()  # only the packed gear and the ridden boar's saddle (issues #15, #16)
	map.helpers = progress.helpers
	map.bird_stats = progress.bird_stats
	map.quests = progress.quests
	map.materials = progress.materials
	map.buffs = _buffs
	map.companion = progress.companion
	map.first_hunt = progress.hunts == 0
	map.hunts_done = progress.hunts
	BoarHitbox.stew_damage = 0.0
	if progress.clan and progress.clan.stew_active(int(Time.get_unix_time_from_system())):
		map.stew = progress.clan.stew_bonus()
		BoarHitbox.stew_damage = map.stew["damage"]
	if progress.blessed_until > int(Time.get_unix_time_from_system()):
		map.blessing = Shaman.HEALTH_SHARE
	map.enchanted = progress.enchanted_until > int(Time.get_unix_time_from_system())
	if progress.paint.has("mount"):
		map.mount_paint = Color(ShopCatalog.PAINTS[progress.paint["mount"]]["color"])
	map.mount_spots = progress.spots.get("mount", {}).merged(progress.spots.get("gear", {}))
	map.hunt_ended.connect(_show_results, CONNECT_DEFERRED)
	_swap(map)
	map.get_node("Hunter").apply_settings(settings)
	_watch_trip(map, "hunt")


## The gathering woods: the packed gear goes along, the finds come back like a hunt's (not counted as one).
func start_gather() -> void:
	var map := GatherScene.instantiate()
	map.layout = _layout("gather")
	map.items = progress.hunt_items()
	map.helpers = progress.helpers
	map.bird_stats = progress.bird_stats
	map.quests = progress.quests
	map.materials = progress.materials
	map.buffs = _buffs
	if progress.paint.has("mount"):
		map.mount_paint = Color(ShopCatalog.PAINTS[progress.paint["mount"]]["color"])
	map.mount_spots = progress.spots.get("mount", {}).merged(progress.spots.get("gear", {}))
	map.hunt_ended.connect(_show_results, CONNECT_DEFERRED)
	_swap(map)
	map.get_node("Hunter").apply_settings(settings)
	_watch_trip(map, "gather")


## Tutorial mode box of a level, with the mode's walkthrough; the setting is applied to it and the loot tips too.
func _guide(level: Node, mode: String) -> Node:
	var guide := TutorialGuide.new()
	level.add_child(guide)
	get_tree().call_group("tutorial", "set_enabled", settings["tutorial"])
	guide.steps(TutorialTexts.intro(mode))
	return guide


## Hunt and gathering hints: the walkthrough, then hints for events and for finds picked up with E.
func _watch_trip(map: Node, mode: String) -> void:
	var guide := _guide(map, mode)
	var hunter: Node = map.get_node("Hunter")
	hunter.bait_placed.connect(func(_bait: Node3D) -> void: guide.hint("bait", TutorialTexts.event("bait")))
	hunter.shouted.connect(func(_at: Vector3) -> void: guide.hint("shout", TutorialTexts.event("shout")))
	hunter.pit_dug.connect(func(_c: Vector3, _r: float) -> void: guide.hint("pit", TutorialTexts.event("pit")))
	hunter.downed.connect(func() -> void: guide.hint("downed", TutorialTexts.event("downed")))
	var held := [_loot_total(map)]
	hunter.interacted.connect(func() -> void:  # the map's own E handler is connected first, so the pocket is already filled
		var now := _loot_total(map)
		if now > held[0]:
			guide.hint("find", TutorialTexts.event("find"))
		held[0] = now)


static func _loot_total(map: Node) -> int:
	var total := 0
	for count: int in map.hunt.loot_counts().values():
		total += count
	return total


func _show_results(hunt: RefCounted) -> void:
	# Save point: hunt results (section 18).
	progress.add_hunt(hunt)
	_save()
	var results := ResultsScene.instantiate()
	_swap(results)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	results.show_results(hunt, progress.tusks, Progress.Trophies.names(progress.last_trophies) + Progress.Achievements.names(progress.last_achieved))
	results.get_node("%Again").pressed.connect(show_camp)


func _swap(next: Node) -> void:
	if current:
		current.queue_free()
	current = next
	next.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(next)
