extends GreyBoxLevel
## Grey-box test room for the first-person controller.
## Builds its geometry from code: a floor, walls, ramps at three angles,
## stairs, a jump course, a low tunnel to crouch through, and some props.


func _ready() -> void:
	# A new game opens the character creator (not when a test loads this room).
	_open_creator_if_new()
	var floor_col := Color(0.55, 0.58, 0.55)
	var wall_col := Color(0.62, 0.6, 0.66)
	# Floor, 60 × 60 m.
	_box(Vector3(0, -0.5, 0), Vector3(60, 1, 60), floor_col)
	# Outer walls.
	for s: float in [-1.0, 1.0]:
		_box(Vector3(30.5 * s, 2, 0), Vector3(1, 5, 62), wall_col)
		_box(Vector3(0, 2, 30.5 * s), Vector3(60, 5, 1), wall_col)

	# Ramps: 15° and 30° are walkable, 50° is too steep (you slide off).
	var ramp_col := Color(0.5, 0.62, 0.75)
	var x := -18.0
	for angle: float in [15.0, 30.0, 50.0]:
		_ramp(Vector3(x, 0, -14), angle, 8.0, 3.0, ramp_col)
		x += 6.0

	# Stairs: 10 steps of 25 cm (climbed automatically), then a platform.
	var stair_col := Color(0.75, 0.62, 0.45)
	for i in 10:
		var h := 0.25 * (i + 1)
		_box(Vector3(10, h * 0.5, -6 - i * 0.4), Vector3(3, h, 0.4), stair_col)
	_box(Vector3(10, 1.25, -11.5), Vector3(3, 2.5, 3), stair_col)

	# Step-height tests: 30 cm (climbable) and 50 cm (needs a jump).
	_box(Vector3(17, 0.15, -6), Vector3(2, 0.3, 2), Color(0.45, 0.7, 0.45))
	_box(Vector3(20, 0.25, -6), Vector3(2, 0.5, 2), Color(0.8, 0.45, 0.4))

	# Jump course: boxes of rising height and gaps.
	var jump_col := Color(0.7, 0.5, 0.75)
	_box(Vector3(-16, 0.5, 8), Vector3(2, 1, 2), jump_col)
	_box(Vector3(-12.5, 0.9, 8), Vector3(2, 1.8, 2), jump_col)
	_box(Vector3(-9, 1.3, 8), Vector3(2, 2.6, 2), jump_col)

	# Crouch tunnel: a 1.4 m high gap you can only fit through crouched.
	var tunnel_col := Color(0.4, 0.42, 0.5)
	_box(Vector3(4, 2.2, 10), Vector3(3, 1.6, 6), tunnel_col)  # roof, bottom at 1.4 m
	_box(Vector3(2.25, 0.7, 10), Vector3(0.5, 1.4, 6), tunnel_col)
	_box(Vector3(5.75, 0.7, 10), Vector3(0.5, 1.4, 6), tunnel_col)

	# Props: a few crates and pillars to walk around.
	var crate_col := Color(0.62, 0.48, 0.3)
	_box(Vector3(16, 0.5, 10), Vector3(1, 1, 1), crate_col)
	_box(Vector3(17.2, 0.5, 10.3), Vector3(1, 1, 1), crate_col)
	_box(Vector3(16.6, 1.5, 10.1), Vector3(1, 1, 1), crate_col)
	for p: Vector3 in [Vector3(-4, 0, 0), Vector3(4, 0, 0), Vector3(0, 0, -4)]:
		_box(p + Vector3(0, 2, 0), Vector3(0.8, 4, 0.8), wall_col)

	# A bed to test sleeping (look at it and press E).
	_bed(Vector3(-5, 0, 17))
	# A training dummy to vomit on.
	var dummy: StaticBody3D = load("res://scripts/world/training_dummy.gd").new()
	dummy.name = "TrainingDummy"
	dummy.position = Vector3(3, 0, 17)
	add_child(dummy)
	# Shop counters (Phase 6). They move into the real buildings in Phase 9.
	_counter("res://data/shops/magicburger.tres", Vector3(-9, 0, 21), Color(0.75, 0.3, 0.15))
	_counter("res://data/shops/mysticaleast.tres", Vector3(-13, 0, 21), Color(0.35, 0.2, 0.55))
	_counter("res://data/shops/tavern_bar.tres", Vector3(-17, 0, 21), Color(0.45, 0.3, 0.18))
	# People to talk to (Phase 5). Tessa and Pym will live in the Knight hall later.
	_npc("tessa", "Tessa", Vector3(-1, 0, 10), Color(0.55, 0.15, 0.2), [], "res://data/dialogue/tessa.dialogue", "res://data/girl_types/tsundere.tres", NPC.Resolve.DEFENSIVE)
	_npc("pym", "Pym", Vector3(-3, 0, 10), Color(0.75, 0.55, 0.15), [], "res://data/dialogue/pym.dialogue", "", NPC.Resolve.DEFENSIVE)
	_npc("rosie", "Rosie", Vector3(-5, 0, 10), Color(0.85, 0.5, 0.65),
		["Hi there! Lovely day, isn't it?", "Have you tried the Magic Burger? It's SO good.", "I love a good wizard story."],
		"", "res://data/girl_types/sweetheart.tres")
	_npc("gerald", "Old Gerald", Vector3(-7, 0, 10), Color(0.4, 0.4, 0.35),
		["Back in my day, we walked to the tavern. Both ways.", "Eh? Speak up, sonny.", "Don't trust the Witches. Or the pigeons."], "", "", NPC.Resolve.ASSERTIVE)

