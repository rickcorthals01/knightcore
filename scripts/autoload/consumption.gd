extends Node
## The rules for eating, drinking and smoking (GDD 5.3 to 5.5):
## drunk levels, the 11th-beer vomit and blackout, Hangover, and Full / Filled / Fat.
## The player script handles what you see (the hand, the camera, the vomit itself).

## Fired when the 11th beer comes back up. effect: {"damage", "mana", "energy", "size"}.
signal vomited(effect: Dictionary)

## Beer count -> drunk level. Level 1 at the first beer, then the bonus tiers.
const DRUNK_LEVELS: Array[Array] = [[10, 5], [7, 4], [5, 3], [3, 2], [1, 1]]
const DRUNK_BUFFS: Array[String] = ["", "drunk_1", "drunk_2", "drunk_3", "drunk_4", "drunk_5"]
## The beer that makes you vomit and black out.
const VOMIT_BEER := 11
## A Hangover follows vomiting, or sleeping, with this many beers or more.
const HANGOVER_BEERS := 5
const FULL_BURGERS := 3
const FILLED_BURGERS := 5
const BLACKOUT_STAGES := 2
## This many smokes going at once: Dizzy, then Nic Sick.
const DIZZY_SMOKES := 3
const NIC_SICK_SMOKES := 5
## Smokes in your whole life: a warning, then Cancer.
const CANCER_WARNING := 80
const CANCER_SMOKES := 100
const CANCER_CURE := 100  # silver

## The HUD shows these ("Coughing...").
signal health_warning(text: String)

## 0 = sober, 1-5 = the drunk camera level. Read only.
var drunk_level: int = 0

## 0 fine, 1 Dizzy, 2 Nic Sick. Read only.
var nic_level: int = 0

var _updating := false
var _hangover_on_wake := false
var _fat_on_wake := false


func _ready() -> void:
	Buffs.buffs_changed.connect(_update_drunk_level)
	Buffs.buffs_changed.connect(_update_nic_level)
	EventBus.going_to_sleep.connect(_on_going_to_sleep)
	EventBus.woke_up.connect(_on_woke_up)


## Uses one of an item from the bag. Returns "vomit" if that was the 11th beer
## (call vomit() and then black_out()), "" if all went normally, or "none" if you had none.
func consume(item_id: String) -> String:
	var item := Database.get_item(item_id)
	if item == null or item.use_style == ItemData.UseStyle.NONE or not Inventory.remove(item_id):
		return "none"
	if item.buff_id == "beer" and Buffs.count("beer") >= VOMIT_BEER - 1:
		return "vomit"
	if item.buff_id == "car_burger":
		Buffs.remove_all("car_burger")  # another one starts the minute again
	Buffs.add(item.buff_id)
	if item.buff_id == "magic_burger":
		_check_overeating()
	if item.buff_id == "silk_road_smokes":
		_count_smoke()
	return ""


## Throws up: clears your buffs (Fat stays), and returns what the vomit does to whatever it hits.
## More buffs = a bigger vomit.
func vomit() -> Dictionary:
	_hangover_on_wake = Buffs.count("beer") >= HANGOVER_BEERS
	var buffs := 0
	for b: Buffs.Active in Buffs.active:
		if not b.data.managed and not b.data.permanent:
			buffs += 1
	var effect: Dictionary
	if buffs <= 1:
		effect = {"damage": 10.0, "mana": 0.0, "energy": 0.0, "size": 1}
	elif buffs == 2:
		effect = {"damage": 15.0, "mana": 5.0, "energy": 0.0, "size": 2}
	else:
		effect = {"damage": 20.0, "mana": 10.0, "energy": 15.0, "size": 3}  # The maximum, for now.
	Buffs.clear_except_walk_off()
	vomited.emit(effect)
	return effect


## Blacking out: you wake up on the same spot, 2 stages later (timers run 20 minutes).
func black_out() -> void:
	Clock.skip_stages(BLACKOUT_STAGES)
	if _hangover_on_wake:
		_give_hangover()
	_hangover_on_wake = false


func _check_overeating() -> void:
	var burgers := Buffs.count("magic_burger")
	if burgers >= FILLED_BURGERS and not Buffs.has("filled"):
		Buffs.remove_all("full")
		Buffs.add("filled")
	elif burgers >= FULL_BURGERS and not Buffs.has("full") and not Buffs.has("filled"):
		Buffs.add("full")


func _update_drunk_level() -> void:
	if _updating:
		return
	_updating = true
	var beers := Buffs.count("beer")
	var level := 0
	for pair in DRUNK_LEVELS:
		if beers >= pair[0]:
			level = pair[1]
			break
	for i in range(1, DRUNK_BUFFS.size()):
		if i != level and Buffs.has(DRUNK_BUFFS[i]):
			Buffs.remove_all(DRUNK_BUFFS[i])
	if level > 0 and not Buffs.has(DRUNK_BUFFS[level]):
		Buffs.add(DRUNK_BUFFS[level])
	drunk_level = level
	_updating = false


func smokes_smoked() -> int:
	return int(GameState.get_flag("smokes_total", 0))


func _count_smoke() -> void:
	var n := smokes_smoked() + 1
	GameState.set_flag("smokes_total", n)
	if n == CANCER_WARNING:
		health_warning.emit("%d smokes. At %d you get cancer." % [n, CANCER_SMOKES])
	elif n >= CANCER_SMOKES and not Buffs.has("cancer"):
		Buffs.add("cancer")
		health_warning.emit("You have cancer. Go to the Hospital.")


## The Hospital (one gold): gone, and the count starts again.
func cure_cancer() -> bool:
	if not Buffs.has("cancer") or not PlayerStats.spend(CANCER_CURE):
		return false
	Buffs.remove_all("cancer")
	GameState.set_flag("smokes_total", 0)
	return true


var _updating_nic := false

func _update_nic_level() -> void:
	if _updating_nic:
		return
	_updating_nic = true
	var n := Buffs.count("silk_road_smokes")
	nic_level = 2 if n >= NIC_SICK_SMOKES else (1 if n >= DIZZY_SMOKES else 0)
	var wanted: String = ["", "dizzy", "nic_sick"][nic_level]
	for id: String in ["dizzy", "nic_sick"]:
		if id != wanted and Buffs.has(id):
			Buffs.remove_all(id)
	if wanted != "" and not Buffs.has(wanted):
		Buffs.add(wanted)
	_updating_nic = false


# Checked before time skips, so a beer or Filled that runs out while you sleep still counts.
func _on_going_to_sleep() -> void:
	_hangover_on_wake = Buffs.count("beer") >= HANGOVER_BEERS
	_fat_on_wake = Buffs.has("filled")


func _on_woke_up() -> void:
	if _hangover_on_wake:
		_give_hangover()
	if _fat_on_wake and not Buffs.has("fat"):
		Buffs.add("fat")
	_hangover_on_wake = false
	_fat_on_wake = false


func _give_hangover() -> void:
	# A fresh Hangover replaces an old one rather than stacking.
	Buffs.remove_all("hangover")
	Buffs.add("hangover")
