extends Node3D

## Procedural low-poly axe and pickaxe view models with a lightweight swing animation.

const AXE_ID: StringName = &"stone_axe"
const PICKAXE_ID: StringName = &"stone_pickaxe"

var _pivot: Node3D
var _axe_view: Node3D
var _pickaxe_view: Node3D
var _rest_position: Vector3
var _rest_rotation: Vector3
var _swing_tween: Tween


func _ready() -> void:
	_pivot = Node3D.new()
	_pivot.name = "ToolPivot"
	_pivot.position = Vector3(0.39, -0.38, -0.72)
	_pivot.rotation_degrees = Vector3(-9.0, -18.0, 12.0)
	add_child(_pivot)
	_rest_position = _pivot.position
	_rest_rotation = _pivot.rotation

	_axe_view = Node3D.new()
	_axe_view.name = "StoneAxeView"
	_pivot.add_child(_axe_view)
	_create_axe_model(_axe_view)

	_pickaxe_view = Node3D.new()
	_pickaxe_view.name = "StonePickaxeView"
	_pivot.add_child(_pickaxe_view)
	_create_pickaxe_model(_pickaxe_view)

	InventoryManager.inventory_changed.connect(_refresh_from_inventory)
	InventoryManager.selected_slot_changed.connect(_on_selected_slot_changed)
	_refresh_from_inventory()


func _create_axe_model(parent: Node3D) -> void:
	_create_handle_and_hand(parent)

	var axe_head := BoxMesh.new()
	axe_head.size = Vector3(0.18, 0.17, 0.15)
	_add_mesh(parent, axe_head, Color(0.31, 0.35, 0.34), Vector3(-0.035, 0.285, 0.0))

	var axe_blade := SphereMesh.new()
	axe_blade.radius = 0.15
	axe_blade.height = 0.17
	axe_blade.radial_segments = 6
	axe_blade.rings = 3
	_add_mesh(
		parent,
		axe_blade,
		Color(0.48, 0.53, 0.50),
		Vector3(0.105, 0.29, 0.0),
		Vector3.ZERO,
		Vector3(1.45, 0.82, 0.66)
	)

	var blade_edge := BoxMesh.new()
	blade_edge.size = Vector3(0.045, 0.15, 0.17)
	_add_mesh(parent, blade_edge, Color(0.68, 0.71, 0.64), Vector3(0.205, 0.29, -0.005))


func _create_pickaxe_model(parent: Node3D) -> void:
	_create_handle_and_hand(parent)

	var pick_head := BoxMesh.new()
	pick_head.size = Vector3(0.42, 0.105, 0.13)
	_add_mesh(parent, pick_head, Color(0.42, 0.47, 0.46), Vector3(0.0, 0.29, 0.0))

	var left_tip := CylinderMesh.new()
	left_tip.top_radius = 0.0
	left_tip.bottom_radius = 0.068
	left_tip.height = 0.20
	left_tip.radial_segments = 5
	_add_mesh(
		parent,
		left_tip,
		Color(0.57, 0.60, 0.56),
		Vector3(-0.275, 0.29, 0.0),
		Vector3(0.0, 0.0, -90.0)
	)

	var right_tip := CylinderMesh.new()
	right_tip.top_radius = 0.0
	right_tip.bottom_radius = 0.068
	right_tip.height = 0.20
	right_tip.radial_segments = 5
	_add_mesh(
		parent,
		right_tip,
		Color(0.57, 0.60, 0.56),
		Vector3(0.275, 0.29, 0.0),
		Vector3(0.0, 0.0, 90.0)
	)


func _create_handle_and_hand(parent: Node3D) -> void:
	var handle := CylinderMesh.new()
	handle.top_radius = 0.035
	handle.bottom_radius = 0.048
	handle.height = 0.62
	handle.radial_segments = 7
	_add_mesh(parent, handle, Color(0.39, 0.25, 0.13), Vector3(0.0, -0.005, 0.0))

	var grip := CylinderMesh.new()
	grip.top_radius = 0.052
	grip.bottom_radius = 0.052
	grip.height = 0.16
	grip.radial_segments = 7
	_add_mesh(parent, grip, Color(0.22, 0.17, 0.12), Vector3(0.0, -0.23, 0.0))

	var wrist := CapsuleMesh.new()
	wrist.radius = 0.095
	wrist.height = 0.36
	_add_mesh(
		parent,
		wrist,
		Color(0.47, 0.32, 0.23),
		Vector3(0.075, -0.22, 0.13),
		Vector3(0.0, 0.0, 18.0)
	)

	var hand := SphereMesh.new()
	hand.radius = 0.105
	hand.height = 0.15
	hand.radial_segments = 7
	hand.rings = 4
	_add_mesh(
		parent,
		hand,
		Color(0.66, 0.47, 0.33),
		Vector3(-0.005, -0.07, 0.11),
		Vector3.ZERO,
		Vector3(0.95, 0.78, 0.9)
	)


func _add_mesh(
	parent: Node3D,
	mesh: Mesh,
	color: Color,
	local_position: Vector3,
	local_rotation_degrees: Vector3 = Vector3.ZERO,
	local_scale: Vector3 = Vector3.ONE
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = local_position
	instance.rotation_degrees = local_rotation_degrees
	instance.scale = local_scale
	instance.material_override = _make_material(color)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance


func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.86
	return material


func _refresh_from_inventory() -> void:
	var equipped_id := InventoryManager.get_selected_item_id()
	_axe_view.visible = equipped_id == AXE_ID
	_pickaxe_view.visible = equipped_id == PICKAXE_ID
	_pivot.visible = _axe_view.visible or _pickaxe_view.visible


func _on_selected_slot_changed(_index: int) -> void:
	_refresh_from_inventory()


func play_swing() -> void:
	if not _pivot.visible:
		return

	if _swing_tween != null and _swing_tween.is_running():
		_swing_tween.kill()

	_pivot.position = _rest_position
	_pivot.rotation = _rest_rotation

	_swing_tween = create_tween()
	_swing_tween.tween_property(
		_pivot,
		"rotation",
		_rest_rotation + Vector3(-0.92, -0.08, 0.20),
		0.10
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_swing_tween.parallel().tween_property(
		_pivot,
		"position",
		_rest_position + Vector3(-0.035, 0.045, 0.07),
		0.10
	)
	_swing_tween.tween_property(
		_pivot,
		"rotation",
		_rest_rotation,
		0.19
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_swing_tween.parallel().tween_property(
		_pivot,
		"position",
		_rest_position,
		0.19
	)
