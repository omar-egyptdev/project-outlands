extends Node
const RECIPES = {
 "fiber_rope":{"name":"Fiber Rope","description":"Twisted plant fibers.","ingredients":{"fiber":3},"result_item":"fiber_rope","result_amount":1},
 "stone_axe":{"name":"Stone Axe","description":"A crude chopping tool.","ingredients":{"wood":3,"stone":2,"fiber":2},"result_item":"stone_axe","result_amount":1},
 "stone_pickaxe":{"name":"Stone Pickaxe","description":"A primitive mining tool.","ingredients":{"wood":3,"stone":3,"fiber":2},"result_item":"stone_pickaxe","result_amount":1},
 "stone_spear":{"name":"Stone Spear","description":"A long-reach weapon for fighting predators.","ingredients":{"wood":4,"stone":3,"fiber":2},"result_item":"stone_spear","result_amount":1},
 "campfire_kit":{"name":"Campfire Kit","description":"Fuel and stones ready to place.","ingredients":{"wood":5,"stone":4},"result_item":"campfire_kit","result_amount":1},
 "wood_foundation_kit":{"name":"Wood Foundation Kit","description":"A square platform for starting a shelter.","ingredients":{"wood":8,"stone":2},"result_item":"wood_foundation_kit","result_amount":1},
 "wood_wall_kit":{"name":"Wood Wall Kit","description":"A panel wall that attaches to one side of a foundation.","ingredients":{"wood":6,"fiber":2},"result_item":"wood_wall_kit","result_amount":1},
 "wood_roof_kit":{"name":"Wood Roof Kit","description":"A pitched wooden roof that covers a 3-metre foundation.","ingredients":{"wood":10,"fiber":4},"result_item":"wood_roof_kit","result_amount":1},
 "wood_door_kit":{"name":"Wood Door Kit","description":"A hinged wooden door that fits one foundation wall opening.","ingredients":{"wood":8,"fiber":3},"result_item":"wood_door_kit","result_amount":1}
}
func has_recipe(recipe_id):
 return RECIPES.has(recipe_id)
func get_recipe(recipe_id):
 return RECIPES.get(recipe_id, {}).duplicate(true)
func get_recipe_ids():
 return RECIPES.keys()
