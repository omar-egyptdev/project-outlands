extends SceneTree

const INVENTORY_SCRIPT: Script = preload("res://scripts/inventory_manager.gd")

var _failed: bool = false


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	var inventory: Node = INVENTORY_SCRIPT.new()
	root.add_child(inventory)
	await process_frame

	_check(inventory.call("get_slots").size() == 24, "inventory starts with 24 slots")
	_check(inventory.call("get_count", &"wood") == 0, "new inventory is empty")
	_check(inventory.call("add_item", &"wood", 105), "105 wood can be added")
	_check(inventory.call("get_count", &"wood") == 105, "stacked item count is correct")

	var slots: Array = inventory.call("get_slots")
	_check(slots[0].get("count", 0) == 99, "first stack respects the 99 item limit")
	_check(slots[1].get("count", 0) == 6, "overflow uses a second slot")
	_check(not inventory.call("remove_item", &"wood", 106), "removal rejects insufficient quantity")
	_check(inventory.call("get_count", &"wood") == 105, "failed removal leaves inventory unchanged")
	_check(inventory.call("remove_item", &"wood", 100), "removal can span multiple stacks")
	_check(inventory.call("get_count", &"wood") == 5, "remaining quantity after removal is correct")
	_check(not inventory.call("add_item", &"unknown_item", 1), "unknown item IDs are rejected")

	inventory.call("clear")
	_check(inventory.call("add_item", &"wood", 24 * 99), "all 24 stacks can be filled")
	_check(not inventory.call("can_add_item", &"wood", 1), "full inventory reports no available space")
	_check(not inventory.call("add_item", &"wood", 1), "full inventory rejects additional items")
	_check(inventory.call("get_count", &"wood") == 24 * 99, "failed add does not lose or create items")
	_check(inventory.call("remove_item", &"wood", 24 * 99), "full inventory can be emptied")

	inventory.call("select_slot", 4)
	_check(inventory.get("selected_slot_index") == 4, "slot selection is stored")
	_check(not inventory.call("select_slot", 24), "out-of-range selection is ignored")
	_check(inventory.get("selected_slot_index") == 4, "invalid selection does not change the selected slot")

	inventory.queue_free()
	if _failed:
		push_error("Inventory tests FAILED.")
		quit(1)
	else:
		print("All inventory tests passed.")
		quit(0)


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: " + description)
	else:
		_failed = true
		push_error("FAIL: " + description)
