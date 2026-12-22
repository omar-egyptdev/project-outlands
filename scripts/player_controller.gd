extends CharacterBody3D

## First-person controller shared by desktop and Android input.

const TOOL_VIEW_SCRIPT: Script = preload("res://scripts/first_person_tool_view.gd")

@export var walk_speed: float = 5.0
@export var sprint_speed: float = 7.5
@export var jump_velocity: float = 4.8
@export var acceleration: float = 18.0
@export var mouse_sensitivity: float = 0.0022

@onready var _head: Node3D = $Head
@onready var _interaction_ray: RayCast3D = $Head/Camera3D/InteractionRay

var _pitch: float = 0.0
var _hud: CanvasLayer
var _mobile_movement: Vector2 = Vector2.ZERO
var _mobile_jump_requested: bool = false
var _ui_locked: bool = false
var _tool_view: Node3D


func _ready() -> void:
	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_interaction_ray.add_exception(self)

	_tool_view = TOOL_VIEW_SCRIPT.new() as Node3D
	_tool_view.name = "FirstPersonToolView"
	$Head/Camera3D.add_child(_tool_view)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _ui_locked and _hud != null:
			_hud.call("close_active_panel")
		elif not DisplayServer.is_touchscreen_available():
			Input.mouse_mode = (
				Input.MOUSE_MODE_VISIBLE
				if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
				else Input.MOUSE_MODE_CAPTURED
			)
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("inventory") and _hud != null:
		_hud.call("toggle_inventory")
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("crafting") and _hud != null:
		_hud.call("toggle_crafting")
		get_viewport().set_input_as_handled()
		return

	if _ui_locked:
		return

	for index in range(InventoryManager.HOTBAR_SLOT_COUNT):
		if event.is_action_pressed("hotbar_%d" % (index + 1)):
			InventoryManager.select_hotbar_slot(index)
			get_viewport().set_input_as_handled()
			return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		_pitch = clampf(_pitch - event.relative.y * mouse_sensitivity, -1.48, 1.48)
		_head.rotation.x = _pitch

	if event.is_action_pressed("interact"):
		_try_interact()
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if _ui_locked:
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity.y -= float(ProjectSettings.get_setting("physics/3d/default_gravity")) * delta
		else:
			velocity.y = 0.0
		move_and_slide()
		return

	var input_vector := Input.get_vector(
		"move_left",
		"move_right",
		"move_forward",
		"move_back"
	)

	if _mobile_movement.length() > 0.05:
		input_vector = _mobile_movement

	var movement_direction := (transform.basis * Vector3(
		input_vector.x,
		0.0,
		input_vector.y
	)).normalized()

	var current_speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed
	var target_velocity := movement_direction * current_speed

	velocity.x = move_toward(velocity.x, target_velocity.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, acceleration * delta)

	var gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump") or _mobile_jump_requested:
		velocity.y = jump_velocity

	_mobile_jump_requested = false
	move_and_slide()


func set_hud(hud: CanvasLayer) -> void:
	_hud = hud


func set_ui_locked(is_locked: bool) -> void:
	_ui_locked = is_locked
	_mobile_movement = Vector2.ZERO
	_mobile_jump_requested = false

	if is_locked:
		velocity.x = 0.0
		velocity.z = 0.0
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func is_ui_locked() -> bool:
	return _ui_locked


func get_equipped_item_id() -> StringName:
	return InventoryManager.get_selected_item_id()


func get_equipped_tool_type() -> StringName:
	var definition := InventoryManager.get_selected_item_definition()
	return StringName(definition.get("tool_type", &""))


func get_equipped_item_name() -> String:
	var definition := InventoryManager.get_selected_item_definition()
	return str(definition.get("name", "Empty"))


func get_interaction_target() -> Node:
	if _ui_locked:
		return null
	if _interaction_ray.is_colliding():
		return _interaction_ray.get_collider() as Node
	return null


func show_message(message: String) -> void:
	if _hud != null:
		_hud.call("show_message", message)


func set_mobile_movement(direction: Vector2) -> void:
	if not _ui_locked:
		_mobile_movement = direction.limit_length(1.0)


func apply_mobile_look(delta: Vector2) -> void:
	if _ui_locked:
		return
	rotate_y(-delta.x * 0.004)
	_pitch = clampf(_pitch - delta.y * 0.004, -1.48, 1.48)
	_head.rotation.x = _pitch


func request_mobile_jump() -> void:
	if not _ui_locked:
		_mobile_jump_requested = true


func request_mobile_interact() -> void:
	if not _ui_locked:
		_try_interact()


func _try_interact() -> void:
	if _ui_locked:
		return

	_interaction_ray.force_raycast_update()
	var target := get_interaction_target()
	var did_hit := false

	if _tool_view != null:
		_tool_view.call("play_swing")

	if target != null and target.has_method("interact"):
		did_hit = bool(target.call("interact", self))
	else:
		show_message("Nothing to gather here. Look for a tree, rock, or bush.")

	if _hud != null:
		_hud.call("show_hit_feedback", did_hit)
