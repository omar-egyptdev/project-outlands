extends Node
const ITEMS = {
 "wood":{"name":"Wood","description":"Timber gathered from island trees.","category":"Material","max_stack":99},
 "stone":{"name":"Stone","description":"Rough stone from rocky deposits.","category":"Material","max_stack":99},
 "fiber":{"name":"Plant Fiber","description":"Strong strands from wild plants.","category":"Material","max_stack":99},
 "fiber_rope":{"name":"Fiber Rope","description":"Twisted plant fibers for bindings.","category":"Material","max_stack":20},
 "stone_axe":{"name":"Stone Axe","description":"Primitive chopping tool. Durability: 45 hits.","category":"Tool","tool_type":"axe","max_stack":1,"max_durability":45},
 "stone_pickaxe":{"name":"Stone Pickaxe","description":"Primitive mining tool. Durability: 60 hits.","category":"Tool","tool_type":"pickaxe","max_stack":1,"max_durability":60},
 "stone_spear":{"name":"Stone Spear","description":"A long-reach weapon for fighting island predators. Durability: 55 hits.","category":"Tool","tool_type":"spear","max_stack":1,"max_durability":55},
 "campfire_kit":{"name":"Campfire Kit","description":"Fuel and stones bundled together, ready to place.","category":"Deployable","max_stack":1},
 "wood_foundation_kit":{"name":"Wood Foundation Kit","description":"A 3-metre square wooden platform. Select and use on open terrain.","category":"Building","max_stack":1,"build_piece":"foundation"},
 "wood_wall_kit":{"name":"Wood Wall Kit","description":"A wooden wall panel that attaches to one side of a foundation.","category":"Building","max_stack":1,"build_piece":"wall"},
 "wood_roof_kit":{"name":"Wood Roof Kit","description":"A pitched wooden roof for a 3-metre foundation. Place on a foundation.","category":"Building","max_stack":1,"build_piece":"roof"},
 "wood_door_kit":{"name":"Wood Door Kit","description":"An interactive hinged door. Attach to a free side of a foundation.","category":"Building","max_stack":1,"build_piece":"door"},
 "berries":{"name":"Wild Berries","description":"Edible island berries. Restores hunger and a little thirst.","category":"Food","max_stack":20,"consumable":true,"hunger_restore":24,"thirst_restore":5},
 "raw_meat":{"name":"Raw Shore Stalker Meat","description":"Fresh meat from a defeated shore predator. Restores hunger when eaten.","category":"Food","max_stack":20,"consumable":true,"hunger_restore":18,"thirst_restore":0}
}
func has_item(item_id):
 return ITEMS.has(item_id)
func get_definition(item_id):
 return ITEMS.get(item_id, {}).duplicate(true)
func get_item_ids():
 return ITEMS.keys()
