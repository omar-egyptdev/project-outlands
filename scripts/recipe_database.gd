extends Node

## Handcrafted recipes available from the field-crafting screen.

const RECIPES: Dictionary = {
	&"fiber_rope": {
		"name": "Fiber Rope",
		"description": "Twisted plant fibers. A basic binding material for more advanced recipes.",
		"ingredients": {&"fiber": 3},
		"result_item": &"fiber_rope",
		"result_amount": 1
	},
	&"stone_axe": {
		"name": "Stone Axe",
		"description": "A crude hand tool for chopping timber. Tool use will be connected to harvesting next.",
		"ingredients": {&"wood": 3, &"stone": 2, &"fiber": 2},
		"result_item": &"stone_axe",
		"result_amount": 1
	},
	&"stone_pickaxe": {
		"name": "Stone Pickaxe",
		"description": "A primitive mining tool. Mining behavior will be connected in the tool milestone.",
		"ingredients": {&"wood": 3, &"stone": 3, &"fiber": 2},
		"result_item": &"stone_pickaxe",
		"result_amount": 1
	},
	&"campfire_kit": {
		"name": "Campfire Kit",
		"description": "A bundled set of fuel and stones, ready to place as a campfire.",
		"ingredients": {&"wood": 5, &"stone": 4},
		"result_item": &"campfire_kit",
		"result_amount": 1
	}
}


func has_recipe(recipe_id: StringName) -> bool:
	return RECIPES.has(recipe_id)


func get_recipe(recipe_id: StringName) -> Dictionary:
	var recipe: Dictionary = RECIPES.get(recipe_id, {})
	return recipe.duplicate(true)


func get_recipe_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for recipe_id in RECIPES.keys():
		result.append(recipe_id)
	return result
