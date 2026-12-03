## One-off: gives every crop its wild growth-stage sprites. Run: godot --headless --path . --script res://tools/add_wild.gd
extends SceneTree

func _init() -> void:
	for id in ["turnip", "carrot", "wheat", "potato", "tomato", "corn", "pumpkin"]:
		var c: CropData = load("res://data/crops/%s.tres" % id)
		var tex: Array[Texture2D] = []
		for stage in 3:
			tex.append(load("res://art/wild_%s_%d.png" % [id, stage]))
		c.wild_textures = tex
		assert(ResourceSaver.save(c, "res://data/crops/%s.tres" % id) == OK)
	print("wild sprites set")
	quit()
