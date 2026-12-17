extends Node
## The player's stats and resource bars.
## Final value = (base + gear + buffs) × any multipliers. Recalculated whenever gear or buffs change.

## Fires after a recalculation (gear or buffs changed).
signal stats_changed
signal money_changed(silver: int)
## Health reached 0.
signal died

const STAT_NAMES: Array[String] = ["health", "strength", "stamina", "intelligence", "charisma", "corruption"]
## Starting stat values. Health is your max HP. You start weak: gear and buffs make you strong.
const BASE_STATS := {"health": 100.0, "strength": 0.0, "stamina": 0.0, "intelligence": 0.0, "charisma": 0.0, "corruption": 0.0}
const BASE_MAX_ENERGY := 200.0
const BASE_MAX_MANA := 150.0
const BASE_ENERGY_REGEN := 15.0
const BASE_MANA_REGEN := 5.0
const BASE_HEALTH_REGEN := 0.0

# What one stat point is worth. Approved starting values; tune in playtesting.
const ENERGY_PER_STAMINA := 10.0
const HEALTH_PER_STAMINA := 5.0
## However many smokes you have, this much is left.
const MIN_MAX_HEALTH := 10.0
const ENERGY_REGEN_PER_STAMINA := 1.0
const DAMAGE_REDUCTION_PER_STAMINA := 0.01  # 1% less damage taken per point...
const MAX_DAMAGE_REDUCTION := 0.6  # ...up to 60%.
const MANA_PER_INTELLIGENCE := 10.0
const MANA_REGEN_PER_INTELLIGENCE := 0.5
const SPELL_DAMAGE_PER_INTELLIGENCE := 0.05  # +5% spell damage per point
const MELEE_DAMAGE_PER_STRENGTH := 0.05  # +5% melee damage per point

## Seconds after using Energy before it starts coming back.
const ENERGY_REGEN_DELAY := 1.0

# Current values of the bars.
var health: float = 100.0
var energy: float = 200.0
var mana: float = 150.0
## In silver (100 silver = 1 gold). You start with 0. Use earn() and spend().
var money: int = 0:
	set(value):
		money = maxi(value, 0)
		money_changed.emit(money)

# Calculated by recalculate(). Read these; don't set them.
var stats: Dictionary = BASE_STATS.duplicate()
var max_health: float = 100.0
var max_energy: float = BASE_MAX_ENERGY
var max_mana: float = BASE_MAX_MANA
var energy_regen: float = BASE_ENERGY_REGEN
var mana_regen: float = BASE_MANA_REGEN
var health_regen: float = BASE_HEALTH_REGEN
var move_speed_multiplier: float = 1.0
var damage_reduction: float = 0.0
var melee_damage_multiplier: float = 1.0
var spell_damage_multiplier: float = 1.0
## The revolver's, on top of the spell damage (Hunter's Armor).
var gun_damage_multiplier: float = 1.0
## What jobs and quests pay you, times this (Grandma's Knitted Sweater).
var reward_multiplier: float = 1.0
## Where each stat's value comes from, for the character screen: {stat: {"gear": x, "buffs": y}}.
var breakdown: Dictionary = {}

var _energy_regen_cooldown: float = 0.0


func _ready() -> void:
	Equipment.equipment_changed.connect(recalculate)
	Buffs.buffs_changed.connect(recalculate)
	recalculate()
	refill()


func _process(delta: float) -> void:
	if _energy_regen_cooldown > 0.0:
		_energy_regen_cooldown -= delta
	else:
		energy = minf(max_energy, energy + energy_regen * delta)
	mana = minf(max_mana, mana + mana_regen * delta)
	if health > 0.0:
		health = minf(max_health, health + health_regen * delta)


func get_stat(stat: String) -> float:
	return float(stats.get(stat, 0.0))


func recalculate() -> void:
	var gear_flat := _sum_flat(Equipment.collect_modifiers())
	var buff_flat := _sum_flat(Buffs.collect_modifiers())
	var mult := _product(Equipment.collect_modifiers() + Buffs.collect_modifiers())

	breakdown.clear()
	for stat in STAT_NAMES:
		var gear := float(gear_flat.get(stat, 0.0))
		var buff := float(buff_flat.get(stat, 0.0))
		breakdown[stat] = {"gear": gear, "buffs": buff}
		stats[stat] = (float(BASE_STATS[stat]) + gear + buff) * float(mult.get(stat, 1.0))

	var flat := func(key: String) -> float:
		return float(gear_flat.get(key, 0.0)) + float(buff_flat.get(key, 0.0))
	var m := func(key: String) -> float:
		return float(mult.get(key, 1.0))
	var stamina := get_stat("stamina")
	var intelligence := get_stat("intelligence")

	max_health = maxf(MIN_MAX_HEALTH, (get_stat("health") + stamina * HEALTH_PER_STAMINA + flat.call("max_health")) * m.call("max_health"))
	max_energy = maxf(1.0, (BASE_MAX_ENERGY + stamina * ENERGY_PER_STAMINA + flat.call("max_energy")) * m.call("max_energy"))
	max_mana = maxf(0.0, (BASE_MAX_MANA + intelligence * MANA_PER_INTELLIGENCE + flat.call("max_mana")) * m.call("max_mana"))
	energy_regen = maxf(0.0, (BASE_ENERGY_REGEN + stamina * ENERGY_REGEN_PER_STAMINA + flat.call("energy_regen")) * m.call("energy_regen"))
	mana_regen = maxf(0.0, (BASE_MANA_REGEN + intelligence * MANA_REGEN_PER_INTELLIGENCE + flat.call("mana_regen")) * m.call("mana_regen"))
	health_regen = maxf(0.0, (BASE_HEALTH_REGEN + flat.call("health_regen")) * m.call("health_regen"))
	move_speed_multiplier = maxf(0.1, m.call("move_speed"))
	damage_reduction = clampf(stamina * DAMAGE_REDUCTION_PER_STAMINA, 0.0, MAX_DAMAGE_REDUCTION)
	melee_damage_multiplier = maxf(0.0, 1.0 + get_stat("strength") * MELEE_DAMAGE_PER_STRENGTH)
	spell_damage_multiplier = maxf(0.0, 1.0 + intelligence * SPELL_DAMAGE_PER_INTELLIGENCE)

	gun_damage_multiplier = maxf(0.0, m.call("gun_damage"))
	reward_multiplier = maxf(0.0, m.call("quest_silver"))

	# A lower maximum cuts the current value; a higher one leaves it to regenerate.
	health = minf(health, max_health)
	energy = minf(energy, max_energy)
	mana = minf(mana, max_mana)
	stats_changed.emit()


func refill() -> void:
	health = max_health
	energy = max_energy
	mana = max_mana


func earn(silver: int) -> void:
	money += silver


## Pay for a job or a quest, with any bonus you wear. Returns what you got.
func earn_reward(silver: int) -> int:
	var paid := roundi(silver * reward_multiplier)
	earn(paid)
	return paid


func can_afford(silver: int) -> bool:
	return money >= silver


## Pays if you can afford it. Returns false (and pays nothing) if you can't.
func spend(silver: int) -> bool:
	if not can_afford(silver):
		return false
	money -= silver
	return true


## Spends Energy, clamped at 0. Returns false if there was none left to spend.
func use_energy(amount: float) -> bool:
	if energy <= 0.0:
		return false
	energy = maxf(0.0, energy - amount)
	_energy_regen_cooldown = ENERGY_REGEN_DELAY
	return true


## Spends Mana only if there's enough. Returns false (and spends nothing) otherwise.
func use_mana(amount: float) -> bool:
	if mana < amount:
		return false
	mana -= amount
	return true


## Applies damage, reduced by Stamina unless ignore_reduction is set. Returns the damage taken.
func take_damage(amount: float, ignore_reduction: bool = false) -> float:
	var dealt := amount if ignore_reduction else amount * (1.0 - damage_reduction)
	var was_alive := health > 0.0
	health = maxf(0.0, health - dealt)
	if was_alive and health <= 0.0:
		died.emit()
	return dealt


func _sum_flat(sources: Array[Array]) -> Dictionary:
	var out := {}
	for pair in sources:
		var mods: Dictionary = pair[0]
		for key: String in mods:
			out[key] = float(out.get(key, 0.0)) + float(mods[key])
	return out


func _product(sources: Array[Array]) -> Dictionary:
	var out := {}
	for pair in sources:
		var mults: Dictionary = pair[1]
		for key: String in mults:
			out[key] = float(out.get(key, 1.0)) * float(mults[key])
	return out


func to_save_data() -> Dictionary:
	return {"health": health, "energy": energy, "mana": mana, "money": money}


func from_save_data(data: Dictionary) -> void:
	recalculate()
	health = minf(float(data.get("health", max_health)), max_health)
	energy = minf(float(data.get("energy", max_energy)), max_energy)
	mana = minf(float(data.get("mana", max_mana)), max_mana)
	money = int(data.get("money", 0))  # JSON stores numbers as floats.
