extends Node
var last_message=""
func get_equipped_tool_type():
 return str(InventoryManager.get_selected_item_definition().get("tool_type",""))
func show_message(message):
 last_message=message
