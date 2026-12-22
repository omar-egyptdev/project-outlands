extends Node
var last_message=""
var test_thirst=50.0
var test_hunger=50.0
func get_equipped_tool_type():
 return str(InventoryManager.get_selected_item_definition().get("tool_type",""))
func show_message(message):
 last_message=message
func restore_thirst(amount):
 var restored=min(100.0,test_thirst+amount)-test_thirst
 test_thirst+=restored
 return restored
func restore_hunger(amount):
 var restored=min(100.0,test_hunger+amount)-test_hunger
 test_hunger+=restored
 return restored
