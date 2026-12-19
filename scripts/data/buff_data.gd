class_name BuffData
extends Resource
## One buff or debuff definition. The game finds every file in data/buffs/ automatically.
## Every consumable gives its own copy of a buff, so 3 beers = 3 copies of "beer".

## Unique name used by code and saves, e.g. "beer". Never change it once used.
@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var is_debuff: bool = false
## Length in real seconds (600 = 10 minutes). 0 = no timer: something else ends it (Fat ends after walking 500 m).
@export var duration: float = 600.0
## Flat bonuses, e.g. {"charisma": 1, "max_energy": -10}. Keys are listed in ModifierText.LABELS.
@export var modifiers: Dictionary = {}
## Multipliers, e.g. {"max_energy": 0.5} halves max Energy, {"move_speed": 0.85} is 15% slower.
@export var multipliers: Dictionary = {}
## Only the first this-many copies give their bonuses (0 = no limit). Beer: 5, so Charisma tops out at +5.
@export var max_effective_stacks: int = 0
## Starts automatically when this one runs out, e.g. "sugar_crash" after "energy_drink".
@export var follow_up_id: String = ""
## Placeholder icon until real art: a coloured square with a few letters.
## Its picture on the HUD. Empty = icon_text.
@export var icon: Texture2D
@export var icon_text: String = ""
@export var icon_color: Color = Color(0.4, 0.4, 0.45)
## Ends after walking this many metres instead of a timer (Fat: 500). 0 = not used.
## Only walking and running count, not driving.
@export var walk_distance: float = 0.0
## Added and removed by the game itself (the drunk levels follow your beer count).
## Doesn't count as a buff for vomiting.
@export var managed: bool = false
## Nothing takes it away but the game itself: not vomiting, not sleep (Cancer).
@export var permanent: bool = false
## A debuff that sleep doesn't take away: its timer just runs on while you sleep.
@export var outlasts_sleep: bool = false


## Its picture: its own icon, or the drawn one (tools/make_item_pictures.js). Null: none yet.
func picture() -> Texture2D:
	return icon if icon else ItemPictures.of(id)
