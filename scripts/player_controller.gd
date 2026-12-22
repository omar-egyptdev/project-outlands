extends KinematicBody
const TOOL_VIEW_SCRIPT = preload("res://scripts/first_person_tool_view.gd")
const CAMPFIRE_PLACER_SCRIPT = preload("res://scripts/campfire_placer.gd")
const SURVIVAL_STATS_SCRIPT = preload("res://scripts/survival_stats.gd")
const BUILDING_PLACER_SCRIPT = preload("res://scripts/building_placer.gd")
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
var _building_placer = null
var _survival_stats = null
var _dead = false
var _footstep_timer = 0.0
func _ready():
 add_to_group("player")
 _ensure_input()
 if not OS.has_touchscreen_ui_hint():
  Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
 _ray.add_exception(self)
 _ray.collide_with_areas = true
 _tool_view = TOOL_VIEW_SCRIPT.new()
 $Head/Camera.add_child(_tool_view)
 _campfire_placer = CAMPFIRE_PLACER_SCRIPT.new()
 add_child(_campfire_placer)
 _building_placer = BUILDING_PLACER_SCRIPT.new()
 add_child(_building_placer)
 _survival_stats = SURVIVAL_STATS_SCRIPT.new()
 _survival_stats.connect("died",self,"_on_survival_died")
 add_child(_survival_stats)
func _ensure_input():
 var actions = {"move_forward":KEY_W,"move_back":KEY_S,"move_left":KEY_A,"move_right":KEY_D,"jump":KEY_SPACE,"sprint":KEY_SHIFT,"interact":KEY_E,"inventory":KEY_TAB,"crafting":KEY_C,"hotbar_1":KEY_1,"hotbar_2":KEY_2,"hotbar_3":KEY_3,"hotbar_4":KEY_4,"hotbar_5":KEY_5,"hotbar_6":KEY_6}
 for action in actions.keys():
  if not InputMap.has_action(action):
   InputMap.add_action(action)
   var key = InputEventKey.new()
   key.scancode = int(actions[action])
   InputMap.action_add_event(action,key)
func _unhandled_input(event):
 if _dead:
  if event is InputEventKey and event.pressed and not event.echo and event.scancode == KEY_R:
   get_tree().reload_current_scene()
  return
 if event.is_action_pressed("ui_cancel"):
  if _hud != null and _hud.has_method("toggle_pause_menu"):
   if _hud.is_pause_menu_visible():
    _hud.toggle_pause_menu()
   elif _hud.is_any_panel_open():
    _hud.close_active_panel()
   else:
    _hud.toggle_pause_menu()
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
 if event is InputEventKey and event.pressed and not event.echo and event.scancode == KEY_F5:
  save_game()
  get_tree().set_input_as_handled()
  return
 if event is InputEventKey and event.pressed and not event.echo and event.scancode == KEY_F9:
  load_game()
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
 if _dead:
  velocity = Vector3.ZERO
  return
 if _ui_locked:
  velocity.x = 0
  velocity.z = 0
  if not is_on_floor():
   velocity.y -= float(ProjectSettings.get_setting("physics/3d/default_gravity"))*delta
  else:
   velocity.y = 0
  velocity = move_and_slide(velocity,Vector3.UP)
  _survival_stats.advance(delta,false)
  return
 var input = Vector2(Input.get_action_strength("move_right")-Input.get_action_strength("move_left"),Input.get_action_strength("move_back")-Input.get_action_strength("move_forward"))
 if _mobile_movement.length() > 0.05:
  input = _mobile_movement
 var direction = global_transform.basis.xform(Vector3(input.x,0,input.y)).normalized()
 var wants_sprint = Input.is_action_pressed("sprint") and input.length() > 0.05 and _survival_stats.can_sprint()
 var speed = sprint_speed if wants_sprint else walk_speed
 var target = direction*speed
 velocity.x = move_toward(velocity.x,target.x,acceleration*delta)
 velocity.z = move_toward(velocity.z,target.z,acceleration*delta)
 var gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
 if not is_on_floor():
  velocity.y -= gravity*delta
 elif Input.is_action_just_pressed("jump") or _mobile_jump:
  if _survival_stats.consume_stamina(8.0):
   velocity.y = jump_velocity
 _mobile_jump = false
 _survival_stats.advance(delta,wants_sprint)
 velocity = move_and_slide(velocity,Vector3.UP)
 var horizontal_speed = Vector2(velocity.x, velocity.z).length()
 if is_on_floor() and horizontal_speed > 1.0:
  _footstep_timer -= delta
  if _footstep_timer <= 0.0:
   AudioManager.play("footstep", -10.0, rand_range(0.92, 1.08))
   _footstep_timer = 0.32 if wants_sprint else 0.46
 else:
  _footstep_timer = 0.0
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
func get_survival_summary():
 return _survival_stats.get_summary() if _survival_stats != null else ""
func restore_hunger(amount):
 return _survival_stats.restore_hunger(amount) if _survival_stats != null else 0.0
func restore_thirst(amount):
 return _survival_stats.restore_thirst(amount) if _survival_stats != null else 0.0
func is_dead():
 return _dead
func take_damage(amount):
 if _dead or _survival_stats == null:
  return 0.0
 var applied = _survival_stats.take_damage(amount)
 AudioManager.play("enemy_hit", -7.0, rand_range(0.94, 1.05))
 if _hud != null:
  _hud.show_message("You were hit for %d damage. %s" % [int(applied), _survival_stats.get_summary()])
 return applied
func get_interaction_target():
 if _ui_locked or _dead:
  return null
 return _ray.get_collider() if _ray.is_colliding() else null
func show_message(message):
 if _hud != null:
  _hud.show_message(message)
func set_mobile_movement(direction):
 if not _ui_locked and not _dead:
  _mobile_movement = direction.clamped(1.0)
func apply_mobile_look(delta):
 if _ui_locked or _dead:
  return
 rotate_y(-delta.x*0.004)
 _pitch = clamp(_pitch-delta.y*0.004,-1.48,1.48)
 _head.rotation.x = _pitch
func request_mobile_jump():
 if not _ui_locked and not _dead:
  _mobile_jump = true
func request_mobile_interact():
 if _dead:
  get_tree().reload_current_scene()
 elif not _ui_locked:
  _try_interact()
func _try_interact():
 if _ui_locked or _dead:
  return
 if _survival_stats.consume_selected_food():
  show_message("Ate food. " + _survival_stats.get_summary())
  if _hud != null:
   _hud.show_hit_feedback(true)
  return
 _ray.force_raycast_update()
 var target = get_interaction_target()
 var hit = false
 var selected_id = InventoryManager.get_selected_item_id()
 var selected_definition = InventoryManager.get_selected_item_definition()
 var build_piece = str(selected_definition.get("build_piece", ""))
 var world = get_tree().current_scene
 if world == null:
  world = get_parent()
 if target != null and selected_id == "campfire_kit" and target.is_in_group("placeable_ground"):
  hit = _campfire_placer.place_at(world,_ray.get_collision_point(),self) != null
 elif target != null and build_piece == "foundation" and target.is_in_group("placeable_ground"):
  hit = _building_placer.place_foundation(world,_ray.get_collision_point(),self) != null
 elif target != null and build_piece == "wall" and target.is_in_group("foundations"):
  hit = _building_placer.place_wall(target,_ray.get_collision_point(),self) != null
 elif target != null and build_piece == "roof" and target.is_in_group("foundations"):
  hit = _building_placer.place_roof(target,self) != null
 elif target != null and build_piece == "door" and target.is_in_group("foundations"):
  hit = _building_placer.place_door(target,_ray.get_collision_point(),self) != null
 elif target != null and target.has_method("interact"):
  if _tool_view != null:
   _tool_view.play_swing()
  hit = bool(target.interact(self))
 else:
  if selected_id == "campfire_kit":
   show_message("Aim at open terrain to place the Campfire Kit.")
  elif build_piece == "foundation":
   show_message("Aim at open terrain to place a wooden foundation.")
  elif build_piece == "wall":
   show_message("Aim at an existing foundation to attach a wall.")
  elif build_piece == "roof":
   show_message("Aim at an existing foundation to place its roof.")
  elif build_piece == "door":
   show_message("Aim at a free side of a foundation to install a door.")
  else:
   if _tool_view != null:
    _tool_view.play_swing()
   show_message("Nothing to gather here. Look for a tree, rock, or bush.")
 if _hud != null:
  _hud.show_hit_feedback(hit)
func _on_survival_died():
 _dead = true
 set_ui_locked(true)
 show_message("You died. Press R or tap USE to restart.")


func get_survival_state():
 return _survival_stats.export_state()


func validate_survival_state(data):
 return _survival_stats != null and _survival_stats.validate_state(data)


func set_survival_state(data):
 if _survival_stats == null or not _survival_stats.import_state(data):
  return false
 _dead = _survival_stats.is_dead()
 return true


func reset_after_load():
 velocity = Vector3.ZERO
 _mobile_movement = Vector2.ZERO
 _mobile_jump = false
 set_ui_locked(_dead)


func save_game():
 var saved = SaveManager.save_game(self)
 if saved:
  show_message("Game saved.")
 else:
  show_message("Save failed: " + SaveManager.last_error)
 return saved


func load_game():
 var loaded = SaveManager.load_game(self)
 if loaded:
  show_message("Game loaded.")
 else:
  show_message("Load failed: " + SaveManager.last_error)
 return loaded
