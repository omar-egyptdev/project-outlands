extends Node

## Regression tests run inside the project so its ItemDatabase and
## InventoryManager autoloads are initialized exactly as they are in-game.

var _failed: bool = false


func _ready() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	InventoryManager.clear()

	_check(InventoryManager.get_slots().size() == 24, "inventory has 24 slots")
	_check(InventoryManager.get_count(&"wood") == 0, "new inventory is empty")
	_check(InventoryManager.add_item(&"wood", 105), "105 wood can be added")
	_check(InventoryManager.get_count(&"wood") == 105, "stacked item count is correct")

	var slots := InventoryManager.get_slots()
	_check(int(slots[0].get("count", 0)) == 99, "first stack respects the 99 item limit")
	_check(int(slots[1].get("count", 0)) == 6, "overflow uses a second slot")
	_check(not InventoryManager.remove_item(&"wood", 106), "removal rejects insufficient quantity")
	_check(InventoryManager.get_count(&"wood") == 105, "failed removal leaves inventory unchanged")
	_check(InventoryManager.remove_item(&"wood", 100), "removal can span multiple stacks")
	_check(InventoryManager.get_count(&"wood") == 5, "remaining quantity after removal is correct")
	_check(not InventoryManager.add_item(&"unknown_item", 1), "unknown item IDs are rejected")

	InventoryManager.clear()
	_check(InventoryManager.add_item(&"wood", 24 * 99), "all 24 stacks can be filled")
	_check(not InventoryManager.can_add_item(&"wood", 1), "full inventory reports no available space")
	_check(not InventoryManager.add_item(&"wood", 1), "full inventory rejects additional items")
	_check(
		InventoryManager.get_count(&"wood") == 24 * 99,
		"failed add does not lose or create items"
	)
	_check(InventoryManager.remove_item(&"wood", 24 * 99), "full inventory can be emptied")

	InventoryManager.select_slot(4)
	_check(InventoryManager.selected_slot_index == 4, "slot selection is stored")
	InventoryManager.select_slot(24)
	_check(
		InventoryManager.selected_slot_index == 4,
		"out-of-range selection does not change the selected slot"
	)

	if _failed:
		push_error("Inventory tests FAILED.")
		get_tree().quit(1)
	else:
		print("All inventory tests passed.")
		get_tree().quit(0)


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: " + description)
	else:
		_failed = true
		push_error("FAIL: " + description)
