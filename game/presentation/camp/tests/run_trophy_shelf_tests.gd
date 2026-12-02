extends SceneTree

## Trophies on shelves (issue #19): 1-3 pieces per board by size, caged rare birds, the rest stays unplaced.

const TrophyShelf = preload("res://game/presentation/camp/props/trophy_shelf.gd")
const RareBirds = preload("res://game/features/companions/public/rare_birds.gd")
const ShopCatalog = preload("res://game/features/settlement/public/shop_catalog.gd")
const Trophies = preload("res://game/features/settlement/public/trophies.gd")

var _failures := 0


func _initialize() -> void:
	var items := TrophyShelf.items({"camo_helmet": 4, "golden_cloak": 2, "zombie_boar": 3}, {"rooster": 1})
	_check(items.size() == 9, "one entry per trophy, no cage for a common bird")
	var shelf := Node3D.new()
	var left := TrophyShelf.stock(shelf, 2, items)  # boards: 3 helmets, then 1 more helmet
	_check(shelf.get_child_count() == 4 and left.size() == 5, "two boards take 3 small then 1 small")
	var big := Node3D.new()
	left = TrophyShelf.stock(big, 3, [{"id": "golden_cloak", "size": "large", "bird": false}, {"id": "golden_cloak", "size": "large", "bird": false}])
	_check(big.get_child_count() == 2 and left.is_empty(), "large pieces go one to a board")
	var rows := {}
	for piece: Node3D in shelf.get_children():
		rows[snappedf(piece.position.y, 0.01)] = rows.get(snappedf(piece.position.y, 0.01), 0) + 1
	_check(rows.values().max() <= 3, "never more than 3 on a board")
	var figure := TrophyShelf.stock(Node3D.new(), 2, [{"id": "zombie_boar", "size": "medium", "bird": false}])
	_check(figure.is_empty(), "a boar figure fits")
	var caged := TrophyShelf.items({}, {"kiwi": 2, "rooster": 1})
	_check(caged.size() == 2 and caged[0]["bird"], "caged rare birds stand on the shelf")
	var same: bool = RareBirds.BIRDS.keys().size() == Trophies.RARE_BIRDS.size() and ShopCatalog.RARE_BIRDS.size() == Trophies.RARE_BIRDS.size()
	for id: String in RareBirds.BIRDS:
		same = same and id in Trophies.RARE_BIRDS and ShopCatalog.RARE_BIRDS.has(id)
	_check(same, "rare bird ids agree between RareBirds, Trophies and ShopCatalog")
	print("trophy shelf tests: %d failures" % _failures)
	quit(_failures)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)
