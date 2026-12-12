extends Node
## Global signal hub. Systems emit and listen here instead of referencing each other directly.
## Add new signals as systems need them.

signal story_flag_changed(flag: String, value: Variant)
signal item_changed(item_id: String, new_count: int)
signal stat_changed(stat: String, new_value: float)
signal player_class_changed(new_class: int)
signal affection_changed(npc_id: String, new_value: int)
signal quest_updated(quest_id: String)
## Sleeping: fired before time skips (Phase 4 checks beers and Filled here) and after you wake.
signal going_to_sleep
signal woke_up
signal dialogue_started(npc_id: String)
signal dialogue_ended(npc_id: String)
## A gun-range target was shot (beat 11 counts them).
signal range_target_hit
