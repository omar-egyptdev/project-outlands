extends Node
const RECIPES = {
 "fiber_rope":{"name":"Fiber Rope","description":"Twisted plant fibers.","ingredients":{"fiber":3},"result_item":"fiber_rope","result_amount":1},
 "stone_axe":{"name":"Stone Axe","description":"A crude chopping tool.","ingredients":{"wood":3,"stone":2,"fiber":2},"result_item":"stone_axe","result_amount":1},
 "stone_pickaxe":{"name":"Stone Pickaxe","description":"A primitive mining tool.","ingredients":{"wood":3,"stone":3,"fiber":2},"result_item":"stone_pickaxe","result_amount":1},
 "campfire_kit":{"name":"Campfire Kit","description":"Fuel and stones ready to place.","ingredients":{"wood":5,"stone":4},"result_item":"campfire_kit","result_amount":1}
}
func has_recipe(recipe_id):
 return RECIPES.has(recipe_id)
func get_recipe(recipe_id):
 return RECIPES.get(recipe_id, {}).duplicate(true)
func get_recipe_ids():
 return RECIPES.keys()
