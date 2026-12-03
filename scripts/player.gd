extends CharacterBody2D
## The origin is at the player's feet; the sprite sits above it.

@export var speed := 70.0
@export var wobble_angle := 0.14  ## radians; peak tilt of the walk animation
@export var wobble_speed := 15.0  ## radians per second; how fast the steps go

var facing := Vector2i.DOWN
var frozen := false
var walk_time := 0.0

@onready var sprite: Sprite2D = $Sprite2D
var tex := {}

func _ready() -> void:
	for n in ["down", "up", "side"]:
		tex[n] = load("res://art/p_%s.png" % n)

func _physics_process(delta: float) -> void:
	var dir := Vector2.ZERO
	if not frozen:
		dir = Vector2(
			int(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))
			- int(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
			int(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))
			- int(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	if dir != Vector2.ZERO:
		face(Vector2i(signi(int(dir.x)), 0) if absf(dir.x) >= absf(dir.y) else Vector2i(0, signi(int(dir.y))))
	velocity = dir.normalized() * speed
	move_and_slide()
	_animate(delta, dir != Vector2.ZERO)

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
