class_name OpeningHours
extends RefCounted
## When each venue is open, by time stage. Doors and shop counters ask is_open().

# Stage numbers, as in Clock.Stage.
const SUNRISE := 0
const MORNING := 1
const MIDDAY := 2
const AFTERNOON := 3
const EVENING := 4
const NIGHT := 5
const MIDNIGHT := 6

const ALWAYS: Array[int] = [SUNRISE, MORNING, MIDDAY, AFTERNOON, EVENING, NIGHT, MIDNIGHT]
const DAYTIME: Array[int] = [MORNING, MIDDAY, AFTERNOON]
const NIGHT_ONLY: Array[int] = [NIGHT, MIDNIGHT]

## Venue id -> the stages it's open.
const HOURS := {
	"magicburger": ALWAYS,
	"mysticaleast": ALWAYS,  # 24/7 nightshop
	"tavern": ALWAYS,
	"inn": ALWAYS,  # The City's inn
	"shady_inn": ALWAYS,  # behind the wall in the City
	"job_center": DAYTIME,
	"globbys": DAYTIME,  # Globby's workshop
	"gas_station": ALWAYS,
	"potion_seller": DAYTIME,
	"strange_potions": ALWAYS,  # things bubble at night too
	"workshop": DAYTIME,
	"hunters_shed": ALWAYS,  # at the Hunters Lodge
	"bottle_cart": ALWAYS,  # at the Mana Well
	"keepers_shelf": ALWAYS,
	"guild_lessons": DAYTIME,
	"nightclub": NIGHT_ONLY,
	"gentlemans_club": NIGHT_ONLY,
	"greedy_goblin": NIGHT_ONLY,
	"knight_hall": ALWAYS,  # until the story shuts it (STORY_CLOSED)
	"witch_coven": [MIDNIGHT],
}
## Venue id -> the story beat from which it's shut for good (for now). Knight Hall: "temporarily closed".
const STORY_CLOSED := {"knight_hall": 10}
## Venue id -> days it stays shut all day. The Job Center isn't open yet on day 1 (story beat 2).
const CLOSED_DAYS := {"job_center": [1]}


## Is the venue open? Leave day and stage out to ask about right now.
static func is_open(venue: String, day: int = -1, stage: int = -1) -> bool:
	if day < 0:
		day = Clock.day
	if stage < 0:
		stage = Clock.stage
	if not HOURS.has(venue):
		push_warning("No opening hours for venue: " + venue)
		return true
	if day in CLOSED_DAYS.get(venue, []):
		return false
	# The Knight Hall opens again for Knights on their joining morning (Phase 23).
	if venue == "knight_hall" and GameState.get_flag("knight_hall_open") and GameState.player_class == GameState.PlayerClass.KNIGHT:
		return true
	if STORY_CLOSED.has(venue) and int(GameState.get_flag("beat", 1)) >= STORY_CLOSED[venue]:
		return false
	# Your own club is always open to you.
	if venue == "gentlemans_club" and GameState.get_flag("lq_done"):
		return true
	return stage in HOURS[venue]


## For a "Closed" sign: the next stage it opens, e.g. "Opens in the Morning". Empty if never.
static func opens_text(venue: String) -> String:
	var stages: Array = HOURS.get(venue, [])
	if stages.is_empty():
		return ""
	var next: int = stages[0]
	for s: int in stages:
		if s > Clock.stage:
			next = s
			break
	if next == MIDNIGHT:
		return "Opens at Midnight"
	return "Opens in the " + Clock.stage_name(next)
