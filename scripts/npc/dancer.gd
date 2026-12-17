class_name Dancer
extends NPC
## A dancer at the Gentleman's Club (GDD §9, Phase 17). Use her to tip: 5 silver gets a reaction
## and the Charmed buff. Tips add up per dancer (GameState flag "tips_<id>"), for the private
## dance later.

const TIP := 5
const BUFF := "charmed"

## Her lines when you tip (she cycles through them). PLACEHOLDER: rewrite freely.
var tip_lines: Array[String] = []
var _tip_line := 0
## Which dance she does (dance_1 to dance_3).
var dance := 1


func _ready() -> void:
	super()
	prompt = "Tip %s" % ModifierText.money(TIP)
	idle_clip = "dance_%d" % dance
	# Somewhere in the middle, so two on the same dance aren't in step.
	model.play(idle_clip, 0.0)
	model.anim.seek(randf() * model.clip_length(idle_clip), true)


func can_interact(_player: Node) -> bool:
	return not is_down() and not _provoked


func interact(player: Node) -> void:
	if not PlayerStats.can_afford(TIP):
		player.get_node("TalkUI").show_bubble(self, "No silver, no show, sweetie.")
		return
	PlayerStats.money -= TIP
	GameState.set_flag(tips_flag(), tips() + 1)
	Buffs.remove_all(BUFF)
	Buffs.add(BUFF)
	var line := tip_lines[_tip_line % tip_lines.size()] if not tip_lines.is_empty() else "Thanks, hon."
	_tip_line += 1
	player.get_node("TalkUI").show_bubble(self, line)
	gesture("flirt", 1.8)


func tips_flag() -> String:
	return "tips_" + npc_id


## How many times you've tipped her, ever.
func tips() -> int:
	return int(GameState.get_flag(tips_flag(), 0))
