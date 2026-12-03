## One-time generator for the data/*.tres files. After it has run, edit the .tres files in the Inspector.
## WARNING: running it again overwrites data/ and the shop/workshop item lists.
## Run:  godot --headless --path . --script res://tools/build_data.gd
extends SceneTree

func _init() -> void:
	var items := {}
	items.hoe = _item("hoe", "Hoe", "icon_hoe", {"tool_kind": "hoe"})
	items.can = _item("can", "Watering can", "icon_can", {"tool_kind": "can"})
	items.axe = _item("axe", "Axe", "icon_axe", {"tool_kind": "axe"})
	items.wood = _item("wood", "Wood", "icon_wood", {"sell_price": 4})
	items.acorn = _item("acorn", "Acorn", "icon_acorn", {"sell_price": 2, "plants_tree": true})
	items.water_source = _item("water_source", "Water source", "water_source",
		{"place_scene": load("res://scenes/water_source.tscn")})
	items.turnip = _item("turnip", "Turnip", "icon_turnip", {"sell_price": 25})
	items.carrot = _item("carrot", "Carrot", "icon_carrot", {"sell_price": 60})

	var crops := {}
	crops.turnip = _crop("turnip", "Turnip", 3, 0, items.turnip)
	crops.carrot = _crop("carrot", "Carrot", 5, 4, items.carrot)

	items.turnip_seed = _item("turnip_seed", "Turnip seed", "icon_turnip_seed",
		{"sell_price": 5, "buy_price": 10, "crop": crops.turnip})
	items.carrot_seed = _item("carrot_seed", "Carrot seed", "icon_carrot_seed",
		{"sell_price": 10, "buy_price": 20, "crop": crops.carrot})

	var water_recipe := RecipeData.new()
	water_recipe.output = items.water_source
	water_recipe.costs = {items.wood: 10}
	_save(water_recipe, "res://data/recipes/water_source.tres")

	# hook the shop and workshop scenes up to their data
	_set_scene("res://scenes/shop.tscn", "shop_items", [items.turnip_seed, items.carrot_seed])
	_set_scene("res://scenes/workshop.tscn", "recipes", [load("res://data/recipes/water_source.tres")])
	print("data built")
	quit()

func _save(res: Resource, path: String) -> Resource:
	res.take_over_path(path)
	assert(ResourceSaver.save(res, path) == OK)
	return load(path)

func _item(id: String, display: String, icon: String, props := {}) -> ItemData:
	var it := ItemData.new()
	it.display_name = display
	it.icon = load("res://art/%s.png" % icon)
	for k in props:
		it.set(k, props[k])
	return _save(it, "res://data/items/%s.tres" % id)

func _crop(id: String, display: String, max_age: int, tile_source: int, produce: ItemData) -> CropData:
	var c := CropData.new()
	c.display_name = display
	c.max_age = max_age
	c.tile_source = tile_source
	c.produce = produce
	return _save(c, "res://data/crops/%s.tres" % id)

func _set_scene(path: String, prop: String, values: Array) -> void:
	var root: Node = (load(path) as PackedScene).instantiate()
	root.get(prop).assign(values)
	var ps := PackedScene.new()
	assert(ps.pack(root) == OK)
	assert(ResourceSaver.save(ps, path) == OK)
