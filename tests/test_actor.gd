extends Node

## Test actor derives its equipped tool from the actual selected inventory slot.

var last_message: String = ""


func get_equipped_tool_type() -> StringName:
	var definition := InventoryManager.get_selected_item_definition()
	return StringName(definition.get("tool_type", &""))


func show_message(message: String) -> void:
	last_message = message
