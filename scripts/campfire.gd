extends StaticBody

## Placeable low-poly campfire. Wood can be added to extend its burn time.

const INITIAL_FUEL_SECONDS = 240.0
const FUEL_PER_WOOD_SECONDS = 90.0
const MAX_FUEL_SECONDS = 900.0

var remaining_fuel_seconds = INITIAL_FUEL_SECONDS
var _elapsed = 0.0
var _outer_flame = null
var _inner_flame = null
var _side_flame = null
var _fire_light = null
var _outer_base_scale = Vector3(0.38, 0.72, 0.38)
var _inner_base_scale = Vector3(0.22, 0.48, 0.22)
var _side_base_scale = Vector3(0.16, 0.34, 0.16)


func _ready():
    name = "Campfire"
    add_to_group("campfires")
    collision_layer = 1
    collision_mask = 1
    _build_physical_campfire()
    _build_fire()


func _build_physical_campfire():
    var log_material = _make_material(Color(0.30, 0.17, 0.085))
    _add_log(Vector3(0.0, 0.13, 0.0), Vector3(0.0, 0.0, 90.0), log_material)
    _add_log(Vector3(0.0, 0.21, 0.0), Vector3(0.0, 90.0, 90.0), log_material)
    _add_log(Vector3(0.0, 0.29, 0.0), Vector3(0.0, 0.0, 90.0), log_material)

    var stone_material = _make_material(Color(0.34, 0.37, 0.35))
    for index in range(8):
        var angle = TAU * float(index) / 8.0
        var stone = SphereMesh.new()
        stone.radius = 0.18
        stone.height = 0.22
        stone.radial_segments = 6
        stone.rings = 3
        var instance = MeshInstance.new()
        instance.mesh = stone
        instance.translation = Vector3(cos(angle) * 0.53, 0.13, sin(angle) * 0.53)
        instance.scale = Vector3(1.1, 0.72, 0.95)
        instance.material_override = stone_material
        add_child(instance)

    var collision = CollisionShape.new()
    var shape = BoxShape.new()
    shape.extents = Vector3(0.72, 0.24, 0.72)
    collision.shape = shape
    collision.translation.y = 0.24
    add_child(collision)


func _add_log(position, rotation, material):
    var mesh = CylinderMesh.new()
    mesh.top_radius = 0.095
    mesh.bottom_radius = 0.095
    mesh.height = 1.05
    mesh.radial_segments = 7
    var instance = MeshInstance.new()
    instance.mesh = mesh
    instance.translation = position
    instance.rotation_degrees = rotation
    instance.material_override = material
    add_child(instance)


func _build_fire():
    _outer_flame = _create_flame(
        "OuterFlame",
        Color(0.95, 0.25, 0.035),
        _outer_base_scale,
        Vector3(0.0, 0.78, 0.0)
    )
    _inner_flame = _create_flame(
        "InnerFlame",
        Color(1.0, 0.67, 0.12),
        _inner_base_scale,
        Vector3(0.0, 0.72, 0.015)
    )
    _side_flame = _create_flame(
        "SideFlame",
        Color(1.0, 0.39, 0.055),
        _side_base_scale,
        Vector3(0.18, 0.57, -0.10)
    )

    _fire_light = OmniLight.new()
    _fire_light.name = "FireLight"
    _fire_light.light_color = Color(1.0, 0.48, 0.16)
    _fire_light.light_energy = 0.85
    _fire_light.omni_range = 8.0
    _fire_light.shadow_enabled = false
    _fire_light.translation = Vector3(0.0, 0.9, 0.0)
    add_child(_fire_light)


func _create_flame(node_name, color, base_scale, position):
    var mesh = SphereMesh.new()
    mesh.radius = 0.5
    mesh.height = 1.0
    mesh.radial_segments = 6
    mesh.rings = 4

    var instance = MeshInstance.new()
    instance.name = node_name
    instance.mesh = mesh
    instance.translation = position
    instance.scale = base_scale
    instance.material_override = _make_fire_material(color)
    add_child(instance)
    return instance


func _make_fire_material(color):
    var material = SpatialMaterial.new()
    material.albedo_color = color
    material.emission_enabled = true
    material.emission = color
    material.emission_energy = 0.7
    material.flags_unshaded = true
    return material


func _make_material(color):
    var material = SpatialMaterial.new()
    material.albedo_color = color
    material.roughness = 0.92
    return material


func _process(delta):
    if remaining_fuel_seconds <= 0.0:
        queue_free()
        return

    remaining_fuel_seconds = max(0.0, remaining_fuel_seconds - delta)
    _elapsed += delta

    var flicker = 1.0 + sin(_elapsed * 11.0) * 0.10 + sin(_elapsed * 17.3) * 0.055
    _outer_flame.scale = _outer_base_scale * flicker
    _inner_flame.scale = _inner_base_scale * (1.0 + sin(_elapsed * 13.7) * 0.09)
    _side_flame.scale = _side_base_scale * (1.0 + sin(_elapsed * 9.2 + 1.4) * 0.16)
    _outer_flame.translation.y = 0.78 + sin(_elapsed * 8.0) * 0.035
    _inner_flame.translation.y = 0.72 + cos(_elapsed * 10.5) * 0.025
    _side_flame.translation.y = 0.57 + sin(_elapsed * 12.0) * 0.04
    _fire_light.light_energy = 0.75 + sin(_elapsed * 12.0) * 0.11 + cos(_elapsed * 7.3) * 0.08


func interact(actor):
    if remaining_fuel_seconds <= 0.0:
        if actor.has_method("show_message"):
            actor.call("show_message", "This campfire has gone out.")
        return false

    if remaining_fuel_seconds >= MAX_FUEL_SECONDS:
        if actor.has_method("show_message"):
            actor.call("show_message", "The campfire is already fully fueled.")
        return false

    if not InventoryManager.has_item("wood", 1):
        if actor.has_method("show_message"):
            actor.call("show_message", "Campfire fuel: %s. Add Wood to keep it burning." % _format_fuel())
        return false

    if not InventoryManager.remove_item("wood", 1):
        return false

    remaining_fuel_seconds = min(MAX_FUEL_SECONDS, remaining_fuel_seconds + FUEL_PER_WOOD_SECONDS)
    if actor.has_method("show_message"):
        actor.call("show_message", "Added Wood. Campfire fuel: %s." % _format_fuel())
    return true


func _format_fuel():
    var total_seconds = int(ceil(remaining_fuel_seconds))
    var minutes = int(total_seconds / 60)
    var seconds = total_seconds % 60
    return "%d:%02d" % [minutes, seconds]
