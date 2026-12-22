extends Node

## Central item definitions. Runtime systems refer to stable IDs, never UI text.

const ITEMS: Dictionary = {
	&"wood": {
		"name": "Wood",
		"description": "A sturdy piece of timber gathered from island trees. Used for tools, fires, and shelter.",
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
	},
	&"fiber_rope": {
		"name": "Fiber Rope",
		"description": "Twisted plant fibers. A binding material used in primitive crafting.",
		"category": "Material",
		"max_stack": 20
	},
	&"stone_axe": {
		"name": "Stone Axe",
		"description": "A primitive chopping tool. Select it in the hotbar to gather more wood. Durability: 45 successful hits.",
		"category": "Tool",
		"tool_type": &"axe",
		"max_stack": 1,
		"max_durability": 45
	},
	&"stone_pickaxe": {
		"name": "Stone Pickaxe",
		"description": "A primitive mining tool. Select it in the hotbar to gather more stone. Durability: 60 successful hits.",
		"category": "Tool",
		"tool_type": &"pickaxe",
		"max_stack": 1,
		"max_durability": 60
	},
	&"campfire_kit": {
		"name": "Campfire Kit",
		"description": "Fuel and stones bundled together, ready to place as a campfire.",
		"category": "Deployable",
		"max_stack": 1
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
