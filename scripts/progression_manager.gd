extends Node

## Island chapter progression. Milestones are based on real player actions and are saveable.
signal objective_changed(chapter, title, description)
signal story_event(title, text)
signal progress_changed

const STORY = preload("res://scripts/story_data.gd")
const BEACON_COST = {"wood":20,"stone":15,"fiber_rope":4}

const CHAPTERS = [
 {"title":"Washed Ashore","description":"Gather 8 Wood, 6 Stone and 4 Plant Fiber."},
 {"title":"The Keeper's Tools","description":"Craft a Stone Axe and a Stone Pickaxe."},
 {"title":"First Night's Fire","description":"Place a Campfire."},
 {"title":"Walls Against the Tide","description":"Build a Wood Foundation and attach a Wall."},
 {"title":"Teeth in the Surf","description":"Defeat 3 Shore Stalkers. A Stone Spear helps."},
 {"title":"A Roof of Your Own","description":"Add a Wood Roof and a Door to your shelter."},
 {"title":"Pages in the Wind","description":"Find the journal pages: wreck (south), spring (northeast), west shore, east shore."},
 {"title":"The Dark Beacon","description":"Repair the beacon (north): 20 Wood, 15 Stone, 4 Fiber Rope."},
 {"title":"The Last Night","description":"Defeat the Broodmother at the beacon."}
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
var pages = []
var beacon_lit = false
var boss_defeated = false

func get_current_objective():
 if chapter >= CHAPTERS.size():
  return "THE LIGHT IS YOURS  •  Explore, expand and survive."
 var item = CHAPTERS[chapter]
 var progress = ""
 if chapter == 0:
  progress = "  (Wood %d/8, Stone %d/6, Fiber %d/4)" % [min(8, gathered["wood"]), min(6, gathered["stone"]), min(4, gathered["fiber"])]
 elif chapter == 4:
  progress = "  (%d/3)" % min(3, predators_defeated)
 elif chapter == 6:
  progress = "  (%d/4)" % pages.size()
 return "CHAPTER %d  /  %s\n%s%s" % [chapter + 1, item["title"], item["description"], progress]

func collect_page(page_id):
 if not STORY.PAGES.has(page_id) or pages.has(page_id):
  return false
 pages.append(page_id)
 emit_signal("story_event", STORY.PAGES[page_id]["title"], STORY.PAGES[page_id]["text"])
 _advance()
 return true

func repair_beacon():
 if beacon_lit or chapter != 7:
  return false
 for id in BEACON_COST:
  if not InventoryManager.has_item(id, BEACON_COST[id]):
   return false
 for id in BEACON_COST:
  InventoryManager.remove_item(id, BEACON_COST[id])
 beacon_lit = true
 _advance()
 return true

func record_boss_defeated():
 boss_defeated = true
 _advance()

func get_journal():
 var entries = [STORY.PROLOGUE]
 for index in range(chapter):
  entries.append(STORY.AFTER_CHAPTER[index])
 for id in pages:
  entries.append(STORY.PAGES[id])
 return entries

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
  elif chapter == 6:
   complete = pages.size() >= STORY.PAGES.size()
  elif chapter == 7:
   complete = beacon_lit
  elif chapter == 8:
   complete = boss_defeated
  if not complete:
   break
  chapter += 1
  emit_signal("story_event", STORY.AFTER_CHAPTER[chapter - 1]["title"], STORY.AFTER_CHAPTER[chapter - 1]["text"])
 emit_signal("progress_changed")
 if chapter != old_chapter:
  var title = "The End" if chapter >= CHAPTERS.size() else CHAPTERS[chapter]["title"]
  var description = "The beacon burns." if chapter >= CHAPTERS.size() else CHAPTERS[chapter]["description"]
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
  "chapter":chapter,
  "pages":pages.duplicate(),
  "beacon_lit":beacon_lit,
  "boss_defeated":boss_defeated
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
 var saved_pages = data.get("pages", [])
 if typeof(saved_pages) != TYPE_ARRAY:
  return false
 for id in saved_pages:
  if typeof(id) != TYPE_STRING or not STORY.PAGES.has(id) or saved_pages.count(id) > 1:
   return false
 for key in ["beacon_lit","boss_defeated"]:
  if typeof(data.get(key, false)) != TYPE_BOOL:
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
 pages=data.get("pages",[]).duplicate()
 beacon_lit=data.get("beacon_lit",false)
 boss_defeated=data.get("boss_defeated",false)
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
 pages=[]
 beacon_lit=false
 boss_defeated=false
 emit_signal("objective_changed",chapter,CHAPTERS[0]["title"],CHAPTERS[0]["description"])
