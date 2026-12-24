extends Control

## Heading strip with a gold marker for the current objective.
var player = null

func _process(_delta):
	update()

func _objective():
	var here = player.global_transform.origin
	var chapter = ProgressionManager.chapter
	var best = null
	if chapter == 6:
		for page in get_tree().get_nodes_in_group("journal_pages"):
			var spot = page.global_transform.origin
			if page.visible and (best == null or here.distance_to(spot) < here.distance_to(best)):
				best = spot
	elif chapter == 7 or chapter == 8:
		for beacon in get_tree().get_nodes_in_group("beacon"):
			best = beacon.global_transform.origin
	return best

func _draw():
	if player == null or not is_instance_valid(player):
		return
	var font = get_font("font", "Label")
	var half = rect_size.x / 2.0
	draw_rect(Rect2(Vector2.ZERO, rect_size), Color(0.04, 0.07, 0.08, 0.55))
	draw_line(Vector2(half, 0), Vector2(half, 7), Color.white, 2.0)
	var yaw = player.rotation.y
	var names = ["N", "E", "S", "W"]
	for i in range(4):
		var offset = wrapf(i * PI / 2.0 + yaw, -PI, PI)
		if abs(offset) < 1.5:
			draw_string(font, Vector2(half + offset / 1.5 * half - 5, 20), names[i])
	var spot = _objective()
	if spot != null:
		var d = spot - player.global_transform.origin
		var offset = clamp(wrapf(atan2(d.x, -d.z) + yaw, -PI, PI), -1.45, 1.45)
		var x = half + offset / 1.5 * half
		draw_colored_polygon(PoolVector2Array([Vector2(x, 22), Vector2(x + 6, 29), Vector2(x, 36), Vector2(x - 6, 29)]), Color(1.0, 0.78, 0.3))
		draw_string(font, Vector2(x + 10, 36), "%d m" % int(d.length()), Color(1.0, 0.85, 0.5))
