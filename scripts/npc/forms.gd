class_name Forms
extends RefCounted
## Bodies that aren't people (Phase 29): giant spiders, the Broodmother, and the true forms that
## Corruption brings out. Plain shapes until we design the models. NPC.set_form() wears one.

## kind -> name, health, damage, speed, reach (metres; far = it shoots) and bolt colour.
const STATS := {
	"spider": {"name": "Giant Spider", "health": 60.0, "damage": 9.0, "speed": 5.5, "reach": 1.9},
	"broodmother": {"name": "Broodmother", "health": 420.0, "damage": 20.0, "speed": 4.5, "reach": 3.2},
	"wolf": {"name": "Wolf", "health": 45.0, "damage": 8.0, "speed": 6.2, "reach": 1.8},
	"boar": {"name": "Boar", "health": 70.0, "damage": 12.0, "speed": 5.2, "reach": 1.8},
	"tusker": {"name": "Tusker", "health": 170.0, "damage": 20.0, "speed": 5.4, "reach": 2.5},
	"white_boar": {"name": "White Boar", "health": 200.0, "damage": 0.0, "speed": 10.0, "reach": 1.8},
	"giant_boar": {"name": "Giant Boar", "health": 800.0, "damage": 34.0, "speed": 7.0, "reach": 4.0},
	"deer": {"name": "Deer", "health": 40.0, "damage": 0.0, "speed": 10.5, "reach": 1.0},
	"puddle": {"name": "Small Water Elemental", "health": 45.0, "damage": 7.0, "speed": 3.6, "reach": 7.0, "bolt": Color(0.45, 0.85, 1.0), "push": 9.0, "water": 0.72},
	"elemental": {"name": "Water Elemental", "health": 95.0, "damage": 13.0, "speed": 3.6, "reach": 9.0, "bolt": Color(0.45, 0.85, 1.0), "push": 13.0, "water": 1.1},
	"big_elemental": {"name": "Big Water Elemental", "health": 240.0, "damage": 24.0, "speed": 3.2, "reach": 11.0, "bolt": Color(0.45, 0.85, 1.0), "push": 19.0, "water": 1.85},
	"snake": {"name": "Swamp Snake", "health": 35.0, "damage": 9.0, "speed": 5.0, "reach": 1.9},
	"leech": {"name": "Giant Leech", "health": 28.0, "damage": 5.0, "speed": 3.6, "reach": 1.5},
	"crocodile": {"name": "Crocodile", "health": 190.0, "damage": 24.0, "speed": 6.4, "reach": 2.9},
	"slug": {"name": "Slug", "health": 90.0, "damage": 12.0, "speed": 2.5, "reach": 9.0, "bolt": Color(0.5, 0.9, 0.15)},
	"demon": {"name": "Demon", "health": 220.0, "damage": 26.0, "speed": 6.0, "reach": 2.2},
	"leadhead": {"name": "Leadhead", "health": 180.0, "damage": 18.0, "speed": 4.0, "reach": 2.0},
	"succubus": {"name": "Succubus", "health": 110.0, "damage": 5.0, "speed": 5.5, "reach": 10.0, "bolt": Color(0.95, 0.3, 0.7)},
}
const STONE_TIME := 5.0


## The true form Corruption brings out: women become succubi, the rest go by Resolve.
static func true_form(n: NPC) -> String:
	if String(n.look.get("body", "male")) == "female":
		return "succubus"
	match n.resolve:
		NPC.Resolve.COWARDLY: return "slug"
		NPC.Resolve.AGGRESSIVE: return "leadhead"
	return "demon"


static func make(kind: String) -> Node3D:
	var f := Node3D.new()
	f.name = "Form"
	match kind:
		"spider", "broodmother":
			var c := Color(0.13, 0.1, 0.12) if kind == "spider" else Color(0.22, 0.06, 0.1)
			_ball(f, Vector3(0, 0.6, 0.35), 0.45, c)
			_ball(f, Vector3(0, 0.55, -0.3), 0.28, c.lightened(0.08))
			for x: float in [-0.1, 0.1]:
				_ball(f, Vector3(x, 0.65, -0.55), 0.05, Color(0.9, 0.1, 0.1))
				_box(f, Vector3(x, 0.35, -0.55), Vector3(0.05, 0.22, 0.05), Color(0.85, 0.82, 0.7))
			for side: float in [-1.0, 1.0]:
				for i in 4:
					_box(f, Vector3(side * 0.6, 0.6, -0.35 + i * 0.25), Vector3(0.8, 0.06, 0.06), c, side * 0.5)
					_box(f, Vector3(side * 1.05, 0.38, -0.35 + i * 0.25), Vector3(0.06, 0.8, 0.06), c, side * 0.25)
			if kind == "broodmother":
				f.scale = Vector3.ONE * 2.4
		"wolf":
			var c := Color(0.36, 0.36, 0.4)
			_box(f, Vector3(0, 0.68, 0.1), Vector3(0.36, 0.42, 1.1), c)
			_box(f, Vector3(0, 0.88, -0.62), Vector3(0.3, 0.3, 0.36), c.lightened(0.08))
			_box(f, Vector3(0, 0.82, -0.9), Vector3(0.16, 0.14, 0.26), c.darkened(0.25))
			for side: float in [-1.0, 1.0]:
				_box(f, Vector3(side * 0.1, 1.08, -0.55), Vector3(0.07, 0.16, 0.05), c.darkened(0.2))
				for z: float in [-0.32, 0.52]:
					_box(f, Vector3(side * 0.12, 0.24, z), Vector3(0.1, 0.5, 0.11), c.darkened(0.15))
				_ball(f, Vector3(side * 0.09, 0.95, -0.81), 0.03, Color(0.95, 0.8, 0.2))
			_box(f, Vector3(0, 0.8, 0.78), Vector3(0.1, 0.1, 0.35), c)
		"snake", "leech", "crocodile":
			_swamp_animal(f, kind)
		"boar", "tusker", "deer", "white_boar", "giant_boar":
			_lodge_animal(f, kind)
		"puddle", "elemental", "big_elemental":
			_elemental(f, STATS[kind].water)
		"slug":
			var c := Color(0.45, 0.6, 0.2)
			for i in 4:
				_ball(f, Vector3(0, 0.35, -0.6 + i * 0.4), 0.4 - i * 0.05, c)
			for x: float in [-0.15, 0.15]:
				_box(f, Vector3(x, 0.85, -0.75), Vector3(0.05, 0.4, 0.05), c)
		"demon":
			var c := Color(0.55, 0.08, 0.06)
			_box(f, Vector3(0, 1.3, 0), Vector3(0.9, 1.0, 0.5), c)
			_ball(f, Vector3(0, 2.05, 0), 0.28, c)
			for side: float in [-1.0, 1.0]:
				_box(f, Vector3(side * 0.25, 0.4, 0), Vector3(0.28, 0.85, 0.3), c)
				_box(f, Vector3(side * 0.62, 1.2, 0), Vector3(0.24, 1.1, 0.26), c)
				_box(f, Vector3(side * 0.2, 2.4, 0), Vector3(0.08, 0.4, 0.08), Color(0.15, 0.1, 0.1), side * -0.4)
		"leadhead":
			_box(f, Vector3(0, 1.0, 0), Vector3(0.6, 0.8, 0.35), Color(0.4, 0.35, 0.3))
			_ball(f, Vector3(0, 1.9, 0), 0.6, Color(0.5, 0.5, 0.52))
			for side: float in [-1.0, 1.0]:
				_box(f, Vector3(side * 0.17, 0.3, 0), Vector3(0.2, 0.6, 0.22), Color(0.25, 0.22, 0.2))
				_box(f, Vector3(side * 0.42, 1.0, 0), Vector3(0.16, 0.75, 0.18), Color(0.4, 0.35, 0.3))
		"succubus":
			var c := Color(0.45, 0.1, 0.3)
			_box(f, Vector3(0, 1.0, 0), Vector3(0.45, 1.3, 0.3), c)
			_ball(f, Vector3(0, 1.85, 0), 0.22, c.lightened(0.25))
			for side: float in [-1.0, 1.0]:
				_box(f, Vector3(side * 0.7, 1.5, 0.2), Vector3(1.0, 0.7, 0.05), c.darkened(0.4), side * 0.4)
				_box(f, Vector3(side * 0.13, 2.1, 0), Vector3(0.05, 0.25, 0.05), Color(0.1, 0.05, 0.08), side * -0.4)
	return f


## The Mud Swamps' own (GDD §33.2).
static func _swamp_animal(f: Node3D, kind: String) -> void:
	var k := OrcKit.new(f, kind.capitalize())
	var mats := {}
	match kind:
		"snake":
			mats = {"body": WorldLook.material("moss", 0.6, Color(1.5, 1.35, 0.5)), "belly": WorldLook.material("plaster", 0.6, Color(0.8, 0.72, 0.4))}
			var p: Array = []
			var r: Array = []
			for i in 14:  # wound up, with its head raised
				p.append(Vector3(sin(i * 1.05) * 0.3, 0.1, 1.25 - i * 0.14))
				r.append(0.02 + 0.095 * minf(i / 5.0, 1.0))
			p.append_array([Vector3(0.05, 0.32, -0.72), Vector3(0, 0.62, -0.66), Vector3(0, 0.82, -0.82)])
			r.append_array([0.1, 0.09, 0.085])
			k.bent(p, r, "body", 8)
			k.ball(Vector3(0, 0.84, -0.95), Vector3(0.12, 0.085, 0.19), "body", 8, 5)
			k.box(Vector3(0, 0.78, -0.95), Vector3(0.15, 0.03, 0.28), "belly")
			k.box(Vector3(0, 0.81, -1.2), Vector3(0.02, 0.01, 0.16), "red")
			for s: float in [-1.0, 1.0]:
				k.ball(Vector3(s * 0.08, 0.89, -1.03), Vector3.ONE * 0.025, "yellow", 5, 4)
		"leech":
			mats = {"body": WorldLook.material("mud", 0.7, Color(0.5, 0.25, 0.28))}
			k.bent([Vector3(0, 0.1, 0.75), Vector3(0, 0.2, 0.4), Vector3(0, 0.24, 0.0), Vector3(0, 0.34, -0.35), Vector3(0, 0.5, -0.55)], [0.05, 0.2, 0.26, 0.2, 0.17], "body", 9)
			k.log_(Vector3(0, 0.5, -0.55), Vector3(0, 0.57, -0.68), 0.19, "pink", 0.2, 9)
			k.ball(Vector3(0, 0.58, -0.69), Vector3(0.14, 0.14, 0.05), "black", 8, 5, Vector3(0.5, 0, 0))
			for i in 6:
				var d := Vector2.from_angle(TAU * i / 6.0) * 0.13
				k.log_(Vector3(d.x, 0.58 + d.y, -0.71), Vector3(d.x * 0.5, 0.58 + d.y * 0.5, -0.78), 0.025, "bone", 0.0, 4)
		"crocodile":
			mats = {"body": WorldLook.material("moss", 1.1, Color(0.95, 1.0, 0.6)), "belly": WorldLook.material("plaster", 1.0, Color(0.6, 0.58, 0.38))}
			k.ball(Vector3(0, 0.42, 0.1), Vector3(0.52, 0.34, 1.2), "body", 11, 7)
			k.bent([Vector3(0, 0.42, 1.0), Vector3(0.12, 0.36, 1.8), Vector3(-0.1, 0.3, 2.6), Vector3(0.25, 0.25, 3.3)], [0.33, 0.23, 0.13, 0.02], "body", 8)
			k.ball(Vector3(0, 0.5, -1.15), Vector3(0.34, 0.24, 0.42), "body", 9, 6)
			k.box(Vector3(0, 0.54, -1.85), Vector3(0.4, 0.14, 1.15), "body", Vector3(0.1, 0, 0))
			k.box(Vector3(0, 0.32, -1.75), Vector3(0.36, 0.1, 1.05), "belly", Vector3(-0.14, 0, 0))
			for s: float in [-1.0, 1.0]:
				k.ball(Vector3(s * 0.2, 0.74, -1.2), Vector3.ONE * 0.1, "body", 7, 5)
				k.ball(Vector3(s * 0.24, 0.76, -1.27), Vector3.ONE * 0.06, "yellow", 6, 4)
				k.ball(Vector3(s * 0.12, 0.66, -2.38), Vector3(0.07, 0.06, 0.08), "body", 6, 4)
				for i in 6:
					k.log_(Vector3(s * 0.18, 0.5, -1.45 - i * 0.16), Vector3(s * 0.19, 0.39, -1.45 - i * 0.16), 0.035, "bone", 0.0, 4)
				for z: float in [-0.65, 0.75]:
					k.bent([Vector3(s * 0.4, 0.36, z), Vector3(s * 0.75, 0.3, z - 0.05), Vector3(s * 0.8, 0.02, z - 0.16)], [0.15, 0.11, 0.1], "body", 6)
				for i in 11:  # the ridges on its back
					k.log_(Vector3(s * 0.15 * (1.0 - i * 0.07), 0.68 - maxf(i - 5, 0) * 0.055, -0.6 + i * 0.3), Vector3(s * 0.17 * (1.0 - i * 0.07), 0.87 - maxf(i - 5, 0) * 0.06, -0.52 + i * 0.3), 0.08, "body", 0.0, 4)
	k.done(mats)


## The Hunters Lodge's own (GDD §36.1): a big old boar with long tusks, and a deer. The Boar Hunt's white
## boar (§36.3) has the same build; after its drink it's a giant with glowing bristles.
static func _lodge_animal(f: Node3D, kind: String) -> void:
	var k := OrcKit.new(f, kind.capitalize())
	if kind != "deer":
		k.ball(Vector3(0, 1.05, 0.35), Vector3(0.56, 0.66, 1.0), "fur", 11, 7)
		k.ball(Vector3(0, 1.3, -0.3), Vector3(0.55, 0.66, 0.66), "fur", 11, 7)
		k.ball(Vector3(0, 1.05, -0.95), Vector3(0.36, 0.38, 0.46), "fur", 9, 6)
		k.log_(Vector3(0, 0.95, -1.2), Vector3(0, 0.82, -1.68), 0.23, "fur", 0.15, 8)
		k.log_(Vector3(0, 0.82, -1.66), Vector3(0, 0.815, -1.71), 0.16, "pink", 0.15, 8)
		for i in 9:  # bristles along its back
			k.log_(Vector3(0, 1.6 + 0.28 * sin(minf(i / 4.0, 1.0) * PI * 0.5) - maxf(i - 4, 0) * 0.07, -0.95 + i * 0.22), Vector3(0, 1.95 + 0.25 * sin(minf(i / 4.0, 1.0) * PI * 0.5) - maxf(i - 4, 0) * 0.09, -0.78 + i * 0.24), 0.1, "dark", 0.0, 4)
		for s: float in [-1.0, 1.0]:
			if kind == "boar":  # a young one: short tusks
				k.bent([Vector3(s * 0.15, 0.78, -1.5), Vector3(s * 0.27, 0.8, -1.62), Vector3(s * 0.3, 1.02, -1.68)], [0.06, 0.05, 0.0], "bone", 6)
			else:
				k.bent([Vector3(s * 0.17, 0.76, -1.48), Vector3(s * 0.42, 0.78, -1.72), Vector3(s * 0.5, 1.05, -1.95), Vector3(s * 0.42, 1.36, -2.0)], [0.085, 0.075, 0.05, 0.0], "bone", 7)
			k.log_(Vector3(s * 0.24, 1.32, -0.85), Vector3(s * 0.42, 1.62, -0.78), 0.12, "fur", 0.0, 5)
			k.ball(Vector3(s * 0.25, 1.16, -1.27), Vector3.ONE * 0.05, "red", 6, 4)
			for z: float in [-0.4, 0.9]:
				k.log_(Vector3(s * 0.34, 0.85, z), Vector3(s * 0.36, 0.0, z - 0.05), 0.17, "fur", 0.1)
				k.log_(Vector3(s * 0.36, 0.14, z - 0.05), Vector3(s * 0.36, 0.0, z - 0.07), 0.11, "black", 0.12)
		k.bent([Vector3(0, 1.2, 1.3), Vector3(0.1, 1.05, 1.5), Vector3(-0.05, 0.85, 1.52)], [0.06, 0.04, 0.03], "dark", 5)
		if kind == "tusker":
			k.done({"fur": WorldLook.material("mud", 1.0, Color(0.6, 0.46, 0.38))})
			return
		if kind == "boar":
			f.scale = Vector3.ONE * 0.6
			k.done({"fur": WorldLook.material("mud", 0.9, Color(0.62, 0.5, 0.42)), "red": OrcKit.look("black")})
			return
		var giant := kind == "giant_boar"
		f.scale = Vector3.ONE * (1.95 if giant else 0.8)
		var white := {"fur": WorldLook.material("plaster", 1.0, Color(0.88, 0.87, 0.84)), "red": OrcKit.glow(ManaWell.CYAN, 2.0)}
		if giant:
			white["dark"] = OrcKit.glow(ManaWell.CYAN, 1.1)
		k.done(white)
		return
	k.ball(Vector3(0, 1.02, 0.15), Vector3(0.25, 0.29, 0.6), "fur", 10, 6)
	k.ball(Vector3(0, 0.94, 0.15), Vector3(0.22, 0.25, 0.52), "pale", 9, 6)
	k.log_(Vector3(0, 1.1, -0.3), Vector3(0, 1.58, -0.62), 0.17, "fur", 0.1, 8)
	k.ball(Vector3(0, 1.66, -0.7), Vector3(0.11, 0.12, 0.17), "fur", 9, 6)
	k.log_(Vector3(0, 1.64, -0.8), Vector3(0, 1.59, -0.99), 0.075, "fur", 0.05, 7)
	k.ball(Vector3(0, 1.6, -1.0), Vector3(0.04, 0.035, 0.03), "black", 6, 4)
	k.ball(Vector3(0, 1.15, 0.76), Vector3(0.07, 0.11, 0.06), "bone", 7, 5)
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.26, 0.55]:
			k.bent([Vector3(s * 0.13, 0.95, z), Vector3(s * 0.14, 0.5, z + 0.05), Vector3(s * 0.14, 0.0, z - 0.02)], [0.085, 0.045, 0.032], "fur", 6)
			k.log_(Vector3(s * 0.14, 0.07, z - 0.02), Vector3(s * 0.14, 0.0, z - 0.03), 0.04, "black", 0.045, 6)
		k.ball(Vector3(s * 0.18, 1.76, -0.62), Vector3(0.1, 0.045, 0.04), "fur", 6, 4)
		k.ball(Vector3(s * 0.095, 1.69, -0.77), Vector3.ONE * 0.022, "black", 5, 4)
		k.bent([Vector3(s * 0.05, 1.76, -0.66), Vector3(s * 0.22, 2.0, -0.58), Vector3(s * 0.26, 2.3, -0.68)], [0.028, 0.022, 0.0], "bone", 5)
		k.log_(Vector3(s * 0.17, 1.93, -0.6), Vector3(s * 0.36, 2.14, -0.72), 0.02, "bone", 0.0, 5)
	k.done({"fur": WorldLook.material("mud", 0.9, Color(1.45, 0.95, 0.6)), "pale": WorldLook.material("mud", 0.9, Color(1.9, 1.6, 1.25))})


## A water elemental (GDD §36.2): a wave with arms, and something from the lake floating inside.
static func _elemental(f: Node3D, size: float) -> void:
	var sway := Node3D.new()
	sway.name = "Sway"
	f.add_child(sway)
	f.scale = Vector3.ONE * size
	var k := OrcKit.new(sway, "Elemental")
	k.bent([Vector3(0, 0.0, 0.12), Vector3(0, 0.3, 0.16), Vector3(0, 0.75, 0.1), Vector3(0, 1.15, 0.0)], [0.62, 0.42, 0.36, 0.5], "water", 12)
	k.ball(Vector3(0, 1.3, 0), Vector3(0.56, 0.52, 0.46), "water", 13, 8)
	k.ball(Vector3(0, 1.9, -0.1), Vector3(0.31, 0.33, 0.31), "water", 11, 7)
	k.bent([Vector3(0, 2.1, 0), Vector3(0, 2.4, 0.16), Vector3(0, 2.42, 0.42)], [0.2, 0.12, 0.0], "water", 8)
	for s: float in [-1.0, 1.0]:
		k.bent([Vector3(s * 0.45, 1.45, 0), Vector3(s * 0.85, 1.2, -0.12), Vector3(s * 0.95, 0.8, -0.45)], [0.2, 0.15, 0.17], "water", 8)
		k.ball(Vector3(s * 0.95, 0.74, -0.5), Vector3.ONE * 0.22, "water", 8, 6)
		k.ball(Vector3(s * 0.12, 1.95, -0.37), Vector3(0.06, 0.08, 0.04), "eyes", 7, 5)
	for i in 7:  # foam round its foot
		var a := TAU * i / 7.0
		k.ball(Vector3(cos(a) * 0.6, 0.07, 0.12 + sin(a) * 0.6), Vector3(0.2, 0.11, 0.2), "foam", 7, 4)
	match randi() % 3:
		0:  # a boot
			k.box(Vector3(0, 1.4, 0.05), Vector3(0.2, 0.36, 0.22), "dark", 0.4)
			k.box(Vector3(0.05, 1.26, -0.1), Vector3(0.2, 0.15, 0.42), "dark", 0.4)
		1:  # a fish
			k.ball(Vector3(0, 1.32, 0), Vector3(0.3, 0.15, 0.08), "orange", 9, 6)
			k.log_(Vector3(0.24, 1.32, 0), Vector3(0.44, 1.32, 0), 0.02, "orange", 0.14, 4)
			k.ball(Vector3(-0.2, 1.36, -0.07), Vector3.ONE * 0.03, "black", 5, 4)
		2:  # a traffic cone
			k.box(Vector3(0, 1.1, 0), Vector3(0.36, 0.04, 0.36), "orange", 0.3)
			k.log_(Vector3(0, 1.1, 0), Vector3(0, 1.3, 0), 0.15, "orange", 0.105, 9)
			k.log_(Vector3(0, 1.3, 0), Vector3(0, 1.4, 0), 0.105, "bone", 0.08, 9)
			k.log_(Vector3(0, 1.4, 0), Vector3(0, 1.58, 0), 0.08, "orange", 0.03, 9)
	k.done({"water": _water(), "foam": OrcKit.glow(Color(0.75, 0.93, 1.0), 0.25), "eyes": OrcKit.glow(Color(1.0, 1.0, 0.9), 1.4), "orange": WorldLook.material("ash", 1.2, Color(1.9, 0.75, 0.15))})
	f.tree_entered.connect(func() -> void:
		var t := sway.create_tween().set_loops()
		t.tween_property(sway, "scale", Vector3(1.06, 0.94, 1.06), 0.55).set_trans(Tween.TRANS_SINE)
		t.tween_property(sway, "scale", Vector3(0.96, 1.05, 0.96), 0.55).set_trans(Tween.TRANS_SINE))


static var _water_mat: StandardMaterial3D


static func _water() -> StandardMaterial3D:
	if _water_mat == null:
		_water_mat = StandardMaterial3D.new()
		_water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_water_mat.albedo_color = Color(0.22, 0.62, 0.92, 0.5)
		_water_mat.emission_enabled = true
		_water_mat.emission = Color(0.05, 0.3, 0.5)
		_water_mat.roughness = 0.12
		_water_mat.rim_enabled = true
		_water_mat.rim = 0.8
	return _water_mat


## What you see of yourself as a boar: the end of your snout and two tusks, under the camera.
static func snout() -> Node3D:
	var f := Node3D.new()
	f.name = "Snout"
	var c := Color(0.33, 0.23, 0.16)
	_box(f, Vector3(0, -0.3, -0.5), Vector3(0.24, 0.16, 0.5), c)
	_box(f, Vector3(0, -0.28, -0.77), Vector3(0.2, 0.15, 0.05), Color(0.62, 0.42, 0.38))
	for side: float in [-1.0, 1.0]:
		_box(f, Vector3(side * 0.05, -0.27, -0.8), Vector3(0.04, 0.05, 0.02), c.darkened(0.6))
		_box(f, Vector3(side * 0.14, -0.22, -0.68), Vector3(0.03, 0.15, 0.03), Color(0.92, 0.9, 0.8), side * -0.3)
	for m: MeshInstance3D in f.get_children():
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return f


static func _mesh(parent: Node3D, mesh: Mesh, at: Vector3, color: Color, roll: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.rotation.z = roll
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mi.material_override = mat
	parent.add_child(mi)


static func _ball(parent: Node3D, at: Vector3, r: float, color: Color) -> void:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 12
	m.rings = 6
	_mesh(parent, m, at, color, 0.0)


static func _box(parent: Node3D, at: Vector3, size: Vector3, color: Color, roll: float = 0.0) -> void:
	var m := BoxMesh.new()
	m.size = size
	_mesh(parent, m, at, color, roll)
