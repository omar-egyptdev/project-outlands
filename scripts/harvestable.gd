extends StaticBody3D

## Resource node that rewards extra materials when the matching tool is selected.

@export var item_id: StringName = &"wood"
@export_range(1, 20, 1) var item_amount: int = 1
@export var display_name: String = "Resource"
@export_range(1, 10, 1) var harvest_uses: int = 1
@export var bonus_tool_type: StringName = &""
@export var recommended_tool_id: StringName = &""
@export_range(0, 20, 1) var tool_bonus_amount: int = 0

var _uses_remaining: int = 1


func _ready() -> void:
	add_to_group("interactable")
	_uses_remaining = maxi(1, harvest_uses)


func interact(actor: Node) -> bool:
	if _uses_remaining <= 0:
		return false

	var equipped_tool_type: StringName = &""
	if actor.has_method("get_equipped_tool_type"):
		equipped_tool_type = StringName(actor.call("get_equipped_tool_type"))

	var matching_tool_equipped := (
		bonus_tool_type != &""
		and equipped_tool_type == bonus_tool_type
	)
	var equipped_item_id := InventoryManager.get_selected_item_id()
	var amount_to_collect := item_amount
	if matching_tool_equipped:
		amount_to_collect += tool_bonus_amount

	if not InventoryManager.can_add_item(item_id, amount_to_collect):
		if actor.has_method("show_message"):
			actor.call("show_message", "Inventory full. Make room before gathering more.")
		return false

	if not InventoryManager.add_item(item_id, amount_to_collect):
		return false

	_uses_remaining -= 1
	var definition := InventoryManager.get_item_definition(item_id)
	var item_name: String = str(definition.get("name", String(item_id)))
	var message := "Collected %d %s." % [amount_to_collect, item_name]

	var tool_broke := false
	if matching_tool_equipped:
		InventoryManager.damage_selected_item(1)
		tool_broke = InventoryManager.get_selected_item_id() != equipped_item_id
		var tool_name := str(
			InventoryManager.get_item_definition(equipped_item_id).get("name", "tool")
		)
		message = "Used %s: +%d %s." % [tool_name, amount_to_collect, item_name]
		if tool_broke:
			message += " Your %s broke." % tool_name
	elif bonus_tool_type != &"":
		var recommended_name := str(
			InventoryManager.get_item_definition(recommended_tool_id).get(
				"name",
				"the matching tool"
			)
		)
		message += " Equip a %s for extra yield." % recommended_name

	if _uses_remaining > 0:
		message += " %d hit(s) remaining." % _uses_remaining
	else:
		queue_free()

	if actor.has_method("show_message"):
		actor.call("show_message", message)

	return true
