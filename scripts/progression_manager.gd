extends Node

## Island chapter progression. Milestones are based on real player actions and are saveable.
signal objective_changed(chapter, title, description)

const CHAPTERS = [
 {"title":"Castaway Supplies","description":"Gather 8 Wood, 6 Stone and 4 Plant Fiber."},
 {"title":"Primitive Tools","description":"Craft a Stone Axe and a Stone Pickaxe."},
 {"title":"A Safe Fire","description":"Place your first Campfire."},
 {"title":"A Place to Stand","description":"Build a Wood Foundation and attach a Wall."},
 {"title":"The Shore Predator","description":"Defeat 3 Shore Stalkers."},
 {"title":"Shelter Expansion","description":"Add a pitched Wood Roof and a working Door to your shelter."}
]
var gathered = {"wood":0,"stone":0,"fiber":0}
var crafted = {"stone_axe":false,"stone_pickaxe":false}
var campfires_placed = 0
var foundations_placed = 0
var walls_placed = 0
var roofs_placed = 0
var doors_placed = 0
var predators_defeated = 0
var chapter = 0

func get_current_objective():
 if chapter >= CHAPTERS.size():
  return "ISLAND MILESTONES COMPLETE  •  Explore, expand and survive."
 var item = CHAPTERS[chapter]
 return "CHAPTER %d  /  %s\n%s" % [chapter + 1, item["title"], item["description"]]

func record_gather(item_id, amount):
 if gathered.has(item_id) and amount > 0:
  gathered[item_id] = min(1000000, int(gathered[item_id]) + int(amount))
 _advance()

func record_craft(recipe_id, result_item, amount):
 if crafted.has(result_item) and amount > 0:
  crafted[result_item] = true
 _advance()

func record_structure(kind):
 if kind == "campfire":
  campfires_placed = min(1000000, campfires_placed + 1)
 elif kind == "foundation":
  foundations_placed = min(1000000, foundations_placed + 1)
 elif kind == "wall":
  walls_placed = min(1000000, walls_placed + 1)
 elif kind == "roof":
  roofs_placed = min(1000000, roofs_placed + 1)
 elif kind == "door":
  doors_placed = min(1000000, doors_placed + 1)
 _advance()

func record_predator_defeated():
 predators_defeated = min(1000000, predators_defeated + 1)
 _advance()

func _advance():
 var old_chapter = chapter
 while chapter < CHAPTERS.size():
  var complete = false
  if chapter == 0:
   complete = int(gathered["wood"]) >= 8 and int(gathered["stone"]) >= 6 and int(gathered["fiber"]) >= 4
  elif chapter == 1:
   complete = bool(crafted["stone_axe"]) and bool(crafted["stone_pickaxe"])
  elif chapter == 2:
   complete = campfires_placed >= 1
  elif chapter == 3:
   complete = foundations_placed >= 1 and walls_placed >= 1
  elif chapter == 4:
   complete = predators_defeated >= 3
  elif chapter == 5:
   complete = roofs_placed >= 1 and doors_placed >= 1
  if not complete:
   break
  chapter += 1
 if chapter != old_chapter:
  var title = "Island milestones complete" if chapter >= CHAPTERS.size() else CHAPTERS[chapter]["title"]
  var description = "You have proven you can survive this shore." if chapter >= CHAPTERS.size() else CHAPTERS[chapter]["description"]
  emit_signal("objective_changed", chapter, title, description)

func export_state():
 return {
  "gathered":gathered.duplicate(true),
  "crafted":crafted.duplicate(true),
  "campfires_placed":campfires_placed,
  "foundations_placed":foundations_placed,
  "walls_placed":walls_placed,
  "roofs_placed":roofs_placed,
  "doors_placed":doors_placed,
  "predators_defeated":predators_defeated,
  "chapter":chapter
 }

func _valid_integer(value, minimum, maximum):
 var kind = typeof(value)
 if kind != TYPE_INT and kind != TYPE_REAL:
  return false
 var number = float(value)
 return not is_nan(number) and not is_inf(number) and floor(number) == number and number >= minimum and number <= maximum

func validate_state(data):
 if typeof(data) != TYPE_DICTIONARY:
  return false
 var g=data.get("gathered",null)
 var c=data.get("crafted",null)
 if typeof(g) != TYPE_DICTIONARY or typeof(c) != TYPE_DICTIONARY:
  return false
 for key in ["wood","stone","fiber"]:
  if not g.has(key) or not _valid_integer(g[key], 0, 1000000):
   return false
 for key in ["stone_axe","stone_pickaxe"]:
  if not c.has(key) or typeof(c[key]) != TYPE_BOOL:
   return false
 for key in ["campfires_placed","foundations_placed","walls_placed","predators_defeated","chapter"]:
  if not data.has(key) or not _valid_integer(data[key], 0, 1000000):
   return false
 for key in ["roofs_placed","doors_placed"]:
  if data.has(key) and not _valid_integer(data[key], 0, 1000000):
   return false
 return int(data["chapter"]) <= CHAPTERS.size()

func import_state(data):
 if not validate_state(data):
  return false
 gathered=data["gathered"].duplicate(true)
 crafted=data["crafted"].duplicate(true)
 campfires_placed=int(data["campfires_placed"])
 foundations_placed=int(data["foundations_placed"])
 walls_placed=int(data["walls_placed"])
 roofs_placed=int(data.get("roofs_placed",0))
 doors_placed=int(data.get("doors_placed",0))
 predators_defeated=int(data["predators_defeated"])
 chapter=int(data["chapter"])
 emit_signal("objective_changed",chapter,"Progress restored",get_current_objective())
 return true

func reset_state():
 gathered={"wood":0,"stone":0,"fiber":0}
 crafted={"stone_axe":false,"stone_pickaxe":false}
 campfires_placed=0
 foundations_placed=0
 walls_placed=0
 roofs_placed=0
 doors_placed=0
 predators_defeated=0
 chapter=0
 emit_signal("objective_changed",chapter,CHAPTERS[0]["title"],CHAPTERS[0]["description"])
