extends StaticBody3D

## Resource node used by trees, stone deposits, and wild plants.

@export var item_id: StringName = &"wood"
@export_range(1, 20, 1) var item_amount: int = 2
@export var display_name: String = "Resource"
@export_range(1, 10, 1) var harvest_uses: int = 1

var _uses_remaining: int = 1


func _ready() -> void:
	add_to_group("interactable")
	_uses_remaining = maxi(1, harvest_uses)


func interact(actor: Node) -> void:
	if _uses_remaining <= 0:
		return

	if not InventoryManager.can_add_item(item_id, item_amount):
		if actor.has_method("show_message"):
			actor.call("show_message", "Inventory full. Make room before gathering more.")
		return

	if not InventoryManager.add_item(item_id, item_amount):
		return

	_uses_remaining -= 1
	var definition := InventoryManager.get_item_definition(item_id)
	var item_name: String = str(definition.get("name", String(item_id)))

	if actor.has_method("show_message"):
		actor.call("show_message", "Collected %d %s." % [item_amount, item_name])

	if _uses_remaining <= 0:
		queue_free()
