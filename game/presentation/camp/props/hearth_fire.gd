extends RefCounted

## Shader flame over a disc of glowing coals (assets/fire), put into a hearth, furnace or oven of any model.

const FLAME = preload("res://assets/fire/flame.tscn")
const EMBERS = preload("res://assets/fire/embers.tres")
const BRAZIER_COALS_AT := Vector3(2.4, 0.4, 0.0)  # the brazier bowl of the campfire model, its units (#126: right)


## Lights a fire at pos (parent's units); size scales both flame and coals. Returns the fire node.
static func light(parent: Node3D, pos: Vector3, size: float, coal_radius := 0.5) -> Node3D:
	var fire := Node3D.new()
	fire.name = "HearthFire"
	fire.position = pos
	fire.scale = Vector3.ONE * size
	fire.add_child(coals_mesh(coal_radius))
	var flame: Node3D = FLAME.instantiate()
	flame.position.y = 0.02
	fire.add_child(flame)
	parent.add_child(fire)
	return fire


## A disc of glowing red coals; also put under flames that sit in the scene (campfire brazier, tavern hearth).
static func coals_mesh(radius: float) -> MeshInstance3D:
	var coals := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.05
	disc.material = EMBERS
	coals.mesh = disc
	coals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return coals


## Red coals under the scene's flames (campfire, tavern hearth) and a glowing heap over the grey stones in the
## campfire's brazier bowl.
static func dress_campfire(campfire: Node3D, flames: Array) -> void:
	for flame: Node3D in flames:
		var coals := coals_mesh(0.5 * flame.scale.x)
		coals.position = flame.position + Vector3(0.0, 0.03, 0.0)
		flame.get_parent().add_child(coals)
	var heap := MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 0.36
	dome.height = 0.24
	dome.material = EMBERS
	heap.mesh = dome
	heap.position = BRAZIER_COALS_AT
	heap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	campfire.add_child(heap)
