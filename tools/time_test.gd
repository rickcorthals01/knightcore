extends SceneTree
## Headless test of the day/night clock, time skips and opening hours (Phase 3).
##   godot --headless --script res://tools/time_test.gd
## Every check matches a rule in docs/GDD.md section 6.

var _failures: int = 0
var C: Node  # Clock
var B: Node  # Buffs


func _initialize() -> void:
	await process_frame
	C = get_root().get_node("Clock")
	B = get_root().get_node("Buffs")
	C.process_mode = Node.PROCESS_MODE_DISABLED
	B.process_mode = Node.PROCESS_MODE_DISABLED
	var stage_changes := [0]
	C.stage_changed.connect(func(_s: int) -> void: stage_changes[0] += 1)

	_check("a new game starts on day 1, Morning", C.day == 1 and C.stage == C.Stage.MORNING)
	C._run(599.0)
	_check("still Morning after 9:59", C.stage == C.Stage.MORNING)
	C._run(1.0)
	_check("Midday after 10 minutes", C.stage == C.Stage.MIDDAY and stage_changes[0] == 1)
	C._run(4 * 600.0)
	_check("Midnight is the 7th stage", C.stage == C.Stage.MIDNIGHT and C.day == 1)
	C._run(600.0)
	_check("after Midnight: day 2, Sunrise", C.stage == C.Stage.SUNRISE and C.day == 2)
	_check("a full day is 70 minutes", is_equal_approx(C.STAGE_COUNT * C.STAGE_LENGTH, 4200.0))
	_check("Night and Midnight are night", _night_stages() == [C.Stage.NIGHT, C.Stage.MIDNIGHT])

	# Sleeping skips 3 stages, and buff timers run forward 30 minutes with it.
	C.day = 3
	C.stage = C.Stage.EVENING
	C.stage_time = 120.0
	B.add("silk_road_smokes")  # 10 min: gone
	B.add("hangover")  # 30 min: exactly slept off
	B.add("energy_drink")  # 10 min, then 5 min Sugar Crash: both gone
	B.add("fat")  # no timer: stays
	C.skip_stages(3)
	_check("Evening + 3 stages = next day's Sunrise", C.day == 4 and C.stage == C.Stage.SUNRISE)
	_check("time into the stage is kept (2:00)", is_equal_approx(C.stage_time, 120.0))
	_check("10-minute smokes slept off", not B.has("silk_road_smokes"))
	_check("30-minute Hangover slept off", not B.has("hangover"))
	_check("energy drink and its Sugar Crash slept off", not B.has("energy_drink") and not B.has("sugar_crash"))
	_check("Fat survives sleep", B.has("fat"))
	B.clear()
	B.add("filled")  # 30 min
	C.skip_stages(2)  # blackout
	_check("blackout: 2 stages later", C.stage == C.Stage.MIDDAY)
	_check("blackout runs timers 20 minutes (Filled has 10:00 left)", is_equal_approx(B.active[0].remaining, 600.0))
	B.clear()

	# Opening hours
	var oh: GDScript = load("res://scripts/world/opening_hours.gd")
	_check("Job Center closed all of day 1", not oh.is_open("job_center", 1, C.Stage.MIDDAY))
	_check("Job Center open day 2, Midday", oh.is_open("job_center", 2, C.Stage.MIDDAY))
	_check("Job Center closed day 2, Evening", not oh.is_open("job_center", 2, C.Stage.EVENING))
	_check("Job Center closed at Sunrise", not oh.is_open("job_center", 2, C.Stage.SUNRISE))
	_check("MagicBurger open at Midnight", oh.is_open("magicburger", 1, C.Stage.MIDNIGHT))
	_check("MysticalEast open at Sunrise", oh.is_open("mysticaleast", 1, C.Stage.SUNRISE))
	_check("Tavern always open", oh.is_open("tavern", 1, C.Stage.AFTERNOON) and oh.is_open("tavern", 1, C.Stage.NIGHT))
	_check("Nightclub shut in the Evening", not oh.is_open("nightclub", 2, C.Stage.EVENING))
	_check("Nightclub open at Night", oh.is_open("nightclub", 2, C.Stage.NIGHT))
	_check("Coven meets at Midnight only", oh.is_open("witch_coven", 2, C.Stage.MIDNIGHT) and not oh.is_open("witch_coven", 2, C.Stage.NIGHT))
	C.day = 2
	C.stage = C.Stage.EVENING
	_check("closed sign: 'Opens in the Morning'", oh.opens_text("job_center") == "Opens in the Morning")

	# Save and load
	C.day = 5
	C.stage = C.Stage.AFTERNOON
	C.stage_time = 333.0
	var data: Dictionary = JSON.parse_string(JSON.stringify(C.to_save_data()))
	C.day = 1
	C.stage = C.Stage.MORNING
	C.stage_time = 0.0
	C.from_save_data(data)
	_check("save/load keeps day, stage and time", C.day == 5 and C.stage == C.Stage.AFTERNOON and is_equal_approx(C.stage_time, 333.0))

	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _night_stages() -> Array:
	var out := []
	for s in C.STAGE_COUNT:
		C.stage = s
		if C.is_night():
			out.append(s)
	return out


func _check(label: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		_failures += 1
