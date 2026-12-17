extends Node
## What you're doing: the story's current objective, and the Job Center job you've taken.
## All your quests are in one list, entries(). Tracked quests have a dot in the game and on the map
## boards; one quest per type (main, side, job) is primary: its dot glows and its line is on screen.
## The story itself is run by the level's StoryDirector; it sets the objective here.

signal changed
signal job_started(job: JobData)
signal job_ended(job: JobData)
## A main or side quest you just got, or finished (the HUD shows a message).
signal quest_started(id: String)
signal quest_finished(id: String)

## The story: the beat's name and what to do now. Empty = nothing to show.
var story_title: String = ""
var story_objective: String = ""
## Where the marker points (world position), if has_story_target.
var story_target: Vector3 = Vector3.ZERO
var has_story_target: bool = false

## The job you've taken ("" = none), how far along it is, and where to go.
var job_id: String = ""
var job_progress: int = 0
var job_target: Vector3 = Vector3.ZERO
var has_job_target: bool = false
## Where your date is (DateDirector sets it while you have one).
var date_target: Vector3 = Vector3.ZERO
var has_date_target: bool = false
## Side quests: their markers (blue) and tracker lines. The quest's own director sets them.
var side_targets: Array[Vector3] = []
var side_lines: Array[String] = []
## Every side and board quest you're on: {id: {lines, at, urgent}}. urgent: a fight or a countdown.
var _quests: Dictionary = {}
## The quest log (GDD §37): the ids you've been given (in that order), the ones you don't track, and the
## primary quest per type ("" = none).
var seen: Array = []
var untracked: Array = []
var primary: Dictionary = {"main": "", "side": "", "job": ""}
## When you finished something: id -> [day, how manyth].
var finished_on: Dictionary = {}
## A save without a quest log (or a new game): what each quest reports first isn't news.
var _old_save := true
var _reported: Array = []
## Job id -> times handed in.
var jobs_done: Dictionary = {}


# --- The story ---------------------------------------------------------------------------------

func set_story(title: String, objective: String) -> void:
	var new_chapter := title != story_title
	story_title = title
	story_objective = objective
	has_story_target = false
	if title != "":
		var known := "story" in seen
		_report("story", true)
		if new_chapter:
			var last := "beat_%d" % (int(GameState.get_flag("beat", 0)) - 1)
			if not finished_on.has(last):
				finished_on[last] = [Clock.day, finished_on.size()]
			if known and not title in ["To be continued", "The End"]:
				quest_started.emit("story")
	changed.emit()


func set_story_target(at: Vector3) -> void:
	story_target = at
	has_story_target = true


func clear_story_target() -> void:
	has_story_target = false


func clear_story() -> void:
	set_story("", "")


## A side or board quest: what to do now (its first line says it best; none = you're not on it) and where.
## Its own script calls this all the time; id is the one in QuestInfo, or "hub_<hub>".
func set_quest(id: String, lines: Array[String], at: Array[Vector3], urgent: bool = false) -> void:
	var before: Dictionary = _quests.get(id, {})
	if lines.is_empty():
		_quests.erase(id)
	else:
		_quests[id] = {"lines": lines, "at": at, "urgent": urgent}
	side_targets = []
	for q: String in _quests:
		side_targets.append_array(_quests[q].at)
	_report(id, not lines.is_empty())
	if before.get("lines", [] as Array[String]) != lines or before.get("urgent", false) != urgent:
		side_lines = []
		for q: String in _quests:
			side_lines.append_array(_quests[q].lines)
		changed.emit()


# --- The quest log (GDD §37) ---------------------------------------------------------------------

## Notes whether you're on a quest, and what changes when it begins or ends.
func _report(id: String, on: bool) -> void:
	var first := not id in _reported
	if first:
		_reported.append(id)
	if on == (id in seen):
		return
	var type := QuestInfo.type_of(id)
	if on:
		seen.append(id)
		untracked.erase(id)
		if primary.get(type, "") == "":
			primary[type] = id
		if type == "side" and not (first and _old_save):
			quest_started.emit(id)
		return
	seen.erase(id)
	untracked.erase(id)
	if primary.get(type, "") == id:
		primary[type] = ""
		for other: String in seen:  # the newest one you track takes over
			if QuestInfo.type_of(other) == type and not other in untracked:
				primary[type] = other
	if type == "side" and QuestInfo.is_done(id):
		finished_on[id] = [Clock.day, finished_on.size()]
		quest_finished.emit(id)


## Every quest you're on: [{id, type, title, now: lines, at: spots, urgent}], the story first.
func entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if story_title != "":
		out.append(_entry("story", story_objective.split("\n", false), [story_target] if has_story_target else [], _story_is_urgent()))
	if lesson_id() != "":
		var place := Training.lesson_place()
		out.append(_entry(lesson_id(), [place] if place != "" else [], [City.to_world(City.place(place))] if place != "" else []))
	for id: String in _quests:
		if QuestInfo.type_of(id) == "side":
			out.append(_entry(id, _quests[id].lines, _quests[id].at, _quests[id].urgent))
	if job():
		out.append(_entry("job", [job_objective()], [job_target] if has_job_target else []))
	for id: String in _quests:
		if QuestInfo.type_of(id) == "job":
			out.append(_entry(id, _quests[id].lines, _quests[id].at))
	for who: String in Relationships.date:
		out.append(_entry("date_" + who, [Relationships.date_line(who)], [date_target] if has_date_target and Relationships.date.keys()[0] == who else []))
	return out


func _entry(id: String, now: Array, at: Array, urgent: bool = false) -> Dictionary:
	var prefix: String = QuestInfo.of(id).get("prefix", "")
	var lines: Array[String] = []
	for l: String in now:
		l = l.trim_prefix(prefix)
		lines.append(l.left(1).to_upper() + l.substr(1))
	return {"id": id, "type": QuestInfo.type_of(id), "title": QuestInfo.of(id).get("title", ""), "now": lines, "at": at, "urgent": urgent}


## A class lesson that's ready while the story isn't already sending you there ("" = none).
func lesson_id() -> String:
	var ready := Training.ready_mentors()
	if ready.is_empty() or story_title == "" or has_story_target or story_objective.begins_with("Lesson"):
		return ""
	return "lesson_" + String(ready[0].id)


## A countdown or a fight in the story: "12 s", "3 left".
func _story_is_urgent() -> bool:
	return story_objective.ends_with(" s") or story_objective.ends_with(" left")


func is_tracked(id: String) -> bool:
	return not id in untracked


func is_primary(id: String) -> bool:
	var p: String = primary.get(QuestInfo.type_of(id), "")
	if p.begins_with("lesson_") and p != lesson_id():
		p = "story"  # that lesson is over
	return id != "" and p == id


## Its dot in the game and on the map boards. A primary quest you stop tracking isn't primary any more.
func set_tracked(id: String, on: bool) -> void:
	if on:
		untracked.erase(id)
	elif not id in untracked:
		untracked.append(id)
		if is_primary(id):
			primary[QuestInfo.type_of(id)] = ""
	changed.emit()


## The one of its type that glows and has its line on screen.
func set_primary(id: String) -> void:
	untracked.erase(id)
	primary[QuestInfo.type_of(id)] = id
	changed.emit()


## Jobs and board quests can be quit.
func quit_quest(id: String) -> void:
	if id == "job":
		quit_job()
	elif id.begins_with("hub_"):
		HubQuests.quit(id.trim_prefix("hub_"))


# --- Jobs --------------------------------------------------------------------------------------

func job() -> JobData:
	return Database.get_job(job_id) if job_id != "" else null


## The Job Center gives out jobs once the story's beat 4 opens it, one at a time.
func can_take(id: String) -> bool:
	return job_id == "" and GameState.get_flag("jobs_open") and Database.get_job(id) != null


func take_job(id: String) -> void:
	if not can_take(id):
		return
	job_id = id
	job_progress = 0
	has_job_target = false
	var j := job()
	if j.kind == JobData.Kind.DELIVER and j.item_id != "":
		Inventory.add(j.item_id)
	_report("job", true)
	job_started.emit(j)
	changed.emit()


## One more goblin beaten, mushroom picked, or the parcel delivered.
func add_job_progress(amount: int = 1) -> void:
	var j := job()
	if j == null:
		return
	job_progress = mini(job_progress + amount, j.count)
	changed.emit()


func job_is_done() -> bool:
	var j := job()
	return j != null and job_progress >= j.count


## At the Job Center: get paid. Returns the silver paid (0 if it isn't done).
func hand_in() -> int:
	var j := job()
	if j == null or not job_is_done():
		return 0
	if j.kind == JobData.Kind.COLLECT:
		Inventory.remove(j.item_id, j.count)
	var paid := PlayerStats.earn_reward(j.pay)
	jobs_done[j.id] = int(jobs_done.get(j.id, 0)) + 1
	_end_job(j)
	return paid


func quit_job() -> void:
	var j := job()
	if j == null:
		return
	if j.kind != JobData.Kind.KILL and j.item_id != "":
		Inventory.remove(j.item_id, Inventory.count(j.item_id))
	_end_job(j)


func _end_job(j: JobData) -> void:
	job_id = ""
	job_progress = 0
	has_job_target = false
	_report("job", false)
	job_ended.emit(j)
	changed.emit()


## The tracker line for the job, e.g. "Beat goblins in the east woods 1/3".
func job_objective() -> String:
	var j := job()
	if j == null:
		return ""
	if job_is_done():
		return "Hand in at the Job Center"
	if j.count > 1:
		return "%s %d/%d" % [j.objective, job_progress, j.count]
	return j.objective


## The dots to show: every quest you track, and dates and fights always. kind is the colour: "main", "side",
## "job" or "date"; primary ones glow. [{at: Vector3, kind: String, primary: bool, id: String}]
func markers() -> Array:
	var out: Array = []
	for e: Dictionary in entries():
		if not (is_tracked(e.id) or e.urgent or e.type == "date"):
			continue
		for at: Vector3 in e.at:
			out.append({"at": at, "kind": e.type, "primary": is_primary(e.id), "id": e.id})
	return out


## Where the tracker's marker points: the story first, else the job, else a lesson, else a date.
func marker() -> Variant:
	if has_story_target:
		return story_target
	if has_job_target:
		return job_target
	var lesson := Training.lesson_place()
	if lesson != "":
		return City.to_world(City.place(lesson))
	if has_date_target:
		return date_target
	return null


# --- Saving (Phase 12 saves positions too) -----------------------------------------------------

func to_save_data() -> Dictionary:
	return {"story_title": story_title, "story_objective": story_objective, "job_id": job_id,
		"job_progress": job_progress, "jobs_done": jobs_done,
		"log": {"seen": seen, "untracked": untracked, "primary": primary, "finished_on": finished_on}}


func from_save_data(data: Dictionary) -> void:
	story_title = data.get("story_title", "")
	story_objective = data.get("story_objective", "")
	job_id = data.get("job_id", "")
	job_progress = int(data.get("job_progress", 0))
	jobs_done = data.get("jobs_done", {})
	has_story_target = false
	side_targets = []
	side_lines = []
	_quests.clear()
	has_job_target = false
	var log: Dictionary = data.get("log", {})
	_old_save = log.is_empty()
	_reported = []
	seen = log.get("seen", []).duplicate()
	untracked = log.get("untracked", []).duplicate()
	primary = {"main": "", "side": "", "job": ""}
	primary.merge(log.get("primary", {}), true)
	finished_on = log.get("finished_on", {}).duplicate()
	if story_title != "":
		_report("story", true)
	if job_id != "":
		_report("job", true)
	changed.emit()


func reset() -> void:
	from_save_data({})
