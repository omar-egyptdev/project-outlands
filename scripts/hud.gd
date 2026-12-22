extends CanvasLayer

## Lightweight HUD shared by desktop and touch layouts.

const MOBILE_CONTROLS_SCRIPT: Script = preload("res://scripts/mobile_controls.gd")

var _player: CharacterBody3D
var _inventory_panel: PanelContainer
var _inventory_label: Label
var _prompt_label: Label
var _message_label: Label
var _mobile_controls: Control
var _message_time: float = 0.0


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_inventory_panel = PanelContainer.new()
	_inventory_panel.position = Vector2(18.0, 18.0)
	_inventory_panel.custom_minimum_size = Vector2(345.0, 94.0)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.035, 0.055, 0.055, 0.78)
	panel_style.border_color = Color(0.66, 0.76, 0.62, 0.38)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(10)
	panel_style.content_margin_left = 14.0
	panel_style.content_margin_right = 14.0
	panel_style.content_margin_top = 10.0
	panel_style.content_margin_bottom = 10.0
	_inventory_panel.add_theme_stylebox_override("panel", panel_style)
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

	_mobile_controls = MOBILE_CONTROLS_SCRIPT.new() as Control
	root.add_child(_mobile_controls)

	InventoryManager.inventory_changed.connect(_refresh_inventory)
	_refresh_inventory()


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
	_inventory_panel.visible = not _inventory_panel.visible


func _refresh_inventory(_items: Dictionary = {}) -> void:
	if _inventory_label != null:
		_inventory_label.text = InventoryManager.get_summary()
