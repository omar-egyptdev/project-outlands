extends Node

## Modular wooden building pieces snap to 3-metre island foundations.
const FOUNDATION_KIT_ID = "wood_foundation_kit"
const WALL_KIT_ID = "wood_wall_kit"
const ROOF_KIT_ID = "wood_roof_kit"
const DOOR_KIT_ID = "wood_door_kit"
const DOOR_SCRIPT = preload("res://scripts/door.gd")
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
        if existing.is_in_group("foundations") and abs(existing.translation.x-snapped_x)<0.2 and abs(existing.translation.z-snapped_z)<0.2:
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
    foundation.translation = Vector3(snapped_x, world_position.y+0.16, snapped_z)
    var instance = MeshInstance.new()
    instance.mesh = load("res://assets/models/wood_foundation.obj")
    instance.material_override = _wood_material()
    foundation.add_child(instance)
    var collision = CollisionShape.new()
    var shape = BoxShape.new()
    shape.extents = Vector3(1.5,0.15,1.5)
    collision.shape = shape
    foundation.add_child(collision)
    parent.add_child(foundation)
    ProgressionManager.record_structure("foundation")
    AudioManager.play("build_place",-4.0,rand_range(0.94,1.06))
    _message(actor,"Wood foundation placed.")
    return foundation

func place_wall(foundation, world_position, actor):
    if not _valid_foundation(foundation) or InventoryManager.get_selected_item_id()!=WALL_KIT_ID:
        _message(actor,"Select a Wood Wall Kit and aim at a foundation.")
        return null
    var side_data = _side_data(foundation,world_position)
    if _side_taken(foundation,side_data.side):
        _message(actor,"That side already has a wall or door.")
        return null
    if not InventoryManager.remove_selected_item(1):
        return null
    var wall = StaticBody.new()
    wall.name = "WoodWall"
    wall.add_to_group("building_walls")
    wall.collision_layer = 1
    wall.collision_mask = 1
    wall.set_meta("side",side_data.side)
    wall.translation = side_data.position
    wall.rotation.y = side_data.rotation
    var instance = MeshInstance.new()
    instance.mesh = load("res://assets/models/wood_wall.obj")
    instance.material_override = _wood_material()
    wall.add_child(instance)
    var collision = CollisionShape.new()
    var shape = BoxShape.new()
    shape.extents = Vector3(1.5,1.35,0.09)
    collision.shape = shape
    wall.add_child(collision)
    foundation.add_child(wall)
    ProgressionManager.record_structure("wall")
    AudioManager.play("build_place",-4.0,rand_range(0.94,1.06))
    _message(actor,"Wood wall attached to the foundation.")
    return wall

func place_door(foundation, world_position, actor):
    if not _valid_foundation(foundation) or InventoryManager.get_selected_item_id()!=DOOR_KIT_ID:
        _message(actor,"Select a Wood Door Kit and aim at a foundation side.")
        return null
    var side_data = _side_data(foundation,world_position)
    if _side_taken(foundation,side_data.side):
        _message(actor,"That side already has a wall or door.")
        return null
    if not InventoryManager.remove_selected_item(1):
        return null
    var door = _make_door(foundation,side_data.side)
    ProgressionManager.record_structure("door")
    AudioManager.play("build_place",-4.0,rand_range(0.94,1.06))
    _message(actor,"Wooden door installed. Look at it and press E to open or close it.")
    return door

func place_roof(foundation, actor):
    if not _valid_foundation(foundation) or InventoryManager.get_selected_item_id()!=ROOF_KIT_ID:
        _message(actor,"Select a Wood Roof Kit and aim at a foundation.")
        return null
    for child in foundation.get_children():
        if child.is_in_group("building_roofs"):
            _message(actor,"This foundation already has a roof.")
            return null
    if not InventoryManager.remove_selected_item(1):
        return null
    var roof = _make_roof(foundation)
    ProgressionManager.record_structure("roof")
    AudioManager.play("build_place",-3.0,0.92)
    _message(actor,"Pitched wooden roof installed.")
    return roof

func _make_door(foundation, side):
    var data = _side_transform(side)
    var door = StaticBody.new()
    door.set_script(DOOR_SCRIPT)
    door.name = "WoodenDoor"
    door.add_to_group("doors")
    door.add_to_group("building_walls")
    door.collision_layer = 1
    door.collision_mask = 1
    door.set_meta("side",side)
    door.translation = data.position
    door.rotation.y = data.rotation
    var instance = MeshInstance.new()
    instance.mesh = load("res://assets/models/wood_door.obj")
    instance.material_override = _wood_material()
    door.add_child(instance)
    var collision = CollisionShape.new()
    collision.name = "DoorCollision"
    var shape = BoxShape.new()
    shape.extents = Vector3(0.59,1.32,0.12)
    collision.shape = shape
    door.add_child(collision)
    foundation.add_child(door)
    return door

func _make_roof(foundation):
    var roof = StaticBody.new()
    roof.name = "WoodRoof"
    roof.add_to_group("building_roofs")
    roof.collision_layer = 1
    roof.collision_mask = 1
    roof.translation = Vector3(0.0,2.84,0.0)
    var instance = MeshInstance.new()
    instance.mesh = load("res://assets/models/wood_roof.obj")
    instance.material_override = _wood_material()
    roof.add_child(instance)
    var collision = CollisionShape.new()
    var shape = BoxShape.new()
    shape.extents = Vector3(1.64,0.12,1.74)
    collision.shape = shape
    collision.translation.y = 0.48
    roof.add_child(collision)
    foundation.add_child(roof)
    return roof

func _side_data(foundation, world_position):
    var local_hit = foundation.to_local(world_position)
    var side = "north"
    if abs(local_hit.x)>abs(local_hit.z):
        side = "east" if local_hit.x>=0.0 else "west"
    else:
        side = "south" if local_hit.z>=0.0 else "north"
    return _side_transform(side)

func _side_transform(side):
    if side=="east":
        return {"side":"east","position":Vector3(1.5,1.5,0.0),"rotation":PI*0.5}
    if side=="west":
        return {"side":"west","position":Vector3(-1.5,1.5,0.0),"rotation":PI*0.5}
    if side=="south":
        return {"side":"south","position":Vector3(0.0,1.5,1.5),"rotation":0.0}
    return {"side":"north","position":Vector3(0.0,1.5,-1.5),"rotation":0.0}

func _side_taken(foundation,side):
    for child in foundation.get_children():
        if child.is_in_group("building_walls") and str(child.get_meta("side",""))==side:
            return true
    return false

func _valid_foundation(foundation):
    return foundation != null and is_instance_valid(foundation) and foundation.is_in_group("foundations")

func _wood_material():
    var material = SpatialMaterial.new()
    material.albedo_texture = load("res://assets/textures/outlands_atlas.png")
    material.roughness = 0.92
    return material

func _message(actor,value):
    if actor!=null and actor.has_method("show_message"):
        actor.call("show_message",value)

func restore_foundation(parent,world_position,wall_sides=[],door_sides=[],roofed=false):
    if parent==null or not (parent is Spatial):
        return null
    var foundation=StaticBody.new()
    foundation.name="WoodFoundation"
    foundation.add_to_group("foundations")
    foundation.add_to_group("placeable_ground")
    foundation.collision_layer=1
    foundation.collision_mask=1
    foundation.translation=world_position
    var instance=MeshInstance.new()
    instance.mesh=load("res://assets/models/wood_foundation.obj")
    instance.material_override=_wood_material()
    foundation.add_child(instance)
    var collision=CollisionShape.new()
    var shape=BoxShape.new()
    shape.extents=Vector3(1.5,0.15,1.5)
    collision.shape=shape
    foundation.add_child(collision)
    parent.add_child(foundation)
    for side in wall_sides:
        _restore_wall(foundation,str(side))
    for side in door_sides:
        _make_door(foundation,str(side))
    if roofed:
        _make_roof(foundation)
    return foundation

func _restore_wall(foundation,side):
    var data=_side_transform(side)
    var wall=StaticBody.new()
    wall.name="WoodWall"
    wall.add_to_group("building_walls")
    wall.collision_layer=1
    wall.collision_mask=1
    wall.set_meta("side",side)
    wall.translation=data.position
    wall.rotation.y=data.rotation
    var instance=MeshInstance.new()
    instance.mesh=load("res://assets/models/wood_wall.obj")
    instance.material_override=_wood_material()
    wall.add_child(instance)
    var collision=CollisionShape.new()
    var shape=BoxShape.new()
    shape.extents=Vector3(1.5,1.35,0.09)
    collision.shape=shape
    wall.add_child(collision)
    foundation.add_child(wall)
    return wall
