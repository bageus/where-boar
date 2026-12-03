extends RefCounted

## The clan's emblem on its tent's flags (issue: pennants): a coloured quad with the white emblem over it, on both
## faces of each flag. Spots are in the tent model's units, found from the flag vertices of each glb (the flags are
## baked into the canvas meshes, so the model stays untouched). Rebuilt on every call, so a new logo shows at once.

const ICON_DIR := "res://assets/icon/items/"
## By clan level (New, Common, Uncommon, Rare, Epic, Legendary): each spot is [centre, size, both faces].
const SPOTS: Array = [
	[[Vector3(0.8, 4.2, 2.2), 0.3, true]],
	[[Vector3(0.8, 4.2, 2.2), 0.3, true]],
	[[Vector3(2.88, 1.32, 1.85), 0.4, true]],
	[[Vector3(-1.7, 1.8, 3.99), 0.6, false], [Vector3(1.7, 1.8, 3.99), 0.6, false]],
	[[Vector3(-2.33, 3.2, 4.03), 0.62, false], [Vector3(2.33, 3.2, 4.03), 0.62, false]],
	[[Vector3(-1.76, 4.4, 0.05), 0.55, true], [Vector3(1.76, 4.4, 0.05), 0.55, true]],
]
const OFFSET := 0.07  # of each face from the flag's middle


static func apply(tent: Node3D, level: int, clan: RefCounted) -> void:
	var old: Node = tent.get_node_or_null("Emblems")
	if old:
		tent.remove_child(old)
		old.queue_free()
	var root := Node3D.new()
	root.name = "Emblems"
	tent.add_child(root)
	var back := _material(null, Color(clan.bg_color))
	var icon := _material(load(ICON_DIR + clan.icon + ".png"), Color(clan.icon_color))
	for spot: Array in SPOTS[level]:
		var size: float = spot[1]
		for face in (2 if spot[2] else 1):
			var turn := PI * face
			var base: Vector3 = spot[0]
			var dir := Vector3(sin(turn), 0.0, cos(turn))  # the face's outward direction
			for layer in 2:
				var quad := MeshInstance3D.new()
				var mesh := QuadMesh.new()
				mesh.size = Vector2.ONE * size * (1.0 if layer else 1.15)
				quad.mesh = mesh
				quad.material_override = icon if layer else back
				quad.position = base + dir * (OFFSET + 0.01 * layer)
				quad.rotation.y = turn
				quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root.add_child(quad)


static func _material(texture: Texture2D, color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.albedo_texture = texture
	material.roughness = 1.0
	if texture:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material
