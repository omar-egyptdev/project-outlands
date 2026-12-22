extends Node
signal inventory_changed
signal selected_slot_changed(index)
const SLOT_COUNT = 24
const HOTBAR_SLOT_COUNT = 6
const DEFAULT_MAX_STACK = 99
var _slots = []
var selected_slot_index = 0

func _ready():
 for i in range(SLOT_COUNT):
  _slots.append({})

func _new_slot(item_id, count):
 var slot = {"item_id":item_id,"count":count}
 var maximum = int(ItemDatabase.get_definition(item_id).get("max_durability", 0))
 if maximum > 0:
  slot["durability"] = maximum
 return slot

func _can_add(slots, item_id, amount):
 if amount <= 0 or not ItemDatabase.has_item(item_id):
  return false
 var maximum = max(1, int(ItemDatabase.get_definition(item_id).get("max_stack", DEFAULT_MAX_STACK)))
 var space = 0
 for slot in slots:
  if slot.empty():
   space += maximum
  elif slot.get("item_id", "") == item_id:
   space += maximum - int(slot.get("count", 0))
 return space >= amount

func can_add_item(item_id, amount = 1):
 return _can_add(_slots, item_id, amount)

func can_add_item_after_removal(item_id, amount, costs):
 if amount <= 0 or not ItemDatabase.has_item(item_id):
  return false
 var simulated = get_slots()
 for ingredient in costs.keys():
  var remaining = int(costs[ingredient])
  if remaining < 0 or get_count(ingredient) < remaining:
   return false
  for i in range(simulated.size()):
   if remaining <= 0:
    break
   var slot = simulated[i]
   if slot.empty() or slot.get("item_id", "") != ingredient:
    continue
   var removed = min(remaining, int(slot.get("count", 0)))
   var new_count = int(slot.get("count", 0)) - removed
   simulated[i] = {} if new_count <= 0 else {"item_id":ingredient,"count":new_count}
   remaining -= removed
  if remaining > 0:
   return false
 return _can_add(simulated, item_id, amount)

func add_item(item_id, amount = 1):
 if not can_add_item(item_id, amount):
  return false
 var maximum = max(1, int(ItemDatabase.get_definition(item_id).get("max_stack", DEFAULT_MAX_STACK)))
 var remaining = amount
 for i in range(_slots.size()):
  if remaining <= 0:
   break
  var slot = _slots[i]
  if slot.empty() or slot.get("item_id", "") != item_id:
   continue
  var added = min(remaining, maximum - int(slot.get("count", 0)))
  slot["count"] = int(slot.get("count", 0)) + added
  _slots[i] = slot
  remaining -= added
 for i in range(_slots.size()):
  if remaining <= 0:
   break
  if not _slots[i].empty():
   continue
  var added = min(remaining, maximum)
  _slots[i] = _new_slot(item_id, added)
  remaining -= added
 emit_signal("inventory_changed")
 return true

func remove_item(item_id, amount = 1):
 if amount <= 0 or get_count(item_id) < amount:
  return false
 var remaining = amount
 for i in range(_slots.size()):
  if remaining <= 0:
   break
  var slot = _slots[i]
  if slot.empty() or slot.get("item_id", "") != item_id:
   continue
  var removed = min(remaining, int(slot.get("count", 0)))
  var left = int(slot.get("count", 0)) - removed
  _slots[i] = {} if left <= 0 else {"item_id":item_id,"count":left}
  remaining -= removed
 emit_signal("inventory_changed")
 return true

func damage_selected_item(amount = 1):
 if amount <= 0:
  return false
 var slot = get_selected_slot()
 if slot.empty():
  return false
 var item_id = str(slot.get("item_id", ""))
 var maximum = int(ItemDatabase.get_definition(item_id).get("max_durability", 0))
 if maximum <= 0:
  return false
 var remaining = int(slot.get("durability", maximum)) - amount
 if remaining <= 0:
  _slots[selected_slot_index] = {}
 else:
  slot["durability"] = remaining
  _slots[selected_slot_index] = slot
 emit_signal("inventory_changed")
 return true

func get_selected_item_durability():
 var slot = get_selected_slot()
 if slot.empty():
  return -1
 var maximum = int(ItemDatabase.get_definition(slot.get("item_id", "")).get("max_durability", 0))
 return int(slot.get("durability", maximum)) if maximum > 0 else -1

func get_selected_item_max_durability():
 return int(ItemDatabase.get_definition(get_selected_item_id()).get("max_durability", 0))

func has_item(item_id, amount = 1):
 return amount >= 0 and get_count(item_id) >= amount

func get_count(item_id):
 var total = 0
 for slot in _slots:
  if not slot.empty() and slot.get("item_id", "") == item_id:
   total += int(slot.get("count", 0))
 return total

func get_slots():
 return _slots.duplicate(true)

func get_slot(index):
 return {} if index < 0 or index >= _slots.size() else _slots[index].duplicate(true)

func get_selected_slot():
 return get_slot(selected_slot_index)

func get_selected_item_id():
 var slot = get_selected_slot()
 return "" if slot.empty() else str(slot.get("item_id", ""))

func get_selected_item_definition():
 return ItemDatabase.get_definition(get_selected_item_id())

func select_slot(index):
 if index < 0 or index >= SLOT_COUNT or index == selected_slot_index:
  return
 selected_slot_index = index
 emit_signal("selected_slot_changed", index)

func select_hotbar_slot(index):
 if index < 0 or index >= HOTBAR_SLOT_COUNT:
  return false
 select_slot(index)
 return true

func get_item_definition(item_id):
 return ItemDatabase.get_definition(item_id)

func get_summary():
 var parts = []
 for id in ["wood","stone","fiber"]:
  parts.append("%s  %d" % [ItemDatabase.get_definition(id).get("name", id), get_count(id)])
 return "   |   ".join(parts)

func clear():
 for i in range(_slots.size()):
  _slots[i] = {}
 selected_slot_index = 0
 emit_signal("inventory_changed")
 emit_signal("selected_slot_changed", 0)

func remove_selected_item(amount=1):
 if amount<=0:
  return false
 var slot=get_selected_slot()
 if slot.empty() or int(slot.get("count",0))<amount:
  return false
 var remaining=int(slot.get("count",0))-amount
 if remaining<=0:
  _slots[selected_slot_index]={}
 else:
  slot["count"]=remaining
  _slots[selected_slot_index]=slot
 emit_signal("inventory_changed")
 return true


func validate_state(data):
    if typeof(data) != TYPE_DICTIONARY:
        return false
    var saved_slots = data.get("slots", [])
    if typeof(saved_slots) != TYPE_ARRAY or saved_slots.size() != SLOT_COUNT:
        return false
    var selected = int(data.get("selected_slot_index", -1))
    if selected < 0 or selected >= SLOT_COUNT:
        return false
    for slot in saved_slots:
        if typeof(slot) != TYPE_DICTIONARY:
            return false
        if slot.empty():
            continue
        var item_id = str(slot.get("item_id", ""))
        if not ItemDatabase.has_item(item_id):
            return false
        var definition = ItemDatabase.get_definition(item_id)
        var count = int(slot.get("count", 0))
        var maximum_stack = max(1, int(definition.get("max_stack", DEFAULT_MAX_STACK)))
        if count <= 0 or count > maximum_stack:
            return false
        var maximum_durability = int(definition.get("max_durability", 0))
        if maximum_durability > 0:
            var durability = int(slot.get("durability", maximum_durability))
            if count != 1 or durability <= 0 or durability > maximum_durability:
                return false
    return true


func export_state():
    return {
        "selected_slot_index": selected_slot_index,
        "slots": get_slots()
    }


func import_state(data):
    if not validate_state(data):
        return false
    _slots = data["slots"].duplicate(true)
    selected_slot_index = int(data["selected_slot_index"])
    emit_signal("inventory_changed")
    emit_signal("selected_slot_changed", selected_slot_index)
    return true
