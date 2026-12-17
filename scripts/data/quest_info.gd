class_name QuestInfo
extends RefCounted
## What the quest log (GDD §37) says about each quest: name, type, who gave it, the steps you've done,
## and what you got. Where a quest stands comes from the story flags, so old saves work too.
## A step is [when, line]. when: a flag; "@stage" = the Boar Hunt is at least there; "%mentor/lesson" =
## that lesson is done; "" = only once the whole quest is finished.
## A new side quest: add it to SIDE, and have its script call QuestManager.set_quest() with its id.

## prefix: what the quest's own lines start with (left out on screen, the name is above it).
const SIDE := {
	"boar_hunt": {"title": "Boar Hunt", "giver": "The hunter, Hunters Lodge", "prefix": "Boar Hunt: ", "done": "boar_hunt_done",
		"reward": "Giant Boar Tusk, 1 gold. Hunter's Armor for sale at the Pelt Shed.", "steps": [
			["@hunt", "The hunter wants 20 boars beaten."],
			["@track", "You beat 20 boars."],
			["@rescue", "You followed the footprints to the Mana Well."],
			["@ambush", "You pulled the boar out of the well."],
			["@trail", "You survived the wild boars."],
			["@meadow", "You followed the wet footprints to the Stone Meadow."],
			["@boss", "You beat 30 boars in the meadow."],
			["@beaten", "You beat the giant boar."],
			["@done", "You took its tusk."]]},
	"granny": {"title": "Granny Smalltowne", "giver": "Granny, Smalltowne", "prefix": "Granny: ", "done": "gq_done",
		"reward": "Grandma's Knitted Sweater", "steps": [
			["gq_started", "Granny hasn't heard from Waldo and Nancy."],
			["gq_met", "You found them at Strange Potions."],
			["gq_thugs_done", "You brought back the stolen supplies."],
			["gq_boar_done", "You turned Boris back into a man."],
			["gq_delivery_done", "You delivered the potion to Mildred and beat her."],
			["gq_thanks", "Waldo and Nancy are doing well."],
			["gq_done", "You told Granny."]]},
	"tower": {"title": "The Tower of Bazel", "giver": "Archibald, Wizard Guild", "prefix": "The Tower of Bazel: ", "done": "sq_tower_done",
		"reward": "Blink", "steps": [
			["%archibald/teleportation", "Archibald told you about a scroll on top of the tower."],
			["sq_tower_done", "You climbed the tower and took the scroll."]]},
	"nedward": {"title": "Nedward the Foul", "giver": "Archibald, Wizard Guild", "prefix": "Nedward the Foul: ", "done": "sq_ned_done",
		"reward": "Divination through walls", "steps": [
			["%archibald/divination", "Archibald sent you to Nedward."],
			["sq_ned_met", "Nedward wants three minds read."],
			["sq_ned_done", "You read three minds and told him."]]},
	"monks": {"title": "The Thunder Monks", "giver": "Archibald, Wizard Guild", "prefix": "The Thunder Monks: ", "done": "sq_monks_done",
		"reward": "Lightning", "steps": [
			["%archibald/conjuration", "Archibald sent you to the Thunder Monks."],
			["sq_monks_met", "The Abbot wants 3 gongs rung in 15 seconds."],
			["sq_monks_done", "You rang all three in time."]]},
	"loverboy": {"title": "Loverboy", "giver": "Sable, the Coven", "prefix": "Loverboy: ", "done": "lq_done",
		"reward": "The Witch Club, Blacked Out Shades, 1 gold", "steps": [
			["lq_started", "Sable taught you Mind Control and sent you to Loverboy."],
			["lq_met", "You met Loverboy. He wants two women."],
			["lq_delivered", "You brought him two women."],
			["lq_checked", "The dancers told you he beats them."],
			["lq_beaten", "You beat Loverboy."],
			["lq_looted", "You took his wallet."],
			["lq_done", "The club is yours. Daisy and Fern stay."]]},
}

## The story's chapters, by beat; from StoryDirector.PATH_BEATS_FROM on they're your class's.
## {giver, reward, steps}. Their names are StoryDirector's titles.
const CHAPTERS := {
	1: {"giver": "EnergyKnight", "steps": [["b1_talked", "You woke up on a hill and met EnergyKnight."], ["b1_done", "You raced him to Smalltowne."]]},
	2: {"giver": "EnergyKnight", "steps": [["", "You looked around Smalltowne until the evening."]]},
	3: {"giver": "EnergyKnight", "steps": [["b3_insulted", "EnergyKnight insulted Greta."], ["b3_done", "You beat the Subaru Templars outside the Tavern."], ["", "You slept in Room 1."]]},
	4: {"giver": "EnergyKnight", "steps": [["b4_told", "EnergyKnight told you to get a job."], ["b4_thieves_beaten", "You beat the wallet thieves at the Job Center."], ["", "You got a delivery job."]]},
	5: {"giver": "The clerk, Job Center", "reward": "Fireball", "steps": [["b5_hold", "A witch taught you Fireball."], ["horses_dead", "You held off the horses. They all died."], ["", "No horse for you."]]},
	6: {"giver": "The clerk, Job Center", "reward": "A car", "steps": [["", "You took the Templars' car keys."]]},
	7: {"giver": "The clerk, Job Center", "steps": [["b7_potions", "You picked up the potions at Globby's workshop."], ["", "You drove them to the City hospital."]]},
	8: {"giver": "The nurse, City Hospital", "reward": "1 gold", "steps": [["", "You gave the potions to the nurse."]]},
	9: {"giver": "EnergyKnight", "steps": [["b9_met", "You met EnergyKnight at the Gentleman's Club."], ["b9_pitch", "He told you about the Knight's Guild."], ["b9_won", "You beat the Subaru Templars in the street."], ["", "You woke up in the Shady Inn."]]},
	10: {"giver": "EnergyKnight", "steps": [["b10_met", "The Knight's Guild was closed. A wizard was waiting outside."]]},
	11: {"giver": "Archibald", "reward": "Revolver, Magic Bullets", "steps": [["b11_lesson", "Archibald gave you a revolver."], ["b11_done", "You learned Magic Bullets."]]},
	12: {"giver": "Archibald", "reward": "Your orb", "steps": [["b12_in", "You went to the Wizard Guild at night."], ["b12_fireball", "You drank the brew and hit the dummy with a Fireball."], ["b12_smoked", "You lit a smoke with magic."], ["b12_done", "You looked into the big orb."]]},
	13: {"giver": "Your orb", "steps": [["", "You chose your class."]]},
}
const PATHS := {
	GameState.PlayerClass.KNIGHT: {
		14: {"giver": "EnergyKnight", "reward": "Knight Helmet", "steps": [["kh_joined", "You joined the Knights."], ["met_tessa", "You met Tessa."], ["met_pym", "You met Pym."]]},
		15: {"giver": "EnergyKnight", "reward": "Rank: Squire", "steps": [["%energyknight/block", "You learned to block."], ["%energyknight/parry", "You learned to parry."], ["%energyknight/dodge", "You learned to dodge."], ["%energyknight/heavy", "You learned the heavy attack."]]},
		16: {"giver": "Bossman Steve", "reward": "Rank: Sergeant", "steps": [["%steve/guns", "You shot three dummies."], ["%steve/ammo", "You brought Steve a Mana Potion."]]},
		17: {"giver": "Lance", "reward": "Rank: Knight-Errant", "steps": [["%lance/lancing", "You knocked three dummies off their posts."], ["%lance/courting", "You courted a girl."]]},
		18: {"giver": "Rollo", "reward": "Rank: Knight-in-Waiting", "steps": [["kh_subaru_keys", "Rollo gave you the keys of the Knight Subaru."], ["kh_subaru_filled", "You filled it up."], ["kh_subaru_fixed", "You had it repaired."], ["%rollo/drive", "You brought it back."]]},
		19: {"giver": "Bob, Knight Hall", "reward": "King's Sword", "steps": [["kh_letter", "Bob gave you a letter for the King."], ["knighted", "The King knighted you."]]},
		20: {"giver": "The King", "steps": [["templars_beaten", "You beat the Templars at their camp."]]},
		21: {"giver": "The King", "steps": [["", "You were at the King's feast."]]},
	},
	GameState.PlayerClass.WIZARD: {
		14: {"giver": "Archibald", "reward": "Wizard Hat", "steps": [["wg_joined", "You joined the Wizard Guild."], ["met_skeenus", "You met Skeenus."], ["met_roberto", "You met Roberto."]]},
		15: {"giver": "Archibald", "reward": "Rank: Wizard", "steps": [["%archibald/mana", "You learned about Mana."], ["%archibald/teleportation", "You learned Teleport."], ["%archibald/divination", "You learned Divination."], ["%archibald/conjuration", "You learned Fire Stream."], ["%archibald/transfiguration", "You learned Transfigure."]]},
	},
	GameState.PlayerClass.WITCH: {
		14: {"giver": "Mother Morwen", "steps": [["wc_bundle", "You took a newborn from the Hospital."], ["wc_midnight", "You brought it to Mother Morwen."]]},
		15: {"giver": "Mother Morwen", "steps": [["wc_ritual_done", "You did the ritual in the basement."]]},
		16: {"giver": "Mother Morwen", "reward": "Witch Hat", "steps": [["wd_danced", "You danced on Dancing Hill and became a Witch."], ["wd_slept", "You slept at the Coven."]]},
		17: {"giver": "Esmerelda", "reward": "Frenzy", "steps": [["wf_lesson", "Esmerelda gave you the Sacrificial Blade."], ["wf_charged", "You charged the blade."], ["wf_cast", "You cast Frenzy."]]},
		18: {"giver": "Esmerelda", "steps": [["ws_done", "You were at the séance."]]},
		19: {"giver": "Esmerelda", "reward": "Summon Spider", "steps": [["wm_lesson", "Esmerelda wants 5 spider fangs."], ["wm_done", "You brought her the fangs."], ["wm_cast", "You summoned a spider."]]},
		20: {"giver": "Esmerelda", "steps": [["ws_done", "You were at the second séance."]]},
		21: {"giver": "Esmerelda", "reward": "Corruption", "steps": [["wr_lesson", "Esmerelda told you about Corruption."], ["wr_done", "You did what she asked."], ["wr_used", "You stabbed someone with the corrupted blade."]]},
		22: {"giver": "Mother Morwen", "steps": [["wl_done", "The Dark Lord told you what he wants."]]},
	},
}


## The chapter of a beat ({} if it has nothing to tell).
static func chapter(b: int) -> Dictionary:
	if b < StoryDirector.PATH_BEATS_FROM:
		return CHAPTERS.get(b, {})
	return (PATHS.get(GameState.player_class, {}) as Dictionary).get(b, {})


## Which quest this is: {title, giver, reward, steps} ({} if unknown). ids: a side quest, "story",
## "beat_N", "lesson_<mentor>", "job", "hub_<hub>", "date_<who>".
static func of(id: String) -> Dictionary:
	if SIDE.has(id):
		return SIDE[id]
	if id == "story":
		var now := chapter(int(GameState.get_flag("beat", 0))).duplicate()
		now.title = QuestManager.story_title
		return now
	if id.begins_with("beat_"):
		var b := int(id.trim_prefix("beat_"))
		var c := chapter(b).duplicate()
		c.title = StoryDirector.title_of(b)
		return c
	if id.begins_with("lesson_"):
		var m := Training.mentor(id.trim_prefix("lesson_"))
		return {"title": "Lesson: %s" % m.name, "giver": m.name}
	if id == "job" and QuestManager.job():
		var j := QuestManager.job()
		return {"title": j.title, "giver": "Job Center", "reward": ModifierText.money(j.pay)}
	if id.begins_with("hub_"):
		var hub := id.trim_prefix("hub_")
		var q := HubQuests.taken(hub)
		if not q.is_empty():
			return {"title": q.title, "giver": "%s, the board" % HubQuests.HUBS[hub].name, "reward": ModifierText.money(int(q.pay))}
	if id.begins_with("date_"):
		var who := id.trim_prefix("date_")
		return {"title": "Date: %s" % Relationships.name_of(who), "giver": Relationships.name_of(who)}
	return {}


static func type_of(id: String) -> String:
	if SIDE.has(id):
		return "side"
	if id == "job" or id.begins_with("hub_"):
		return "job"
	return "date" if id.begins_with("date_") else "main"


static func is_done(id: String) -> bool:
	if SIDE.has(id):
		return bool(GameState.get_flag(SIDE[id].done))
	if id.begins_with("beat_"):
		return int(GameState.get_flag("beat", 0)) > int(id.trim_prefix("beat_"))
	return false


## The lines of the steps you've done so far, never what's still to come.
static func so_far(id: String) -> Array[String]:
	var out: Array[String] = []
	var done := is_done(id)
	for s: Array in of(id).get("steps", []):
		if done or _happened(s[0]):
			out.append(s[1])
	return out


static func _happened(when: String) -> bool:
	if when == "":
		return false
	if when.begins_with("@"):
		return BoarHunt.at_least(when.substr(1))
	if when.begins_with("%"):
		return when.substr(1) in Training.done
	return bool(GameState.get_flag(when))


## What you've finished: {"main": [ids], "side": [ids]}, newest first.
static func completed() -> Dictionary:
	var main: Array = []
	for b in range(int(GameState.get_flag("beat", 0)) - 1, 0, -1):
		if not chapter(b).is_empty():
			main.append("beat_%d" % b)
	var side: Array = SIDE.keys().filter(func(id: String) -> bool: return is_done(id))
	side.sort_custom(func(a: String, b: String) -> bool:
		return float(QuestManager.finished_on.get(a, [0, 0])[1]) > float(QuestManager.finished_on.get(b, [0, 0])[1]))
	return {"main": main, "side": side}


## Where a spot is, in words: "Arms Shop", "Black Forest"...
static func place_name(at: Vector3) -> String:
	if City.contains(at):
		var l := City.to_city(at)
		var best := "The City"
		var near := 70.0
		for p: Array in City.PLACES:
			var d := Vector2(l.x - p[1].x, l.z - p[1].z).length()
			if d < near and p[0] != "City":
				near = d
				best = p[0]
		if not best.contains("City"):
			best += ", the City"
		return best if near < 25.0 or best == "The City" else "Near the %s" % best.trim_prefix("The ")
	if HuntersLodge.get_land().contains(at):
		return "Hunters Lodge"
	if ManaWell.get_land().contains(at):
		return "Mana Well"
	if Coven.contains(at):
		return "The Coven"
	if DeepForest.contains(at):
		return "Deep Black Forest"
	if RoadRegion.TOWN.has_point(Vector2(at.x, at.z)):
		return "Smalltowne"
	if GoblinLand.contains(at):
		return "Goblin Forest"
	if OrcLand.contains(at):
		return "Orc Camps"
	if SwampLand.contains(at):
		return "Mud Swamps"
	if City.contains(at, 150.0):
		return "Outside the City"
	var s := RoadPath.s_at(at)
	return "Black Forest" if s < RoadPath.forest_end() else "Mountain Start" if s < RoadPath.mountain_start_end() else "Mountain Drive"
