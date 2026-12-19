class_name ItemData
extends Resource
## One item definition. Make a new item by duplicating a .tres in data/items/ and editing it
## in the Inspector. The game finds every item file in data/items/ (and its subfolders) automatically.

enum Slot { NONE, HEAD, HANDS, CHEST, LEGS, BELT, BOOTS, WEAPON }
## Its border: grey, white, bronze, silver, gold, diamond (ItemFrame).
enum Rarity { TRASH, COMMON, UNCOMMON, RARE, EPIC, LEGENDARY }
## Things for one class have their name in its colour: Knight blue, Wizard green, Witch red.
const CLASS_COLORS := {1: Color(0.42, 0.66, 1.0), 2: Color(0.4, 0.85, 0.42), 3: Color(1.0, 0.36, 0.31)}

## Unique name used by code, saves and dialogue, e.g. "rag_chestpiece". Never change it once used.
@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Where it's worn. NONE = not wearable (food, smokes, quest items).
@export var slot: Slot = Slot.NONE
## Which classes may wear it (GameState.PlayerClass: 1 Knight, 2 Wizard, 3 Witch).
## Empty = any class. Head and hands items must name at least one class.
@export var allowed_classes: Array[int] = []
## Flat bonuses, e.g. {"strength": 3, "max_energy": 20}. Keys are listed in ModifierText.LABELS.
@export var modifiers: Dictionary = {}
## Multipliers, e.g. {"move_speed": 0.9} for 10% slower.
@export var multipliers: Dictionary = {}
## Shop price in silver.
@export var price: int = 0
@export var rarity: Rarity = Rarity.COMMON
## On the bag's Quest items page: it can't be dropped.
@export var quest_item: bool = false

@export_group("Look")
## The colour it paints on the body where it's worn (chest, hands, legs or feet). Alpha 0 = not shown.
@export var wear_color: Color = Color(0, 0, 0, 0)
## Chest items: also cover the forearms.
@export var long_sleeves: bool = false

@export_group("Clothes you can see")
## The clothing model for each body (a .glb made on the body's skeleton, GDD §44). Empty: wear_color is
## painted on the body instead.
@export_file("*.glb") var wear_male: String = ""
@export_file("*.glb") var wear_female: String = ""
## Body areas under it that aren't drawn: "chest", "forearms", "hands", "legs", "feet".
@export var covers: Array[String] = []
## A helmet: the hair goes.
@export var hides_hair: bool = false
## 0 underwear, 1 clothes, 2 armour, 3 cloak. Something under an outer layer that covers it isn't drawn.
@export_range(0, 3) var layer: int = 1

@export_group("Armor")
## What a blow on it sounds like (HitSound).
@export_enum("cloth", "leather", "plate") var armor: String = "cloth"

@export_group("Weapon")
## Weapons that aren't a plain sword: damage, reach (m), push and seconds between swings. 0 = a sword's.
@export var weapon_damage: float = 0.0
@export var weapon_reach: float = 0.0
@export var weapon_push: float = 0.0
@export var weapon_cooldown: float = 0.0

@export_group("Consumable")
enum UseStyle { NONE, DRINK, EAT, SMOKE }
## How your hand uses it. NONE = can't be used (gear, quest items).
@export var use_style: UseStyle = UseStyle.NONE
## The buff using it gives (see data/buffs/).
@export var buff_id: String = ""
## What you hold while using it. Empty = a plain shape in icon_color.
@export var model: PackedScene
## How the model is turned in your hand, in degrees.
@export var model_turn: Vector3
## Seconds the drinking/eating/smoking motion takes.
@export var use_time: float = 1.5
## Its picture in the quick slots. Empty = icon_text.
@export var icon: Texture2D
## Placeholder icon (quick-slot bar) and the colour of the placeholder in your hand.
@export var icon_text: String = ""
@export var icon_color: Color = Color(0.4, 0.4, 0.45)


## Its picture: its own icon, or the drawn one (tools/make_item_pictures.js). Null: none yet.
func picture() -> Texture2D:
	return icon if icon else ItemPictures.of(id)


## The colour of its name: its class's, or the usual one if more than one class can have it.
func name_color(usual: Color) -> Color:
	return CLASS_COLORS.get(allowed_classes[0], usual) if allowed_classes.size() == 1 else usual


func rarity_name() -> String:
	return "" if quest_item else String(Rarity.keys()[rarity]).capitalize()


## Not quest items, and not clothes or weapons no shop sells: you'd never get those back.
func can_drop() -> bool:
	return not quest_item and (slot == Slot.NONE or price > 0)
