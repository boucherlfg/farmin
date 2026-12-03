## One-off: rock + pickaxe items, and the water source recipe (50 wood + 25 rock).
## Run: godot --headless --path . --script res://tools/add_rocks.gd
extends SceneTree

func _init() -> void:
	var rock := _item("rock", "Rock", "icon_rock", {"sell_price": 3})
	_item("pickaxe", "Pickaxe", "icon_pickaxe", {"tool_kind": "pickaxe"})
	var r: RecipeData = load("res://data/recipes/water_source.tres")
	r.costs = {load("res://data/items/wood.tres"): 50, rock: 25}
	assert(ResourceSaver.save(r, "res://data/recipes/water_source.tres") == OK)
	print("rocks added")
	quit()

func _item(id: String, display: String, icon: String, props := {}) -> ItemData:
	var it := ItemData.new()
	it.display_name = display
	it.icon = load("res://art/%s.png" % icon)
	for k in props:
		it.set(k, props[k])
	var path := "res://data/items/%s.tres" % id
	it.take_over_path(path)
	assert(ResourceSaver.save(it, path) == OK)
	return load(path)
