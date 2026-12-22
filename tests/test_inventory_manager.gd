extends Node

## Regression tests for inventory, crafting, hotbar selection, resource tools, and durability.

const HARVESTABLE_SCRIPT: Script = preload("res://scripts/harvestable.gd")
const TEST_ACTOR_SCRIPT: Script = preload("res://tests/test_actor.gd")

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
	_check(
		int(InventoryManager.get_slot(0).get("durability", 0)) == 45,
		"crafted stone axe starts with 45 durability"
	)
	_check(InventoryManager.get_count(&"wood") == 0, "stone axe consumes wood")
	_check(InventoryManager.get_count(&"stone") == 0, "stone axe consumes stone")
	_check(InventoryManager.get_count(&"fiber") == 0, "stone axe consumes fiber")

	InventoryManager.clear()
	_check(InventoryManager.add_item(&"wood", 3), "pickaxe wood ingredients can be added")
	_check(InventoryManager.add_item(&"stone", 3), "pickaxe stone ingredients can be added")
	_check(InventoryManager.add_item(&"fiber", 2), "pickaxe fiber ingredients can be added")
	_check(CraftingManager.craft(&"stone_pickaxe"), "stone pickaxe recipe crafts")
	_check(InventoryManager.get_count(&"stone_pickaxe") == 1, "stone pickaxe enters inventory")
	_check(
		int(InventoryManager.get_slot(0).get("durability", 0)) == 60,
		"crafted stone pickaxe starts with 60 durability"
	)

	InventoryManager.clear()
	_check(InventoryManager.add_item(&"wood", 5), "campfire wood ingredients can be added")
	_check(InventoryManager.add_item(&"stone", 4), "campfire stone ingredients can be added")
	_check(CraftingManager.craft(&"campfire_kit"), "campfire kit recipe crafts")
	_check(InventoryManager.get_count(&"campfire_kit") == 1, "campfire kit enters inventory")

	InventoryManager.clear()
	InventoryManager.select_hotbar_slot(4)
	_check(InventoryManager.selected_slot_index == 4, "hotbar selection is stored")
	_check(not InventoryManager.select_hotbar_slot(6), "hotbar rejects a seventh slot")
	_check(InventoryManager.selected_slot_index == 4, "invalid hotbar selection leaves selection unchanged")
	InventoryManager.select_slot(10)
	_check(InventoryManager.selected_slot_index == 10, "full inventory can still select a non-hotbar slot")

	var actor := TEST_ACTOR_SCRIPT.new() as Node
	add_child(actor)

	# Bare hands can gather a tree, but yield only the base amount.
	InventoryManager.clear()
	var bare_tree := _make_harvestable(&"wood", 1, 3, &"axe", &"stone_axe", 2)
	await get_tree().process_frame
	for _hit in range(3):
		bare_tree.call("interact", actor)
	_check(InventoryManager.get_count(&"wood") == 3, "bare hands gather one wood per tree hit")
	_check(int(bare_tree.get("_uses_remaining")) == 0, "tree takes three hits to fell")

	# The matching axe triples yield and loses one durability per successful hit.
	InventoryManager.clear()
	_check(InventoryManager.add_item(&"stone_axe", 1), "crafted axe can be placed in hotbar")
	InventoryManager.select_hotbar_slot(0)
	var axe_tree := _make_harvestable(&"wood", 1, 3, &"axe", &"stone_axe", 2)
	await get_tree().process_frame
	for _hit in range(3):
		axe_tree.call("interact", actor)
	_check(InventoryManager.get_count(&"wood") == 9, "stone axe triples wood yield across the tree")
	_check(str(actor.get("last_message")).contains("Stone Axe"), "matching tool use is reported to the player")
	_check(
		InventoryManager.get_selected_item_durability() == 42,
		"stone axe loses one durability for each successful tree hit"
	)

	# The wrong tool receives no yield bonus and takes no durability damage.
	InventoryManager.clear()
	_check(InventoryManager.add_item(&"stone_pickaxe", 1), "wrong tool can be selected")
	InventoryManager.select_hotbar_slot(0)
	var wrong_tool_tree := _make_harvestable(&"wood", 1, 3, &"axe", &"stone_axe", 2)
	await get_tree().process_frame
	wrong_tool_tree.call("interact", actor)
	_check(InventoryManager.get_count(&"wood") == 1, "wrong tool receives only base tree yield")
	_check(str(actor.get("last_message")).contains("Stone Axe"), "resource hints the correct tool")
	_check(
		InventoryManager.get_selected_item_durability() == 60,
		"wrong tool does not lose durability"
	)

	# Pickaxes increase stone yield and lose durability per successful hit.
	InventoryManager.clear()
	_check(InventoryManager.add_item(&"stone_pickaxe", 1), "stone pickaxe can be selected")
	InventoryManager.select_hotbar_slot(0)
	var rock := _make_harvestable(&"stone", 1, 3, &"pickaxe", &"stone_pickaxe", 2)
	await get_tree().process_frame
	for _hit in range(3):
		rock.call("interact", actor)
	_check(InventoryManager.get_count(&"stone") == 9, "stone pickaxe triples stone yield")
	_check(
		InventoryManager.get_selected_item_durability() == 57,
		"stone pickaxe loses one durability for each successful mining hit"
	)

	# A tool breaks cleanly when its durability reaches zero.
	InventoryManager.clear()
	_check(InventoryManager.add_item(&"stone_axe", 1), "nearly broken axe can be prepared")
	InventoryManager.select_hotbar_slot(0)
	_check(InventoryManager.damage_selected_item(44), "axe durability can be reduced to one")
	_check(InventoryManager.get_selected_item_durability() == 1, "axe has one durability before its last hit")
	var breaking_tree := _make_harvestable(&"wood", 1, 3, &"axe", &"stone_axe", 2)
	await get_tree().process_frame
	breaking_tree.call("interact", actor)
	_check(InventoryManager.get_count(&"wood") == 3, "last tool hit still grants its correct yield")
	_check(InventoryManager.get_count(&"stone_axe") == 0, "broken axe is removed from inventory")
	_check(InventoryManager.get_selected_item_id() == &"", "broken hotbar slot becomes empty")
	_check(str(actor.get("last_message")).contains("broke"), "player is told when a tool breaks")

	# A full inventory must not consume a resource hit.
	InventoryManager.clear()
	_check(InventoryManager.add_item(&"wood", 24 * 99), "test can fill every inventory slot")
	var blocked_bush := _make_harvestable(&"fiber", 2, 1, &"", &"", 0)
	await get_tree().process_frame
	blocked_bush.call("interact", actor)
	_check(InventoryManager.get_count(&"fiber") == 0, "full inventory blocks resource collection")
	_check(int(blocked_bush.get("_uses_remaining")) == 1, "full inventory does not damage a resource node")

	actor.queue_free()
	InventoryManager.clear()

	if _failed:
		push_error("Inventory, crafting, and gathering tests FAILED.")
		get_tree().quit(1)
	else:
		print("All inventory, crafting, gathering, and durability tests passed.")
		get_tree().quit(0)


func _make_harvestable(
	item_id: StringName,
	base_amount: int,
	uses: int,
	tool_type: StringName,
	recommended_tool: StringName,
	tool_bonus: int
) -> StaticBody3D:
	var resource := StaticBody3D.new()
	resource.set_script(HARVESTABLE_SCRIPT)
	resource.set("item_id", item_id)
	resource.set("item_amount", base_amount)
	resource.set("display_name", String(item_id).capitalize() + " resource")
	resource.set("harvest_uses", uses)
	resource.set("bonus_tool_type", tool_type)
	resource.set("recommended_tool_id", recommended_tool)
	resource.set("tool_bonus_amount", tool_bonus)
	add_child(resource)
	return resource


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: " + description)
	else:
		_failed = true
		push_error("FAIL: " + description)
