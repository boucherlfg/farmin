## One-off: main.tscn had its own embedded copy of the crop tiles (turnip + carrot only).
## Point the Crops layer at tilesets/crops.tres so every crop has tiles.
extends SceneTree

func _init() -> void:
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.get_node("Crops").tile_set = load("res://tilesets/crops.tres")
	var ps := PackedScene.new()
	assert(ps.pack(main) == OK)
	assert(ResourceSaver.save(ps, "res://main.tscn") == OK)
	print("done")
	quit()
