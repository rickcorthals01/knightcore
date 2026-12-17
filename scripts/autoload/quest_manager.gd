extends Node
## What you're doing: the story's current objective, and the Job Center job you've taken.
## The HUD's quest tracker shows both; its marker points at the story target (or the job's).
## The story itself is run by the level's StoryDirector; it sets the objective here.

signal changed
signal job_started(job: JobData)
signal job_ended(job: JobData)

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
## Who set what: more than one side quest can run at the same time. {source: [lines, targets]}
var _sides: Dictionary = {}
## Job id -> times handed in.
var jobs_done: Dictionary = {}


# --- The story ---------------------------------------------------------------------------------

func set_story(title: String, objective: String) -> void:
	story_title = title
	story_objective = objective
	has_story_target = false
	changed.emit()


func set_story_target(at: Vector3) -> void:
	story_target = at
	has_story_target = true


func clear_story_target() -> void:
	has_story_target = false


func clear_story() -> void:
	set_story("", "")


## One quest's lines and markers (source: each side quest script its own), added to the others'.
func set_side(new_lines: Array[String], at: Array[Vector3], source: String = "class") -> void:
	_sides[source] = [new_lines, at]
	side_targets = []
	var lines: Array[String] = []
	for s: String in _sides:
		lines.append_array(_sides[s][0])
		side_targets.append_array(_sides[s][1])
	if lines != side_lines:
		side_lines = lines
		changed.emit()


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


## Every marker to show, with its kind (the tracker colours them): "main" (story, class lessons),
## "side", "job" and "date". [{at: Vector3, kind: String}]
func markers() -> Array:
	var out: Array = []
	if has_story_target:
		out.append({"at": story_target, "kind": "main"})
	var lesson := Training.lesson_place()
	if lesson != "" and not has_story_target:
		out.append({"at": City.to_world(City.place(lesson)), "kind": "main"})
	for s: Vector3 in side_targets:
		out.append({"at": s, "kind": "side"})
	if has_job_target:
		out.append({"at": job_target, "kind": "job"})
	if has_date_target:
		out.append({"at": date_target, "kind": "date"})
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
		"job_progress": job_progress, "jobs_done": jobs_done}


func from_save_data(data: Dictionary) -> void:
	story_title = data.get("story_title", "")
	story_objective = data.get("story_objective", "")
	job_id = data.get("job_id", "")
	job_progress = int(data.get("job_progress", 0))
	jobs_done = data.get("jobs_done", {})
	has_story_target = false
	side_targets = []
	side_lines = []
	_sides.clear()
	has_job_target = false
	changed.emit()


func reset() -> void:
	from_save_data({})
