extends Node

## Regression tests for inventory stacking and field-crafting transactions.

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

	InventoryManager.clear()
	_check(InventoryManager.add_item(&"fiber", 3), "crafting ingredients can be gathered")
	_check(CraftingManager.can_craft(&"fiber_rope"), "rope recipe validates with enough fiber")
	_check(CraftingManager.craft(&"fiber_rope"), "rope recipe crafts successfully")
	_check(InventoryManager.get_count(&"fiber") == 0, "crafting consumes ingredients")
	_check(InventoryManager.get_count(&"fiber_rope") == 1, "crafted rope enters inventory")
	_check(not CraftingManager.can_craft(&"fiber_rope"), "recipe disables when ingredients are missing")

	InventoryManager.clear()
	_check(InventoryManager.add_item(&"wood", 23 * 99), "test can fill 23 inventory slots")
	_check(InventoryManager.add_item(&"fiber", 3), "last inventory slot can hold recipe ingredients")
	_check(InventoryManager.get_slots().size() == 24, "inventory remains fixed at 24 slots")
	_check(
		CraftingManager.can_craft(&"fiber_rope"),
		"crafting can reuse a slot freed by consuming ingredients"
	)
	_check(CraftingManager.craft(&"fiber_rope"), "crafting succeeds when ingredient removal frees output space")
	_check(InventoryManager.get_count(&"fiber_rope") == 1, "result occupies the freed slot")
	_check(InventoryManager.get_count(&"fiber") == 0, "freed-slot crafting consumes fiber")

	InventoryManager.clear()
	_check(InventoryManager.add_item(&"wood", 3), "axe wood ingredients can be added")
	_check(InventoryManager.add_item(&"stone", 2), "axe stone ingredients can be added")
	_check(InventoryManager.add_item(&"fiber", 2), "axe fiber ingredients can be added")
	_check(CraftingManager.craft(&"stone_axe"), "stone axe recipe crafts")
	_check(InventoryManager.get_count(&"stone_axe") == 1, "stone axe is added to inventory")
	_check(InventoryManager.get_count(&"wood") == 0, "stone axe consumes wood")
	_check(InventoryManager.get_count(&"stone") == 0, "stone axe consumes stone")
	_check(InventoryManager.get_count(&"fiber") == 0, "stone axe consumes fiber")

	InventoryManager.clear()
	_check(InventoryManager.add_item(&"wood", 3), "pickaxe wood ingredients can be added")
	_check(InventoryManager.add_item(&"stone", 3), "pickaxe stone ingredients can be added")
	_check(InventoryManager.add_item(&"fiber", 2), "pickaxe fiber ingredients can be added")
	_check(CraftingManager.craft(&"stone_pickaxe"), "stone pickaxe recipe crafts")
	_check(InventoryManager.get_count(&"stone_pickaxe") == 1, "stone pickaxe enters inventory")

	InventoryManager.clear()
	_check(InventoryManager.add_item(&"wood", 5), "campfire wood ingredients can be added")
	_check(InventoryManager.add_item(&"stone", 4), "campfire stone ingredients can be added")
	_check(CraftingManager.craft(&"campfire_kit"), "campfire kit recipe crafts")
	_check(InventoryManager.get_count(&"campfire_kit") == 1, "campfire kit enters inventory")

	InventoryManager.clear()
	InventoryManager.select_slot(4)
	_check(InventoryManager.selected_slot_index == 4, "slot selection is stored")
	InventoryManager.select_slot(24)
	_check(
		InventoryManager.selected_slot_index == 4,
		"out-of-range selection does not change the selected slot"
	)

	if _failed:
		push_error("Inventory and crafting tests FAILED.")
		get_tree().quit(1)
	else:
		print("All inventory and crafting tests passed.")
		get_tree().quit(0)


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: " + description)
	else:
		_failed = true
		push_error("FAIL: " + description)
