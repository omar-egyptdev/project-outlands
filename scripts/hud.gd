extends CanvasLayer

## Runtime HUD and 24-slot inventory screen.

const MOBILE_CONTROLS_SCRIPT: Script = preload("res://scripts/mobile_controls.gd")

var _player: CharacterBody3D
var _inventory_panel: PanelContainer
var _inventory_label: Label
var _prompt_label: Label
var _message_label: Label
var _mobile_controls: Control

var _inventory_overlay: ColorRect
var _inventory_window: PanelContainer
var _inventory_grid: GridContainer
var _inventory_buttons: Array[Button] = []
var _detail_name: Label
var _detail_count: Label
var _detail_category: Label
var _detail_description: Label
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
	_create_controls_hint(root)
	_create_inventory(root)

	_mobile_controls = MOBILE_CONTROLS_SCRIPT.new() as Control
	root.add_child(_mobile_controls)
	_mobile_controls.connect("inventory_pressed", Callable(self, "toggle_inventory"))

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
	var crosshair := Label.new()
	crosshair.text = "+"
	crosshair.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.9))
	crosshair.add_theme_font_size_override("font_size", 24)
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	crosshair.offset_left = -8.0
	crosshair.offset_top = -18.0
	crosshair.offset_right = 8.0
	crosshair.offset_bottom = 18.0
	crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(crosshair)


func _create_prompt(root: Control) -> void:
	_prompt_label = Label.new()
	_prompt_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_label.offset_left = -260.0
	_prompt_label.offset_top = -105.0
	_prompt_label.offset_right = 260.0
	_prompt_label.offset_bottom = -72.0
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_color_override("font_color", Color(0.98, 0.96, 0.86))
	_prompt_label.add_theme_font_size_override("font_size", 18)
	root.add_child(_prompt_label)


func _create_message(root: Control) -> void:
	_message_label = Label.new()
	_message_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_message_label.offset_left = -300.0
	_message_label.offset_top = -145.0
	_message_label.offset_right = 300.0
	_message_label.offset_bottom = -112.0
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.add_theme_color_override("font_color", Color(0.84, 0.94, 0.78))
	_message_label.add_theme_font_size_override("font_size", 17)
	_message_label.visible = false
	root.add_child(_message_label)


func _create_controls_hint(root: Control) -> void:
	var controls_hint := Label.new()
	controls_hint.text = "WASD Move   •   Mouse Look   •   E Gather   •   Space Jump   •   Shift Sprint   •   Tab Inventory"
	controls_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	controls_hint.offset_left = -470.0
	controls_hint.offset_top = -38.0
	controls_hint.offset_right = 470.0
	controls_hint.offset_bottom = -10.0
	controls_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls_hint.add_theme_color_override("font_color", Color(0.93, 0.94, 0.88, 0.72))
	controls_hint.add_theme_font_size_override("font_size", 13)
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
		slot_button.add_theme_color_override("font_hover_color", Color.WHITE)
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
	help.text = "Select a slot to inspect it. Items stack automatically."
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
		var prompt := "Gather " + target_name
		if DisplayServer.is_touchscreen_available():
			_prompt_label.text = prompt + "  /  Tap USE"
		else:
			_prompt_label.text = "[E]  " + prompt
	else:
		_prompt_label.text = ""


func show_message(message: String) -> void:
	_message_label.text = message
	_message_label.visible = true
	_message_time = 2.8


func toggle_inventory() -> void:
	set_inventory_visible(not _inventory_window.visible)


func set_inventory_visible(is_visible: bool) -> void:
	if _inventory_window == null:
		return

	_inventory_overlay.visible = is_visible
	_inventory_window.visible = is_visible
	if _mobile_controls != null:
		_mobile_controls.visible = DisplayServer.is_touchscreen_available() and not is_visible

	if is_visible:
		_refresh_inventory()

	if _player != null:
		_player.call("set_inventory_open", is_visible)


func _refresh_inventory() -> void:
	if _inventory_label != null:
		_inventory_label.text = InventoryManager.get_summary()

	if _inventory_grid == null:
		return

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
			button.text = "%s\n×%d" % [item_name, count]
			button.tooltip_text = str(definition.get("description", item_name))
		button.button_pressed = index == InventoryManager.selected_slot_index

	_update_selected_details()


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
		_detail_description.text = "Gather wood, stone, and plant fiber around the island to fill your inventory."
		return

	var item_id: StringName = slot.get("item_id", &"")
	var definition := InventoryManager.get_item_definition(item_id)
	_detail_name.text = str(definition.get("name", String(item_id)))
	_detail_count.text = "Quantity: %d" % int(slot.get("count", 0))
	_detail_category.text = str(definition.get("category", "Item"))
	_detail_description.text = str(definition.get("description", "No description available."))
