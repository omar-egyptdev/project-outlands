extends Spatial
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


var test_survival = {
 "health": 100.0,
 "hunger": 100.0,
 "thirst": 100.0,
 "stamina": 100.0
}


func get_survival_state():
 return test_survival.duplicate(true)


func validate_survival_state(data):
 if typeof(data) != TYPE_DICTIONARY:
  return false
 for key in ["health", "hunger", "thirst", "stamina"]:
  if not data.has(key):
   return false
  var value = float(data[key])
  if value < 0.0 or value > 100.0:
   return false
 return true


func set_survival_state(data):
 if not validate_survival_state(data):
  return false
 test_survival = data.duplicate(true)
 return true


func reset_after_load():
 pass
