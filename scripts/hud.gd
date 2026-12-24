extends CanvasLayer
const MOBILE_CONTROLS_SCRIPT = preload("res://scripts/mobile_controls.gd")
var _player = null
var _root = null
var _inventory_label = null
var _survival_label = null
var _prompt_label = null
var _message_label = null
var _crosshair = null
var _mobile_controls = null
var _hotbar_buttons = []
var _equipped_label = null
var _inventory_overlay = null
var _inventory_window = null
var _inventory_buttons = []
var _detail_name = null
var _detail_count = null
var _detail_category = null
var _detail_description = null
var _crafting_window = null
var _craft_recipe_ids = []
var _craft_requirement_labels = []
var _craft_buttons = []
var _active_panel = ""
var _message_time = 0.0
var _feedback_time = 0.0
var _feedback_color = Color(1, 1, 1, 1)
var _pause_overlay = null
var _objective_label = null
var _story_panel = null
var _story_title = null
var _story_text = null
var _story_queue = []
const STORY = preload("res://scripts/story_data.gd")
const UI = preload("res://scripts/ui_theme.gd")
const ICON = preload("res://scripts/item_icon.gd")
const COMPASS = preload("res://scripts/compass.gd")
var _bars = {}
var _compass = null
var _flash = null
var _boss_box = null
var _boss_bar = null
var _boss_name = null

func _ready():
 pause_mode = Node.PAUSE_MODE_PROCESS
 _root = Control.new()
 _root.anchor_right = 1
 _root.anchor_bottom = 1
 _root.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(_root)
 _root.theme = UI.create()
 _create_overlays()
 _create_resource_counter()
 _create_crosshair()
 ProgressionManager.connect("objective_changed", self, "_on_objective_changed")
 _create_prompt()
 _create_message()
 _mobile_controls = MOBILE_CONTROLS_SCRIPT.new()
 _root.add_child(_mobile_controls)
 _mobile_controls.connect("inventory_pressed", self, "toggle_inventory")
 _mobile_controls.connect("crafting_pressed", self, "toggle_crafting")
 _create_hotbar()
 _create_inventory()
 _create_crafting()
 _create_pause_menu()
 _create_story_panel()
 ProgressionManager.connect("story_event", self, "show_story")
 ProgressionManager.connect("progress_changed", self, "_refresh_objective")
 InventoryManager.connect("inventory_changed", self, "_refresh_inventory")
 InventoryManager.connect("selected_slot_changed", self, "_on_selected_slot_changed")
 _refresh_inventory()

func _create_pause_menu():
 _pause_overlay = PanelContainer.new()
 _pause_overlay.visible = false
 _pause_overlay.pause_mode = Node.PAUSE_MODE_PROCESS
 _pause_overlay.anchor_left = 0.5
 _pause_overlay.anchor_right = 0.5
 _pause_overlay.anchor_top = 0.5
 _pause_overlay.anchor_bottom = 0.5
 _pause_overlay.margin_left = -190
 _pause_overlay.margin_right = 190
 _pause_overlay.margin_top = -260
 _pause_overlay.margin_bottom = 260
 var style = StyleBoxFlat.new()
 style.bg_color = Color(0.025, 0.045, 0.045, 0.97)
 style.border_color = Color(0.39, 0.53, 0.39, 0.95)
 style.set_border_width_all(2)
 style.set_corner_radius_all(6)
 style.content_margin_left = 24
 style.content_margin_right = 24
 style.content_margin_top = 22
 style.content_margin_bottom = 22
 _pause_overlay.add_stylebox_override("panel", style)
 _root.add_child(_pause_overlay)
 var column = VBoxContainer.new()
 column.alignment = VBoxContainer.ALIGN_CENTER
 _pause_overlay.add_child(column)
 var title = _make_label("PAUSED", 26, Color(0.87, 0.86, 0.69))
 title.align = Label.ALIGN_CENTER
 column.add_child(title)
 _pause_add_button(column, "RESUME", "_pause_resume")
 _pause_add_button(column, "SAVE GAME", "_pause_save")
 _pause_add_button(column, "JOURNAL", "_pause_journal")
 _pause_add_button(column, "MAIN MENU", "_pause_main_menu")
 _pause_add_button(column, "QUIT", "_pause_quit")
 var keys = _make_label("WASD move  •  Shift sprint  •  Space jump\nClick or E attack/gather  •  1-6 hotbar\nTab bag  •  C craft  •  J journal", 11, UI.TEXT)
 keys.align = Label.ALIGN_CENTER
 column.add_child(keys)

func _pause_add_button(parent, value, method):
 var button = Button.new()
 button.text = value
 button.rect_min_size = Vector2(0, 48)
 button.connect("pressed", self, method)
 parent.add_child(button)

func is_pause_menu_visible():
 return _pause_overlay != null and _pause_overlay.visible

func is_any_panel_open():
 return _active_panel != ""

func toggle_pause_menu():
 if _pause_overlay == null:
  return
 var opening = not _pause_overlay.visible
 _pause_overlay.visible = opening
 if _player != null:
  _player.set_ui_locked(opening)
 get_tree().paused = opening

func _pause_resume():
 toggle_pause_menu()

func _pause_save():
 if _player != null:
  _player.save_game()

func _pause_main_menu():
 get_tree().paused = false
 get_tree().change_scene("res://scenes/title_menu.tscn")

func _pause_quit():
 get_tree().quit()

func _make_label(value, font_size, color):
 var label = Label.new()
 label.text = value
 label.add_color_override("font_color", color)
 return label

func _bar(color, width, height):
 var bar = ProgressBar.new()
 bar.percent_visible = false
 bar.rect_min_size = Vector2(width, height)
 bar.add_stylebox_override("bg", UI.box(Color(0, 0, 0, 0.55), Color(0, 0, 0, 0), 0, 0))
 bar.add_stylebox_override("fg", UI.box(color, Color(0, 0, 0, 0), 0, 0))
 return bar

func _create_resource_counter():
 var panel = PanelContainer.new()
 panel.rect_position = Vector2(18, 18)
 panel.rect_min_size = Vector2(380, 0)
 _root.add_child(panel)
 var column = VBoxContainer.new()
 panel.add_child(column)
 _objective_label = _make_label(ProgressionManager.get_current_objective(), 12, UI.GOLD)
 _objective_label.autowrap = true
 _objective_label.rect_min_size = Vector2(350, 0)
 column.add_child(_objective_label)
 _inventory_label = _make_label("", 16, Color(0.75, 0.85, 0.72))
 column.add_child(_inventory_label)
 var vitals = PanelContainer.new()
 vitals.anchor_top = 1
 vitals.anchor_bottom = 1
 vitals.margin_left = 18
 vitals.margin_top = -150
 vitals.margin_bottom = -12
 _root.add_child(vitals)
 if OS.has_touchscreen_ui_hint():
  # Keep the bottom-left corner free for the joystick.
  vitals.anchor_top = 0
  vitals.anchor_bottom = 0
  vitals.margin_top = 130
  vitals.margin_bottom = 268
 var grid = GridContainer.new()
 grid.columns = 2
 vitals.add_child(grid)
 for entry in [["health", "HEALTH", Color(0.85, 0.24, 0.24)], ["hunger", "FOOD", Color(0.9, 0.62, 0.22)], ["thirst", "WATER", Color(0.25, 0.62, 0.9)], ["stamina", "ENERGY", Color(0.5, 0.8, 0.36)]]:
  grid.add_child(_make_label(entry[1], 12, UI.TEXT))
  _bars[entry[0]] = _bar(entry[2], 150, 18)
  grid.add_child(_bars[entry[0]])

func _create_overlays():
 _flash = ColorRect.new()
 _flash.color = Color(0.8, 0.05, 0.02, 0.0)
 _flash.anchor_right = 1
 _flash.anchor_bottom = 1
 _flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
 _root.add_child(_flash)
 _compass = COMPASS.new()
 _compass.anchor_left = 0.5
 _compass.anchor_right = 0.5
 _compass.margin_left = -180
 _compass.margin_right = 180
 _compass.margin_top = 14
 _compass.margin_bottom = 54
 _compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
 _root.add_child(_compass)
 _boss_box = VBoxContainer.new()
 _boss_box.anchor_left = 0.5
 _boss_box.anchor_right = 0.5
 _boss_box.margin_left = -220
 _boss_box.margin_right = 220
 _boss_box.margin_top = 68
 _boss_box.visible = false
 _root.add_child(_boss_box)
 _boss_name = _make_label("", 16, UI.TEXT)
 _boss_name.align = Label.ALIGN_CENTER
 _boss_box.add_child(_boss_name)
 _boss_bar = _bar(Color(0.85, 0.24, 0.2), 440, 14)
 _boss_box.add_child(_boss_bar)

func _update_overlays(delta):
 _flash.color.a = move_toward(_flash.color.a, 0.0, delta * 0.9)
 var state = _player.get_survival_state()
 for key in _bars:
  _bars[key].value = state[key]
 var shown = null
 var looked = _player.get_interaction_target()
 for enemy in get_tree().get_nodes_in_group("enemies"):
  if enemy.is_boss or enemy == looked:
   shown = enemy
 _boss_box.visible = shown != null
 if shown != null:
  _boss_name.text = shown.display_name
  _boss_bar.max_value = shown.max_health
  _boss_bar.value = shown.health

func _on_player_damaged():
 _flash.color.a = 0.4

func _create_crosshair():
 _crosshair = _make_label("+", 24, Color(1, 1, 1, 0.9))
 _crosshair.anchor_left = 0.5
 _crosshair.anchor_right = 0.5
 _crosshair.anchor_top = 0.5
 _crosshair.anchor_bottom = 0.5
 _crosshair.margin_left = -8
 _crosshair.margin_right = 8
 _crosshair.margin_top = -18
 _crosshair.margin_bottom = 18
 _crosshair.align = Label.ALIGN_CENTER
 _root.add_child(_crosshair)

func _create_prompt():
 _prompt_label = _make_label("", 16, Color(0.98, 0.96, 0.86))
 _prompt_label.anchor_left = 0.5
 _prompt_label.anchor_right = 0.5
 _prompt_label.anchor_top = 1
 _prompt_label.anchor_bottom = 1
 _prompt_label.margin_left = -310
 _prompt_label.margin_right = 310
 _prompt_label.margin_top = -170
 _prompt_label.margin_bottom = -142
 _prompt_label.align = Label.ALIGN_CENTER
 _root.add_child(_prompt_label)

func _create_message():
 _message_label = _make_label("", 16, Color(0.84, 0.94, 0.78))
 _message_label.anchor_left = 0.5
 _message_label.anchor_right = 0.5
 _message_label.anchor_top = 1
 _message_label.anchor_bottom = 1
 _message_label.margin_left = -320
 _message_label.margin_right = 320
 _message_label.margin_top = -205
 _message_label.margin_bottom = -177
 _message_label.align = Label.ALIGN_CENTER
 _message_label.visible = false
 _root.add_child(_message_label)

func _create_hotbar():
 var panel = PanelContainer.new()
 panel.anchor_left = 0.5
 panel.anchor_right = 0.5
 panel.anchor_top = 1
 panel.anchor_bottom = 1
 panel.margin_left = -254
 panel.margin_right = 254
 panel.margin_top = -126
 panel.margin_bottom = -12
 _root.add_child(panel)
 var column = VBoxContainer.new()
 panel.add_child(column)
 _equipped_label = _make_label("", 11, Color(0.85, 0.91, 0.78))
 _equipped_label.align = Label.ALIGN_CENTER
 column.add_child(_equipped_label)
 var row = HBoxContainer.new()
 row.set("custom_constants/separation", 5)
 column.add_child(row)
 for index in range(InventoryManager.HOTBAR_SLOT_COUNT):
  var button = Button.new()
  button.rect_min_size = Vector2(80, 72)
  button.toggle_mode = true
  button.focus_mode = Control.FOCUS_NONE
  button.add_font_override("font", button.get_font("font"))
  _add_icon(button)
  button.connect("pressed", self, "_on_hotbar_slot_pressed", [index])
  row.add_child(button)
  _hotbar_buttons.append(button)

func _create_controls_hint():
 var hint = _make_label("WASD Move  •  Mouse Look  •  E Gather / Eat / Drink  •  Space Jump  •  Shift Sprint  •  1–6 Hotbar  •  Tab Inventory  •  C Craft  •  J Journal", 11, Color(0.93, 0.94, 0.88, 0.70))
 hint.anchor_right = 1
 hint.margin_left = 340
 hint.margin_right = -20
 hint.margin_top = 18
 hint.margin_bottom = 42
 hint.align = Label.ALIGN_RIGHT
 _root.add_child(hint)

func _create_inventory():
 _inventory_overlay = ColorRect.new()
 _inventory_overlay.color = Color(0.015, 0.025, 0.025, 0.72)
 _inventory_overlay.anchor_right = 1
 _inventory_overlay.anchor_bottom = 1
 _inventory_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
 _inventory_overlay.visible = false
 _root.add_child(_inventory_overlay)
 _inventory_window = PanelContainer.new()
 _inventory_window.anchor_left = 0.5
 _inventory_window.anchor_right = 0.5
 _inventory_window.anchor_top = 0.5
 _inventory_window.anchor_bottom = 0.5
 _inventory_window.margin_left = -430
 _inventory_window.margin_right = 430
 _inventory_window.margin_top = -275
 _inventory_window.margin_bottom = 275
 _inventory_window.visible = false
 _root.add_child(_inventory_window)
 var layout = HBoxContainer.new()
 layout.set("custom_constants/separation", 18)
 _inventory_window.add_child(layout)
 var left = VBoxContainer.new()
 left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 layout.add_child(left)
 left.add_child(_make_label("INVENTORY", 22, Color(0.85, 0.91, 0.78)))
 left.add_child(_make_label("24 SLOTS  /  SELECT AN ITEM", 12, Color(0.67, 0.75, 0.67)))
 var grid = GridContainer.new()
 grid.columns = 6
 grid.set("custom_constants/hseparation", 7)
 grid.set("custom_constants/vseparation", 7)
 grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
 left.add_child(grid)
 for index in range(InventoryManager.SLOT_COUNT):
  var button = Button.new()
  button.rect_min_size = Vector2(82, 72)
  button.toggle_mode = true
  _add_icon(button)
  button.connect("pressed", self, "_on_inventory_slot_pressed", [index])
  grid.add_child(button)
  _inventory_buttons.append(button)
 var right = VBoxContainer.new()
 right.rect_min_size = Vector2(235, 0)
 right.set("custom_constants/separation", 10)
 layout.add_child(right)
 right.add_child(_make_label("ITEM DETAILS", 17, Color(0.85, 0.91, 0.78)))
 _detail_name = _make_label("Empty slot", 20, Color(0.98, 0.95, 0.82))
 _detail_name.autowrap = true
 right.add_child(_detail_name)
 _detail_count = _make_label("Quantity: 0", 15, Color(0.80, 0.88, 0.72))
 right.add_child(_detail_count)
 _detail_category = _make_label("—", 13, Color(0.68, 0.76, 0.68))
 right.add_child(_detail_category)
 _detail_description = _make_label("Gather materials around the island to fill your inventory.", 13, Color(0.83, 0.86, 0.80))
 _detail_description.autowrap = true
 _detail_description.size_flags_vertical = Control.SIZE_EXPAND_FILL
 right.add_child(_detail_description)
 var help = _make_label("Tools spend one durability per successful matching-tool hit and break at zero. Eat berries and drink from the spring to survive.", 12, Color(0.66, 0.73, 0.65))
 help.autowrap = true
 right.add_child(help)
 var save_button = Button.new()
 save_button.text = "SAVE GAME  [F5]"
 save_button.rect_min_size = Vector2(0, 40)
 save_button.connect("pressed", self, "_on_save_pressed")
 right.add_child(save_button)
 var journal = Button.new()
 journal.text = "JOURNAL  [J]"
 journal.rect_min_size = Vector2(0, 40)
 journal.connect("pressed", self, "open_journal")
 right.add_child(journal)
 var load_button = Button.new()
 load_button.text = "LOAD GAME  [F9]"
 load_button.rect_min_size = Vector2(0, 40)
 load_button.connect("pressed", self, "_on_load_pressed")
 right.add_child(load_button)
 var close = Button.new()
 close.text = "CLOSE  [TAB / ESC]"
 close.rect_min_size = Vector2(0, 42)
 close.connect("pressed", self, "toggle_inventory")
 right.add_child(close)

func _create_crafting():
 _crafting_window = PanelContainer.new()
 _crafting_window.anchor_left = 0.5
 _crafting_window.anchor_right = 0.5
 _crafting_window.anchor_top = 0.5
 _crafting_window.anchor_bottom = 0.5
 _crafting_window.margin_left = -390
 _crafting_window.margin_right = 390
 _crafting_window.margin_top = -255
 _crafting_window.margin_bottom = 255
 _crafting_window.visible = false
 _root.add_child(_crafting_window)
 var column = VBoxContainer.new()
 column.set("custom_constants/separation", 10)
 _crafting_window.add_child(column)
 column.add_child(_make_label("FIELD CRAFTING", 23, Color(0.88, 0.92, 0.78)))
 column.add_child(_make_label("CRAFT FROM MATERIALS IN YOUR INVENTORY", 12, Color(0.67, 0.75, 0.67)))
 var scroll = ScrollContainer.new()
 scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
 column.add_child(scroll)
 var rows = VBoxContainer.new()
 rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 scroll.add_child(rows)
 for recipe_id in RecipeDatabase.get_recipe_ids():
  var recipe = RecipeDatabase.get_recipe(recipe_id)
  _craft_recipe_ids.append(recipe_id)
  var row = HBoxContainer.new()
  rows.add_child(row)
  var info = VBoxContainer.new()
  info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  row.add_child(info)
  info.add_child(_make_label(str(recipe.get("name", recipe_id)), 16, Color(0.96, 0.94, 0.82)))
  var description = _make_label(str(recipe.get("description", "")), 12, Color(0.75, 0.80, 0.72))
  description.autowrap = true
  info.add_child(description)
  var requirements = _make_label("", 12, Color(0.78, 0.86, 0.68))
  info.add_child(requirements)
  _craft_requirement_labels.append(requirements)
  var button = Button.new()
  button.text = "CRAFT"
  button.rect_min_size = Vector2(108, 46)
  button.connect("pressed", self, "_on_craft_pressed", [recipe_id])
  row.add_child(button)
  _craft_buttons.append(button)
 var close = Button.new()
 close.text = "CLOSE  [C / ESC]"
 close.rect_min_size = Vector2(160, 40)
 close.connect("pressed", self, "toggle_crafting")
 column.add_child(close)
 _refresh_crafting()

func bind_player(player):
 _player = player
 _compass.player = player
 _player.connect("damaged", self, "_on_player_damaged")
 _mobile_controls.connect("move_changed", _player, "set_mobile_movement")
 _mobile_controls.connect("look_changed", _player, "apply_mobile_look")
 _mobile_controls.connect("jump_pressed", _player, "request_mobile_jump")
 _mobile_controls.connect("interact_pressed", _player, "request_mobile_interact")

func _process(delta):
 if _message_time > 0:
  _message_time -= delta
  if _message_time <= 0:
   _message_label.visible = false
 if _feedback_time > 0:
  _feedback_time -= delta
  _crosshair.add_color_override("font_color", Color(1, 1, 1, 0.9) if _feedback_time <= 0 else _feedback_color)
 if _player == null:
  return
 _update_overlays(delta)
 if _player.is_dead():
  _prompt_label.text = "You died. Press R or tap USE to restart."
  return
 if InventoryManager.get_selected_item_definition().get("consumable", false):
  var food_name = str(InventoryManager.get_selected_item_definition().get("name", "Food"))
  _prompt_label.text = "[E / USE] Eat " + food_name
  return
 var target = _player.get_interaction_target()
 var selected = InventoryManager.get_selected_item_id()
 var build_piece = str(InventoryManager.get_selected_item_definition().get("build_piece", ""))
 if target != null and target.is_in_group("placeable_ground") and selected == "campfire_kit":
  _prompt_label.text = "[E] Place Campfire"
 elif target != null and target.is_in_group("placeable_ground") and build_piece == "foundation":
  _prompt_label.text = "[E] Place Wood Foundation"
 elif target != null and target.is_in_group("foundations") and build_piece == "wall":
  _prompt_label.text = "[E] Attach Wood Wall"
 elif target != null and target.is_in_group("foundations") and build_piece == "roof":
  _prompt_label.text = "[E] Install Wood Roof"
 elif target != null and target.is_in_group("foundations") and build_piece == "door":
  _prompt_label.text = "[E] Install Wooden Door"
 elif target != null and target.has_method("interact"):
  var target_name = str(target.get("display_name")) if target.is_in_group("enemies") else str(target.get("display_name"))
  if target.is_in_group("doors"):
   target_name = "Wooden Door"
  if target_name == "Null" or target_name == "":
   target_name = "Campfire"
  var tool_type = str(target.get("bonus_tool_type"))
  var equipped = str(_player.get_equipped_tool_type())
  var prompt = "[E] Gather " + target_name
  if target.is_in_group("enemies"):
   prompt = "[E] Attack %s  /  %d of %d HP" % [target_name, int(target.get("health")), int(target.get("max_health"))]
  elif target.is_in_group("doors"):
   prompt = "[E] Close Wooden Door" if target.get("is_open") else "[E] Open Wooden Door"
  if target.is_in_group("campfires"):
   prompt = "[E] Add Wood / Check Fire"
  elif target.is_in_group("water_sources"):
   prompt = "[E] Drink Fresh Water"
  elif target.is_in_group("journal_pages"):
   prompt = "[E] Read journal page"
  elif target.is_in_group("beacon"):
   prompt = "[E] Inspect the beacon"
  elif tool_type != "" and equipped != tool_type:
   var id = str(target.get("recommended_tool_id"))
   prompt += "  •  " + str(ItemDatabase.get_definition(id).get("name", "matching tool")) + " improves yield"
  elif tool_type != "":
   prompt = "[E] Use " + _player.get_equipped_item_name() + " on " + target_name
  _prompt_label.text = prompt
 else:
  _prompt_label.text = ""

func _on_objective_changed(_chapter, title, description):
 if _objective_label != null:
  _objective_label.text = title.to_upper() + "\n" + description
  _refresh_objective()
 show_message("New objective: " + title)

func show_message(message):
 _message_label.text = message
 _message_label.visible = true
 _message_time = 2.8

func show_hit_feedback(did_hit):
 _feedback_color = Color(0.62, 1, 0.48, 1) if did_hit else Color(1, 0.68, 0.48, 1)
 _crosshair.add_color_override("font_color", _feedback_color)
 _feedback_time = 0.24

func toggle_inventory():
 _set_active_panel("" if _active_panel == "inventory" else "inventory")
func toggle_crafting():
 _set_active_panel("" if _active_panel == "crafting" else "crafting")
func close_active_panel():
 _set_active_panel("")
func _set_active_panel(panel_id):
 _active_panel = panel_id
 _inventory_overlay.visible = panel_id != ""
 _inventory_window.visible = panel_id == "inventory"
 _crafting_window.visible = panel_id == "crafting"
 _mobile_controls.visible = OS.has_touchscreen_ui_hint() and panel_id == ""
 if panel_id == "inventory":
  _refresh_inventory()
 elif panel_id == "crafting":
  _refresh_crafting()
 if _player != null:
  _player.set_ui_locked(panel_id != "")

func _refresh_inventory():
 if _inventory_label != null:
  _inventory_label.text = InventoryManager.get_summary()
 for index in range(_inventory_buttons.size()):
  var button = _inventory_buttons[index]
  var slot = InventoryManager.get_slot(index)
  if slot.empty():
   button.text = ""
   button.get_node("Icon").set_item("")
   button.hint_tooltip = "Empty inventory slot"
  else:
   var id = str(slot.get("item_id", ""))
   var definition = InventoryManager.get_item_definition(id)
   var item_name = str(definition.get("name", id))
   var maximum = int(definition.get("max_durability", 0))
   button.get_node("Icon").set_item(id)
   button.text = "\n\n%d" % int(slot.get("durability", maximum) if maximum > 0 else slot.get("count", 0))
   button.hint_tooltip = str(definition.get("description", item_name))
  button.set_pressed(index == InventoryManager.selected_slot_index)
 _update_selected_details()
 _refresh_hotbar()
 _refresh_crafting()

func _refresh_hotbar():
 for index in range(_hotbar_buttons.size()):
  var button = _hotbar_buttons[index]
  var slot = InventoryManager.get_slot(index)
  if slot.empty():
   button.text = "%d\n\n" % (index + 1)
   button.get_node("Icon").set_item("")
   button.hint_tooltip = "Empty hotbar slot"
  else:
   var id = str(slot.get("item_id", ""))
   var definition = InventoryManager.get_item_definition(id)
   var item_name = str(definition.get("name", id))
   var maximum = int(definition.get("max_durability", 0))
   button.get_node("Icon").set_item(id)
   button.text = "%d\n\n%d" % [index + 1, int(slot.get("durability", maximum) if maximum > 0 else slot.get("count", 0))]
   button.hint_tooltip = str(definition.get("description", item_name))
  button.set_pressed(index == InventoryManager.selected_slot_index)
 var equipped = InventoryManager.get_selected_item_definition()
 var equipped_name = str(equipped.get("name", "Empty"))
 if str(equipped.get("tool_type", "")) != "":
  _equipped_label.text = "EQUIPPED / %s / %d/%d DURABILITY" % [equipped_name.to_upper(), InventoryManager.get_selected_item_durability(), InventoryManager.get_selected_item_max_durability()]
 else:
  _equipped_label.text = "HOTBAR / " + equipped_name.to_upper()

func _refresh_crafting():
 if _craft_buttons.empty():
  return
 for index in range(_craft_recipe_ids.size()):
  var id = _craft_recipe_ids[index]
  var ingredients = RecipeDatabase.get_recipe(id).get("ingredients", {})
  var parts = []
  for ingredient in ingredients.keys():
   var label = str(ItemDatabase.get_definition(ingredient).get("name", ingredient))
   parts.append("%s %d/%d" % [label, InventoryManager.get_count(ingredient), int(ingredients[ingredient])])
  _craft_requirement_labels[index].text = "NEEDS: " + "   •   ".join(parts)
  _craft_buttons[index].disabled = not CraftingManager.can_craft(id)

func _on_craft_pressed(recipe_id):
 if not CraftingManager.craft(recipe_id):
  show_message("Missing materials or no room for the crafted item.")
  return
 show_message("Crafted " + str(RecipeDatabase.get_recipe(recipe_id).get("name", recipe_id)) + ".")

func _on_hotbar_slot_pressed(index):
 InventoryManager.select_hotbar_slot(index)
func _on_inventory_slot_pressed(index):
 InventoryManager.select_slot(index)
func _on_selected_slot_changed(_index):
 _refresh_inventory()

func _update_selected_details():
 var slot = InventoryManager.get_selected_slot()
 if slot.empty():
  _detail_name.text = "Empty slot"
  _detail_count.text = "Quantity: 0"
  _detail_category.text = "—"
  _detail_description.text = "Gather materials around the island to fill your inventory."
  return
 var id = str(slot.get("item_id", ""))
 var definition = InventoryManager.get_item_definition(id)
 var maximum = int(definition.get("max_durability", 0))
 _detail_name.text = str(definition.get("name", id))
 if maximum > 0:
  _detail_count.text = "Durability: %d / %d" % [int(slot.get("durability", maximum)), maximum]
 else:
  _detail_count.text = "Quantity: %d" % int(slot.get("count", 0))
 _detail_category.text = str(definition.get("category", "Item"))
 _detail_description.text = str(definition.get("description", "No description available."))


func _on_save_pressed():
 if _player != null:
  _player.save_game()


func _on_load_pressed():
 if _player != null:
  _player.load_game()
  _refresh_inventory()

func _refresh_objective():
 if _objective_label != null:
  _objective_label.text = ProgressionManager.get_current_objective()

func _create_story_panel():
 _story_panel = PanelContainer.new()
 _story_panel.anchor_left = 0.5
 _story_panel.anchor_right = 0.5
 _story_panel.anchor_top = 0.5
 _story_panel.anchor_bottom = 0.5
 _story_panel.margin_left = -330
 _story_panel.margin_right = 330
 _story_panel.margin_top = -230
 _story_panel.margin_bottom = 230
 _story_panel.visible = false
 var style = StyleBoxFlat.new()
 style.bg_color = Color(0.09, 0.075, 0.05, 0.97)
 style.border_color = Color(0.78, 0.62, 0.32)
 style.set_border_width_all(2)
 style.set_corner_radius_all(6)
 for side in [MARGIN_LEFT, MARGIN_RIGHT, MARGIN_TOP, MARGIN_BOTTOM]:
  style.set_default_margin(side, 24)
 _story_panel.add_stylebox_override("panel", style)
 _root.add_child(_story_panel)
 var column = VBoxContainer.new()
 column.add_constant_override("separation", 14)
 _story_panel.add_child(column)
 _story_title = _make_label("", 20, Color(0.96, 0.8, 0.45))
 _story_title.align = Label.ALIGN_CENTER
 column.add_child(_story_title)
 _story_text = RichTextLabel.new()
 _story_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
 _story_text.add_color_override("default_color", Color(0.93, 0.9, 0.82))
 column.add_child(_story_text)
 _pause_add_button(column, "CONTINUE", "close_story")

func show_story(title, text):
 if _story_panel.visible:
  _story_queue.append([title, text])
  return
 _set_active_panel("")
 _pause_overlay.visible = false
 _story_title.text = title
 _story_text.text = text
 _story_text.scroll_to_line(0)
 _story_panel.visible = true
 if _player != null:
  _player.set_ui_locked(true)
 get_tree().paused = true

func close_story():
 _story_panel.visible = false
 if not _story_queue.empty():
  var next = _story_queue.pop_front()
  show_story(next[0], next[1])
  return
 get_tree().paused = false
 if _player != null:
  _player.set_ui_locked(_player.is_dead())

func show_prologue():
 show_story(STORY.PROLOGUE["title"], STORY.PROLOGUE["text"])

func open_journal():
 var parts = []
 for entry in ProgressionManager.get_journal():
  parts.append(entry["title"].to_upper() + "\n" + entry["text"])
 parts.invert()
 show_story("JOURNAL  (newest first)", PoolStringArray(parts).join("\n\n\n"))

func _pause_journal():
 open_journal()

# The player node is paused with the tree, so the HUD handles closing menus.
func _unhandled_input(event):
 var journal_key = event is InputEventKey and event.pressed and not event.echo and event.scancode == KEY_J
 if _story_panel.visible:
  if event.is_action_pressed("ui_cancel") or journal_key:
   close_story()
   get_tree().set_input_as_handled()
 elif _pause_overlay.visible and event.is_action_pressed("ui_cancel"):
  toggle_pause_menu()
  get_tree().set_input_as_handled()
 elif journal_key and _player != null and not _player.is_dead():
  open_journal()
  get_tree().set_input_as_handled()

func _add_icon(button):
 var icon = ICON.new()
 icon.name = "Icon"
 icon.anchor_right = 1
 icon.anchor_bottom = 1
 icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
 button.add_child(icon)
