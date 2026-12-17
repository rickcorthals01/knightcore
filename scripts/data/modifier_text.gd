class_name ModifierText
extends RefCounted
## Turns modifier dictionaries into readable lines like "+1 Charisma" or "-15% Movement speed".

## Every modifier key the game understands, with its display name.
const LABELS := {
	"health": "Health",
	"strength": "Strength",
	"stamina": "Stamina",
	"intelligence": "Intelligence",
	"charisma": "Charisma",
	"corruption": "Corruption",
	"max_energy": "Max Energy",
	"max_health": "Max Health",
	"max_mana": "Max Mana",
	"energy_regen": "Energy regen",
	"mana_regen": "Mana regen",
	"health_regen": "Health regen",
	"move_speed": "Movement speed",
	"car_speed": "Car speed",
	"gun_damage": "Gun damage",
	"quest_silver": "Silver from jobs and quests",
}
const PER_SECOND := ["energy_regen", "mana_regen", "health_regen"]


static func lines(modifiers: Dictionary, multipliers: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for key: String in modifiers:
		var v := float(modifiers[key])
		out.append("%s%s%s %s" % ["+" if v >= 0.0 else "-", number(absf(v)), "/s" if key in PER_SECOND else "", label(key)])
	for key: String in multipliers:
		var m := float(multipliers[key])
		if is_equal_approx(m, 0.5):
			out.append("%s halved" % label(key))
		else:
			var pct := (m - 1.0) * 100.0
			out.append("%s%s%% %s" % ["+" if pct >= 0.0 else "-", number(absf(pct)), label(key)])
	return out


static func label(key: String) -> String:
	return LABELS.get(key, key.capitalize())


## 5.0 -> "5", 2.5 -> "2.5"
static func number(v: float) -> String:
	if is_equal_approx(v, roundf(v)):
		return str(roundi(v))
	return "%.1f" % v


## 125 -> "2:05", 3725 -> "1:02:05"
static func duration(seconds: float) -> String:
	var s := maxi(0, ceili(seconds))
	if s >= 3600:
		return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]
	return "%d:%02d" % [s / 60, s % 60]


## 0 -> "0 silver", 250 -> "2 gold 50 silver"
static func money(silver: int) -> String:
	var gold := silver / 100
	var rest := silver % 100
	if gold == 0:
		return "%d silver" % rest
	if rest == 0:
		return "%d gold" % gold
	return "%d gold %d silver" % [gold, rest]
