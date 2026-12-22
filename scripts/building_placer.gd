extends Node

## Places grid-aligned wooden foundations and side-mounted wall panels.

const FOUNDATION_KIT_ID = "wood_foundation_kit"
const WALL_KIT_ID = "wood_wall_kit"
const GRID_SIZE = 3.0


func place_foundation(parent, world_position, actor):
    if parent == null or not (parent is Spatial):
        _message(actor, "There is nowhere to place the foundation.")
        return null
    if InventoryManager.get_selected_item_id() != FOUNDATION_KIT_ID:
        _message(actor, "Select a Wood Foundation Kit first.")
        return null

    var snapped_x = round(world_position.x / GRID_SIZE) * GRID_SIZE
    var snapped_z = round(world_position.z / GRID_SIZE) * GRID_SIZE

    for existing in parent.get_children():
        if existing.is_in_group("foundations"):
            if abs(existing.translation.x - snapped_x) < 0.2 and abs(existing.translation.z - snapped_z) < 0.2:
                _message(actor, "A foundation already occupies that grid space.")
                return null

    if not InventoryManager.remove_selected_item(1):
        return null

    var foundation = StaticBody.new()
    foundation.name = "WoodFoundation"
    foundation.add_to_group("foundations")
    foundation.add_to_group("placeable_ground")
    foundation.collision_layer = 1
    foundation.collision_mask = 1
    foundation.translation = Vector3(snapped_x, world_position.y + 0.16, snapped_z)

    var mesh = load("res://assets/models/wood_foundation.obj")
    var instance = MeshInstance.new()
    instance.mesh = mesh
    instance.material_override = _wood_material()
    foundation.add_child(instance)

    var collision = CollisionShape.new()
    var shape = BoxShape.new()
    shape.extents = Vector3(1.5, 0.15, 1.5)
    collision.shape = shape
    foundation.add_child(collision)

    parent.add_child(foundation)
    ProgressionManager.record_structure("foundation")
    AudioManager.play("build_place", -4.0, rand_range(0.94, 1.06))
    _message(actor, "Wood foundation placed.")
    return foundation


func place_wall(foundation, world_position, actor):
    if foundation == null or not is_instance_valid(foundation) or not foundation.is_in_group("foundations"):
        _message(actor, "Aim at one of your wooden foundations to attach a wall.")
        return null
    if InventoryManager.get_selected_item_id() != WALL_KIT_ID:
        _message(actor, "Select a Wood Wall Kit first.")
        return null

    var local_hit = foundation.to_local(world_position)
    var side = ""
    var local_position = Vector3.ZERO
    var wall_rotation = 0.0

    if abs(local_hit.x) > abs(local_hit.z):
        if local_hit.x >= 0.0:
            side = "east"
            local_position = Vector3(1.5, 1.5, 0.0)
        else:
            side = "west"
            local_position = Vector3(-1.5, 1.5, 0.0)
        wall_rotation = PI * 0.5
    else:
        if local_hit.z >= 0.0:
            side = "south"
            local_position = Vector3(0.0, 1.5, 1.5)
        else:
            side = "north"
            local_position = Vector3(0.0, 1.5, -1.5)

    for child in foundation.get_children():
        if child.is_in_group("building_walls") and str(child.get_meta("side", "")) == side:
            _message(actor, "That side of this foundation already has a wall.")
            return null

    if not InventoryManager.remove_selected_item(1):
        return null

    var wall = StaticBody.new()
    wall.name = "WoodWall"
    wall.add_to_group("building_walls")
    wall.collision_layer = 1
    wall.collision_mask = 1
    wall.set_meta("side", side)
    wall.translation = local_position
    wall.rotation.y = wall_rotation

    var mesh = load("res://assets/models/wood_wall.obj")
    var instance = MeshInstance.new()
    instance.mesh = mesh
    instance.material_override = _wood_material()
    wall.add_child(instance)

    var collision = CollisionShape.new()
    var shape = BoxShape.new()
    shape.extents = Vector3(1.5, 1.35, 0.09)
    collision.shape = shape
    wall.add_child(collision)

    foundation.add_child(wall)
    ProgressionManager.record_structure("wall")
    AudioManager.play("build_place", -4.0, rand_range(0.94, 1.06))
    _message(actor, "Wood wall attached to the foundation.")
    return wall


func _wood_material():
    var material = SpatialMaterial.new()
    material.albedo_texture = load("res://assets/textures/outlands_atlas.png")
    material.roughness = 0.92
    return material


func _message(actor, value):
    if actor != null and actor.has_method("show_message"):
        actor.call("show_message", value)


func restore_foundation(parent, world_position, wall_sides):
    if parent == null or not (parent is Spatial):
        return null
    var foundation = StaticBody.new()
    foundation.name = "WoodFoundation"
    foundation.add_to_group("foundations")
    foundation.add_to_group("placeable_ground")
    foundation.collision_layer = 1
    foundation.collision_mask = 1
    foundation.translation = world_position

    var mesh = CubeMesh.new()
    mesh.size = Vector3(3.0, 0.3, 3.0)
    var instance = MeshInstance.new()
    instance.mesh = mesh
    instance.material_override = _wood_material()
    foundation.add_child(instance)

    var collision = CollisionShape.new()
    var shape = BoxShape.new()
    shape.extents = Vector3(1.5, 0.15, 1.5)
    collision.shape = shape
    foundation.add_child(collision)
    parent.add_child(foundation)

    for side in wall_sides:
        _restore_wall(foundation, str(side))
    return foundation


func _restore_wall(foundation, side):
    var local_position = Vector3.ZERO
    var wall_rotation = 0.0
    if side == "east":
        local_position = Vector3(1.5, 1.5, 0.0)
        wall_rotation = PI * 0.5
    elif side == "west":
        local_position = Vector3(-1.5, 1.5, 0.0)
        wall_rotation = PI * 0.5
    elif side == "south":
        local_position = Vector3(0.0, 1.5, 1.5)
    elif side == "north":
        local_position = Vector3(0.0, 1.5, -1.5)
    else:
        return null

    var wall = StaticBody.new()
    wall.name = "WoodWall"
    wall.add_to_group("building_walls")
    wall.collision_layer = 1
    wall.collision_mask = 1
    wall.set_meta("side", side)
    wall.translation = local_position
    wall.rotation.y = wall_rotation

    var mesh = CubeMesh.new()
    mesh.size = Vector3(3.0, 2.7, 0.18)
    var instance = MeshInstance.new()
    instance.mesh = mesh
    instance.material_override = _wood_material()
    wall.add_child(instance)

    var collision = CollisionShape.new()
    var shape = BoxShape.new()
    shape.extents = Vector3(1.5, 1.35, 0.09)
    collision.shape = shape
    wall.add_child(collision)
    foundation.add_child(wall)
    return wall
