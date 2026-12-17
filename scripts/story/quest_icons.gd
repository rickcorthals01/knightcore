class_name QuestIcons
extends Node
## Puts the quest icons above people's heads (GDD §27, QuestIcon). A few times a second it asks the
## story, the side quests, the Job Center and the dates who has something for you.
## A child of the StoryDirector.

var director: StoryDirector
## NPC -> its QuestIcon.
var _shown: Dictionary = {}
var _timer := 0.0


func _ready() -> void:
	add_to_group("quest_icons")


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.2
	refresh()


func refresh() -> void:
	var want := wanted()
	for n: Variant in _shown.keys():
		if not is_instance_valid(n) or not want.has(n):
			if is_instance_valid(n) and is_instance_valid(_shown[n]):
				_shown[n].queue_free()
			_shown.erase(n)
	for n: NPC in want:
		if not is_instance_valid(_shown.get(n)):
			var icon := QuestIcon.new()
			n.add_child(icon)
			_shown[n] = icon
		if _shown[n].kind != want[n]:
			_shown[n].show_kind(want[n])


## For the maps: [where (world), icon] of everyone with a quest, side quest or date for you now (not jobs).
func on_map() -> Array:
	var out: Array = []
	var want := wanted()
	for n: NPC in want:
		if not String(want[n]).begins_with("job"):
			out.append([n.global_position, want[n]])
	return out


## The icon above someone now, or "".
func icon_of(n: NPC) -> String:
	return _shown[n].kind if is_instance_valid(_shown.get(n)) else ""


## NPC -> icon ("main_new", "side_done"...). What's added last wins.
func wanted() -> Dictionary:
	var out := {}
	if not is_instance_valid(director.player) or director.player.get_node("TalkUI").is_talking():
		return out
	var on_now: Array = []
	for n: NPC in get_tree().get_nodes_in_group("npcs"):
		var id := n.npc_id
		if Relationships.date.has(id):
			if not Relationships.date_started(id) and n.dialogue_cue == Relationships.date_cue(id):
				on_now.append(n)
		elif Relationships.can_ask_out(id) and not Relationships.too_late(id):
			out[n] = "date_new"
		if id == "clerk" and OpeningHours.is_open("job_center"):
			if QuestManager.job_is_done():
				out[n] = "job_done"
			elif QuestManager.job_id == "" and GameState.get_flag("jobs_open"):
				out[n] = "job_new"
	for side: Dictionary in [director.wizard_quests.icons(), director.loverboy_quest.icons(), director.granny_quest.icons(), director.boar_hunt.icons()]:
		for n: NPC in side:
			out[n] = "side_" + side[n]
	var m := director.marked
	for n: NPC in get_tree().get_nodes_in_group("npcs"):
		if StoryDirector.is_asked(n) and not (n == m and director.marked_icon != ""):
			out[n] = "main_new"
	if is_instance_valid(m) and director.marked_icon != "":
		out[m] = "main_" + director.marked_icon
	for n: NPC in on_now:
		out[n] = "date_done"
	for n: NPC in out.keys():
		if n.is_down() or n.sparring or n.team == "hostile" or not n.is_inside_tree():
			out.erase(n)
	return out
