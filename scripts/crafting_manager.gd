extends Node
signal crafted(recipe_id, result_item, amount)
func can_craft(recipe_id):
 if not RecipeDatabase.has_recipe(recipe_id):
  return false
 var recipe = RecipeDatabase.get_recipe(recipe_id)
 var costs = recipe.get("ingredients", {})
 var result = str(recipe.get("result_item", ""))
 var amount = int(recipe.get("result_amount", 1))
 for id in costs.keys():
  var required = int(costs[id])
  if required <= 0 or not InventoryManager.has_item(id, required):
   return false
 return InventoryManager.can_add_item_after_removal(result, amount, costs)
func craft(recipe_id):
 if not can_craft(recipe_id):
  return false
 var recipe = RecipeDatabase.get_recipe(recipe_id)
 var costs = recipe.get("ingredients", {})
 for id in costs.keys():
  if not InventoryManager.remove_item(id, int(costs[id])):
   push_error("Validated craft could not consume ingredient.")
   return false
 var result = str(recipe.get("result_item", ""))
 var amount = int(recipe.get("result_amount", 1))
 if not InventoryManager.add_item(result, amount):
  push_error("Validated craft could not add result.")
  return false
 emit_signal("crafted", recipe_id, result, amount)
 ProgressionManager.record_craft(recipe_id, result, amount)
 return true
