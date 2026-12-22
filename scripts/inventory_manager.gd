extends Node

## A fixed 24-slot inventory with stack limits, a six-slot hotbar, and durable tools.

signal inventory_changed
signal selected_slot_changed(index: int)

const SLOT_COUNT: int = 24
const HOTBAR_SLOT_COUNT: int = 6
const DEFAULT_MAX_STACK: int = 99

var _slots: Array[Dictionary] = []
var selected_slot_index: int = 0


func _ready() -> void:
	_slots.clear()
	for _index in range(SLOT_COUNT):
		_slots.append({})


func can_add_item(item_id: StringName, amount: int = 1) -> bool:
	return _can_add_to_slots(_slots, item_id, amount)


func can_add_item_after_removal(
	item_id: StringName,
	amount: int,
	ingredient_costs: Dictionary
) -> bool:
	if amount <= 0 or not ItemDatabase.has_item(item_id):
		return false

	var simulated_slots := get_slots()
	for ingredient_key in ingredient_costs.keys():
		var ingredient_id: StringName = ingredient_key
		var remaining := int(ingredient_costs[ingredient_key])
		if remaining < 0 or get_count(ingredient_id) < remaining:
			return false

		for index in range(simulated_slots.size()):
			if remaining <= 0:
				break

			var slot: Dictionary = simulated_slots[index]
			if slot.is_empty() or slot.get("item_id", &"") != ingredient_id:
				continue

			var current_count := int(slot.get("count", 0))
			var removed := mini(remaining, current_count)
			var new_count := current_count - removed
			if new_count <= 0:
				simulated_slots[index] = {}
			else:
				slot["count"] = new_count
				simulated_slots[index] = slot
			remaining -= removed

		if remaining > 0:
			return false

	return _can_add_to_slots(simulated_slots, item_id, amount)


func _can_add_to_slots(slots: Array[Dictionary], item_id: StringName, amount: int) -> bool:
	if amount <= 0 or not ItemDatabase.has_item(item_id):
		return false

	var definition := ItemDatabase.get_definition(item_id)
	var max_stack := maxi(1, int(definition.get("max_stack", DEFAULT_MAX_STACK)))
	var available_space := 0

	for slot in slots:
		if slot.is_empty():
			available_space += max_stack
		elif slot.get("item_id", &"") == item_id:
			available_space += max_stack - int(slot.get("count", 0))

	return available_space >= amount


func _make_item_slot(item_id: StringName, count: int) -> Dictionary:
	var slot := {
		"item_id": item_id,
		"count": count
	}
	var max_durability := int(ItemDatabase.get_definition(item_id).get("max_durability", 0))
	if max_durability > 0:
		slot["durability"] = max_durability
	return slot


func add_item(item_id: StringName, amount: int = 1) -> bool:
	# Adding is atomic: a harvest never silently destroys part of its yield.
	if not can_add_item(item_id, amount):
		return false

	var definition := ItemDatabase.get_definition(item_id)
	var max_stack := maxi(1, int(definition.get("max_stack", DEFAULT_MAX_STACK)))
	var remaining := amount

	# Fill existing stacks first.
	for index in range(_slots.size()):
		if remaining <= 0:
			break

		var slot: Dictionary = _slots[index]
		if slot.is_empty() or slot.get("item_id", &"") != item_id:
			continue

		var current_count := int(slot.get("count", 0))
		var added := mini(remaining, max_stack - current_count)
		slot["count"] = current_count + added
		_slots[index] = slot
		remaining -= added

	# Then use empty slots. Every durable tool receives its own full condition.
	for index in range(_slots.size()):
		if remaining <= 0:
			break

		if not _slots[index].is_empty():
			continue

		var added := mini(remaining, max_stack)
		_slots[index] = _make_item_slot(item_id, added)
		remaining -= added

	inventory_changed.emit()
	return true


func remove_item(item_id: StringName, amount: int = 1) -> bool:
	if amount <= 0 or get_count(item_id) < amount:
		return false

	var remaining := amount
	for index in range(_slots.size()):
		if remaining <= 0:
			break

		var slot: Dictionary = _slots[index]
		if slot.is_empty() or slot.get("item_id", &"") != item_id:
			continue

		var current_count := int(slot.get("count", 0))
		var removed := mini(remaining, current_count)
		var new_count := current_count - removed

		if new_count <= 0:
			_slots[index] = {}
		else:
			slot["count"] = new_count
			_slots[index] = slot

		remaining -= removed

	inventory_changed.emit()
	return true


func damage_selected_item(amount: int = 1) -> bool:
	if amount <= 0:
		return false

	var slot := get_selected_slot()
	if slot.is_empty():
		return false

	var item_id: StringName = slot.get("item_id", &"")
	var max_durability := int(ItemDatabase.get_definition(item_id).get("max_durability", 0))
	if max_durability <= 0:
		return false

	var current_durability := int(slot.get("durability", max_durability))
	var remaining_durability := current_durability - amount

	if remaining_durability <= 0:
		_slots[selected_slot_index] = {}
	else:
		slot["durability"] = remaining_durability
		_slots[selected_slot_index] = slot

	inventory_changed.emit()
	return true


func get_selected_item_durability() -> int:
	var slot := get_selected_slot()
	if slot.is_empty():
		return -1

	var item_id: StringName = slot.get("item_id", &"")
	var max_durability := int(ItemDatabase.get_definition(item_id).get("max_durability", 0))
	if max_durability <= 0:
		return -1

	return int(slot.get("durability", max_durability))


func get_selected_item_max_durability() -> int:
	var item_id := get_selected_item_id()
	return int(ItemDatabase.get_definition(item_id).get("max_durability", 0))


func has_item(item_id: StringName, amount: int = 1) -> bool:
	return amount >= 0 and get_count(item_id) >= amount


func get_count(item_id: StringName) -> int:
	var total := 0
	for slot in _slots:
		if not slot.is_empty() and slot.get("item_id", &"") == item_id:
			total += int(slot.get("count", 0))
	return total


func get_slots() -> Array[Dictionary]:
	return _slots.duplicate(true)


func get_slot(index: int) -> Dictionary:
	if index < 0 or index >= _slots.size():
		return {}
	return _slots[index].duplicate(true)


func get_selected_slot() -> Dictionary:
	return get_slot(selected_slot_index)


func get_selected_item_id() -> StringName:
	var slot := get_selected_slot()
	if slot.is_empty():
		return &""
	return StringName(slot.get("item_id", &""))


func get_selected_item_definition() -> Dictionary:
	return ItemDatabase.get_definition(get_selected_item_id())


func select_slot(index: int) -> void:
	if index < 0 or index >= SLOT_COUNT or index == selected_slot_index:
		return
	selected_slot_index = index
	selected_slot_changed.emit(index)


func select_hotbar_slot(index: int) -> bool:
	if index < 0 or index >= HOTBAR_SLOT_COUNT:
		return false
	select_slot(index)
	return true


func get_item_definition(item_id: StringName) -> Dictionary:
	return ItemDatabase.get_definition(item_id)


func get_items() -> Dictionary:
	var totals: Dictionary = {}
	for slot in _slots:
		if slot.is_empty():
			continue
		var item_id: StringName = slot.get("item_id", &"")
		totals[item_id] = int(totals.get(item_id, 0)) + int(slot.get("count", 0))
	return totals


func get_summary() -> String:
	var parts := PackedStringArray()
	for item_id in [&"wood", &"stone", &"fiber"]:
		var definition := ItemDatabase.get_definition(item_id)
		parts.append("%s  %d" % [definition.get("name", String(item_id)), get_count(item_id)])
	return "   |   ".join(parts)


func clear() -> void:
	for index in range(_slots.size()):
		_slots[index] = {}
	selected_slot_index = 0
	inventory_changed.emit()
	selected_slot_changed.emit(selected_slot_index)
