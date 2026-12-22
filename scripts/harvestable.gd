extends StaticBody3D

## Attach to a collidable world resource. The player calls interact() when
## the resource is inside the interaction ray.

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

	InventoryManager.add_item(item_id, item_amount)
	_uses_remaining -= 1

	if actor.has_method("show_message"):
		actor.call(
			"show_message",
			"Collected %d %s." % [item_amount, String(item_id).capitalize()]
		)

	if _uses_remaining <= 0:
		queue_free()
