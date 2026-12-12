class_name JobData
extends Resource
## A Job Center job. Make new jobs by duplicating a .tres in data/jobs/. Three kinds:
## - KILL: beat `count` of `enemy` at `place`, then hand it in at the Job Center.
## - COLLECT: pick up `count` of `item_id` at `place`, then hand them in at the Job Center.
## - DELIVER: carry `item_id` (given when you take the job) to `place`, then hand it in.

enum Kind { KILL, COLLECT, DELIVER }

@export var id: String = ""
@export var title: String = ""
## What the clerk says when offering it.
@export_multiline var description: String = ""
@export var kind: Kind = Kind.DELIVER
## Silver when you hand it in.
@export var pay: int = 20
## The level's marker for where it happens (see the "places" group: its name, e.g. "JobGoblinCamp").
@export var place: String = ""
@export var count: int = 1
## KILL: "goblin" or "orc".
@export var enemy: String = ""
## COLLECT and DELIVER: the item.
@export var item_id: String = ""
## Shown in the tracker, e.g. "Beat the goblins in the east woods". %d/%d is added for counts.
@export var objective: String = ""
