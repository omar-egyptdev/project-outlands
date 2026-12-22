extends Control

## Touch controls for movement, camera, jumping, gathering, inventory, and crafting.

signal move_changed(direction: Vector2)
signal look_changed(delta: Vector2)
signal jump_pressed
signal interact_pressed
signal inventory_pressed
signal crafting_pressed

const STICK_RADIUS: float = 58.0
const BUTTON_RADIUS: float = 48.0

var _left_touch_id: int = -1
var _right_touch_id: int = -1
var _right_last_position: Vector2 = Vector2.ZERO
var _left_position: Vector2 = Vector2.ZERO
var _move_direction: Vector2 = Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = DisplayServer.is_touchscreen_available()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_begin_touch(touch.index, touch.position)
		else:
			_end_touch(touch.index)
		accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		_update_touch(drag.index, drag.position)
		accept_event()


func _begin_touch(touch_id: int, position: Vector2) -> void:
	if _inside(position, _crafting_center(), BUTTON_RADIUS):
		crafting_pressed.emit()
		return

	if _inside(position, _inventory_center(), BUTTON_RADIUS):
		inventory_pressed.emit()
		return

	if _inside(position, _jump_center(), BUTTON_RADIUS):
		jump_pressed.emit()
		return

	if _inside(position, _interact_center(), BUTTON_RADIUS):
		interact_pressed.emit()
		return

	if position.x < size.x * 0.46 and _left_touch_id == -1:
		_left_touch_id = touch_id
		_left_position = position
		_update_movement(position)
		queue_redraw()
		return

	if position.x >= size.x * 0.46 and position.y < size.y - 490.0 and _right_touch_id == -1:
		_right_touch_id = touch_id
		_right_last_position = position


func _update_touch(touch_id: int, position: Vector2) -> void:
	if touch_id == _left_touch_id:
		_update_movement(position)
		queue_redraw()
	elif touch_id == _right_touch_id:
		var look_delta := position - _right_last_position
		_right_last_position = position
		look_changed.emit(look_delta)


func _end_touch(touch_id: int) -> void:
	if touch_id == _left_touch_id:
		_left_touch_id = -1
		_move_direction = Vector2.ZERO
		move_changed.emit(Vector2.ZERO)
		queue_redraw()
	elif touch_id == _right_touch_id:
		_right_touch_id = -1


func _update_movement(position: Vector2) -> void:
	var offset := (position - _left_position).limit_length(STICK_RADIUS)
	_move_direction = offset / STICK_RADIUS
	move_changed.emit(_move_direction)


func _jump_center() -> Vector2:
	return Vector2(size.x - 86.0, size.y - 105.0)


func _interact_center() -> Vector2:
	return Vector2(size.x - 86.0, size.y - 215.0)


func _inventory_center() -> Vector2:
	return Vector2(size.x - 86.0, size.y - 325.0)


func _crafting_center() -> Vector2:
	return Vector2(size.x - 86.0, size.y - 435.0)


func _inside(position: Vector2, center: Vector2, radius: float) -> bool:
	return position.distance_to(center) <= radius


func _draw() -> void:
	var stick_center := _left_position if _left_touch_id != -1 else Vector2(112.0, size.y - 132.0)
	var stick_offset := _move_direction * STICK_RADIUS

	draw_circle(stick_center, 70.0, Color(0.04, 0.07, 0.08, 0.28))
	draw_arc(stick_center, 70.0, 0.0, TAU, 48, Color(0.88, 0.94, 0.91, 0.50), 2.0)
	draw_circle(stick_center + stick_offset, 30.0, Color(0.88, 0.94, 0.91, 0.42))

	_draw_button(_crafting_center(), "CRAFT")
	_draw_button(_inventory_center(), "BAG")
	_draw_button(_interact_center(), "USE")
	_draw_button(_jump_center(), "JUMP")


func _draw_button(center: Vector2, label: String) -> void:
	draw_circle(center, BUTTON_RADIUS, Color(0.04, 0.07, 0.08, 0.42))
	draw_arc(center, BUTTON_RADIUS, 0.0, TAU, 48, Color(0.92, 0.95, 0.90, 0.62), 2.0)
	var font := ThemeDB.fallback_font
	if font != null:
		var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
		draw_string(font, center - Vector2(text_size.x * 0.5, -5.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
