extends Control
## Screen-space UI: money, inventory bar, toast, shop and workshop menus.

@onready var game = owner
var font: Font = ThemeDB.fallback_font

func _process(_d: float) -> void:
	queue_redraw()

func text(pos: Vector2, s: String, size := 10, col := Color.WHITE) -> void:
	draw_string(font, pos + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.7))
	draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func _panel(title: String) -> Rect2:
	var r: Rect2 = game.shop_rect()
	draw_rect(r, Color(0.1, 0.07, 0.04, 0.92))
	draw_rect(r, Color("ffd23f"), false, 1.0)
	text(r.position + Vector2(10, 16), title, 10, Color("ffd23f"))
	return r

func _draw() -> void:
	if game == null:
		return
	var vp := get_viewport_rect().size
	var m := get_local_mouse_position()

	# top-left: money
	draw_rect(Rect2(4, 4, 60, 20), Color(0, 0, 0, 0.45))
	text(Vector2(9, 18), "$%d" % game.money, 10, Color("ffd23f"))

	# inventory bar
	var hover := -1
	for s in game.INV_SIZE:
		var r: Rect2 = game.slot_rect(s)
		draw_rect(r, Color(0, 0, 0, 0.55))
		draw_rect(r, Color("ffd23f") if s == game.slot else Color(1, 1, 1, 0.25), false, 1.0)
		text(r.position + Vector2(2, -1), str((s + 1) % 10), 7, Color(1, 1, 1, 0.7))
		var item: ItemData = game.item_at(s)
		if item == null:
			continue
		if r.has_point(m):
			hover = s
		draw_texture(item.icon, r.position + Vector2(2, 2), Color(1, 1, 1, 0.3) if s == game.drag_from else Color.WHITE)
		var label := ""
		if item.tool_kind == "can":
			label = "%d/%d" % [game.water, game.WATER_MAX]
		elif game.inventory[s].n > 1 or item.sell_price > 0:
			label = str(game.inventory[s].n)
		if label != "":
			text(r.position + Vector2(2, 28), label, 8)
	if hover >= 0:
		var hovered: ItemData = game.item_at(hover)
		var tip := hovered.display_name
		if game.shop_open and hovered.sell_price > 0:
			tip += "  -  click to sell $%d" % hovered.sell_price
		var rr: Rect2 = game.slot_rect(hover)
		var w := font.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
		text(Vector2(clampf(rr.position.x + 10 - w / 2.0, 2, vp.x - w - 2), rr.position.y - 8), tip, 9)

	# dragged item follows the cursor
	if game.drag_from >= 0 and game.item_at(game.drag_from) != null:
		draw_texture(game.item_at(game.drag_from).icon, m - Vector2(8, 8))

	# toast
	if game.toast_time > 0.0:
		var w := font.get_string_size(game.toast, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		text(Vector2((vp.x - w) / 2.0, 24), game.toast, 10)

	# shop menu: items for sale
	if game.shop_open:
		_panel("SHOP  -  seeds   (you have $%d)" % game.money)
		var tip := ""
		for i in game.menu_node.shop_items.size():
			var stock: ItemData = game.menu_node.shop_items[i]
			var r: Rect2 = game.shop_slot(i)
			var afford: bool = game.money >= stock.buy_price
			draw_rect(r, Color(0, 0, 0, 0.55))
			draw_rect(r, Color("ffd23f") if r.has_point(m) else Color(1, 1, 1, 0.25), false, 1.0)
			draw_texture(stock.icon, r.position + Vector2(2, 2), Color.WHITE if afford else Color(1, 1, 1, 0.4))
			text(r.position + Vector2(2, 28), "$%d" % stock.buy_price, 8,
				Color("ffd23f") if afford else Color(1, 0.4, 0.4))
			if r.has_point(m):
				tip = "%s  -  click to buy  (have %d)" % [stock.display_name, game.count_of(stock)]
		text(game.shop_rect().position + Vector2(10, 82), "Click an item in your bar to sell it." if tip == "" else tip, 8,
			Color(1, 1, 1, 0.7))

	# task board: requests for vegetables
	if game.board_open:
		_panel("TASK BOARD  -  deliver vegetables for cash")
		var tip := ""
		for i in game.orders.size():
			var o: Dictionary = game.orders[i]
			var r: Rect2 = game.order_row(i)
			var have: int = game.count_of(o.item)
			var ok: bool = have >= o.n
			draw_rect(r, Color(0, 0, 0, 0.55))
			draw_rect(r, Color("ffd23f") if r.has_point(m) else Color(1, 1, 1, 0.25), false, 1.0)
			draw_texture(o.item.icon, r.position + Vector2(1, 1), Color.WHITE if ok else Color(1, 1, 1, 0.55))
			text(r.position + Vector2(22, 13), "%d x %s" % [o.n, o.item.display_name], 9)
			text(r.position + Vector2(112, 13), "(have %d)" % have, 8, Color(0.5, 1, 0.5) if ok else Color(1, 1, 1, 0.6))
			text(r.position + Vector2(168, 13), "$%d" % o.reward, 9, Color("ffd23f"))
			if r.has_point(m):
				tip = "Click to deliver." if ok else "Not enough yet."
		text(game.shop_rect().position + Vector2(10, 94), "New requests show up over time." if tip == "" else tip, 8,
			Color(1, 1, 1, 0.7))

	# workshop menu: recipes
	if game.workshop_open:
		_panel("WORKSHOP  -  build tools")
		var tip := ""
		for i in game.menu_node.recipes.size():
			var rec: RecipeData = game.menu_node.recipes[i]
			var r: Rect2 = game.shop_slot(i)
			var cost := ""
			var ok := true
			for item in rec.costs:
				cost += "%d %s  " % [rec.costs[item], item.display_name.to_lower()]
				ok = ok and game.count_of(item) >= rec.costs[item]
			draw_rect(r, Color(0, 0, 0, 0.55))
			draw_rect(r, Color("ffd23f") if r.has_point(m) else Color(1, 1, 1, 0.25), false, 1.0)
			draw_texture(rec.output.icon, r.position + Vector2(2, 2), Color.WHITE if ok else Color(1, 1, 1, 0.4))
			if r.has_point(m):
				tip = "%s  -  %s" % [rec.output.display_name, cost.strip_edges()]
		text(game.shop_rect().position + Vector2(10, 82), "Hover a tool to see its cost." if tip == "" else tip, 8,
			Color(1, 1, 1, 0.7))
