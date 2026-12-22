extends KinematicBody
const TOOL_VIEW_SCRIPT = preload("res://scripts/first_person_tool_view.gd")
const CAMPFIRE_PLACER_SCRIPT = preload("res://scripts/campfire_placer.gd")
export(float) var walk_speed = 5.0
export(float) var sprint_speed = 7.5
export(float) var jump_velocity = 4.8
export(float) var acceleration = 18.0
export(float) var mouse_sensitivity = 0.0022
onready var _head = $Head
onready var _ray = $Head/Camera/InteractionRay
var velocity = Vector3.ZERO
var _pitch = 0.0
var _hud = null
var _mobile_movement = Vector2.ZERO
var _mobile_jump = false
var _ui_locked = false
var _tool_view = null
var _campfire_placer = null
func _ready():
 _ensure_input()
 if not OS.has_touchscreen_ui_hint():
  Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
 _ray.add_exception(self)
 _tool_view = TOOL_VIEW_SCRIPT.new()
 $Head/Camera.add_child(_tool_view)
 _campfire_placer = CAMPFIRE_PLACER_SCRIPT.new()
 add_child(_campfire_placer)
func _ensure_input():
 var actions = {"move_forward":KEY_W,"move_back":KEY_S,"move_left":KEY_A,"move_right":KEY_D,"jump":KEY_SPACE,"sprint":KEY_SHIFT,"interact":KEY_E,"inventory":KEY_TAB,"crafting":KEY_C,"hotbar_1":KEY_1,"hotbar_2":KEY_2,"hotbar_3":KEY_3,"hotbar_4":KEY_4,"hotbar_5":KEY_5,"hotbar_6":KEY_6}
 for action in actions.keys():
  if not InputMap.has_action(action):
   InputMap.add_action(action)
   var key = InputEventKey.new()
   key.scancode = int(actions[action])
   InputMap.action_add_event(action,key)
func _unhandled_input(event):
 if event.is_action_pressed("ui_cancel"):
  if _ui_locked and _hud != null:
   _hud.close_active_panel()
  elif not OS.has_touchscreen_ui_hint():
   Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED)
  get_tree().set_input_as_handled()
  return
 if event.is_action_pressed("inventory") and _hud != null:
  _hud.toggle_inventory()
  get_tree().set_input_as_handled()
  return
 if event.is_action_pressed("crafting") and _hud != null:
  _hud.toggle_crafting()
  get_tree().set_input_as_handled()
  return
 if _ui_locked:
  return
 for i in range(InventoryManager.HOTBAR_SLOT_COUNT):
  if event.is_action_pressed("hotbar_%d" % (i+1)):
   InventoryManager.select_hotbar_slot(i)
   get_tree().set_input_as_handled()
   return
 if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
  rotate_y(-event.relative.x*mouse_sensitivity)
  _pitch = clamp(_pitch-event.relative.y*mouse_sensitivity,-1.48,1.48)
  _head.rotation.x = _pitch
 if event.is_action_pressed("interact"):
  _try_interact()
  get_tree().set_input_as_handled()
func _physics_process(delta):
 if _ui_locked:
  velocity.x = 0
  velocity.z = 0
  if not is_on_floor():
   velocity.y -= float(ProjectSettings.get_setting("physics/3d/default_gravity"))*delta
  else:
   velocity.y = 0
  velocity = move_and_slide(velocity,Vector3.UP)
  return
 var input = Vector2(Input.get_action_strength("move_right")-Input.get_action_strength("move_left"),Input.get_action_strength("move_back")-Input.get_action_strength("move_forward"))
 if _mobile_movement.length() > 0.05:
  input = _mobile_movement
 var direction = global_transform.basis.xform(Vector3(input.x,0,input.y)).normalized()
 var speed = sprint_speed if Input.is_action_pressed("sprint") else walk_speed
 var target = direction*speed
 velocity.x = move_toward(velocity.x,target.x,acceleration*delta)
 velocity.z = move_toward(velocity.z,target.z,acceleration*delta)
 var gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
 if not is_on_floor():
  velocity.y -= gravity*delta
 elif Input.is_action_just_pressed("jump") or _mobile_jump:
  velocity.y = jump_velocity
 _mobile_jump = false
 velocity = move_and_slide(velocity,Vector3.UP)
func set_hud(hud):
 _hud = hud
func set_ui_locked(value):
 _ui_locked = value
 _mobile_movement = Vector2.ZERO
 _mobile_jump = false
 if value:
  velocity.x = 0
  velocity.z = 0
  Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
 elif not OS.has_touchscreen_ui_hint():
  Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
func get_equipped_tool_type():
 return str(InventoryManager.get_selected_item_definition().get("tool_type",""))
func get_equipped_item_name():
 return str(InventoryManager.get_selected_item_definition().get("name","Empty"))
func get_interaction_target():
 if _ui_locked:
  return null
 return _ray.get_collider() if _ray.is_colliding() else null
func show_message(message):
 if _hud != null:
  _hud.show_message(message)
func set_mobile_movement(direction):
 if not _ui_locked:
  _mobile_movement = direction.clamped(1.0)
func apply_mobile_look(delta):
 if _ui_locked:
  return
 rotate_y(-delta.x*0.004)
 _pitch = clamp(_pitch-delta.y*0.004,-1.48,1.48)
 _head.rotation.x = _pitch
func request_mobile_jump():
 if not _ui_locked:
  _mobile_jump = true
func request_mobile_interact():
 if not _ui_locked:
  _try_interact()
func _try_interact():
 if _ui_locked:
  return
 _ray.force_raycast_update()
 var target = get_interaction_target()
 var hit = false
 if target != null and target.is_in_group("placeable_ground") and InventoryManager.get_selected_item_id() == "campfire_kit":
  if _campfire_placer != null:
   var world = get_tree().current_scene
   if world == null:
    world = get_parent()
   hit = _campfire_placer.place_at(world, _ray.get_collision_point(), self) != null
 elif target != null and target.has_method("interact"):
  if _tool_view != null:
   _tool_view.play_swing()
  hit = bool(target.interact(self))
 else:
  if InventoryManager.get_selected_item_id() == "campfire_kit":
   show_message("Aim at open terrain to place the Campfire Kit.")
  else:
   if _tool_view != null:
    _tool_view.play_swing()
   show_message("Nothing to gather here. Look for a tree, rock, or bush.")
 if _hud != null:
  _hud.show_hit_feedback(hit)
