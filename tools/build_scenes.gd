## One-time generator for the editor scenes. After it has run you edit main.tscn by hand.
## WARNING: running it again overwrites main.tscn, scenes/*.tscn and tilesets/*.tres.
## Run:  godot --headless --path . --script res://tools/build_scenes.gd
extends SceneTree

const T := 16
const W := 40
const H := 28

func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://scenes")
	DirAccess.make_dir_recursive_absolute("res://tilesets")

	var ground_ts := _ground_tileset()
	ResourceSaver.save(ground_ts, "res://tilesets/ground.tres")
	var crops_ts := _crops_tileset()
	ResourceSaver.save(crops_ts, "res://tilesets/crops.tres")

	_save(_obstacle("Tree", "res://art/tree.png", Vector2i(1, 1), "tree"), "res://scenes/tree.tscn")
	_save(_obstacle("Shop", "res://art/shop.png", Vector2i(3, 3), "shop"), "res://scenes/shop.tscn")
	_save(_obstacle("Workshop", "res://art/workshop.png", Vector2i(3, 3), "workshop"), "res://scenes/workshop.tscn")
	_save(_obstacle("WaterSource", "res://art/water_source.png", Vector2i(1, 1), "water_source"), "res://scenes/water_source.tscn")
	_save(_player(), "res://scenes/player.tscn")
	_save(_main(ground_ts, crops_ts), "res://main.tscn")
	print("scenes built")
	quit()

func _save(root: Node, path: String) -> void:
	var ps := PackedScene.new()
	assert(ps.pack(root) == OK)
	assert(ResourceSaver.save(ps, path) == OK)

# ---------------------------------------------------------------- tilesets
func _add_tile(ts: TileSet, tex_path: String, frames := 1) -> TileData:
	var src := TileSetAtlasSource.new()
	src.texture = load(tex_path)
	src.texture_region_size = Vector2i(T, T)
	src.create_tile(Vector2i.ZERO)
	if frames > 1:
		src.set_tile_animation_columns(Vector2i.ZERO, 0)
		src.set_tile_animation_frames_count(Vector2i.ZERO, frames)
		for f in frames:
			src.set_tile_animation_frame_duration(Vector2i.ZERO, f, 0.5)
	ts.add_source(src)
	return src.get_tile_data(Vector2i.ZERO, 0)

func _ground_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "kind")
	ts.set_custom_data_layer_type(0, TYPE_STRING)
	ts.add_physics_layer()
	# source ids must match the constants in game.gd: grass 0-2, tilled 3, wet 4, water 5
	for n in ["grass0", "grass1", "grass2"]:
		_add_tile(ts, "res://art/%s.png" % n).set_custom_data("kind", "grass")
	_add_tile(ts, "res://art/tilled.png").set_custom_data("kind", "tilled")
	_add_tile(ts, "res://art/wet.png").set_custom_data("kind", "wet")
	var water := _add_tile(ts, "res://art/water.png", 2)
	water.set_custom_data("kind", "water")
	water.add_collision_polygon(0)
	water.set_collision_polygon_points(0, 0, PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)]))
	return ts

func _crops_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	# young plants are drawn at the bottom of their sprite; lift them to the tile centre
	var lift := [5, 3, 0, 0]
	for crop in ["turnip", "carrot", "wheat", "potato", "tomato", "corn", "pumpkin"]:
		for stage in 4:
			_add_tile(ts, "res://art/%s_%d.png" % [crop, stage]).texture_origin = Vector2i(0, lift[stage])
	return ts

# ---------------------------------------------------------------- scenes
func _obstacle(nm: String, tex_path: String, size: Vector2i, kind: String) -> Node2D:
	var root := Node2D.new()
	root.name = nm
	root.set_script(load("res://scripts/obstacle.gd"))
	root.set("kind", kind)
	root.set("size", size)
	root.add_to_group("obstacle", true)
	var tex: Texture2D = load(tex_path)
	var sprite := Sprite2D.new()
	sprite.name = "Sprite2D"
	sprite.texture = tex
	sprite.centered = false
	sprite.position = Vector2(0, -tex.get_height())  # bottom of the art sits on the origin
	root.add_child(sprite)
	sprite.owner = root
	var body := StaticBody2D.new()
	body.name = "Body"
	root.add_child(body)
	body.owner = root
	var shape := CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	var rect := RectangleShape2D.new()
	rect.size = Vector2(size * T) - Vector2(2, 2)
	shape.shape = rect
	shape.position = Vector2(size.x * T / 2.0, -size.y * T / 2.0)
	body.add_child(shape)
	shape.owner = root
	return root

func _player() -> CharacterBody2D:
	var root := CharacterBody2D.new()
	root.name = "Player"
	root.set_script(load("res://scripts/player.gd"))
	var sprite := Sprite2D.new()
	sprite.name = "Sprite2D"
	sprite.texture = load("res://art/p_down.png")
	sprite.position = Vector2(0, -8)
	root.add_child(sprite)
	sprite.owner = root
	var shape := CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	var rect := RectangleShape2D.new()
	rect.size = Vector2(10, 6)
	shape.shape = rect
	shape.position = Vector2(0, -3)
	root.add_child(shape)
	shape.owner = root
	var cam := Camera2D.new()
	cam.name = "Camera2D"
	cam.position = Vector2(0, -8)
	root.add_child(cam)
	cam.owner = root
	return root

func _main(ground_ts: TileSet, crops_ts: TileSet) -> Node2D:
	var main := Node2D.new()
	main.name = "Main"
	main.set_script(load("res://scripts/game.gd"))

	var ground := TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = ground_ts
	main.add_child(ground)
	ground.owner = main

	var crops := TileMapLayer.new()
	crops.name = "Crops"
	crops.tile_set = crops_ts
	main.add_child(crops)
	crops.owner = main

	var objects := Node2D.new()
	objects.name = "Objects"
	objects.y_sort_enabled = true
	main.add_child(objects)
	objects.owner = main

	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var water := {}
	for y in H:
		for x in W:
			var d := Vector2((x - 30) / 4.5, (y - 19) / 3.2)
			var is_water := d.length() < 1.0
			if is_water:
				water[Vector2i(x, y)] = true
			var r := rng.randf()
			var grass := 0 if r < 0.6 else (1 if r < 0.9 else 2)
			ground.set_cell(Vector2i(x, y), 5 if is_water else grass, Vector2i.ZERO)

	var taken := {}
	for b in [["res://scenes/shop.tscn", Vector2i(12, 3)], ["res://scenes/workshop.tscn", Vector2i(16, 3)]]:
		var inst: Node2D = load(b[0]).instantiate()
		inst.position = Vector2(b[1].x * T, (b[1].y + 3) * T)
		objects.add_child(inst, true)
		inst.owner = main
		for y in 3:
			for x in 3:
				taken[b[1] + Vector2i(x, y)] = true

	var tree_scene: PackedScene = load("res://scenes/tree.tscn")
	for y in H:
		for x in W:
			var c := Vector2i(x, y)
			if taken.has(c) or water.has(c):
				continue
			var border := x < 1 or y < 1 or x >= W - 1 or y >= H - 1
			var start_zone := x >= 2 and x <= 20 and y >= 1 and y <= 13
			if border or (not start_zone and rng.randf() < 0.07):
				var tree: Node2D = tree_scene.instantiate()
				tree.position = Vector2(x * T, (y + 1) * T)
				if border:
					tree.set("choppable", false)
				objects.add_child(tree, true)
				tree.owner = main

	var player: Node2D = load("res://scenes/player.tscn").instantiate()
	player.position = Vector2(8.5 * T, 8.5 * T + 8)
	objects.add_child(player, true)
	player.owner = main

	var cursor := Node2D.new()
	cursor.name = "Cursor"
	cursor.z_index = 10
	cursor.set_script(load("res://scripts/cursor.gd"))
	main.add_child(cursor)
	cursor.owner = main

	var hud := CanvasLayer.new()
	hud.name = "HUD"
	main.add_child(hud)
	hud.owner = main
	var ui := Control.new()
	ui.name = "UI"
	ui.set_script(load("res://scripts/hud.gd"))
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(ui)
	ui.owner = main
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return main
