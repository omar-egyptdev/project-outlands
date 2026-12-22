extends Control
signal move_changed(direction)
signal look_changed(delta)
signal jump_pressed
signal interact_pressed
signal inventory_pressed
signal crafting_pressed
const STICK_RADIUS = 58.0
const BUTTON_RADIUS = 48.0
var _left_id = -1
var _right_id = -1
var _right_last = Vector2.ZERO
var _left_origin = Vector2.ZERO
var _move = Vector2.ZERO
func _ready():
 anchor_right = 1
 anchor_bottom = 1
 mouse_filter = Control.MOUSE_FILTER_STOP
 visible = OS.has_touchscreen_ui_hint()
func _gui_input(event):
 if event is InputEventScreenTouch:
  if event.pressed:
   _begin(event.index,event.position)
  else:
   _end(event.index)
  accept_event()
 elif event is InputEventScreenDrag:
  _drag(event.index,event.position)
  accept_event()
func _begin(id,pos):
 if _inside(pos,_craft_center()):
  emit_signal("crafting_pressed")
 elif _inside(pos,_bag_center()):
  emit_signal("inventory_pressed")
 elif _inside(pos,_jump_center()):
  emit_signal("jump_pressed")
 elif _inside(pos,_use_center()):
  emit_signal("interact_pressed")
 elif pos.x < rect_size.x*0.46 and _left_id == -1:
  _left_id=id
  _left_origin=pos
  _set_move(pos)
  update()
 elif pos.x >= rect_size.x*0.46 and pos.y < rect_size.y-490 and _right_id == -1:
  _right_id=id
  _right_last=pos
func _drag(id,pos):
 if id == _left_id:
  _set_move(pos)
  update()
 elif id == _right_id:
  var d=pos-_right_last
  _right_last=pos
  emit_signal("look_changed",d)
func _end(id):
 if id == _left_id:
  _left_id=-1
  _move=Vector2.ZERO
  emit_signal("move_changed",Vector2.ZERO)
  update()
 elif id == _right_id:
  _right_id=-1
func _set_move(pos):
 _move=(pos-_left_origin).clamped(STICK_RADIUS)/STICK_RADIUS
 emit_signal("move_changed",_move)
func _jump_center():
 return Vector2(rect_size.x-86,rect_size.y-105)
func _use_center():
 return Vector2(rect_size.x-86,rect_size.y-215)
func _bag_center():
 return Vector2(rect_size.x-86,rect_size.y-325)
func _craft_center():
 return Vector2(rect_size.x-86,rect_size.y-435)
func _inside(pos,center):
 return pos.distance_to(center)<=BUTTON_RADIUS
func _draw():
 var center=_left_origin if _left_id!=-1 else Vector2(112,rect_size.y-132)
 draw_circle(center,70,Color(0.04,0.07,0.08,0.28))
 draw_arc(center,70,0,TAU,48,Color(0.88,0.94,0.91,0.5),2)
 draw_circle(center+_move*STICK_RADIUS,30,Color(0.88,0.94,0.91,0.42))
 _button(_craft_center(),"CRAFT")
 _button(_bag_center(),"BAG")
 _button(_use_center(),"USE")
 _button(_jump_center(),"JUMP")
func _button(center,label):
 draw_circle(center,BUTTON_RADIUS,Color(0.04,0.07,0.08,0.42))
 draw_arc(center,BUTTON_RADIUS,0,TAU,48,Color(0.92,0.95,0.90,0.62),2)
 var font=get_font("font")
 if font!=null:
  var size=font.get_string_size(label)
  draw_string(font,center-Vector2(size.x*0.5,-5),label,Color(1, 1, 1, 1))
