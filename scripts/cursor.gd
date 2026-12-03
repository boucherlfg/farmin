extends Node2D
## Outline on the tile under the mouse (white = in reach, red = too far).

@onready var game := get_parent()

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	var t: Vector2i = game.target_tile()
	if game.ground_kind(t) == game.Kind.NONE:
		return
	var col := Color(1, 1, 1, 0.9) if game.in_reach(t) else Color(1, 0.3, 0.3, 0.5)
	draw_rect(Rect2(Vector2(t) * 16, Vector2(16, 16)), col, false)
