## One-off: removes the Shop from main.tscn and adds "3 vegetables -> 1 seed" recipes to the Workshop.
## Run: godot --headless --path . --script res://tools/shop_to_workshop.gd
extends SceneTree

func _init() -> void:
	var recipes: Array[RecipeData] = [load("res://data/recipes/water_source.tres")]
	for id in ["turnip", "carrot", "wheat", "potato", "tomato", "corn", "pumpkin"]:
		var r := RecipeData.new()
		r.output = load("res://data/items/%s_seed.tres" % id)
		r.costs = {load("res://data/items/%s.tres" % id): 3}
		var path := "res://data/recipes/%s_seed.tres" % id
		r.take_over_path(path)
		assert(ResourceSaver.save(r, path) == OK)
		recipes.append(load(path))
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	var shop := main.get_node("Objects/Shop")
	shop.get_parent().remove_child(shop)
	shop.free()
	main.get_node("Objects/Workshop").recipes.assign(recipes)
	var ps := PackedScene.new()
	assert(ps.pack(main) == OK)
	assert(ResourceSaver.save(ps, "res://main.tscn") == OK)
	DirAccess.remove_absolute("res://scenes/shop.tscn")
	print("done")
	quit()
