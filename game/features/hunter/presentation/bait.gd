extends Node3D

## Bait on the ground (M011): calm boars within attract_radius come to eat it; it is gone after
## EAT_SECONDS of eating (owner, 2026-11-01) or when it spoils.

const ShopCatalog = preload("res://game/features/settlement/public/shop_catalog.gd")

## Seconds of eating that finish a bait; two boars eating together finish it twice as fast.
const EAT_SECONDS := 10.0

const MODELS_DIR := "res://assets/models/fruit/"
const MODELS := {
	"item_acorns": "01_acorns", "item_red_berries": "02_red_berries", "item_blueberries": "03_blueberries",
	"item_apple": "04_apple", "item_pear": "05_pear", "item_bananas": "06_bananas",
	"item_mandarin": "07_mandarin", "item_mango": "08_mango", "item_mixed_berries": "09_mixed_berries",
}

@export var item_id := "item_acorns"

var attract_radius := 12.0
var _eaten := 0.0


func _ready() -> void:
	var kind: Dictionary = ShopCatalog.ITEMS[item_id]  # pull radius and lifetime live in the shop catalog (#142)
	attract_radius = kind["pull"]
	var model: Node3D = load(MODELS_DIR + MODELS[item_id] + ".glb").instantiate()
	model.scale = Vector3.ONE * 1.5
	# The glTF import leaves vertex colours unused, so the fruit came out white.
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			(m.mesh.surface_get_material(i) as BaseMaterial3D).vertex_color_use_as_albedo = true
	add_child(model)
	get_tree().create_timer(kind["lasts"]).timeout.connect(queue_free)


## A boar standing at the bait eats delta seconds of it.
func eat(delta: float) -> void:
	_eaten += delta
	if _eaten >= EAT_SECONDS:
		queue_free()
