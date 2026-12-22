extends Node

## Versioned JSON persistence for player state and placed island objects.

const SAVE_PATH = "user://project_outlands_save.json"
const SAVE_VERSION = 1
const CAMPFIRE_SCRIPT = preload("res://scripts/campfire.gd")
const BUILDING_PLACER_SCRIPT = preload("res://scripts/building_placer.gd")

var last_error = ""
var load_on_start = false


func save_game(player, path = SAVE_PATH, world_root = null):
    last_error = ""
    if player == null or not (player is Spatial) or not player.has_method("get_survival_state"):
        return _fail("No valid player was provided.")
    var root = _resolve_world_root(player, world_root)
    if root == null:
        return _fail("The active world is not a Spatial node.")
    var data = {
        "version": SAVE_VERSION,
        "player_position": _vector_to_array(player.global_transform.origin),
        "inventory": InventoryManager.export_state(),
        "survival": player.get_survival_state(),
        "progression": ProgressionManager.export_state(),
        "objects": _collect_world_objects(root)
    }
    var file = File.new()
    var error = file.open(path, File.WRITE)
    if error != OK:
        return _fail("Could not open save file (error %d)." % error)
    file.store_string(JSON.print(data, "\t"))
    file.close()
    return true


func load_game(player, path = SAVE_PATH, world_root = null):
    last_error = ""
    if player == null or not (player is Spatial):
        return _fail("No valid player was provided.")
    var file = File.new()
    if not file.file_exists(path):
        return _fail("No save file exists yet.")
    var error = file.open(path, File.READ)
    if error != OK:
        return _fail("Could not read save file (error %d)." % error)
    var parsed = JSON.parse(file.get_as_text())
    file.close()
    if parsed.error != OK:
        return _fail("Save file JSON is invalid: %s" % parsed.error_string)
    var data = parsed.result
    if typeof(data) != TYPE_DICTIONARY:
        return _fail("Save file root is not an object.")
    if int(data.get("version", -1)) != SAVE_VERSION:
        return _fail("This save uses an unsupported version.")
    if not _valid_vector(data.get("player_position", null)):
        return _fail("Saved player position is invalid.")
    if not InventoryManager.validate_state(data.get("inventory", null)):
        return _fail("Saved inventory is invalid.")
    if not player.has_method("validate_survival_state") or not player.validate_survival_state(data.get("survival", null)):
        return _fail("Saved survival state is invalid.")
    if data.has("progression") and not ProgressionManager.validate_state(data["progression"]):
        return _fail("Saved progression state is invalid.")
    var objects = data.get("objects", null)
    if not _validate_objects(objects):
        return _fail("Saved world objects are invalid.")
    var root = _resolve_world_root(player, world_root)
    if root == null:
        return _fail("The active world is not a Spatial node.")

    # Validate the complete save before changing the live session.
    if not InventoryManager.import_state(data["inventory"]):
        return _fail("Could not restore inventory.")
    if not player.set_survival_state(data["survival"]):
        return _fail("Could not restore survival values.")
    if data.has("progression"):
        ProgressionManager.import_state(data["progression"])
    else:
        ProgressionManager.reset_state()
    player.global_transform.origin = _array_to_vector(data["player_position"])
    if player.has_method("reset_after_load"):
        player.reset_after_load()
    _clear_saved_world_objects()
    _restore_world_objects(root, objects)
    return true


func _collect_world_objects(root):
    var result = []
    for campfire in get_tree().get_nodes_in_group("campfires"):
        if not is_instance_valid(campfire) or campfire.is_queued_for_deletion():
            continue
        if not (campfire is Spatial) or not root.is_a_parent_of(campfire):
            continue
        result.append({
            "type": "campfire",
            "position": _vector_to_array(campfire.global_transform.origin),
            "fuel": float(campfire.get("remaining_fuel_seconds"))
        })
    for foundation in get_tree().get_nodes_in_group("foundations"):
        if not is_instance_valid(foundation) or foundation.is_queued_for_deletion():
            continue
        if not (foundation is Spatial) or not root.is_a_parent_of(foundation):
            continue
        var walls = []
        var doors = []
        var roofed = false
        for child in foundation.get_children():
            if child.is_in_group("building_walls") and child.has_meta("side"):
                if child.is_in_group("doors"):
                    doors.append(str(child.get_meta("side")))
                else:
                    walls.append(str(child.get_meta("side")))
            if child.is_in_group("building_roofs"):
                roofed = true
        result.append({
            "type": "foundation",
            "position": _vector_to_array(foundation.global_transform.origin),
            "walls": walls,
            "doors": doors,
            "roofed": roofed
        })
    return result


func _validate_objects(objects):
    if typeof(objects) != TYPE_ARRAY:
        return false
    for object in objects:
        if typeof(object) != TYPE_DICTIONARY or not _valid_vector(object.get("position", null)):
            return false
        var kind = str(object.get("type", ""))
        if kind == "campfire":
            var fuel_value = object.get("fuel", null)
            var fuel_kind = typeof(fuel_value)
            if fuel_kind != TYPE_INT and fuel_kind != TYPE_REAL:
                return false
            var fuel = float(fuel_value)
            if fuel < 0.0 or fuel > 900.0 or is_nan(fuel) or is_inf(fuel):
                return false
        elif kind == "foundation":
            var walls = object.get("walls", [])
            var doors = object.get("doors", [])
            var roofed = object.get("roofed", false)
            if typeof(walls) != TYPE_ARRAY or typeof(doors) != TYPE_ARRAY or typeof(roofed) != TYPE_BOOL:
                return false
            var seen = {}
            for side in walls + doors:
                if typeof(side) != TYPE_STRING or not ["north", "south", "east", "west"].has(side):
                    return false
                if seen.has(side):
                    return false
                seen[side] = true
        else:
            return false
    return true


func _clear_saved_world_objects():
    for node in get_tree().get_nodes_in_group("campfires"):
        if is_instance_valid(node):
            node.free()
    for node in get_tree().get_nodes_in_group("foundations"):
        if is_instance_valid(node):
            node.free()


func _restore_world_objects(root, objects):
    var builder = BUILDING_PLACER_SCRIPT.new()
    add_child(builder)
    for object in objects:
        var position = _array_to_vector(object["position"])
        if object["type"] == "campfire":
            var campfire = CAMPFIRE_SCRIPT.new()
            campfire.translation = position
            campfire.remaining_fuel_seconds = float(object["fuel"])
            root.add_child(campfire)
        elif object["type"] == "foundation":
            builder.restore_foundation(root, position, object.get("walls", []), object.get("doors", []), bool(object.get("roofed", false)))
    builder.queue_free()


func _resolve_world_root(player, provided):
    if provided != null and provided is Spatial:
        return provided
    var current = get_tree().current_scene
    if current != null and current is Spatial:
        return current
    var parent = player.get_parent()
    if parent != null and parent is Spatial:
        return parent
    return null


func _vector_to_array(value):
    return [value.x, value.y, value.z]


func _valid_vector(value):
    if typeof(value) != TYPE_ARRAY or value.size() != 3:
        return false
    for component in value:
        var kind = typeof(component)
        if kind != TYPE_INT and kind != TYPE_REAL:
            return false
        var number = float(component)
        if is_nan(number) or is_inf(number):
            return false
    return true


func _array_to_vector(value):
    return Vector3(float(value[0]), float(value[1]), float(value[2]))


func _fail(message):
    last_error = message
    return false
