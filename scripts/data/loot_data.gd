class_name LootData
extends Resource
## What one kind of enemy leaves when you beat it (GDD §47): a file in data/loot/ per enemy. Change the
## numbers in the Inspector; an enemy without a file leaves nothing.

## The enemy: its npc_id, or its kind of animal ("boar"). See Loot.list_of().
@export var id: String = ""
## Silver, from the least to the most.
@export var silver_min: int = 0
@export var silver_max: int = 0
## What it always has: item id -> how many.
@export var always: Dictionary = {}
## What it might have: item id -> the chance (0.25 = one in four).
@export var maybe: Dictionary = {}
