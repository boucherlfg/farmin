## One-off: gives every crop its wild sprite. Run: godot --headless --path . --script res://tools/add_wild.gd
extends SceneTree

func _init() -> void:
	for id in ["turnip", "carrot", "wheat", "potato", "tomato", "corn", "pumpkin"]:
		var c: CropData = load("res://data/crops/%s.tres" % id)
		c.wild_texture = load("res://art/wild_%s.png" % id)
		assert(ResourceSaver.save(c, "res://data/crops/%s.tres" % id) == OK)
	print("wild sprites set")
	quit()
