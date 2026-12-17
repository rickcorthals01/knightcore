class_name People
extends RefCounted
## Makes the stock people: Subaru Templars, EnergyKnight, and townsfolk.
## Numbers marked are first guesses to tune in playtesting.

const TOWNSFOLK_LINES := [
	["Lovely weather.", "Mind where you're walking."],
	["Have you seen my goat?", "Not now, I'm busy."],
	["The Job Center opens tomorrow, I heard.", "Morning."],
	["The King waved at me once. Or at the dog.", "Busy today."],
	["My cousin bought a horse. Bad timing.", "Hm?"],
	["Is it me, or is the fountain louder?", "Good day to you."],
	["Never trust a man with a clean sword.", "Off I go."],
	["I only came out for milk. That was Tuesday.", "Hello again."],
]
const TOWNSFOLK_NAMES := ["Townsman", "Farmer", "Merchant", "Clerk"]
## How common each Resolve is: Cowardly, Assertive, Defensive, Aggressive.
const RESOLVE_WEIGHTS := [20, 35, 40, 5]
const AGGRO_TRIGGERS := ["drunk", "corruption", "class_knight", "class_wizard", "class_witch", "rags"]


## An enemy. 60 Health, hits for 8.
static func templar() -> NPC:
	var n := NPC.new()
	n.npc_id = "templar"
	n.display_name = "Subaru Templar"
	n.team = "templars"
	n.aggressive = true
	n.can_die = true
	n.max_health = 60.0
	n.attack_damage = 8.0
	n.body_color = Color(0.15, 0.25, 0.6)  # Subaru blue
	n.legs_color = Color(0.12, 0.12, 0.15)
	n.look = Looks.from_choice({"hair": 1, "hair_color": 0, "beard": randi() % 2, "beard_color": 0, "face": randi() % 3})
	n.one_liners.assign(["..."])
	return n


## Leads every group of four or more: three swings in a row, the last one heavy (GDD §40.7).
static func templar_captain() -> NPC:
	var n := templar()
	n.display_name = "Templar Captain"
	n.fight_style = "captain"
	n.max_health = 100.0
	n.size = 1.06
	n.body_color = Color(0.62, 0.5, 0.18)  # gold over the blue
	n.legs_color = Color(0.15, 0.25, 0.6)
	n.feet_color = Color(0.62, 0.5, 0.18)
	return n


## Tessa, a Knight trainee (the Knight Hall bar). Tsundere; smokes.
static func tessa() -> NPC:
	var n := NPC.new()
	n.npc_id = "tessa"
	n.name = "Tessa"
	n.display_name = "Tessa"
	n.story_person = true
	n.team = "allies"
	n.resolve = NPC.Resolve.DEFENSIVE
	n.body_color = Color(0.55, 0.15, 0.2)
	n.look = Looks.from_choice(GreyBoxLevel.NAMED_LOOKS["tessa"])
	n.dialogue = load("res://data/dialogue/tessa.dialogue")
	n.girl_type = load("res://data/girl_types/tsundere.tres")
	n.one_liners.assign(["Hmp."])
	return n


## Pym, a Knight trainee (the Knight Hall courtyard). Says "bro". Your sparring partner.
static func pym() -> NPC:
	var n := NPC.new()
	n.npc_id = "pym"
	n.name = "Pym"
	n.display_name = "Pym"
	n.story_person = true
	n.team = "allies"
	n.resolve = NPC.Resolve.DEFENSIVE
	n.max_health = 120.0
	n.attack_damage = 6.0
	n.body_color = Color(0.75, 0.55, 0.15)
	n.look = Looks.from_choice(GreyBoxLevel.NAMED_LOOKS["pym"])
	n.dialogue = load("res://data/dialogue/pym.dialogue")
	n.one_liners.assign(["Yo bro."])
	return n


## Your ally in group fights. 200 Health, hits for 12, never dies.
static func energy_knight() -> NPC:
	var n := NPC.new()
	n.npc_id = "energy_knight"
	n.story_person = true
	n.display_name = "EnergyKnight"
	n.team = "allies"
	n.aggressive = true
	n.max_health = 200.0
	n.attack_damage = 12.0
	n.body_color = Color(0.2, 0.75, 0.3)
	n.legs_color = Color(0.5, 0.5, 0.55)
	n.look = {"hair": "mohawk", "hair_color": Color(0.3, 1.0, 0.4), "beard": "none", "skin": Looks.FACES[1]}
	n.feet_color = Color(0.5, 0.5, 0.55)
	n.one_liners.assign(["Stay energized, rookie!"])
	return n


static func townsperson(i: int) -> NPC:
	var n := NPC.new()
	n.npc_id = "townsperson_%d" % i
	# About half are women.
	var female := i % 2 == 1
	n.display_name = "Townswoman" if female else TOWNSFOLK_NAMES[(i / 2) % TOWNSFOLK_NAMES.size()]
	n.look = Looks.from_choice(Looks.random_choice("female" if female else "male"))
	n.body_color = Color.from_hsv(fmod(0.13 * i + 0.05, 1.0), 0.45, 0.6)
	n.one_liners.assign(TOWNSFOLK_LINES[i % TOWNSFOLK_LINES.size()])
	n.resolve = random_resolve()
	if n.resolve == NPC.Resolve.AGGRESSIVE:
		n.trigger = AGGRO_TRIGGERS.pick_random()
	return n


## Cowardly 35%, Assertive 35%, Defensive 25%, Aggressive 5%.
static func random_resolve() -> NPC.Resolve:
	var roll := randi() % 100
	for i in RESOLVE_WEIGHTS.size():
		if roll < RESOLVE_WEIGHTS[i]:
			return i as NPC.Resolve
		roll -= RESOLVE_WEIGHTS[i]
	return NPC.Resolve.COWARDLY


## 4 Templars ahead of the player, EnergyKnight at their side.
static func spawn_templar_fight(player: Node3D) -> void:
	var world := player.get_parent()
	var forward := -player.global_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var side := forward.cross(Vector3.UP)
	for i in 4:
		var t := templar()
		world.add_child(t)
		t.global_position = player.global_position + forward * 9.0 + side * (i - 1.5) * 1.6
	var ek := energy_knight()
	world.add_child(ek)
	ek.global_position = player.global_position + side * 1.5 + forward * 0.5


static func spawn_townsfolk(player: Node3D, count: int) -> void:
	var forward := -player.global_basis.z
	forward.y = 0.0
	var side := forward.normalized().cross(Vector3.UP)
	for i in count:
		var n := townsperson(i)
		player.get_parent().add_child(n)
		n.global_position = player.global_position + forward.normalized() * 4.0 + side * (i - (count - 1) * 0.5) * 1.4


## One townsperson of each Resolve, for testing. The Aggressive one hates rags (you start in them).
static func spawn_one_of_each(player: Node3D) -> void:
	spawn_townsfolk(player, 4)
	var spawned: Array = player.get_tree().get_nodes_in_group("npcs").slice(-4)
	for i in spawned.size():
		var n: NPC = spawned[i]
		n.resolve = i as NPC.Resolve
		n.trigger = "rags" if n.resolve == NPC.Resolve.AGGRESSIVE else ""
		if n._resolve_label:
			n._resolve_label.text = NPC.RESOLVE_NAMES[i] + (" (rags)" if n.trigger != "" else "")


# --- Story people (Phase 11). Placeholder looks: tinted stock bodies until their Meshy models. ---

const GOBLIN_SKIN := Color(0.5, 0.85, 0.4)
const ORC_SKIN := Color(0.55, 0.7, 0.45)


## A small green thief or job target. 35 Health, hits for 5.
static func goblin() -> NPC:
	var n := NPC.new()
	n.npc_id = "goblin"
	n.display_name = "Goblin"
	n.team = "templars"  # "templars" = the enemy side
	n.aggressive = true
	n.can_die = true
	n.max_health = 35.0
	n.attack_damage = 5.0
	n.size = 0.72
	n.run_speed = 5.5
	n.body_color = Color(0.45, 0.35, 0.2)
	n.legs_color = Color(0.3, 0.25, 0.15)
	n.look = {"body": "male", "hair": "none", "hair_color": Color.BLACK, "beard": "none", "skin": GOBLIN_SKIN}
	n.one_liners.assign(["Shiny!"])
	return n


## A big grey-green thug. 90 Health, hits for 10.
static func orc() -> NPC:
	var n := NPC.new()
	n.npc_id = "orc"
	n.display_name = "Orc"
	n.team = "templars"
	n.aggressive = true
	n.can_die = true
	n.max_health = 90.0
	n.attack_damage = 10.0
	n.size = 1.18
	n.run_speed = 4.2
	n.body_color = Color(0.35, 0.3, 0.28)
	n.legs_color = Color(0.2, 0.18, 0.16)
	n.look = {"body": "male", "hair": "none", "hair_color": Color(0.08, 0.06, 0.05), "beard": "none", "skin": ORC_SKIN}
	n.one_liners.assign(["Grr."])
	return n


## A named story person. dialogue_path is a .dialogue file; female picks the female body.
static func named(id: String, display_name: String, choice: Dictionary, top: Color, legs: Color, dialogue_path: String = "") -> NPC:
	var n := NPC.new()
	n.story_person = true
	n.npc_id = id
	n.name = display_name.replace(" ", "")
	n.display_name = display_name
	n.look = Looks.from_choice(choice)
	n.body_color = top
	n.legs_color = legs
	if dialogue_path != "":
		n.dialogue = load(dialogue_path)
	n.one_liners.assign(["..."])
	return n


static func bar_wench() -> NPC:
	return named("wench", "Greta", {"body": 1, "hair": 2, "hair_color": 3, "face": 1}, Color(0.9, 0.85, 0.75), Color(0.45, 0.15, 0.15), "res://data/dialogue/wench.dialogue")


static func witch() -> NPC:
	var n := named("witch", "Witch", {"body": 1, "hair": 6, "hair_color": 0, "face": 0}, Color(0.25, 0.1, 0.35), Color(0.12, 0.08, 0.15), "res://data/dialogue/witch.dialogue")
	n.feet_color = Color(0.1, 0.08, 0.1)
	return n


## Mother Morwen, the cottage witch who recruits you (Phase 27): old, soft-spoken, far too polite.
static func morwen() -> NPC:
	var n := named("morwen", "Mother Morwen", {"body": 1, "hair": 2, "hair_color": 4, "face": 0}, Color(0.15, 0.1, 0.18), Color(0.1, 0.07, 0.12), "res://data/dialogue/morwen.dialogue")
	n.feet_color = Color(0.1, 0.08, 0.1)
	_wizard_hat(n, Color(0.1, 0.08, 0.12))
	n.max_health = 220.0
	n.attack_damage = 14.0
	n.one_liners.assign(["Mind the skulls, dear. They're decorative."])
	return n


## A Hospital guard (Phase 27): comes running if the ward nurse sees you with the bundle.
static func hospital_guard() -> NPC:
	var n := named("hospital_guard", "Hospital Guard", {"hair": 1, "hair_color": randi() % 3, "beard": randi() % 2, "beard_color": 0, "face": randi() % 3}, Color(0.3, 0.4, 0.6), Color(0.2, 0.22, 0.3))
	n.max_health = 70.0
	n.attack_damage = 9.0
	n.can_die = false
	return n


static func breeder() -> NPC:
	return named("breeder", "Horse Breeder", {"body": 0, "hair": 0, "beard": 1, "beard_color": 4, "face": 1}, Color(0.55, 0.45, 0.3), Color(0.3, 0.35, 0.5), "res://data/dialogue/breeder.dialogue")


static func clerk() -> NPC:
	return named("clerk", "Clerk", {"body": 1, "hair": 4, "hair_color": 4, "face": 0}, Color(0.6, 0.65, 0.75), Color(0.25, 0.25, 0.3), "res://data/dialogue/clerk.dialogue")


## Archibald, the old wizard (beats 10-11): long white hair and beard, a purple robe and a pointy hat.
static func wizard() -> NPC:
	var n := named("wizard", "Archibald", {"body": 0, "hair": 2, "hair_color": 5, "beard": 1, "beard_color": 5, "face": 0}, Color(0.32, 0.2, 0.55), Color(0.26, 0.16, 0.45), "res://data/dialogue/wizard.dialogue")
	n.feet_color = Color(0.2, 0.12, 0.3)
	_wizard_hat(n, Color(0.26, 0.16, 0.45))
	return n


## The other wizards in the Sanctum (beat 12). PLACEHOLDER lines: rewrite freely.
static func skeenus() -> NPC:
	var n := named("skeenus", "Skeenus", {"body": 0, "hair": 1, "hair_color": 0, "beard": 2, "beard_color": 0, "face": 1}, Color(0.42, 0.42, 0.44), Color(0.3, 0.3, 0.32), "res://data/dialogue/skeenus.dialogue")
	_wizard_hat(n, Color(0.38, 0.38, 0.4))
	n.one_liners.assign(["Psst. Want a scroll? Fell off a cart.", "Grey's not a colour. It's a lifestyle.", "Don't tell Archibald I'm here. I'm always here."])
	return n


static func roberto() -> NPC:
	var n := named("roberto", "Roberto", {"body": 0, "hair": 0, "hair_color": 2, "face": 0}, Color(0.2, 0.35, 0.7), Color(0.18, 0.25, 0.5), "res://data/dialogue/roberto.dialogue")
	_wizard_hat(n, Color(0.2, 0.3, 0.65))
	n.one_liners.assign(["Did you know Mana has a half-life? I did a paper on it.", "First night? Don't drink the brew too fast. Or do. For science.", "I'm a level two wizard. Basically level three."])
	return n


static func old_wizard() -> NPC:
	var n := named("old_wizard", "Old Wizard", {"body": 0, "hair": 2, "hair_color": 5, "beard": 1, "beard_color": 5, "face": 1}, Color(0.45, 0.32, 0.2), Color(0.35, 0.25, 0.15))
	_wizard_hat(n, Color(0.4, 0.28, 0.18))
	n.size = 0.95
	n.one_liners.assign(["Back in my day orbs were round. Still are. Nothing changes.", "Hm? Who are you? Never mind, don't care.", "Hand me that cushion. No. The other cushion."])
	return n


## A pointy hat with a brim.
static func _wizard_hat(n: NPC, color: Color) -> void:
	var felt := StandardMaterial3D.new()
	felt.albedo_color = color
	var hat := MeshInstance3D.new()
	hat.name = "Hat"
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.24
	cone.height = 0.6
	hat.mesh = cone
	hat.material_override = felt
	hat.position = Vector3(0, 2.02, 0)
	n.add_child(hat)
	var brim := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.34
	disc.bottom_radius = 0.34
	disc.height = 0.03
	brim.mesh = disc
	brim.material_override = felt
	brim.position = Vector3(0, 1.74, 0)
	n.add_child(brim)


## Owner of the Gentleman's Club, for now (the Loverboy quest, GDD §26).
static func loverboy() -> NPC:
	var n := named("loverboy", "Loverboy", {"body": 0, "hair": 2, "hair_color": 0, "beard": 2, "beard_color": 0, "face": 1}, Color(0.85, 0.8, 0.9), Color(0.1, 0.08, 0.12), "res://data/dialogue/loverboy.dialogue")
	n.max_health = 130.0
	n.attack_damage = 11.0
	var shades := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.17, 0.045, 0.03)
	shades.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.02, 0.02, 0.03)
	shades.material_override = mat
	shades.name = "Shades"
	shades.position = Vector3(0, 1.64, -0.12)
	n.add_child(shades)
	return n


## A woman you brought Loverboy: she keeps the looks she came with ([{look, color}]).
static func club_recruit(i: int, shown: String, women: Array) -> NPC:
	var n := named("recruit_%d" % i, shown, {"body": 1, "hair": 3 + i, "hair_color": 1 + i, "face": i}, Color(0.9, 0.6, 0.3), Color(0.2, 0.18, 0.25), "res://data/dialogue/loverboy.dialogue")
	wear_recruit_look(n, i, women)
	n.idle_clip = "dance_%d" % (1 + i % 3)
	return n


static func wear_recruit_look(n: NPC, i: int, women: Array) -> void:
	if i < women.size():
		n.look = str_to_var(women[i].look)
		n.body_color = Color.html(women[i].color)


## Granny Smalltowne, on her bench in the park, knitting (GDD §32).
static func granny() -> NPC:
	var n := named("granny", "Granny", {"body": 1, "hair": 2, "hair_color": 5, "face": 0}, Color(0.62, 0.45, 0.6), Color(0.4, 0.36, 0.42), GRANNY_LINES)
	n.idle_clip = "sit"
	return n


const GRANNY_LINES := "res://data/dialogue/granny.dialogue"


## Her grandchildren, of Strange Potions. Waldo is the one with the burnt eyebrows.
static func waldo() -> NPC:
	var n := named("waldo", "Waldo", {"body": 0, "hair": 1, "hair_color": 3, "beard": 2, "beard_color": 3, "face": 1}, Color(0.35, 0.5, 0.28), Color(0.25, 0.22, 0.2), GRANNY_LINES)
	return n


static func nancy() -> NPC:
	var n := named("nancy", "Nancy", {"body": 1, "hair": 4, "hair_color": 3, "face": 1}, Color(0.5, 0.28, 0.6), Color(0.2, 0.18, 0.25), GRANNY_LINES)
	return n


## Goggles pushed up on the forehead. Once they're in the level: they go on the head bone.
static func goggles(n: NPC, glass: Color) -> void:
	var sk := n.model.skeleton
	var on := BoneAttachment3D.new()
	on.name = "Goggles"
	on.bone_name = "mixamorig_Head"
	sk.add_child(on)
	var rest := sk.get_bone_global_rest(sk.find_bone("mixamorig_Head"))
	var head := n.model._head_box
	var front := Vector3(head.get_center().x, head.position.y + head.size.y * 0.76, head.end.z)
	for p: Array in [[Vector3(head.size.x * 0.95, 0.03, 0.03), Vector3(0, 0, -0.02), Color(0.2, 0.14, 0.1)], [Vector3(0.065, 0.05, 0.04), Vector3(-0.042, 0, 0), glass], [Vector3(0.065, 0.05, 0.04), Vector3(0.042, 0, 0), glass]]:
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = p[0]
		m.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_color = p[2]
		m.material_override = mat
		m.transform = rest.affine_inverse() * Transform3D(Basis(), front + p[1])
		on.add_child(m)


## The seven thugs in the squat. The first one does the talking.
static func squat_thug(i: int) -> NPC:
	var n := named("squat_thug", "Thug", {"hair": [0, 1, 2][i % 3], "hair_color": i % 4, "beard": (i + 1) % 3, "beard_color": i % 4, "face": i % 3}, Color.from_hsv(fmod(i * 0.17, 1.0), 0.3, 0.32), Color(0.16, 0.15, 0.15), GRANNY_LINES if i == 0 else "")
	n.dialogue_cue = "thugs_start"
	n.max_health = 45.0
	n.attack_damage = 5.0
	n.one_liners.assign([["We pay rent in fear."], ["I'm not a thug. I'm between jobs.", "Nice boots. Are they taken?"], ["Don't sit on the box. That's the boss's chair."]][i % 3])
	return n


## Boris the tax man: as the boar he'd rather be, or as himself (plain shorts and a vest).
static func boris(as_boar: bool) -> NPC:
	var n := named("boris", "Boar" if as_boar else "Boris", {"body": 0, "hair": 0, "hair_color": 1, "beard": 2, "beard_color": 1, "face": 0}, Color(0.85, 0.82, 0.76), Color(0.72, 0.7, 0.66), GRANNY_LINES)
	n.feet_color = Color(0, 0, 0, 0)
	if as_boar:
		n.creature = "boar"
		n.talks_in_form = true
	return n


## Mildred, who ordered a bottle of death. She throws magic.
static func mildred() -> NPC:
	var n := named("mildred", "Mildred", {"body": 1, "hair": 4, "hair_color": 4, "face": 0}, Color(0.16, 0.26, 0.2), Color(0.1, 0.1, 0.12), GRANNY_LINES)
	_wizard_hat(n, Color(0.1, 0.16, 0.12))
	for part: Node3D in n.get_children():
		part.position.y -= 0.09  # down on her head
	n.max_health = 170.0
	n.attack_damage = 11.0
	n.attack_range = 8.0
	n.bolt_color = Color(0.5, 1.0, 0.35)
	return n


static func nedward() -> NPC:
	var n := named("nedward", "Nedward", {"body": 0, "hair": 2, "hair_color": 4, "beard": 1, "beard_color": 4, "face": 1}, Color(0.4, 0.42, 0.2), Color(0.3, 0.27, 0.18), "res://data/dialogue/nedward.dialogue")
	_wizard_hat(n, Color(0.35, 0.38, 0.16))
	return n


static func thunder_monk(id: String, shown: String) -> NPC:
	var n := named(id, shown, {"body": 0, "hair": 0, "beard": 1 if id == "abbot" else 0, "beard_color": 5, "face": randi() % 3}, Color(0.85, 0.6, 0.15), Color(0.6, 0.3, 0.1), "res://data/dialogue/abbot.dialogue")
	n.one_liners.assign(["WHAT?", "PARDON?"])
	return n


static func nurse() -> NPC:
	return named("nurse", "Nurse", {"body": 1, "hair": 3, "hair_color": 1, "face": 0}, Color(0.92, 0.94, 0.96), Color(0.55, 0.7, 0.85), "res://data/dialogue/nurse.dialogue")


static func globby() -> NPC:
	var n := named("globby", "Globby", {"body": 0, "hair": 0, "beard": 2, "beard_color": 0, "face": 0}, Color(0.4, 0.35, 0.25), Color(0.25, 0.2, 0.15), "res://data/dialogue/globby.dialogue")
	n.look["skin"] = GOBLIN_SKIN
	n.size = 0.8
	return n


## Bossman Steve (Knight Hall courtyard): guns and ammo. Not the boss, the bossman (Phase 24).
static func steve() -> NPC:
	var n := named("steve", "Bossman Steve", {"hair": 0, "hair_color": 0, "beard": 1, "beard_color": 0, "face": 1}, Color(0.12, 0.12, 0.14), Color(0.2, 0.2, 0.22), "res://data/dialogue/steve.dialogue")
	n.team = "allies"
	n.resolve = NPC.Resolve.DEFENSIVE
	n.one_liners.assign(["The bossman."])
	return n


## Lance, prince charming (the sparring field): car jousting and courting (Phase 24).
static func lance() -> NPC:
	var n := named("lance", "Lance", {"hair": 2, "hair_color": 3, "beard": 0, "beard_color": 0, "face": 0}, Color(0.9, 0.9, 0.95), Color(0.3, 0.35, 0.7), "res://data/dialogue/lance.dialogue")
	n.team = "allies"
	n.resolve = NPC.Resolve.DEFENSIVE
	n.one_liners.assign(["Splendid."])
	return n


## Rollo, the car guy (out front of the Knight Hall): the drive (Phase 24).
static func rollo() -> NPC:
	var n := named("rollo", "Rollo", {"hair": 1, "hair_color": 0, "beard": 2, "beard_color": 0, "face": 1}, Color(0.25, 0.35, 0.5), Color(0.2, 0.2, 0.25), "res://data/dialogue/rollo.dialogue")
	n.team = "allies"
	n.resolve = NPC.Resolve.DEFENSIVE
	n.one_liners.assign(["Vroom."])
	return n


## Bob, the Knight Hall's grumpy boss (a desk at the back of the Hall). Phase 25.
static func bob() -> NPC:
	var n := named("bob", "Bob", {"hair": 0, "hair_color": 1, "beard": 1, "beard_color": 1, "face": 2}, Color(0.45, 0.4, 0.35), Color(0.25, 0.22, 0.2), "res://data/dialogue/bob.dialogue")
	n.team = "allies"
	n.resolve = NPC.Resolve.DEFENSIVE
	n.one_liners.assign(["Paperwork."])
	return n


## The King: old, pompous, forgetful (where the King's Keep will be). Phase 25.
static func king() -> NPC:
	var n := named("king", "The King", {"hair": 2, "hair_color": 5, "beard": 1, "beard_color": 5, "face": 0}, Color(0.6, 0.1, 0.15), Color(0.85, 0.7, 0.2), "res://data/dialogue/king.dialogue")
	n.team = "allies"
	n.resolve = NPC.Resolve.DEFENSIVE
	n.size = 1.1
	n.one_liners.assign(["Who are you again?"])
	return n


## One of the King's guards (they just stand there, looking stern).
static func kings_guard() -> NPC:
	var n := named("kings_guard", "King's Guard", {"hair": 1, "hair_color": 0, "beard": 0, "beard_color": 0, "face": randi() % 3}, Color(0.75, 0.75, 0.8), Color(0.3, 0.3, 0.35))
	n.team = "allies"
	n.resolve = NPC.Resolve.DEFENSIVE
	n.one_liners.assign(["Move along.", "The King is very busy. Napping."])
	return n


## The Coven (Phase 28): Esmerelda (the witch from the horses), Mother Agatha, Grandmother Hester,
## Wren and Sable.
static func coven_witch(id: String) -> NPC:
	var looks := {
		"esmerelda": ["Esmerelda", 6, 0, Color(0.25, 0.1, 0.35), ["Shoo. Kidding. Sort of."]],
		"agatha": ["Mother Agatha", 4, 4, Color(0.2, 0.12, 0.12), ["Morwen does the talking. I do the cooking. Don't ask.", "Wipe your feet."]],
		"hester": ["Grandmother Hester", 2, 4, Color(0.16, 0.16, 0.18), ["I'm four hundred. I feel three hundred.", "In my day we sacrificed uphill. Both ways."]],
		"wren": ["Wren", 4, 1, Color(0.12, 0.18, 0.16), ["New robe? Oh. No. That's just you.", "I hate everyone. Nothing personal."]],
		"sable": ["Sable", 6, 1, Color(0.22, 0.08, 0.14), ["I set a man on fire once. Twice, if you count his brother.", "Do you dance? You will."]],
	}
	var l: Array = looks[id]
	var n := named(id, l[0], {"body": 1, "hair": l[1], "hair_color": l[2], "face": 0}, l[3], Color(0.1, 0.07, 0.12),
		"res://data/dialogue/%s.dialogue" % id if id in ["esmerelda", "sable"] else "")
	n.feet_color = Color(0.1, 0.08, 0.1)
	_wizard_hat(n, Color(0.1, 0.08, 0.12))
	n.one_liners.assign(l[4])
	return n


## A giant spider, or the Broodmother (Phase 29).
## A forest animal: wolves and tuskers come for you, boars only fight back, deer run (see HubZone).
static func animal(kind: String) -> NPC:
	var n := spider(kind)
	if kind in ["boar", "deer"]:
		n.team = "animals"
		n.aggressive = false
	n.sight = 18.0
	return n


static func spider(kind: String = "spider") -> NPC:
	var n := NPC.new()
	n.creature = kind
	n.npc_id = kind
	n.name = kind.capitalize()
	n.display_name = Forms.STATS[kind].name
	n.team = "hostile"
	n.can_die = true
	n.aggressive = true
	return n
