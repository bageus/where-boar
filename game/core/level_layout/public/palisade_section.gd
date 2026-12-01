extends StaticBody3D

## A palisade section for planning mode (issue #53): a row of sharpened logs of mixed height with two
## binding rails, solid. Built in code so it needs no model file; shortcut: one straight 3 m length only,
## the planner rotates it to build longer walls.
const LENGTH := 3.0
const WOOD := Color(0.6, 0.36, 0.18)


func _init() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = WOOD
	material.roughness = 1.0
	var x := -LENGTH * 0.5
	var count := 0
	while x < LENGTH * 0.5:
		var height := 1.8 + 0.3 * (count % 3)
		var trunk := CylinderMesh.new()
		trunk.top_radius = 0.16
		trunk.bottom_radius = 0.18
		trunk.height = height
		trunk.radial_segments = 6
		trunk.material = material
		var node := MeshInstance3D.new()
		node.mesh = trunk
		node.position = Vector3(x + 0.16, height * 0.5, 0.0)
		add_child(node)
		x += 0.34
		count += 1
	for y in [0.5, 1.4]:
		var beam := BoxMesh.new()
		beam.size = Vector3(LENGTH, 0.1, 0.1)
		beam.material = material
		var rail := MeshInstance3D.new()
		rail.mesh = beam
		rail.position = Vector3(0.0, y, 0.1)
		add_child(rail)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(LENGTH, 2.1, 0.4)
	shape.shape = box
	shape.position = Vector3(0.0, 1.05, 0.0)
	add_child(shape)
