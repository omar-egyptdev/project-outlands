extends Node

## Small resource inventory used by the first playable prototype.
## Items are keyed by stable StringName IDs so recipes can build on this later.

signal inventory_changed(items: Dictionary)

var _items: Dictionary = {}


func add_item(item_id: StringName, amount: int = 1) -> void:
	if amount <= 0:
		return

	_items[item_id] = int(_items.get(item_id, 0)) + amount
	inventory_changed.emit(_items.duplicate(true))


func remove_item(item_id: StringName, amount: int = 1) -> bool:
	if amount <= 0:
		return false

	var current_amount := int(_items.get(item_id, 0))
	if current_amount < amount:
		return false

	var remaining := current_amount - amount
	if remaining == 0:
		_items.erase(item_id)
	else:
		_items[item_id] = remaining

	inventory_changed.emit(_items.duplicate(true))
	return true


func has_item(item_id: StringName, amount: int = 1) -> bool:
	return int(_items.get(item_id, 0)) >= amount


func get_count(item_id: StringName) -> int:
	return int(_items.get(item_id, 0))


func get_items() -> Dictionary:
	return _items.duplicate(true)


func get_summary() -> String:
	var parts := PackedStringArray()
	for item_id in [&"wood", &"stone", &"fiber"]:
		parts.append("%s  %d" % [String(item_id).capitalize(), get_count(item_id)])
	return "   |   ".join(parts)


func clear() -> void:
	_items.clear()
	inventory_changed.emit(_items.duplicate(true))
