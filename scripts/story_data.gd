extends Reference

## All narrative text lives here, so the story can be edited without touching game logic.
const PROLOGUE = {"title": "Prologue: The Dark Light", "text": "Your survey ship, the Meridian, was steering by the Outlands Light when the light went out. You remember the reef, the cold water, and something with a shell moving beneath you.\n\nYou wake on an island that your charts call uninhabited. To the north stands a broken beacon tower. Someone kept it once.\n\nSurvive. Then find out why the light died."}

# Shown when the chapter with this index is completed.
const AFTER_CHAPTER = [
	{"title": "Someone Was Here", "text": "Under the driftwood you find old axe marks, cut at shoulder height and leading inland. Whoever made them wanted to be followed. You will need real tools."},
	{"title": "E. W.", "text": "As you bind the last knot, you notice two letters scratched into a flat stone: E. W. The same stone has been used to sharpen blades for years."},
	{"title": "Eyes in the Surf", "text": "Your fire catches. Out past the breakers, pale shapes rise to watch it. They come no closer while the flames are high. Light bothers them."},
	{"title": "Claw Marks", "text": "Your wall stands. In the night something drags itself along it, testing each plank. The creatures are not wandering ashore. They are claiming it."},
	{"title": "The Shell and the Brass", "text": "Wedged in the third Stalker's shell is a brass button stamped with a lighthouse. The keeper met these animals too."},
	{"title": "A Place to Read", "text": "With a roof and a door, you can finally think. The keeper left pages of a journal around the island. Find all four and learn what happened to the light."},
	{"title": "What Elias Knew", "text": "The pages agree: the Stalkers stayed in the deep for as long as the beacon burned. Elias Ward let it go dark only when he could no longer climb the tower.\n\nRepair it, and a passing ship will see you."},
	{"title": "The Light Returns", "text": "Flame roars in the old lens and the whole shore turns gold. The sea boils. Something far larger than the others hauls itself onto the rocks, coming to put out your light.\n\nThe Broodmother is here."},
	{"title": "Dawn over the Outlands", "text": "The Broodmother falls, and the surf goes quiet. By sunrise a sail has turned toward your beacon.\n\nYou could leave. But the next ship will need the light too, and someone has to keep it. You add your initials beneath E. W.\n\nTHE END. The island stays open for you to explore."}
]

const PAGES = {
	"page_wreck": {"title": "Keeper's Journal I", "text": "\"Third ship this decade I have guided past the reef. They never know my name. That is fine. A keeper is doing well when nobody thinks about him.\""},
	"page_spring": {"title": "Keeper's Journal II", "text": "\"The water here is sweet. The shell-backs will not drink it and will not cross it. I have started to sleep nearby on bad nights.\""},
	"page_west": {"title": "Keeper's Journal III", "text": "\"I let the lamp fail for one night to mend the glass. Eleven of them on the beach by morning. It was never only a light for ships.\""},
	"page_east": {"title": "Keeper's Journal IV", "text": "\"My legs will not manage the stair. To whoever finds this: timber, stone and good rope will mend her. Light her, and hold your ground. The mother will come. E. Ward.\""}
}
