## One-off: vegetables can't be sold any more; their old sell price becomes the task board base value.
extends SceneTree

func _init() -> void:
	for id in ["turnip", "carrot", "wheat", "potato", "tomato", "corn", "pumpkin"]:
		var path := "res://data/items/%s.tres" % id
		var it: ItemData = load(path)
		if it.sell_price > 0:
			it.base_value = it.sell_price
		it.sell_price = 0
		assert(ResourceSaver.save(it, path) == OK)
	print("done")
	quit()
