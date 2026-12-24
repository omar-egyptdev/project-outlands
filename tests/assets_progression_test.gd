extends Node

func _ready():
    _test_models_and_texture()
    _test_sound_effects()
    _test_spear_and_enemy_combat()
    _test_expanded_building()
    _test_chapter_progression()
    print("All custom asset, audio and island progression tests passed.")
    get_tree().quit()

func _test_models_and_texture():
    var paths = [
        "res://assets/textures/outlands_atlas.png",
        "res://assets/models/pine_tree.obj",
        "res://assets/models/rock_deposit.obj",
        "res://assets/models/fiber_bush.obj",
        "res://assets/models/berry_bush.obj",
        "res://assets/models/campfire.obj",
        "res://assets/models/stone_axe.obj",
        "res://assets/models/stone_pickaxe.obj",
        "res://assets/models/stone_spear.obj",
        "res://assets/models/wood_foundation.obj",
        "res://assets/models/wood_wall.obj",
        "res://assets/models/wood_roof.obj",
        "res://assets/models/wood_door.obj",
        "res://assets/models/shore_stalker.obj"
    ]
    for path in paths:
        assert(ResourceLoader.exists(path), "Missing model/texture resource: " + path)
        assert(load(path) != null, "Could not import model/texture: " + path)

func _test_sound_effects():
    var sound_ids = ["wood_hit", "stone_hit", "pickup", "footstep", "build_place", "fire_add", "enemy_hit", "enemy_growl"]
    for sound_id in sound_ids:
        assert(AudioManager.play(sound_id, -24.0, 1.0), "Could not play sound effect: " + sound_id)

func _test_spear_and_enemy_combat():
    ProgressionManager.reset_state()
    InventoryManager.clear()
    assert(InventoryManager.add_item("stone_spear", 1))
    assert(InventoryManager.get_selected_item_definition().get("tool_type", "") == "spear")
    var actor = Spatial.new()
    actor.set_script(load("res://tests/test_actor.gd"))
    add_child(actor)
    var enemy = load("res://scripts/enemy.gd").new()
    add_child(enemy)
    assert(enemy.interact(actor))
    assert(int(enemy.health) == 20)
    assert(InventoryManager.get_selected_item_durability() == 54)
    assert(enemy.interact(actor))
    assert(enemy.is_queued_for_deletion())
    assert(InventoryManager.get_selected_item_durability() == 53)
    assert(InventoryManager.get_count("raw_meat") == 2)
    assert(ProgressionManager.predators_defeated == 1)
    actor.queue_free()
    enemy.queue_free()

func _test_expanded_building():
    InventoryManager.clear()
    ProgressionManager.reset_state()
    var actor = Spatial.new()
    actor.set_script(load("res://tests/test_actor.gd"))
    add_child(actor)
    var world = Spatial.new()
    add_child(world)
    var builder = load("res://scripts/building_placer.gd").new()
    add_child(builder)
    assert(InventoryManager.add_item("wood_foundation_kit", 1))
    var foundation = builder.place_foundation(world, Vector3(0.0, 1.0, 0.0), actor)
    assert(foundation != null)
    assert(InventoryManager.add_item("wood_door_kit", 1))
    var door = builder.place_door(foundation, foundation.to_global(Vector3(0.0, 0.15, 1.4)), actor)
    assert(door != null and door.is_in_group("doors"))
    assert(door.interact(actor) and door.is_open)
    assert(door.get_node("DoorCollision").disabled)
    assert(door.interact(actor) and not door.is_open)
    assert(not door.get_node("DoorCollision").disabled)
    assert(InventoryManager.add_item("wood_roof_kit", 1))
    var roof = builder.place_roof(foundation, actor)
    assert(roof != null and roof.is_in_group("building_roofs"))
    assert(ProgressionManager.doors_placed == 1 and ProgressionManager.roofs_placed == 1)
    var restored = builder.restore_foundation(world, Vector3(9.0, 1.0, 0.0), ["north"], ["east"], true)
    assert(restored != null)
    var restored_roof = false
    var restored_door = false
    for child in restored.get_children():
        restored_roof = restored_roof or child.is_in_group("building_roofs")
        restored_door = restored_door or child.is_in_group("doors")
    assert(restored_roof and restored_door)
    world.queue_free()
    builder.queue_free()
    actor.queue_free()

func _test_chapter_progression():
    ProgressionManager.reset_state()
    assert(ProgressionManager.chapter == 0)
    ProgressionManager.record_gather("wood", 8)
    ProgressionManager.record_gather("stone", 6)
    ProgressionManager.record_gather("fiber", 4)
    assert(ProgressionManager.chapter == 1)
    ProgressionManager.record_craft("stone_axe", "stone_axe", 1)
    ProgressionManager.record_craft("stone_pickaxe", "stone_pickaxe", 1)
    assert(ProgressionManager.chapter == 2)
    ProgressionManager.record_structure("campfire")
    assert(ProgressionManager.chapter == 3)
    ProgressionManager.record_structure("foundation")
    ProgressionManager.record_structure("wall")
    assert(ProgressionManager.chapter == 4)
    ProgressionManager.record_predator_defeated()
    ProgressionManager.record_predator_defeated()
    ProgressionManager.record_predator_defeated()
    assert(ProgressionManager.chapter == 5)
    ProgressionManager.record_structure("roof")
    ProgressionManager.record_structure("door")
    assert(ProgressionManager.chapter == 6)
    for id in ["page_wreck", "page_spring", "page_west", "page_east"]:
        assert(ProgressionManager.collect_page(id))
    assert(ProgressionManager.chapter == 7)
    InventoryManager.clear()
    assert(not ProgressionManager.repair_beacon())
    assert(InventoryManager.add_item("wood", 20) and InventoryManager.add_item("stone", 15) and InventoryManager.add_item("fiber_rope", 4))
    assert(ProgressionManager.repair_beacon())
    ProgressionManager.record_boss_defeated()
    assert(ProgressionManager.chapter == 9)
    assert(ProgressionManager.get_journal().size() == 14)
    var saved = ProgressionManager.export_state()
    assert(ProgressionManager.validate_state(saved))
    var round_trip = JSON.parse(JSON.print(saved))
    assert(round_trip.error == OK)
    assert(ProgressionManager.validate_state(round_trip.result), "Serialized progress validates after JSON round-trip")
    ProgressionManager.reset_state()
    assert(ProgressionManager.import_state(saved))
    assert(ProgressionManager.chapter == 9)
    assert(ProgressionManager.roofs_placed == 1 and ProgressionManager.doors_placed == 1)
