extends StaticBody
export(String) var item_id = "wood"
export(int, 1, 20) var item_amount = 1
export(String) var display_name = "Resource"
export(int, 1, 10) var harvest_uses = 1
export(String) var bonus_tool_type = ""
export(String) var recommended_tool_id = ""
export(int, 0, 20) var tool_bonus_amount = 0
var _uses_remaining = 1
func _ready():
 add_to_group("interactable")
 _uses_remaining = max(1, harvest_uses)
func interact(actor):
 if _uses_remaining <= 0:
  return false
 var equipped_type = str(actor.call("get_equipped_tool_type")) if actor.has_method("get_equipped_tool_type") else ""
 var matching = bonus_tool_type != "" and equipped_type == bonus_tool_type
 var equipped_id = InventoryManager.get_selected_item_id()
 var amount = item_amount + (tool_bonus_amount if matching else 0)
 if not InventoryManager.can_add_item(item_id, amount):
  if actor.has_method("show_message"):
   actor.call("show_message", "Inventory full. Make room before gathering more.")
  return false
 if not InventoryManager.add_item(item_id, amount):
  return false
 _uses_remaining -= 1
 ProgressionManager.record_gather(item_id, amount)
 if item_id == "wood":
  AudioManager.play("wood_hit", -4.0, rand_range(0.94, 1.08))
 elif item_id == "stone":
  AudioManager.play("stone_hit", -4.0, rand_range(0.92, 1.06))
 else:
  AudioManager.play("pickup", -6.0, rand_range(0.94, 1.08))
 var label = str(InventoryManager.get_item_definition(item_id).get("name", item_id))
 var message = "Collected %d %s." % [amount, label]
 if matching:
  InventoryManager.damage_selected_item(1)
  var broke = InventoryManager.get_selected_item_id() != equipped_id
  var tool_name = str(InventoryManager.get_item_definition(equipped_id).get("name", "tool"))
  message = "Used %s: +%d %s." % [tool_name, amount, label]
  if broke:
   message += " Your %s broke." % tool_name
 elif bonus_tool_type != "":
  var recommended = str(InventoryManager.get_item_definition(recommended_tool_id).get("name", "matching tool"))
  message += " Equip a %s for extra yield." % recommended
 if _uses_remaining > 0:
  message += " %d hit(s) remaining." % _uses_remaining
 else:
  queue_free()
 if actor.has_method("show_message"):
  actor.call("show_message", message)
 return true
