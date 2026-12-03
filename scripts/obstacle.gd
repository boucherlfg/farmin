extends Node2D
## Anything that occupies tiles: trees and the shop.
## The node's origin is the BOTTOM-LEFT corner of its footprint, so y-sorting just works.
## Place and move these in the editor (snap to the 16px grid).

@export var kind := "tree"  ## "tree", "boulder", "shop", ...
@export var size := Vector2i.ONE  ## footprint in tiles
@export var choppable := true  ## trees only
## Trees and boulders: hit points, drops, tool and time per hit (see data/props/).
@export var prop: PropData
## Shop only: the items it sells (price = the item's Buy Price).
@export var shop_items: Array[ItemData] = []
## Workshop only: what it can build.
@export var recipes: Array[RecipeData] = []
## Trees only: 0 = sprout, 1 = young tree, 2 = full-grown. Planted acorns start at 0.
@export_range(0, 2) var stage := 2

const GROW_TIME := Vector2(30.0, 60.0)  ## seconds per growth stage

var hits := 0
var grow_timer := 0.0
var _shake: Tween

func _ready() -> void:
	if prop == null and ResourceLoader.exists("res://data/props/%s.tres" % kind):
		prop = load("res://data/props/%s.tres" % kind)
	if kind != "tree":
		set_process(false)
		return
	_apply_stage()
	if stage < 2:
		grow_timer = randf_range(GROW_TIME.x, GROW_TIME.y)
	else:
		set_process(false)

func _process(delta: float) -> void:
	grow_timer -= delta
	if grow_timer <= 0.0:
		stage += 1
		_apply_stage()
		if stage < 2:
			grow_timer = randf_range(GROW_TIME.x, GROW_TIME.y)
		else:
			set_process(false)

func _apply_stage() -> void:
	var sprite: Sprite2D = $Sprite2D
	sprite.texture = load(["res://art/tree_sprout.png", "res://art/tree_young.png", "res://art/tree.png"][stage])
	sprite.position.y = -sprite.texture.get_height()
	# only a full-grown tree blocks movement
	$Body/CollisionShape2D.set_deferred("disabled", stage < 2)

func tiles() -> Array[Vector2i]:
	var origin := Vector2i((global_position / 16.0).round()) - Vector2i(0, size.y)
	var out: Array[Vector2i] = []
	for y in size.y:
		for x in size.x:
			out.append(origin + Vector2i(x, y))
	return out

## Hit animation: a quick decaying side-to-side shake with a brief white flash.
func hit() -> void:
	var sprite: Sprite2D = $Sprite2D
	if _shake:
		_shake.kill()
	_shake = create_tween().set_parallel(true)
	_shake.tween_method(func(t: float):
		sprite.position.x = sin(t * TAU * 3.0) * (1.0 - t) * 2.0
		sprite.modulate = Color.WHITE.lerp(Color(1.6, 1.6, 1.6), 1.0 - t), 0.0, 1.0, 0.3)
	_shake.chain().tween_callback(func():
		sprite.position.x = 0.0
		sprite.modulate = Color.WHITE)

## The killing blow: shake, then disappear.
func fell() -> void:
	$Body/CollisionShape2D.set_deferred("disabled", true)
	hit()
	get_tree().create_timer(0.3).timeout.connect(queue_free)
