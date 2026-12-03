extends CharacterBody2D
## The origin is at the player's feet; the sprite sits above it.

@export var speed := 70.0
@export var wobble_angle := 0.14  ## radians; peak tilt of the walk animation
@export var wobble_speed := 15.0  ## radians per second; how fast the steps go

var facing := Vector2i.DOWN
var frozen := false
var path: Array[Vector2] = []  ## waypoints (world positions) to walk through, set by click-to-move
var stuck_time := 0.0
var walk_time := 0.0
var work_time := 0.0
var tool_sprite: Sprite2D  ## the held item, swung while working

@onready var sprite: Sprite2D = $Sprite2D
var tex := {}

func _ready() -> void:
	for n in ["down", "up", "side"]:
		tex[n] = load("res://art/p_%s.png" % n)
	tool_sprite = Sprite2D.new()
	tool_sprite.visible = false
	add_child(tool_sprite)

func _physics_process(delta: float) -> void:
	var dir := Vector2.ZERO
	if frozen:
		path.clear()
	while not path.is_empty() and global_position.distance_to(path[0]) <= maxf(1.0, speed * delta):
		path.remove_at(0)
	if not path.is_empty():
		dir = (path[0] - global_position).normalized()
	if dir != Vector2.ZERO:
		face(Vector2i(int(signf(dir.x)), 0) if absf(dir.x) >= absf(dir.y) else Vector2i(0, int(signf(dir.y))))
	velocity = dir.normalized() * speed
	move_and_slide()
	if not path.is_empty():
		stuck_time = stuck_time + delta if get_real_velocity().length() < speed * 0.3 else 0.0
		if stuck_time > 0.4:  # blocked by something new
			path.clear()
	else:
		stuck_time = 0.0
	if _working():
		_animate_work(delta)
	else:
		_animate(delta, dir != Vector2.ZERO)
		tool_sprite.visible = false
		work_time = 0.0
		sprite.position = sprite.position.lerp(Vector2.ZERO, minf(1.0, delta * 20.0))

## Walk animation: the sprite sways side to side around the feet (the node origin).
func _animate(delta: float, walking: bool) -> void:
	if walking:
		walk_time += delta * wobble_speed
		sprite.rotation = sin(walk_time) * wobble_angle
	else:
		# ease back upright, and restart the cycle from the middle of a step
		walk_time = 0.0
		sprite.rotation = lerp_angle(sprite.rotation, 0.0, minf(1.0, delta * 20.0))

func face(f: Vector2i) -> void:
	facing = f
	sprite.texture = tex["up"] if f == Vector2i.UP else (tex["down"] if f == Vector2i.DOWN else tex["side"])
	sprite.flip_h = f == Vector2i.LEFT

## Centre of the body, used for reach checks.
func center() -> Vector2:
	return global_position + Vector2(0, -8)

## True while the game is running a timed action (tilling, chopping, planting, ...).
func _working() -> bool:
	return owner != null and "action" in owner and not owner.action.is_empty()

## Work animation: the body leans into each stroke while the held item swings toward the target.
func _animate_work(delta: float) -> void:
	work_time += delta * 13.0
	var swing := sin(work_time)  # -1 (wound up) .. 1 (stroke)
	var f := Vector2(facing)
	var item: ItemData = owner.item_at(owner.slot)
	tool_sprite.visible = item != null
	if item != null:
		tool_sprite.texture = item.icon
	var side := -1.0 if facing == Vector2i.LEFT else 1.0
	tool_sprite.flip_h = facing == Vector2i.LEFT
	tool_sprite.offset = Vector2(8.0 * side, -8)
	tool_sprite.position = Vector2(f.x * 6.0, -6.0 + f.y * 5.0)
	tool_sprite.rotation = side * (-0.5 + 0.5 * swing * 1.4) if f.x != 0.0 else (swing * 0.7)
	tool_sprite.show_behind_parent = facing == Vector2i.UP
	sprite.rotation = lerp_angle(sprite.rotation, side * 0.08 * swing, minf(1.0, delta * 20.0))
	sprite.position = f * maxf(0.0, swing) * 1.5
