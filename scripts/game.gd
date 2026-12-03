extends Node2D
## Little Farm - rules and state. The world itself (tiles, trees, buildings, player)
## lives in main.tscn and is edited in the Godot editor. The HUD is drawn by hud.gd.

const T := 16
const WATER_MAX := 8
const GROW_TIME := Vector2(20.0, 45.0)  ## seconds per growth stage (only while the soil is wet)
const DRY_TIME := Vector2(20.0, 45.0)  ## seconds until wet soil dries out
const BARE_TIME := Vector2(60.0, 75.0)  ## seconds until unplanted tilled soil turns back into grass
const MAX_TREES := 300  ## sprouts and young trees count too
const SPROUT_SPAWN_TIME := Vector2(60.0, 120.0)  ## seconds between wild sprouts
const MAX_BOULDERS := 150  ## hard limit
const BOULDER_SPAWN_TIME := Vector2(60.0, 120.0)  ## seconds between new boulders
const START_BOULDERS := 3
## Seconds an action takes (stand still while it runs; moving or switching items cancels it).
## Trees and boulders take their time from their PropData (data/props/).
const ACTION_TIME := {"till": 0.5, "water": 0.5, "refill": 0.6, "plant": 0.6, "place": 0.9,
		"harvest": 0.7, "forage": 0.9}
const ORDER_COUNT := 3  ## requests on the task board
const REACH := 3.0  ## tiles
const MAX_WILD := 24  ## wild plants on the map at once
const WILD_SPAWN_TIME := Vector2(15.0, 35.0)  ## seconds between new wild plants
const WILD_STAGE_TIME := Vector2(40.0, 80.0)  ## seconds per growth stage of a wild plant (3 stages)
const WILD_SEEDS_YIELD := Vector2i(1, 3)  ## seeds gained from one wild plant (min, max)
const INV_SIZE := 10

# Tile source ids in tilesets/ground.tres (grass variants are 0-2, water is 5)
const SRC_TILLED := 3
const SRC_WET := 4

enum Kind { NONE, GRASS, TILLED, WET, WATER }

# Items, crops and recipes live in data/*.tres. The shop's stock and the workshop's
# recipes are set on the Shop / Workshop nodes (see scripts/obstacle.gd).
const HOE := preload("res://data/items/hoe.tres")
const CAN := preload("res://data/items/can.tres")
const AXE := preload("res://data/items/axe.tres")
const PICKAXE := preload("res://data/items/pickaxe.tres")

## Seeds whose crops also grow wild (foraging a plant gives its produce, sometimes a seed).
const WILD_SEEDS := [
	preload("res://data/items/turnip_seed.tres"), preload("res://data/items/carrot_seed.tres"),
	preload("res://data/items/wheat_seed.tres"), preload("res://data/items/potato_seed.tres"),
	preload("res://data/items/tomato_seed.tres"), preload("res://data/items/corn_seed.tres"),
	preload("res://data/items/pumpkin_seed.tres")]

const TREE_SCENE := preload("res://scenes/tree.tscn")
const BOULDER_SCENE := preload("res://scenes/boulder.tscn")

@onready var ground: TileMapLayer = $Ground
@onready var crop_layer: TileMapLayer = $Crops
@onready var player = $Objects/Player

var crops := {}  ## Vector2i -> {"crop": CropData, "age": int, "timer": float}
var wild := {}  ## Vector2i -> {"seed": ItemData, "sprite": Sprite2D, "stage": int, "timer": float}
var wild_node: Node2D
var wild_timer := 0.0
var boulder_timer := randf_range(BOULDER_SPAWN_TIME.x, BOULDER_SPAWN_TIME.y)
var sprout_timer := randf_range(SPROUT_SPAWN_TIME.x, SPROUT_SPAWN_TIME.y)
var bare_timers := {}  ## Vector2i -> seconds until that unplanted tilled tile reverts to grass
var wet_timers := {}  ## Vector2i -> seconds until that wet tile dries
var obstacles := {}  ## Vector2i -> obstacle node (trees, shop, workshop, ...)

var slot := 0
var drag_from := -1   ## inventory slot currently being dragged, or -1
var money := 0
var water := WATER_MAX
## Stacks of {"item": ItemData, "n": int}. Empty stacks are removed, so only items you own show up.
var inventory: Array[Dictionary] = [
	{"item": HOE, "n": 1}, {"item": CAN, "n": 1}, {"item": AXE, "n": 1}, {"item": PICKAXE, "n": 1}]

var workshop_open := false
var action := {}  ## the action in progress: {"t", "dur", "tile", "slot", "pos"}; empty when idle
var board_open := false
var orders: Array[Dictionary] = []  ## {"item": ItemData, "n": int, "reward": int}
var menu_node: Node  ## the Workshop or TaskBoard node that is currently open
var toast := ""
var toast_time := 0.0

func _ready() -> void:
	for n in get_tree().get_nodes_in_group("obstacle"):
		for t in n.tiles():
			obstacles[t] = n
	for t in ground.get_used_cells_by_id(SRC_TILLED) + ground.get_used_cells_by_id(SRC_WET):  # painted in the editor
		bare_timers[t] = _roll(BARE_TIME)
	for t in ground.get_used_cells_by_id(SRC_WET):
		wet_timers[t] = randf_range(DRY_TIME.x, DRY_TIME.y)
	# keep the camera inside whatever map you painted
	var r := ground.get_used_rect()
	var cam: Camera2D = player.get_node("Camera2D")
	cam.limit_left = r.position.x * T
	cam.limit_top = r.position.y * T
	cam.limit_right = r.end.x * T
	cam.limit_bottom = r.end.y * T
	wild_node = Node2D.new()
	wild_node.name = "Wild"
	add_child(wild_node)
	move_child(wild_node, crop_layer.get_index() + 1)  # above the ground, below the objects
	for i in ORDER_COUNT:
		orders.append(_new_order())
	for i in START_BOULDERS:
		_spawn_boulder()
	for i in MAX_WILD / 2:
		_spawn_wild_plant(randi_range(0, 2))
	say("Forage wild plants for seeds. 1-0 pick item, left click use, right click walk.", 5.0)

func _process(delta: float) -> void:
	toast_time = maxf(0.0, toast_time - delta)
	player.frozen = menu_open()
	_tick_soil(delta)
	_tick_action(delta)
	sprout_timer -= delta
	if sprout_timer <= 0.0:
		sprout_timer = randf_range(SPROUT_SPAWN_TIME.x, SPROUT_SPAWN_TIME.y)
		_spawn_wild_sprout()
	wild_timer -= delta
	if wild_timer <= 0.0:
		wild_timer = randf_range(WILD_SPAWN_TIME.x, WILD_SPAWN_TIME.y)
		if wild.size() < MAX_WILD:
			_spawn_wild_plant()
	for t in wild:
		var w: Dictionary = wild[t]
		if w.stage < 2:
			w.timer -= delta
			if w.timer <= 0.0:
				w.stage += 1
				w.timer = _roll(WILD_STAGE_TIME)
				w.sprite.texture = w.seed.crop.wild_textures[w.stage]
	boulder_timer -= delta
	if boulder_timer <= 0.0:
		boulder_timer = randf_range(BOULDER_SPAWN_TIME.x, BOULDER_SPAWN_TIME.y)
		_spawn_boulder()

# ---------------------------------------------------------------- helpers
func ground_kind(c: Vector2i) -> int:
	var d := ground.get_cell_tile_data(c)
	if d == null:
		return Kind.NONE
	match d.get_custom_data("kind"):
		"grass": return Kind.GRASS
		"tilled": return Kind.TILLED
		"wet": return Kind.WET
		"water": return Kind.WATER
	return Kind.NONE

func menu_open() -> bool:
	return workshop_open or board_open

func target_tile() -> Vector2i:
	return Vector2i((get_global_mouse_position() / T).floor())

func in_reach(t: Vector2i) -> bool:
	return (Vector2(t) + Vector2(0.5, 0.5)).distance_to(player.center() / T) <= REACH

func say(msg: String, secs := 2.5) -> void:
	toast = msg
	toast_time = secs

# ---------------------------------------------------------------- input
func _unhandled_input(event: InputEvent) -> void:
	# Inventory drag & drop: press on an item to pick it up, release on a slot to move/swap it.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			for i in INV_SIZE:
				if slot_rect(i).has_point(event.position):
					if item_at(i) != null:
						drag_from = i
					return
		elif drag_from >= 0:
			var from := drag_from
			drag_from = -1
			for j in INV_SIZE:
				if slot_rect(j).has_point(event.position):
					if j == from:
						if not menu_open():
							slot = j
					else:
						move_item(from, j)
					break
			return
	if event is InputEventMouseButton and event.pressed and not menu_open() \
			and (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		slot = posmod(slot + (-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1), INV_SIZE)
		return
	if workshop_open and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var hit := shop_rect().has_point(event.position)
		for i in menu_node.recipes.size():
			if shop_slot(i).has_point(event.position):
				craft(menu_node.recipes[i])
		for i in INV_SIZE:
			if slot_rect(i).has_point(event.position):
				hit = true
		if not hit:
			workshop_open = false
		return
	if board_open and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var hit := shop_rect().has_point(event.position)
		for i in orders.size():
			if order_row(i).has_point(event.position):
				use_order(i)
		for i in INV_SIZE:
			if slot_rect(i).has_point(event.position):
				hit = true
		if not hit:
			board_open = false
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		if not menu_open():
			walk_to(target_tile())
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not menu_open() and in_reach(target_tile()):
			player.path.clear()
			var d: Vector2 = get_global_mouse_position() - player.center()
			player.face(Vector2i(signi(int(d.x)), 0) if absf(d.x) > absf(d.y) else Vector2i(0, signi(int(d.y))))
			use()
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k := (event as InputEventKey).keycode
	if menu_open():
		if k == KEY_ESCAPE or k == KEY_E or k == KEY_SPACE:
			workshop_open = false
			board_open = false
		return
	if k >= KEY_1 and k <= KEY_9:
		slot = k - KEY_1
	elif k == KEY_0:
		slot = 9

## Move the stack in slot a onto slot b (swap, or to the end if b is empty).
func move_item(a: int, b: int) -> void:
	b = mini(b, inventory.size() - 1)
	if a == b or a >= inventory.size():
		return
	var tmp := inventory[a]
	inventory[a] = inventory[b]
	inventory[b] = tmp
	if slot == a:
		slot = b
	elif slot == b:
		slot = a

func slot_rect(i: int) -> Rect2:
	var vp := get_viewport_rect().size
	return Rect2(vp.x / 2.0 - INV_SIZE * 11 + i * 22, vp.y - 26, 20, 20)

func shop_rect() -> Rect2:
	var vp := get_viewport_rect().size
	return Rect2(vp.x / 2.0 - 110, vp.y / 2.0 - 50, 220, 100)

## Slot i of a menu's list of items, laid out like the inventory bar (20px slots, 22px pitch).
func shop_slot(i: int) -> Rect2:
	return Rect2(shop_rect().position + Vector2(8 + i * 22, 28), Vector2(20, 20))

## Row i of the task board's list of requests.
func order_row(i: int) -> Rect2:
	var r := shop_rect()
	return Rect2(r.position + Vector2(6, 25 + i * 20), Vector2(r.size.x - 12, 18))

# ---------------------------------------------------------------- pathfinding
func _walkable(c: Vector2i) -> bool:
	var k := ground_kind(c)
	return k != Kind.NONE and k != Kind.WATER and not obstacles.has(c)

## Right click: walk to tile `goal` along the shortest route (A*). If the tile itself can't be
## stood on (tree, water, boulder...), walk to the closest free tile next to it instead.
func walk_to(goal: Vector2i) -> void:
	var r := ground.get_used_rect()
	if not r.has_point(goal):
		return
	var nav := AStarGrid2D.new()
	nav.region = r
	nav.cell_size = Vector2.ONE
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := Vector2i(x, y)
			nav.set_point_solid(c, not _walkable(c))
	var start := Vector2i((player.global_position / T).floor())
	if not r.has_point(start):
		return
	nav.set_point_solid(start, false)
	var goals: Array[Vector2i] = [goal]
	if not _walkable(goal):
		goals = [goal + Vector2i.UP, goal + Vector2i.DOWN, goal + Vector2i.LEFT, goal + Vector2i.RIGHT]
	var best: Array = []
	for g in goals:
		if not r.has_point(g) or nav.is_point_solid(g):
			continue
		var p := nav.get_id_path(start, g)
		if not p.is_empty() and (best.is_empty() or p.size() < best.size()):
			best = p
	player.path.clear()
	if best.size() < 2:
		return
	for i in range(1, best.size()):
		player.path.append((Vector2(best[i]) + Vector2(0.5, 0.5)) * T)

# ---------------------------------------------------------------- actions
## Left click: start the action under the cursor. It happens once its time has passed.
func use() -> void:
	if not action.is_empty():
		return
	var t := target_tile()
	var dur := _action_time(t)
	if dur <= 0.0:
		_do_use(t)
	else:
		action = {"t": 0.0, "dur": dur, "tile": t, "slot": slot, "pos": player.global_position}

## How long using the selected item on tile t takes. 0 = instant (menus, or nothing to do).
func _action_time(t: Vector2i) -> float:
	var kind := ground_kind(t)
	if kind == Kind.NONE:
		return 0.0
	var item := item_at(slot)
	if obstacles.has(t):
		var n = obstacles[t]
		match n.kind:
			"water_source":
				return ACTION_TIME.refill if item and item.tool_kind == "can" else 0.0
			"tree", "boulder":
				var workable: bool = item != null and n.prop != null and item.tool_kind == n.prop.tool_kind and n.choppable
				return n.prop.time_per_hit if workable else 0.0
		return 0.0
	if wild.has(t):
		return ACTION_TIME.forage
	if crops.has(t) and crops[t].age >= crops[t].crop.max_age:
		return ACTION_TIME.harvest
	if item == null:
		return 0.0
	match item.tool_kind:
		"hoe":
			return ACTION_TIME.till if kind == Kind.GRASS else 0.0
		"can":
			if kind == Kind.WATER:
				return ACTION_TIME.refill
			return ACTION_TIME.water if kind == Kind.TILLED and water > 0 else 0.0
		"axe", "pickaxe":
			return 0.0
	if item.place_scene or item.plants_tree:
		return ACTION_TIME.place if kind == Kind.GRASS and not crops.has(t) and not wild.has(t) else 0.0
	if item.crop and (kind == Kind.TILLED or kind == Kind.WET) and not crops.has(t):
		return ACTION_TIME.plant
	return 0.0

func _tick_action(delta: float) -> void:
	if action.is_empty():
		return
	if menu_open() or slot != action.slot or not in_reach(action.tile) or player.global_position.distance_to(action.pos) > 1.0:
		action = {}  # cancelled
		return
	action.t += delta
	if action.t >= action.dur:
		var t: Vector2i = action.tile
		action = {}
		_do_use(t)

func _do_use(t: Vector2i) -> void:
	var kind := ground_kind(t)
	if kind == Kind.NONE:
		return
	var item := item_at(slot)

	if obstacles.has(t):
		var n = obstacles[t]
		match n.kind:
			"workshop":
				workshop_open = true
				menu_node = n
			"board":
				board_open = true
				menu_node = n
			"water_source":
				if item and item.tool_kind == "can":
					water = WATER_MAX
					say("Watering can refilled.")
			"tree", "boulder":
				if item and n.prop and item.tool_kind == n.prop.tool_kind:
					hit_prop(n)
		return

	if wild.has(t):
		forage(t)
		return

	if crops.has(t) and crops[t].age >= crops[t].crop.max_age:
		harvest(t)
		return

	if item == null:
		return
	match item.tool_kind:
		"hoe":
			if kind == Kind.GRASS:
				ground.set_cell(t, SRC_TILLED, Vector2i.ZERO)
				bare_timers[t] = _roll(BARE_TIME)
		"can":
			if kind == Kind.WATER:
				water = WATER_MAX
				say("Watering can refilled.")
			elif kind == Kind.TILLED:
				if water > 0:
					ground.set_cell(t, SRC_WET, Vector2i.ZERO)
					wet_timers[t] = randf_range(DRY_TIME.x, DRY_TIME.y)
					water -= 1
				else:
					say("Out of water - refill at the pond.")
		"axe":
			pass
		_:
			var free_grass := kind == Kind.GRASS and not crops.has(t) and not wild.has(t) \
					and Vector2i((player.global_position / T).floor()) != t
			if item.place_scene:
				if free_grass:
					_place_object(item.place_scene, t)
					remove_from_slot(slot)
			elif item.plants_tree:
				if free_grass:
					if tree_count() >= MAX_TREES:
						say("The land is full of trees.")
					else:
						_plant_tree(t)
						remove_from_slot(slot)
			elif item.crop and (kind == Kind.TILLED or kind == Kind.WET) and not crops.has(t):
				bare_timers.erase(t)
				crops[t] = {"crop": item.crop, "age": 0, "timer": randf_range(GROW_TIME.x, GROW_TIME.y)}
				_show_crop(t)
				remove_from_slot(slot)

func _show_crop(t: Vector2i) -> void:
	var c: Dictionary = crops[t]
	var stage := mini(3, c.age * 3 / int(c.crop.max_age))
	crop_layer.set_cell(t, c.crop.tile_source + stage, Vector2i.ZERO)

func tree_count() -> int:
	var n := 0
	for o in get_tree().get_nodes_in_group("obstacle"):
		if o.kind == "tree" and not o.is_queued_for_deletion():
			n += 1
	return n

func _spawn_wild_sprout() -> void:
	if tree_count() >= MAX_TREES:
		return
	var r := ground.get_used_rect()
	var player_tile := Vector2i((player.global_position / T).floor())
	for attempt in 40:
		var t := Vector2i(randi_range(r.position.x, r.end.x - 1), randi_range(r.position.y, r.end.y - 1))
		if ground_kind(t) == Kind.GRASS and not obstacles.has(t) and not crops.has(t) \
				and not wild.has(t) and t != player_tile:
			_plant_tree(t)
			return

func _new_order() -> Dictionary:
	var item: ItemData = WILD_SEEDS.pick_random().crop.produce
	var n := randi_range(2, 6) if item.base_value < 50 else randi_range(1, 4)
	var reward := int(round(n * item.base_value * randf_range(1.3, 1.8) / 5.0)) * 5
	return {"item": item, "n": n, "reward": reward}

## Hand in the vegetables for request i and collect the money.
func use_order(i: int) -> void:
	var o: Dictionary = orders[i]
	if count_of(o.item) < o.n:
		say("You need %d %s." % [o.n, o.item.display_name.to_lower()])
		return
	remove_item(o.item, o.n)
	money += o.reward
	orders[i] = _new_order()
	say("Delivered! +$%d" % o.reward)

func boulder_count() -> int:
	var n := 0
	for o in get_tree().get_nodes_in_group("obstacle"):
		if o.kind == "boulder" and not o.is_queued_for_deletion():
			n += 1
	return n

func _spawn_boulder() -> void:
	if boulder_count() >= MAX_BOULDERS:
		return
	var r := ground.get_used_rect()
	var player_tile := Vector2i((player.global_position / T).floor())
	for attempt in 40:
		var t := Vector2i(randi_range(r.position.x, r.end.x - 1), randi_range(r.position.y, r.end.y - 1))
		if ground_kind(t) == Kind.GRASS and not obstacles.has(t) and not crops.has(t) \
				and not wild.has(t) and t != player_tile:
			var b: Node2D = BOULDER_SCENE.instantiate()
			b.position = Vector2(t.x * T, (t.y + 1) * T)
			$Objects.add_child(b)
			obstacles[t] = b
			return

func _spawn_wild_plant(stage := 0) -> void:
	var r := ground.get_used_rect()
	var player_tile := Vector2i((player.global_position / T).floor())
	for attempt in 40:
		var t := Vector2i(randi_range(r.position.x, r.end.x - 1), randi_range(r.position.y, r.end.y - 1))
		if ground_kind(t) == Kind.GRASS and not obstacles.has(t) and not crops.has(t) \
				and not wild.has(t) and t != player_tile:
			var seed_item := _pick_wild_seed()
			var sprite := Sprite2D.new()
			sprite.texture = seed_item.crop.wild_textures[stage]
			sprite.position = Vector2(t) * T + Vector2(T, T) / 2.0
			wild_node.add_child(sprite)
			wild[t] = {"seed": seed_item, "sprite": sprite, "stage": stage, "timer": _roll(WILD_STAGE_TIME)}
			return

## Random wild seed, weighted so that valuable crops are rarer (weight = 1 / base value).
func _pick_wild_seed() -> ItemData:
	var total := 0.0
	for sd in WILD_SEEDS:
		total += 1.0 / sd.crop.produce.base_value
	var roll := randf() * total
	for sd in WILD_SEEDS:
		roll -= 1.0 / sd.crop.produce.base_value
		if roll <= 0.0:
			return sd
	return WILD_SEEDS[0]

## Uproot a wild plant with whatever is in hand; a mature one gives seeds (not the vegetable).
func forage(t: Vector2i) -> void:
	if wild[t].stage < 2:  # not mature: just pull it up
		wild[t].sprite.queue_free()
		wild.erase(t)
		return
	var seed_item: ItemData = wild[t].seed
	var n := randi_range(WILD_SEEDS_YIELD.x, WILD_SEEDS_YIELD.y)
	if not add_item(seed_item, n):
		say("Inventory full!")
		return
	wild[t].sprite.queue_free()
	wild.erase(t)
	say("Gathered %d %s." % [n, seed_item.display_name.to_lower() + ("s" if n > 1 else "")])

func _place_object(scene: PackedScene, t: Vector2i) -> void:
	var o: Node2D = scene.instantiate()
	o.position = Vector2(t.x * T, (t.y + 1) * T)
	$Objects.add_child(o)
	for ot in o.tiles():
		obstacles[ot] = o

func craft(r: RecipeData) -> void:
	for item in r.costs:
		if count_of(item) < r.costs[item]:
			say("Not enough %s." % item.display_name.to_lower())
			return
	for item in r.costs:
		remove_item(item, r.costs[item])
	if add_item(r.output):
		say("Crafted %s." % r.output.display_name.to_lower())
	else:  # no room: give the materials back
		for item in r.costs:
			add_item(item, r.costs[item])
		say("Inventory full!")

func _plant_tree(t: Vector2i) -> void:
	var tree: Node2D = TREE_SCENE.instantiate()
	tree.stage = 0
	tree.position = Vector2(t.x * T, (t.y + 1) * T)
	$Objects.add_child(tree)
	obstacles[t] = tree

## One successful hit on a prop (tree, boulder): drops resources every time, more when it breaks.
func hit_prop(n: Node) -> void:
	var p: PropData = n.prop
	# the outer ring of trees is the world's wall
	if not n.choppable:
		n.hit()
		say("This %s is too big to %s." % [p.display_name.to_lower(), "chop"])
		return
	if n.kind == "tree" and n.stage < 2:  # saplings can be pulled up but give nothing
		for t in n.tiles():
			obstacles.erase(t)
		n.queue_free()
		say("Uprooted the sapling.")
		return
	if not add_item(p.drop, p.amount_per_hit):
		say("Inventory full!")
		return
	n.hits += 1
	var msg := "+%d %s" % [p.amount_per_hit, p.drop.display_name.to_lower()]
	if n.hits < p.hit_points:
		n.hit()
		say(msg)
		return
	for t in n.tiles():
		obstacles.erase(t)
	n.fell()
	if p.bonus_drop:
		var bonus := randi_range(p.bonus_min, p.bonus_max)
		if bonus > 0 and add_item(p.bonus_drop, bonus):
			msg += " and %d %s" % [bonus, p.bonus_drop.display_name.to_lower()]
	say(msg)

func harvest(t: Vector2i) -> void:
	var produce: ItemData = crops[t].crop.produce
	if not add_item(produce):
		say("Inventory full!")
		return
	crops.erase(t)
	crop_layer.erase_cell(t)
	bare_timers[t] = _roll(BARE_TIME)
	say("Harvested a %s!" % produce.display_name.to_lower())

func _roll(range: Vector2) -> float:
	return randf_range(range.x, range.y)

func _tick_soil(delta: float) -> void:
	# crops only grow while their soil is wet
	for t in crops:
		var c: Dictionary = crops[t]
		if wet_timers.has(t) and c.age < c.crop.max_age:
			c.timer -= delta
			if c.timer <= 0.0:
				c.age += 1
				c.timer = randf_range(GROW_TIME.x, GROW_TIME.y)
				_show_crop(t)
	# unplanted soil slowly turns back into grass
	var reverted := []
	for t in bare_timers:
		bare_timers[t] -= delta
		if bare_timers[t] <= 0.0:
			reverted.append(t)
	for t in reverted:
		bare_timers.erase(t)
		wet_timers.erase(t)
		if not crops.has(t) and ground_kind(t) in [Kind.TILLED, Kind.WET]:
			var r := randf()
			ground.set_cell(t, 0 if r < 0.6 else (1 if r < 0.9 else 2), Vector2i.ZERO)
	var dried := []
	for t in wet_timers:
		wet_timers[t] -= delta
		if wet_timers[t] <= 0.0:
			dried.append(t)
	for t in dried:
		wet_timers.erase(t)
		if ground_kind(t) == Kind.WET:
			ground.set_cell(t, SRC_TILLED, Vector2i.ZERO)

# ---------------------------------------------------------------- inventory
func item_at(i: int) -> ItemData:
	return inventory[i].item if i < inventory.size() else null

func count_of(item: ItemData) -> int:
	for st in inventory:
		if st.item == item:
			return st.n
	return 0

func add_item(item: ItemData, n := 1) -> bool:
	for st in inventory:
		if st.item == item:
			st.n += n
			return true
	if inventory.size() >= INV_SIZE:
		return false
	inventory.append({"item": item, "n": n})
	return true

func remove_item(item: ItemData, n: int) -> void:
	for i in inventory.size():
		if inventory[i].item == item:
			inventory[i].n -= n
			if inventory[i].n <= 0:
				inventory.remove_at(i)
			return

func remove_from_slot(i: int) -> void:
	inventory[i].n -= 1
	if inventory[i].n <= 0:
		inventory.remove_at(i)
