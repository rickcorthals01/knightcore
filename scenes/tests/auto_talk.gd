extends Node
## For tests that walk through the story: presses E on whoever the story (or your date) is waiting for, once
## you're next to them (the story never starts a conversation by itself, GDD §29).
## Add it to the test: add_child(preload("res://scenes/tests/auto_talk.gd").new())

const REACH := 4.0


func _physics_process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or player.is_dead or player.car != null or UIManager.is_menu_open():
		return
	for n: NPC in get_tree().get_nodes_in_group("npcs"):
		var date := Relationships.date_is_now(n.npc_id) and not Relationships.date_started(n.npc_id) and n.dialogue_cue == Relationships.date_cue(n.npc_id)
		if (StoryDirector.is_asked(n) or date) and n.can_interact(player) and n.global_position.distance_to(player.global_position) < REACH:
			n.interact(player)
			return
