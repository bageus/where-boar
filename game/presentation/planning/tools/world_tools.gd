extends RefCounted

## Planning helpers for what a level's ground makes by itself (P3-104) and for the river brush (P3-106).
## The terrain answers SCATTER, scatter_edits, scatter_count(kind) and draw_river(points, half).

const KINDS := {"stumps": "Stumps", "logs": "Logs", "trees": "Trees", "ferns": "Ferns", "bushes": "Bushes",
		"tall_grass": "Tall-grass patches", "cliffs": "Cliff walls"}


## Palette rows for the Procedural tab, one per kind the ground scatters.
static func entries(terrain: Node3D) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for kind: String in KINDS:
		rows.append({"name": "%s: %d" % [KINDS[kind], terrain.scatter_count(kind)], "kind": kind, "tab": "procedural"})
	return rows


## Changes one kind in the terrain's scatter edits: "more", "fewer", "none" or "reroll" (another random layout).
## They show when the level loads again.
static func change(terrain: Node3D, kind: String, op: String) -> void:
	var now: int = terrain.scatter_count(kind)
	var edit: Dictionary = terrain.scatter_edits.get(kind, {"seed": 0})
	var step := maxi(1, now / 4)
	match op:
		"more": edit["count"] = 1 if kind == "cliffs" else now + step
		"fewer": edit["count"] = 0 if kind == "cliffs" else maxi(now - step, 0)
		"none": edit["count"] = 0
		"reroll": edit["seed"] = int(edit["seed"]) + 1
	edit["count"] = edit.get("count", now)
	terrain.scatter_edits[kind] = edit


## The course as a line over the ground (an ImmediateMesh redrawn after every point).
static func draw_line(mesh: ImmediateMesh, points: Array[Vector2], terrain: Node3D) -> void:
	mesh.clear_surfaces()
	if points.size() < 2:
		return
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for p in points:
		mesh.surface_add_vertex(Vector3(p.x, terrain.height_at(p.x, p.y) + 0.5, p.y))
	mesh.surface_end()
