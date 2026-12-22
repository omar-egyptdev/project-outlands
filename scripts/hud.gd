extends CanvasLayer

## Runtime HUD, six-slot hotbar, 24-slot inventory, and field-crafting screen.

const MOBILE_CONTROLS_SCRIPT: Script = preload("res://scripts/mobile_controls.gd")

var _player: CharacterBody3D
var _inventory_panel: PanelContainer
var _inventory_label: Label
var _prompt_label: Label
var _message_label: Label
var _mobile_controls: Control
var _crosshair: Label
var _crosshair_tween: Tween

var _hotbar_buttons: Array[Button] = []
var _equipped_label: Label

var _inventory_overlay: ColorRect
var _inventory_window: PanelContainer
var _inventory_grid: GridContainer
var _inventory_buttons: Array[Button] = []
var _detail_name: Label
var _detail_count: Label
var _detail_category: Label
var _detail_description: Label

var _crafting_window: PanelContainer
var _crafting_rows: VBoxContainer
var _craft_recipe_ids: Array[StringName] = []
var _craft_requirement_labels: Array[Label] = []
var _craft_buttons: Array[Button] = []

var _active_panel: StringName = &""
var _message_time: float = 0.0


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_create_resource_counter(root)
	_create_crosshair(root)
	_create_prompt(root)
	_create_message(root)

	# Mobile gesture controls are added before buttons so the hotbar and menus
	# remain clickable above the transparent full-screen touch surface.
	_mobile_controls = MOBILE_CONTROLS_SCRIPT.new() as Control
	root.add_child(_mobile_controls)
	_mobile_controls.connect("inventory_pressed", Callable(self, "toggle_inventory"))
	_mobile_controls.connect("crafting_pressed", Callable(self, "toggle_crafting"))

	_create_hotbar(root)
	_create_controls_hint(root)
	_create_inventory(root)
	_create_crafting(root)

	InventoryManager.inventory_changed.connect(_refresh_inventory)
	InventoryManager.selected_slot_changed.connect(_on_selected_slot_changed)
	_refresh_inventory()


func _create_resource_counter(root: Control) -> void:
	_inventory_panel = PanelContainer.new()
	_inventory_panel.position = Vector2(18.0, 18.0)
	_inventory_panel.custom_minimum_size = Vector2(360.0, 94.0)
	_inventory_panel.add_theme_stylebox_override(
		"panel",
		_make_panel_style(Color(0.035, 0.055, 0.055, 0.78), Color(0.66, 0.76, 0.62, 0.38))
	)
	root.add_child(_inventory_panel)

	var inventory_column := VBoxContainer.new()
	_inventory_panel.add_child(inventory_column)

	var title := Label.new()
	title.text = "OUTLANDS  /  RESOURCES"
	title.add_theme_color_override("font_color", Color(0.80, 0.87, 0.72))
	title.add_theme_font_size_override("font_size", 13)
	inventory_column.add_child(title)

	_inventory_label = Label.new()
	_inventory_label.add_theme_color_override("font_color", Color(0.96, 0.96, 0.88))
	_inventory_label.add_theme_font_size_override("font_size", 16)
	inventory_column.add_child(_inventory_label)


func _create_crosshair(root: Control) -> void:
	_crosshair = Label.new()
	_crosshair.text = "+"
	_crosshair.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.9))
	_crosshair.add_theme_font_size_override("font_size", 24)
	_crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_crosshair.offset_left = -8.0
	_crosshair.offset_top = -18.0
	_crosshair.offset_right = 8.0
	_crosshair.offset_bottom = 18.0
	_crosshair.pivot_offset = Vector2(8.0, 18.0)
	_crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_crosshair)


func _create_prompt(root: Control) -> void:
	_prompt_label = Label.new()
	_prompt_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_label.offset_left = -310.0
	_prompt_label.offset_top = -150.0
	_prompt_label.offset_right = 310.0
	_prompt_label.offset_bottom = -122.0
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_color_override("font_color", Color(0.98, 0.96, 0.86))
	_prompt_label.add_theme_font_size_override("font_size", 16)
	root.add_child(_prompt_label)


func _create_message(root: Control) -> void:
	_message_label = Label.new()
	_message_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_message_label.offset_left = -320.0
	_message_label.offset_top = -185.0
	_message_label.offset_right = 320.0
	_message_label.offset_bottom = -157.0
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.add_theme_color_override("font_color", Color(0.84, 0.94, 0.78))
	_message_label.add_theme_font_size_override("font_size", 16)
	_message_label.visible = false
	root.add_child(_message_label)


func _create_hotbar(root: Control) -> void:
	var hotbar_panel := PanelContainer.new()
	hotbar_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hotbar_panel.offset_left = -254.0
	hotbar_panel.offset_top = -106.0
	hotbar_panel.offset_right = 254.0
	hotbar_panel.offset_bottom = -12.0
	hotbar_panel.add_theme_stylebox_override(
		"panel",
		_make_panel_style(Color(0.025, 0.04, 0.04, 0.86), Color(0.70, 0.78, 0.64, 0.52))
	)
	root.add_child(hotbar_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	hotbar_panel.add_child(column)

	_equipped_label = Label.new()
	_equipped_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_equipped_label.add_theme_color_override("font_color", Color(0.85, 0.91, 0.78))
	_equipped_label.add_theme_font_size_override("font_size", 11)
	column.add_child(_equipped_label)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)

	for index in range(InventoryManager.HOTBAR_SLOT_COUNT):
		var slot_button := Button.new()
		slot_button.custom_minimum_size = Vector2(75.0, 60.0)
		slot_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_button.toggle_mode = true
		slot_button.add_theme_font_size_override("font_size", 11)
		slot_button.add_theme_color_override("font_color", Color(0.94, 0.95, 0.88))
		slot_button.add_theme_stylebox_override(
			"normal",
			_make_panel_style(Color(0.10, 0.13, 0.11, 0.96), Color(0.36, 0.44, 0.36, 0.72))
		)
		slot_button.add_theme_stylebox_override(
			"hover",
			_make_panel_style(Color(0.15, 0.19, 0.15, 0.98), Color(0.67, 0.77, 0.58, 0.9))
		)
		slot_button.add_theme_stylebox_override(
			"pressed",
			_make_panel_style(Color(0.20, 0.27, 0.18, 1.0), Color(0.82, 0.88, 0.65, 1.0))
		)
		slot_button.pressed.connect(_on_hotbar_slot_pressed.bind(index))
		row.add_child(slot_button)
		_hotbar_buttons.append(slot_button)


func _create_controls_hint(root: Control) -> void:
	var controls_hint := Label.new()
	controls_hint.text = "WASD Move  •  Mouse Look  •  E Gather  •  Space Jump  •  Shift Sprint  •  1–6 Hotbar  •  Tab Inventory  •  C Craft"
	controls_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	controls_hint.offset_left = 340.0
	controls_hint.offset_top = 18.0
	controls_hint.offset_right = -20.0
	controls_hint.offset_bottom = 42.0
	controls_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	controls_hint.add_theme_color_override("font_color", Color(0.93, 0.94, 0.88, 0.70))
	controls_hint.add_theme_font_size_override("font_size", 11)
	root.add_child(controls_hint)


func _create_inventory(root: Control) -> void:
	_inventory_overlay = ColorRect.new()
	_inventory_overlay.color = Color(0.015, 0.025, 0.025, 0.72)
	_inventory_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_inventory_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_inventory_overlay.visible = false
	root.add_child(_inventory_overlay)

	_inventory_window = PanelContainer.new()
	_inventory_window.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_inventory_window.offset_left = -430.0
	_inventory_window.offset_top = -275.0
	_inventory_window.offset_right = 430.0
	_inventory_window.offset_bottom = 275.0
	_inventory_window.add_theme_stylebox_override(
		"panel",
		_make_panel_style(Color(0.055, 0.075, 0.067, 0.98), Color(0.66, 0.76, 0.62, 0.62))
	)
	_inventory_window.visible = false
	root.add_child(_inventory_window)

	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 18)
	_inventory_window.add_child(layout)

	var left_column := VBoxContainer.new()
	left_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(left_column)

	var heading := Label.new()
	heading.text = "INVENTORY"
	heading.add_theme_color_override("font_color", Color(0.85, 0.91, 0.78))
	heading.add_theme_font_size_override("font_size", 22)
	left_column.add_child(heading)

	var subheading := Label.new()
	subheading.text = "24 SLOTS  /  SELECT AN ITEM"
	subheading.add_theme_color_override("font_color", Color(0.67, 0.75, 0.67))
	subheading.add_theme_font_size_override("font_size", 12)
	left_column.add_child(subheading)

	_inventory_grid = GridContainer.new()
	_inventory_grid.columns = 6
	_inventory_grid.add_theme_constant_override("h_separation", 7)
	_inventory_grid.add_theme_constant_override("v_separation", 7)
	_inventory_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_column.add_child(_inventory_grid)

	for index in range(InventoryManager.SLOT_COUNT):
		var slot_button := Button.new()
		slot_button.custom_minimum_size = Vector2(82.0, 76.0)
		slot_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_button.toggle_mode = true
		slot_button.add_theme_font_size_override("font_size", 13)
		slot_button.add_theme_color_override("font_color", Color(0.94, 0.95, 0.88))
		slot_button.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
		slot_button.add_theme_stylebox_override(
			"normal",
			_make_panel_style(Color(0.10, 0.13, 0.11, 0.96), Color(0.36, 0.44, 0.36, 0.65))
		)
		slot_button.add_theme_stylebox_override(
			"hover",
			_make_panel_style(Color(0.15, 0.19, 0.15, 0.98), Color(0.67, 0.77, 0.58, 0.9))
		)
		slot_button.add_theme_stylebox_override(
			"pressed",
			_make_panel_style(Color(0.20, 0.27, 0.18, 1.0), Color(0.82, 0.88, 0.65, 1.0))
		)
		slot_button.pressed.connect(_on_inventory_slot_pressed.bind(index))
		_inventory_grid.add_child(slot_button)
		_inventory_buttons.append(slot_button)

	var right_column := VBoxContainer.new()
	right_column.custom_minimum_size = Vector2(235.0, 0.0)
	right_column.add_theme_constant_override("separation", 12)
	layout.add_child(right_column)

	var details_heading := Label.new()
	details_heading.text = "ITEM DETAILS"
	details_heading.add_theme_color_override("font_color", Color(0.85, 0.91, 0.78))
	details_heading.add_theme_font_size_override("font_size", 17)
	right_column.add_child(details_heading)

	_detail_name = Label.new()
	_detail_name.text = "Empty slot"
	_detail_name.add_theme_color_override("font_color", Color(0.98, 0.95, 0.82))
	_detail_name.add_theme_font_size_override("font_size", 20)
	_detail_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_column.add_child(_detail_name)

	_detail_count = Label.new()
	_detail_count.add_theme_color_override("font_color", Color(0.80, 0.88, 0.72))
	_detail_count.add_theme_font_size_override("font_size", 15)
	right_column.add_child(_detail_count)

	_detail_category = Label.new()
	_detail_category.add_theme_color_override("font_color", Color(0.68, 0.76, 0.68))
	_detail_category.add_theme_font_size_override("font_size", 13)
	right_column.add_child(_detail_category)

	_detail_description = Label.new()
	_detail_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_description.add_theme_color_override("font_color", Color(0.83, 0.86, 0.80))
	_detail_description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_column.add_child(_detail_description)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_column.add_child(spacer)

	var help := Label.new()
	help.text = "Tools lose one durability on each successful matching-tool hit. Broken tools disappear."
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.add_theme_color_override("font_color", Color(0.66, 0.73, 0.65))
	help.add_theme_font_size_override("font_size", 12)
	right_column.add_child(help)

	var close_button := Button.new()
	close_button.text = "CLOSE  [TAB / ESC]"
	close_button.custom_minimum_size = Vector2(0.0, 42.0)
	close_button.pressed.connect(toggle_inventory)
	right_column.add_child(close_button)

	_update_selected_details()


func _create_crafting(root: Control) -> void:
	_crafting_window = PanelContainer.new()
	_crafting_window.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_crafting_window.offset_left = -390.0
	_crafting_window.offset_top = -255.0
	_crafting_window.offset_right = 390.0
	_crafting_window.offset_bottom = 255.0
	_crafting_window.add_theme_stylebox_override(
		"panel",
		_make_panel_style(Color(0.055, 0.075, 0.067, 0.99), Color(0.72, 0.79, 0.61, 0.68))
	)
	_crafting_window.visible = false
	root.add_child(_crafting_window)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	_crafting_window.add_child(column)

	var heading := Label.new()
	heading.text = "FIELD CRAFTING"
	heading.add_theme_color_override("font_color", Color(0.88, 0.92, 0.78))
	heading.add_theme_font_size_override("font_size", 23)
	column.add_child(heading)

	var subheading := Label.new()
	subheading.text = "CRAFT FROM MATERIALS IN YOUR INVENTORY"
	subheading.add_theme_color_override("font_color", Color(0.67, 0.75, 0.67))
	subheading.add_theme_font_size_override("font_size", 12)
	column.add_child(subheading)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)

	_crafting_rows = VBoxContainer.new()
	_crafting_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_crafting_rows.add_theme_constant_override("separation", 8)
	scroll.add_child(_crafting_rows)

	for recipe_id in RecipeDatabase.get_recipe_ids():
		var recipe := RecipeDatabase.get_recipe(recipe_id)
		_craft_recipe_ids.append(recipe_id)

		var row := PanelContainer.new()
		row.custom_minimum_size = Vector2(0.0, 88.0)
		row.add_theme_stylebox_override(
			"panel",
			_make_panel_style(Color(0.10, 0.13, 0.11, 0.96), Color(0.36, 0.44, 0.36, 0.62))
		)
		_crafting_rows.add_child(row)

		var row_layout := HBoxContainer.new()
		row_layout.add_theme_constant_override("separation", 12)
		row.add_child(row_layout)

		var recipe_info := VBoxContainer.new()
		recipe_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_layout.add_child(recipe_info)

		var recipe_name := Label.new()
		recipe_name.text = str(recipe.get("name", String(recipe_id)))
		recipe_name.add_theme_color_override("font_color", Color(0.96, 0.94, 0.82))
		recipe_name.add_theme_font_size_override("font_size", 16)
		recipe_info.add_child(recipe_name)

		var recipe_description := Label.new()
		recipe_description.text = str(recipe.get("description", ""))
		recipe_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		recipe_description.add_theme_color_override("font_color", Color(0.75, 0.80, 0.72))
		recipe_description.add_theme_font_size_override("font_size", 12)
		recipe_info.add_child(recipe_description)

		var requirements := Label.new()
		requirements.add_theme_color_override("font_color", Color(0.78, 0.86, 0.68))
		requirements.add_theme_font_size_override("font_size", 12)
		recipe_info.add_child(requirements)
		_craft_requirement_labels.append(requirements)

		var craft_button := Button.new()
		craft_button.text = "CRAFT"
		craft_button.custom_minimum_size = Vector2(108.0, 46.0)
		craft_button.pressed.connect(_on_craft_pressed.bind(recipe_id))
		row_layout.add_child(craft_button)
		_craft_buttons.append(craft_button)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(footer)

	var close_button := Button.new()
	close_button.text = "CLOSE  [C / ESC]"
	close_button.custom_minimum_size = Vector2(160.0, 40.0)
	close_button.pressed.connect(toggle_crafting)
	footer.add_child(close_button)

	_refresh_crafting()


func _make_panel_style(background_color: Color, border_color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background_color
	style.border_color = border_color
	style.set_border_width_all(1)
	style.set_corner_radius_all(9)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style


func bind_player(player: CharacterBody3D) -> void:
	_player = player
	if _mobile_controls == null:
		return

	_mobile_controls.connect("move_changed", Callable(_player, "set_mobile_movement"))
	_mobile_controls.connect("look_changed", Callable(_player, "apply_mobile_look"))
	_mobile_controls.connect("jump_pressed", Callable(_player, "request_mobile_jump"))
	_mobile_controls.connect("interact_pressed", Callable(_player, "request_mobile_interact"))


func _process(delta: float) -> void:
	if _message_time > 0.0:
		_message_time -= delta
		if _message_time <= 0.0:
			_message_label.visible = false

	if _player == null:
		return

	var target := _player.call("get_interaction_target") as Node
	if target != null and target.has_method("interact"):
		var target_name := str(target.get("display_name"))
		var bonus_tool := StringName(target.get("bonus_tool_type"))
		var equipped_tool := StringName(_player.call("get_equipped_tool_type"))
		var prompt := "[E] Gather " + target_name

		if bonus_tool != &"" and equipped_tool != bonus_tool:
			var tool_id := StringName(target.get("recommended_tool_id"))
			var tool_name := str(ItemDatabase.get_definition(tool_id).get("name", "matching tool"))
			prompt += "  •  " + tool_name + " improves yield"
		elif bonus_tool != &"":
			prompt = "[E] Use " + _player.call("get_equipped_item_name") + " on " + target_name

		_prompt_label.text = prompt
	else:
		_prompt_label.text = ""


func show_message(message: String) -> void:
	_message_label.text = message
	_message_label.visible = true
	_message_time = 2.8


func show_hit_feedback(did_hit: bool) -> void:
	if _crosshair == null:
		return

	if _crosshair_tween != null and _crosshair_tween.is_running():
		_crosshair_tween.kill()

	_crosshair.modulate = (
		Color(0.62, 1.0, 0.48, 1.0)
		if did_hit
		else Color(1.0, 0.68, 0.48, 1.0)
	)
	_crosshair.scale = Vector2(1.45, 1.45)
	_crosshair_tween = create_tween()
	_crosshair_tween.tween_property(_crosshair, "scale", Vector2.ONE, 0.15)
	_crosshair_tween.parallel().tween_property(_crosshair, "modulate", Color(1, 1, 1, 1), 0.24)


func toggle_inventory() -> void:
	if _active_panel == &"inventory":
		_set_active_panel(&"")
	else:
		_set_active_panel(&"inventory")


func set_inventory_visible(is_visible: bool) -> void:
	if is_visible:
		_set_active_panel(&"inventory")
	elif _active_panel == &"inventory":
		_set_active_panel(&"")


func toggle_crafting() -> void:
	if _active_panel == &"crafting":
		_set_active_panel(&"")
	else:
		_set_active_panel(&"crafting")


func close_active_panel() -> void:
	_set_active_panel(&"")


func _set_active_panel(panel_id: StringName) -> void:
	_active_panel = panel_id
	_inventory_overlay.visible = panel_id != &""
	_inventory_window.visible = panel_id == &"inventory"
	_crafting_window.visible = panel_id == &"crafting"

	if _mobile_controls != null:
		_mobile_controls.visible = DisplayServer.is_touchscreen_available() and panel_id == &""

	if panel_id == &"inventory":
		_refresh_inventory()
	elif panel_id == &"crafting":
		_refresh_crafting()

	if _player != null:
		_player.call("set_ui_locked", panel_id != &"")


func _refresh_inventory() -> void:
	if _inventory_label != null:
		_inventory_label.text = InventoryManager.get_summary()

	if _inventory_grid != null:
		var slots := InventoryManager.get_slots()
		for index in range(_inventory_buttons.size()):
			var button := _inventory_buttons[index]
			var slot: Dictionary = slots[index]
			if slot.is_empty():
				button.text = "—\nEMPTY"
				button.tooltip_text = "Empty inventory slot"
			else:
				var item_id: StringName = slot.get("item_id", &"")
				var definition := InventoryManager.get_item_definition(item_id)
				var item_name: String = str(definition.get("name", String(item_id)))
				var count := int(slot.get("count", 0))
				var max_durability := int(definition.get("max_durability", 0))
				if max_durability > 0:
					var durability := int(slot.get("durability", max_durability))
					button.text = "%s\n%d/%d" % [item_name, durability, max_durability]
				else:
					button.text = "%s\n×%d" % [item_name, count]
				button.tooltip_text = str(definition.get("description", item_name))
			button.button_pressed = index == InventoryManager.selected_slot_index

	_update_selected_details()
	_refresh_hotbar()
	_refresh_crafting()


func _refresh_hotbar() -> void:
	if _hotbar_buttons.is_empty():
		return

	for index in range(_hotbar_buttons.size()):
		var slot := InventoryManager.get_slot(index)
		var button := _hotbar_buttons[index]

		if slot.is_empty():
			button.text = "%d\n—" % (index + 1)
			button.tooltip_text = "Empty hotbar slot %d" % (index + 1)
		else:
			var item_id: StringName = slot.get("item_id", &"")
			var definition := InventoryManager.get_item_definition(item_id)
			var item_name := str(definition.get("name", String(item_id)))
			var count := int(slot.get("count", 0))
			var short_name := item_name
			if definition.has("tool_type"):
				short_name = item_name.replace("Stone ", "")

			var max_durability := int(definition.get("max_durability", 0))
			if max_durability > 0:
				var durability := int(slot.get("durability", max_durability))
				button.text = "%d\n%s\n%d/%d" % [
					index + 1,
					short_name,
					durability,
					max_durability
				]
			else:
				button.text = "%d\n%s\n×%d" % [index + 1, short_name, count]
			button.tooltip_text = str(definition.get("description", item_name))

		button.button_pressed = index == InventoryManager.selected_slot_index

	var equipped_definition := InventoryManager.get_selected_item_definition()
	var equipped_name := str(equipped_definition.get("name", "Empty"))
	var tool_type := StringName(equipped_definition.get("tool_type", &""))
	if tool_type != &"":
		var equipped_durability := InventoryManager.get_selected_item_durability()
		var maximum := InventoryManager.get_selected_item_max_durability()
		_equipped_label.text = "EQUIPPED  /  %s  /  %d/%d DURABILITY" % [
			equipped_name.to_upper(),
			equipped_durability,
			maximum
		]
	else:
		_equipped_label.text = "HOTBAR  /  " + equipped_name.to_upper()


func _on_hotbar_slot_pressed(index: int) -> void:
	InventoryManager.select_hotbar_slot(index)


func _refresh_crafting() -> void:
	if _craft_buttons.is_empty():
		return

	for index in range(_craft_recipe_ids.size()):
		var recipe_id := _craft_recipe_ids[index]
		var recipe := RecipeDatabase.get_recipe(recipe_id)
		var ingredients: Dictionary = recipe.get("ingredients", {})
		var parts := PackedStringArray()

		for ingredient_key in ingredients.keys():
			var ingredient_id: StringName = ingredient_key
			var definition := ItemDatabase.get_definition(ingredient_id)
			var item_name := str(definition.get("name", String(ingredient_id)))
			var required := int(ingredients[ingredient_key])
			var available := InventoryManager.get_count(ingredient_id)
			parts.append("%s %d/%d" % [item_name, available, required])

		_craft_requirement_labels[index].text = "NEEDS: " + "   •   ".join(parts)
		_craft_buttons[index].disabled = not CraftingManager.can_craft(recipe_id)


func _on_craft_pressed(recipe_id: StringName) -> void:
	if not CraftingManager.craft(recipe_id):
		show_message("Missing materials or no room for the crafted item.")
		return

	var recipe := RecipeDatabase.get_recipe(recipe_id)
	show_message("Crafted " + str(recipe.get("name", String(recipe_id))) + ".")


func _on_inventory_slot_pressed(index: int) -> void:
	InventoryManager.select_slot(index)
	_update_selected_details()


func _on_selected_slot_changed(_index: int) -> void:
	_refresh_inventory()


func _update_selected_details() -> void:
	if _detail_name == null:
		return

	var slot := InventoryManager.get_selected_slot()
	if slot.is_empty():
		_detail_name.text = "Empty slot"
		_detail_count.text = "Quantity: 0"
		_detail_category.text = "—"
		_detail_description.text = "Gather materials around the island to fill your inventory."
		return

	var item_id: StringName = slot.get("item_id", &"")
	var definition := InventoryManager.get_item_definition(item_id)
	var count := int(slot.get("count", 0))
	var max_durability := int(definition.get("max_durability", 0))
	_detail_name.text = str(definition.get("name", String(item_id)))
	if max_durability > 0:
		var durability := int(slot.get("durability", max_durability))
		_detail_count.text = "Durability: %d / %d" % [durability, max_durability]
	else:
		_detail_count.text = "Quantity: %d" % count
	_detail_category.text = str(definition.get("category", "Item"))
	_detail_description.text = str(definition.get("description", "No description available."))
