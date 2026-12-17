class_name HitSound
extends RefCounted
## The sound of a blow landing on someone, by what they wear: skin, cloth, leather or plate.
## hit_<worn>_<fist|sword>_1.wav in assets/audio/hits; without them everyone gets the plain punch and sword hit.

const PLATE := ["templar", "energy_knight", "steve", "bob", "lance", "king", "kings_guard", "camp_knight", "war_chief"]
const LEATHER := ["orc", "goblin", "party_orc", "pym", "tessa", "rollo", "squat_thug", "shady", "hospital_guard"]
const WATER := ["puddle", "elemental", "big_elemental"]


## "body", "cloth", "leather", "plate" or "water".
static func worn_by(who: Node) -> String:
	if who is Player:
		var chest := Equipment.get_equipped(ItemData.Slot.CHEST)
		return chest.armor if chest else "body"
	var n := who as NPC
	if n == null:
		return "cloth"  # a practice dummy
	if n.form != "":
		return "water" if n.form in WATER else ("plate" if n.form == "leadhead" else "body")
	var id := n.npc_id.rstrip("0123456789").trim_suffix("_")  # "camp_knight_2"
	return "plate" if id in PLATE else ("leather" if id in LEATHER else "cloth")


static func play(who: Node, blade: bool, at: Vector3 = Vector3.INF, heavy: bool = false) -> void:
	var worn := worn_by(who)
	var kind := "sword" if blade else "fist"
	var own := "water_" + kind if worn == "water" else "hit_%s_%s" % [worn, kind]
	if Sfx.has(own):
		Sfx.play(own, at, 0.88 if heavy else 1.0, 3.0 if heavy else 0.0)
		return
	if heavy:
		Sfx.play("heavy_hit", at)
	if blade:
		Sfx.play("sword_hit", at)
	elif not heavy:
		Sfx.play("punch", at)
