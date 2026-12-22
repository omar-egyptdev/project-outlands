extends Node

## Validates and performs crafting transactions against the live inventory.

signal crafted(recipe_id: StringName, result_item: StringName, amount: int)


func can_craft(recipe_id: StringName) -> bool:
	if not RecipeDatabase.has_recipe(recipe_id):
		return false

	var recipe := RecipeDatabase.get_recipe(recipe_id)
	var ingredients: Dictionary = recipe.get("ingredients", {})
	var result_item: StringName = recipe.get("result_item", &"")
	var result_amount := int(recipe.get("result_amount", 1))

	for ingredient_key in ingredients.keys():
		var ingredient_id: StringName = ingredient_key
		var required := int(ingredients[ingredient_key])
		if required <= 0 or not InventoryManager.has_item(ingredient_id, required):
			return false

	return InventoryManager.can_add_item_after_removal(
		result_item,
		result_amount,
		ingredients
	)


func craft(recipe_id: StringName) -> bool:
	# All checks run before mutation. This makes the synchronous operation safe
	# from partial crafting or losing ingredients when the inventory is full.
	if not can_craft(recipe_id):
		return false

	var recipe := RecipeDatabase.get_recipe(recipe_id)
	var ingredients: Dictionary = recipe.get("ingredients", {})
	var result_item: StringName = recipe.get("result_item", &"")
	var result_amount := int(recipe.get("result_amount", 1))

	for ingredient_key in ingredients.keys():
		var ingredient_id: StringName = ingredient_key
		var required := int(ingredients[ingredient_key])
		if not InventoryManager.remove_item(ingredient_id, required):
			push_error("Crafting transaction failed while removing a validated ingredient.")
			return false

	if not InventoryManager.add_item(result_item, result_amount):
		push_error("Crafting transaction failed while adding a validated result.")
		return false

	crafted.emit(recipe_id, result_item, result_amount)
	return true
