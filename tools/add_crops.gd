## One-off: adds wheat, potato, tomato, corn and pumpkin (data, crop tiles) and stocks them in the shop.
## Run:  godot --headless --path . --script res://tools/add_crops.gd
extends SceneTree

const T := 16
# id, name, growth steps, produce sell price, seed buy price
const NEW := [
	["wheat", "Wheat", 3, 18, 8],
	["potato", "Potato", 4, 40, 15],
	["tomato", "Tomato", 5, 70, 25],
	["corn", "Corn", 6, 90, 30],
	["pumpkin", "Pumpkin", 8, 150, 50],
]

func _init() -> void:
	# crop tiles: 4 growth stages per crop, in this order (tile_source = 4 * index)
	var order := ["turnip", "carrot", "wheat", "potato", "tomato", "corn", "pumpkin"]
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	var lift := [5, 3, 0, 0]
	for crop in order:
		for stage in 4:
			var src := TileSetAtlasSource.new()
			src.texture = load("res://art/%s_%d.png" % [crop, stage])
			src.texture_region_size = Vector2i(T, T)
			src.create_tile(Vector2i.ZERO)
			src.get_tile_data(Vector2i.ZERO, 0).texture_origin = Vector2i(0, lift[stage])
			ts.add_source(src)
	assert(ResourceSaver.save(ts, "res://tilesets/crops.tres") == OK)

	var seeds: Array[ItemData] = [load("res://data/items/turnip_seed.tres"), load("res://data/items/carrot_seed.tres")]
	for d in NEW:
		var produce := _item(d[0], d[1], "icon_" + d[0], {"sell_price": d[3]})
		var crop := CropData.new()
		crop.display_name = d[1]
		crop.max_age = d[2]
		crop.tile_source = 4 * order.find(d[0])
		crop.produce = produce
		_save(crop, "res://data/crops/%s.tres" % d[0])
		seeds.append(_item(d[0] + "_seed", d[1] + " seed", "icon_%s_seed" % d[0],
			{"sell_price": d[4] / 2, "buy_price": d[4], "crop": load("res://data/crops/%s.tres" % d[0])}))

	var root: Node = (load("res://scenes/shop.tscn") as PackedScene).instantiate()
	root.shop_items.assign(seeds)
	var ps := PackedScene.new()
	assert(ps.pack(root) == OK)
	assert(ResourceSaver.save(ps, "res://scenes/shop.tscn") == OK)
	print("crops added")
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
