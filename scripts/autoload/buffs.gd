extends Node
## Active buffs and debuffs. Timers run in real time, and pause when the game pauses.
## Blacking out calls advance() so timers run forward too; sleeping calls sleep().

## A buff someone has, with its time left.
class Active:
	var data: BuffData
	## Seconds left. Not used by untimed buffs (duration 0).
	var remaining: float = 0.0
	## Free counter for buffs that end by their own rule (Fat: metres walked).
	var progress: float = 0.0

	func is_timed() -> bool:
		return data.duration > 0.0

## Fires when a buff starts or ends (not every tick). PlayerStats recalculates on this.
const WELL_RESTED := "well_rested"
## What Well Rested does to the good effects of your other buffs.
const RESTED_BOOST := 1.1
## Smokes left after a sleep: too few to be Dizzy.
const SMOKES_AFTER_SLEEP := 2

signal buffs_changed
signal buff_started(buff_id: String)
signal buff_ended(buff_id: String)

var active: Array[Active] = []


func _ready() -> void:
	Clock.time_skipped.connect(advance)
	Clock.slept.connect(sleep)


func _process(delta: float) -> void:
	advance(delta)


## Gives the player a new copy of a buff. Returns it, or null if the id is unknown.
func add(buff_id: String) -> Active:
	var b := _start(buff_id)
	if b:
		buffs_changed.emit()
	return b


## Runs every timer forward. Buffs that run out start their follow-up (an energy drink becomes
## a Sugar Crash), and the follow-up has already used up whatever time was left over.
func advance(seconds: float) -> void:
	var changed := false
	for b in active.duplicate():
		if b.is_timed() and _tick(b, seconds):
			changed = true
	if changed:
		buffs_changed.emit()


## A night's sleep. Buffs keep the time they had left. Debuffs go, except what you walk off (Fat), what
## only the Hospital cures (Cancer) and what outlasts sleep. You wake up Well Rested.
func sleep(seconds: float) -> void:
	var hungover := count("beer") >= Consumption.HANGOVER_BEERS  # those beers turn into the Hangover
	var smokes := 0
	for b: Active in active.duplicate():
		if b.data.managed or b.data.permanent or b.data.walk_distance > 0.0:
			continue
		if b.data.outlasts_sleep:
			_tick(b, seconds)
			continue
		var gone := b.data.is_debuff or b.data.id == WELL_RESTED or (b.data.id == "beer" and hungover)
		if b.data.id == "silk_road_smokes":
			smokes += 1
			gone = smokes > SMOKES_AFTER_SLEEP
		if gone:
			active.erase(b)
			buff_ended.emit(b.data.id)
	_start(WELL_RESTED)
	buffs_changed.emit()


## 1.1 while you're Well Rested, else 1.
func boost() -> float:
	return RESTED_BOOST if has(WELL_RESTED) else 1.0


## What a buff does now, as [modifiers, multipliers]: Well Rested makes the good effects of buffs stronger.
func effects(data: BuffData) -> Array:
	var more := boost()
	if data.is_debuff or more == 1.0:
		return [data.modifiers, data.multipliers]
	var mods := {}
	for key: String in data.modifiers:
		var v := float(data.modifiers[key])
		mods[key] = v * more if v > 0.0 else v
	var mults := {}
	for key: String in data.multipliers:
		var m := float(data.multipliers[key])
		mults[key] = 1.0 + (m - 1.0) * more if m > 1.0 else m
	return [mods, mults]


func remove(b: Active) -> void:
	if active.has(b):
		active.erase(b)
		buff_ended.emit(b.data.id)
		buffs_changed.emit()


## Removes every copy of a buff. Returns how many were removed.
func remove_all(buff_id: String) -> int:
	var removed := 0
	for b in active.duplicate():
		if b.data.id == buff_id:
			active.erase(b)
			buff_ended.emit(buff_id)
			removed += 1
	if removed > 0:
		buffs_changed.emit()
	return removed


func clear() -> void:
	if active.is_empty():
		return
	for b in active:
		buff_ended.emit(b.data.id)
	active.clear()
	buffs_changed.emit()


func has(buff_id: String) -> bool:
	return count(buff_id) > 0


## How many copies are active, e.g. count("beer") is how drunk you are.
func count(buff_id: String) -> int:
	var n := 0
	for b in active:
		if b.data.id == buff_id:
			n += 1
	return n


## Walking and running call this with the distance covered. Buffs that end after
## walking far enough (Fat) count it up and end when they get there.
func add_walked(metres: float) -> void:
	var changed := false
	for b in active.duplicate():
		if b.data.walk_distance > 0.0:
			b.progress += metres
			if b.progress >= b.data.walk_distance:
				active.erase(b)
				buff_ended.emit(b.data.id)
				changed = true
	if changed:
		buffs_changed.emit()


## Removes every buff except those that end by walking (Fat) and permanent ones (Cancer). Used by vomiting.
func clear_except_walk_off() -> void:
	var kept: Array[Active] = []
	for b in active:
		if b.data.walk_distance > 0.0 or b.data.permanent:
			kept.append(b)
		else:
			buff_ended.emit(b.data.id)
	active = kept
	buffs_changed.emit()


## Each active buff's [modifiers, multipliers], respecting max_effective_stacks.
func collect_modifiers() -> Array[Array]:
	var out: Array[Array] = []
	var seen := {}
	for b in active:
		seen[b.data.id] = int(seen.get(b.data.id, 0)) + 1
		if b.data.max_effective_stacks > 0 and seen[b.data.id] > b.data.max_effective_stacks:
			continue
		out.append(effects(b.data))
	return out


## Active buffs grouped by id, for the HUD and character screen:
## [{data, count, remaining (the soonest to run out), progress}], in the order they started.
func grouped() -> Array[Dictionary]:
	var groups: Array[Dictionary] = []
	var index := {}
	for b in active:
		if not index.has(b.data.id):
			index[b.data.id] = groups.size()
			groups.append({"data": b.data, "count": 0, "remaining": INF, "progress": b.progress})
		var g: Dictionary = groups[index[b.data.id]]
		g.count += 1
		if b.is_timed():
			g.remaining = minf(g.remaining, b.remaining)
	return groups


func _start(buff_id: String) -> Active:
	var data := Database.get_buff(buff_id)
	if data == null:
		push_error("Unknown buff: " + buff_id)
		return null
	var b := Active.new()
	b.data = data
	b.remaining = data.duration
	active.append(b)
	buff_started.emit(buff_id)
	return b


## Returns true if the buff ran out.
func _tick(b: Active, seconds: float) -> bool:
	b.remaining -= seconds
	if b.remaining > 0.0:
		return false
	var overflow := -b.remaining
	active.erase(b)
	buff_ended.emit(b.data.id)
	if not b.data.follow_up_id.is_empty():
		var next := _start(b.data.follow_up_id)
		if next and next.is_timed() and overflow > 0.0:
			_tick(next, overflow)
	return true


func to_save_data() -> Dictionary:
	var list := []
	for b in active:
		list.append({"id": b.data.id, "remaining": b.remaining, "progress": b.progress})
	return {"active": list}


func from_save_data(data: Dictionary) -> void:
	active.clear()
	for entry: Dictionary in data.get("active", []):
		var buff_data := Database.get_buff(String(entry.get("id", "")))
		if buff_data == null:
			continue
		var b := Active.new()
		b.data = buff_data
		b.remaining = float(entry.get("remaining", buff_data.duration))
		b.progress = float(entry.get("progress", 0.0))
		active.append(b)
	buffs_changed.emit()
