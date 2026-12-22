extends Node

## Central item definitions. Runtime systems refer to stable IDs, never UI text.

const ITEMS: Dictionary = {
	&"wood": {
		"name": "Wood",
		"description": "A sturdy piece of timber gathered from island trees. Used for basic tools, fires, and shelter.",
		"category": "Material",
		"max_stack": 99
	},
	&"stone": {
		"name": "Stone",
		"description": "A rough piece of stone gathered from rocky deposits. Useful for primitive tools and construction.",
		"category": "Material",
		"max_stack": 99
	},
	&"fiber": {
		"name": "Plant Fiber",
		"description": "Strong strands taken from wild plants. Used for bindings, simple tools, and crafting.",
		"category": "Material",
		"max_stack": 99
	}
}


func has_item(item_id: StringName) -> bool:
	return ITEMS.has(item_id)


func get_definition(item_id: StringName) -> Dictionary:
	var definition: Dictionary = ITEMS.get(item_id, {})
	return definition.duplicate(true)


func get_item_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for item_id in ITEMS.keys():
		result.append(item_id)
	return result
