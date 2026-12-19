extends Node
## Finds every item and buff definition at startup, so new ones only need a file in the right folder.

const ITEMS_PATH := "res://data/items"
const BUFFS_PATH := "res://data/buffs"
const JOBS_PATH := "res://data/jobs"
const LOOT_PATH := "res://data/loot"

var items: Dictionary = {}  # id -> ItemData
var buffs: Dictionary = {}  # id -> BuffData
var jobs: Dictionary = {}  # id -> JobData
var loot: Dictionary = {}  # enemy -> LootData


func _ready() -> void:
	_load_folder(ITEMS_PATH, items)
	_load_folder(BUFFS_PATH, buffs)
	_load_folder(JOBS_PATH, jobs)
	_load_folder(LOOT_PATH, loot)


func get_item(item_id: String) -> ItemData:
	return items.get(item_id) as ItemData


func get_buff(buff_id: String) -> BuffData:
	return buffs.get(buff_id) as BuffData


func get_job(job_id: String) -> JobData:
	return jobs.get(job_id) as JobData


func get_loot(enemy: String) -> LootData:
	return loot.get(enemy) as LootData


func _load_folder(path: String, into: Dictionary) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		push_warning("Data folder missing: " + path)
		return
	for file: String in dir.get_files():
		# Exported games rename resources to *.remap; load() still takes the original name.
		file = file.trim_suffix(".remap")
		if not (file.ends_with(".tres") or file.ends_with(".res")):
			continue
		var res := load(path + "/" + file)
		if res == null or not "id" in res or String(res.get("id")).is_empty():
			push_warning("Skipped data file without an id: %s/%s" % [path, file])
			continue
		var res_id := String(res.get("id"))
		if into.has(res_id):
			push_error("Duplicate id '%s' in %s/%s" % [res_id, path, file])
		into[res_id] = res
	for sub: String in dir.get_directories():
		_load_folder(path + "/" + sub, into)
