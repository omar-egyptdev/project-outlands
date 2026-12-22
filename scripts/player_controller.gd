extends CharacterBody3D

## First-person controller shared by desktop and Android input.

@export var walk_speed: float = 5.0
@export var sprint_speed: float = 7.5
@export var jump_velocity: float = 4.8
@export var acceleration: float = 18.0
@export var mouse_sensitivity: float = 0.0022

@onready var _head: Node3D = $Head
@onready var _camera: Camera3D = $Head/Camera3D
@onready var _interaction_ray: RayCast3D = $Head/Camera3D/InteractionRay

var _pitch: float = 0.0
var _hud: CanvasLayer
var _mobile_movement: Vector2 = Vector2.ZERO
var _mobile_jump_requested: bool = false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_interaction_ray.add_exception(self)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		_pitch = clampf(_pitch - event.relative.y * mouse_sensitivity, -1.48, 1.48)
		_head.rotation.x = _pitch

	if event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("interact"):
		_try_interact()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("inventory") and _hud != null:
		_hud.call("toggle_inventory")
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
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


func get_interaction_target() -> Node:
	if _interaction_ray.is_colliding():
		return _interaction_ray.get_collider() as Node
	return null


func show_message(message: String) -> void:
	if _hud != null:
		_hud.call("show_message", message)


func set_mobile_movement(direction: Vector2) -> void:
	_mobile_movement = direction.limit_length(1.0)


func apply_mobile_look(delta: Vector2) -> void:
	rotate_y(-delta.x * 0.004)
	_pitch = clampf(_pitch - delta.y * 0.004, -1.48, 1.48)
	_head.rotation.x = _pitch


func request_mobile_jump() -> void:
	_mobile_jump_requested = true


func request_mobile_interact() -> void:
	_try_interact()


func _try_interact() -> void:
	_interaction_ray.force_raycast_update()
	var target := get_interaction_target()

	if target != null and target.has_method("interact"):
		target.call("interact", self)
	else:
		show_message("Nothing to gather here. Look for a tree, rock, or bush.")
