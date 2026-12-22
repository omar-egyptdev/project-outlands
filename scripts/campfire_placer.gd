extends Node

## Places a campfire only after validating a selected kit and a live Spatial parent.

const CAMPFIRE_SCRIPT = preload("res://scripts/campfire.gd")


func place_at(parent, world_position, actor):
    if parent == null or not (parent is Spatial):
        if actor.has_method("show_message"):
            actor.call("show_message", "There is nowhere to place the campfire.")
        return null

    if InventoryManager.get_selected_item_id() != "campfire_kit":
        if actor.has_method("show_message"):
            actor.call("show_message", "Select the Campfire Kit in your hotbar first.")
        return null

    if not InventoryManager.has_item("campfire_kit", 1):
        if actor.has_method("show_message"):
            actor.call("show_message", "You do not have a Campfire Kit.")
        return null

    if not InventoryManager.remove_item("campfire_kit", 1):
        return null

    var campfire = CAMPFIRE_SCRIPT.new()
    campfire.translation = world_position + Vector3(0.0, 0.035, 0.0)
    parent.add_child(campfire)
    ProgressionManager.record_structure("campfire")
    AudioManager.play("build_place", -4.0, rand_range(0.94, 1.06))

    if actor.has_method("show_message"):
        actor.call("show_message", "Campfire placed. Add Wood to keep it burning.")
    return campfire
