extends SceneTree

## Beauty hut part painting (#143): a part picked on the saddle (material colours) and on the riding boar (vertex
## colours) repaints only that part, and the window shows a 3D view for each tab.

const PartPaint = preload("res://game/core/paint/public/part_paint.gd")
const BoarModel = preload("res://game/features/boar/public/boar_model.gd")
const BoarModelScene = preload("res://game/features/boar/public/boar_model.tscn")
const BoarTypes = preload("res://game/features/boar/public/boar_types.gd")
const BeautyPanel = preload("res://game/presentation/camp/hud/beauty_panel.gd")
const Progress = preload("res://game/features/settlement/public/progress.gd")
const PINK := "#ff00ff"


func _init() -> void:
	process_frame.connect(_run, CONNECT_ONE_SHOT)


func _run() -> void:
	var failures := 0
	failures += _check(_saddle_part(), "a picked saddle part gets its own colour, the rest keeps its own")
	failures += _check(_boar_part(), "a picked boar part is repainted in its vertex colours, the others stay")
	failures += _check(await _panel_views(), "every beauty tab shows a 3D view")
	print("beauty paint tests: %d failure(s)" % failures)
	quit(1 if failures else 0)


func _check(ok: bool, name: String) -> int:
	if not ok:
		push_error("FAIL: " + name)
	return 0 if ok else 1


## A ray down through the model's middle from above.
func _pick_middle(model: Node3D) -> String:
	var box := AABB()
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var part := mi.global_transform * mi.get_aabb()
		box = box.merge(part) if box.has_volume() else part
	return PartPaint.pick(model, box.get_center() + Vector3.UP * 10.0, Vector3.DOWN)


func _saddle_part() -> bool:
	var saddle: Node3D = BoarModel.Saddle.instantiate()
	root.add_child(saddle)
	var key := _pick_middle(saddle)
	PartPaint.apply(saddle, {key: PINK})
	var painted := 0
	var kept := 0
	for mi: MeshInstance3D in saddle.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var material := mi.get_active_material(s) as BaseMaterial3D
			if material == null:
				push_error("no material: %s %d %s" % [mi.name, s, mi.get_active_material(s)])
			elif material.albedo_color.to_html(false) == PINK.substr(1):
				painted += 1
			else:
				kept += 1
	saddle.free()
	return key != "" and painted >= 1 and kept >= 1


func _boar_part() -> bool:
	var boar: Node3D = BoarModelScene.instantiate()
	root.add_child(boar)
	boar.show_type(BoarTypes.ALL[0])
	var key := _pick_middle(boar)
	PartPaint.apply(boar, {key: PINK})
	var colours := {}
	for mi: MeshInstance3D in boar.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var vertex_colours: Variant = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_COLOR]
			if vertex_colours != null:
				for c: Color in vertex_colours:
					colours[c.to_html(false)] = true
	boar.free()
	return key != "" and colours.has(PINK.substr(1)) and colours.size() > 1


func _panel_views() -> bool:
	var progress := Progress.new()
	progress.mount = BoarTypes.ALL[0].id
	progress.items["item_saddle_" + progress.mount] = 1
	progress.items["item_hut"] = 1
	var panel := BeautyPanel.new()
	panel.progress = progress
	panel.hut_scene = load("res://assets/models/buildings/Burdock_Hut_Variants/01_Coral_High_Peak.glb")
	root.add_child(panel)
	var ok := true
	for tab: String in BeautyPanel.TABS:
		panel.set("_tab", tab)
		panel.open()
		await process_frame
		var views := panel.find_children("*", "SubViewportContainer", true, false)
		if views.size() != 1:
			push_error("tab %s: %d views" % [tab, views.size()])
			ok = false
	panel.free()
	return ok
