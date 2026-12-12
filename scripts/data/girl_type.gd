class_name GirlType
extends Resource
## A type of girl you can flirt with: what she likes, what she needs, and how she reacts.
## Each datable NPC points at one of these. Make new types in data/girl_types/.

## Unique name used by code, e.g. "sweetheart".
@export var id: String = ""
## The type's name, for you (players never see it), e.g. "The Sweetheart".
@export var display_name: String = ""
## Approaches she responds to (ids from Relationships.APPROACHES: compliment, flex, smoke, magic).
@export var likes: Array[String] = []
## Stat minimums you must meet, e.g. {"charisma": 4}.
@export var needs: Dictionary = {}
## What she says. Keys: an approach id + "_yes" or "_no" (e.g. "flex_no"), or just "yes" / "no"
## as the fallback for any approach.
@export var reactions: Dictionary = {}
## What she says that gives a like away when you talk to her: like id -> line (Talk, once per girl).
@export var talk_hints: Dictionary = {}


func reaction(approach: String, success: bool) -> String:
	var key := approach + ("_yes" if success else "_no")
	if reactions.has(key):
		return reactions[key]
	return reactions.get("yes" if success else "no", "...")
