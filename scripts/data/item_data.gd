class_name ItemData
extends Resource
## One item definition. Make a new item by duplicating a .tres in data/items/ and editing it
## in the Inspector. The game finds every item file in data/items/ (and its subfolders) automatically.

enum Slot { NONE, HEAD, HANDS, CHEST, LEGS, BELT, BOOTS, WEAPON }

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

@export_group("Look")
## The colour it paints on the body where it's worn (chest, hands, legs or feet). Alpha 0 = not shown.
@export var wear_color: Color = Color(0, 0, 0, 0)
## Chest items: also cover the forearms.
@export var long_sleeves: bool = false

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
