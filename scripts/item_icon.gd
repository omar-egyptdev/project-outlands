extends Control

## Small drawn icon for an inventory item.
const COLORS = {"wood": Color(0.66, 0.43, 0.22), "stone": Color(0.62, 0.65, 0.68), "fiber": Color(0.62, 0.76, 0.3), "fiber_rope": Color(0.85, 0.72, 0.45), "berries": Color(0.88, 0.16, 0.3), "raw_meat": Color(0.85, 0.38, 0.35), "campfire_kit": Color(1.0, 0.55, 0.15)}
var item_id = ""

func set_item(id):
	item_id = id
	update()

func _draw():
	if item_id == "":
		return
	var c = rect_size / 2.0
	var wood = Color(0.6, 0.4, 0.22)
	var grey = Color(0.72, 0.75, 0.78)
	var color = COLORS.get(item_id, wood)
	if item_id in ["stone_axe", "stone_pickaxe", "stone_spear"]:
		draw_line(c + Vector2(-11, 12), c + Vector2(9, -9), wood, 4.0, true)
		var head = [Vector2(3, -13), Vector2(15, -4), Vector2(9, 1), Vector2(1, -7)]
		if item_id == "stone_pickaxe":
			head = [Vector2(-6, -12), Vector2(8, -13), Vector2(13, 6), Vector2(6, -6)]
		elif item_id == "stone_spear":
			head = [Vector2(16, -16), Vector2(12, -5), Vector2(6, -6), Vector2(5, -12)]
		var points = PoolVector2Array()
		for point in head:
			points.append(c + point)
		draw_colored_polygon(points, grey)
	elif item_id == "wood":
		for i in range(3):
			draw_rect(Rect2(c + Vector2(-13, -11 + i * 8), Vector2(26, 6)), color)
	elif item_id == "berries":
		for point in [Vector2(-6, 3), Vector2(6, 3), Vector2(0, -6)]:
			draw_circle(c + point, 6, color)
	elif item_id == "fiber":
		for i in range(5):
			draw_line(c + Vector2(0, 12), c + Vector2(-12 + i * 6, -12), color, 2.5, true)
	elif item_id == "fiber_rope":
		draw_arc(c, 10, 0, TAU, 20, color, 5.0, true)
	elif item_id.begins_with("wood_"):
		draw_rect(Rect2(c - Vector2(11, 11), Vector2(22, 22)), color)
		for i in range(3):
			draw_line(c + Vector2(-11, -5 + i * 6), c + Vector2(11, -5 + i * 6), color.darkened(0.4), 1.5)
	else:
		draw_circle(c, 11, color)
