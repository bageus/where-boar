extends Node3D

## A place in camp the hunter uses with E: start the hunt or open a shop.

@export var station_id := ""
@export var title := ""
@export var model: PackedScene = preload("res://assets/models/buildings/Prehistoric_Bow_and_Spear_Stall.glb")
## A building or pen the hunter cannot walk through: the collision is the model's own footprint.
@export var solid := false
## A solid building the hunter can walk into (a hut): walls collide mesh-exact, the doorway stays open.
@export var walk_in := false


func _ready() -> void:
	set_model(model)
	$Label.text = title


## Shows scene as the station's building (a hut's variant, the forge once built) and fits the footprint to it.
func set_model(scene: PackedScene) -> void:
	if has_node("Model"):
		var old := get_node("Model")
		remove_child(old)
		old.queue_free()
	model = scene
	var node := model.instantiate()
	node.name = "Model"
	paint_vertex_colors(node)
	add_child(node)
	if solid:
		fit_collision($Body/Collision, node)
		var box: CollisionShape3D = $Body/Collision
		$Label.position = box.position + Vector3(0.0, (box.shape as BoxShape3D).size.y * 0.5 + 0.6, 0.0)
		box.disabled = walk_in
		if walk_in:
			add_mesh_collision($Body, node)


## Most building and furniture models are painted with vertex colours that the glTF import leaves unused (they
## would show white); switches them on. Materials are shared by every copy of a model, so once is enough.
static func paint_vertex_colors(model_root: Node) -> void:
	for mesh: MeshInstance3D in model_root.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null:
			continue
		for i in mesh.mesh.get_surface_count():
			var material := mesh.mesh.surface_get_material(i) as BaseMaterial3D
			if material and not material.albedo_texture and mesh.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR:
				material.vertex_color_use_as_albedo = true


## Gives the body one mesh-exact shape per model mesh (both faces collide, so walls hold from inside).
## A raised floor (a low wide mesh: the pavilions' deck) gets a ramp up to it, so the hunter can walk on.
static func add_mesh_collision(body: Node3D, model_root: Node3D) -> void:
	for old in body.get_children():
		if old.name.begins_with("Wall"):
			body.remove_child(old)
			old.queue_free()
	for mesh: MeshInstance3D in model_root.find_children("*", "MeshInstance3D", true, false):
		var shape := mesh.mesh.create_trimesh_shape()
		shape.backface_collision = true
		var wall := CollisionShape3D.new()
		wall.name = "Wall"
		wall.shape = shape
		wall.transform = mesh.transform
		body.add_child(wall, true)
		var box := mesh.transform * mesh.get_aabb()
		if box.size.y < 1.0 and box.position.y < 0.3 and box.end.y > 0.3 and box.size.x > 3.0:
			body.add_child(_ramp(box), true)


## A wedge from the ground in front of a raised floor up to the floor top, over the model's own steps (they stay
## a little bumpy); as wide as a doorway, with a slope of about 1 : 2.5 (0.3 m of flat ground at the foot).
static func _ramp(floor_box: AABB) -> CollisionShape3D:
	var top := floor_box.end.y
	var z_top := floor_box.end.z - top * 2.5
	var z_foot := floor_box.end.z + 0.3
	var shape := ConvexPolygonShape3D.new()
	shape.points = PackedVector3Array([Vector3(-1.3, 0.0, z_top), Vector3(1.3, 0.0, z_top), Vector3(-1.3, top, z_top), Vector3(1.3, top, z_top),
			Vector3(-1.3, 0.0, z_foot), Vector3(1.3, 0.0, z_foot)])
	var ramp := CollisionShape3D.new()
	ramp.name = "WallRamp"
	ramp.shape = shape
	return ramp


## How far the point is from the station on the ground plane: from the footprint's edge when solid
## (the hunter stands beside it, anywhere along its perimeter), else from the station's origin.
func distance_to(point: Vector3) -> float:
	if not solid:
		return global_position.distance_to(point)
	var collision: CollisionShape3D = $Body/Collision
	var local := collision.global_transform.affine_inverse() * point
	var half := (collision.shape as BoxShape3D).size * 0.5
	var outside := Vector2(maxf(absf(local.x) - half.x, 0.0), maxf(absf(local.z) - half.z, 0.0))
	return outside.length() * collision.global_transform.basis.get_scale().x


## Sizes a box shape to the bounds of the model's meshes (in the model's own space).
static func fit_collision(collision: CollisionShape3D, model_root: Node3D) -> void:
	var box := AABB()
	for mesh: MeshInstance3D in model_root.find_children("*", "MeshInstance3D", true, false):
		var local := mesh.transform * mesh.get_aabb()
		box = local if box.size == Vector3.ZERO else box.merge(local)
	var shape := BoxShape3D.new()
	shape.size = box.size
	collision.shape = shape
	collision.position = box.get_center()
