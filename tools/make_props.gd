## One-off: creates data/props/*.tres. Run: godot --headless --path . --script res://tools/make_props.gd
extends SceneTree

func _init() -> void:
	var tree := PropData.new()
	tree.display_name = "Tree"
	tree.tool_kind = "axe"
	tree.hit_points = 3
	tree.time_per_hit = 0.8
	tree.drop = load("res://data/items/wood.tres")
	tree.amount_per_hit = 1
	tree.bonus_drop = load("res://data/items/acorn.tres")
	tree.bonus_min = 0
	tree.bonus_max = 2
	_save(tree, "tree")
	var boulder := PropData.new()
	boulder.display_name = "Boulder"
	boulder.tool_kind = "pickaxe"
	boulder.hit_points = 4
	boulder.time_per_hit = 1.0
	boulder.drop = load("res://data/items/rock.tres")
	boulder.amount_per_hit = 1
	_save(boulder, "boulder")
	print("props made")
	quit()

func _save(r: Resource, id: String) -> void:
	var path := "res://data/props/%s.tres" % id
	r.take_over_path(path)
	assert(ResourceSaver.save(r, path) == OK)
