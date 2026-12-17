class_name NPC
extends CharacterBody3D
## A person. Everyone can be talked to (a one-liner, or a full conversation) and punched.
## - Townsfolk are never killed: knocked out at 0 Health, they ragdoll, get up and run away.
## - Fighters (Templars, EnergyKnight, Pym when sparring) chase, attack and sometimes block.
## Placeholder mannequin body until Phase 8.

signal spar_ended(player_won: bool)
## Health hit 0 (knocked out or killed). Quests count these.
signal defeated(npc: NPC)
## Reached the spot from walk_to().
signal arrived

enum State { IDLE, STUMBLE, DOWN, GETTING_UP, FLEE, WARY, WALK_HOME, FIGHT, DEAD }
## How a townsperson reacts when you start trouble. Hidden from players (Wizards will see it later).
enum Resolve { COWARDLY, ASSERTIVE, DEFENSIVE, AGGRESSIVE }

@export var npc_id: String = ""
@export var display_name: String = ""
## One-line answers for the text box. You get the next one each time you talk.
@export_multiline var one_liners: Array[String] = []
## A full conversation. If set, talking opens it instead of a text box.
@export var dialogue: DialogueResource
@export var dialogue_cue: String = "start"
## Makes her flirtable. Leave empty for everyone else.
@export var girl_type: GirlType
@export var body_color: Color = Color(0.4, 0.45, 0.6)
@export var legs_color: Color = Color(0.25, 0.22, 0.2)

@export_group("Resolve")
@export var resolve: Resolve = Resolve.COWARDLY
## Aggressive only: what sets them off. "drunk", "corruption", "class_knight", "class_wizard",
## "class_witch" or "rags".
@export var trigger: String = ""

@export_group("Fighting")
@export var max_health: float = 100.0
## "town" (never fights, never dies), "templars" (enemies), "allies" (fight with you).
@export var team: String = "town"
## Fighters attack hostile people on sight. Others only fight back once hit (fighters only).
@export var aggressive: bool = false
@export var attack_damage: float = 8.0
## Can this person die? Townsfolk and allies can't: they're knocked out and get up again.
@export var can_die: bool = false
@export var walk_speed: float = 1.6
@export var run_speed: float = 5.0
## Story enemies who lose a fight get up and leave (they come back later in the story).
@export var retreat_when_beaten: bool = false
## Enemies in planned fights who lose stay down, out cold (no running off). They're cleared away
## once you've left them behind.
@export var stay_down_when_beaten: bool = false
## Story people (EnergyKnight, Greta, the clerk...) shrug off your hits: no damage, no fight.
@export var story_person: bool = false
## Body size (goblins are small, orcs big). Placeholder until their own models.
@export var size: float = 1.0

## Enemies of different sides here fight each other as well as you ("orcs" and "goblins" in no man's land).
@export var feud: String = ""
## Looks round for someone to fight a few times a second instead of every moment (for big crowds).
var slow_eyes: bool = false

const KNOCKED_OUT_TIME := 4.0
const FLEE_TIME := 4.0
## Runners stop this far from you.
const FLEE_DISTANCE := 8.0
## Then they watch you for a bit before walking home.
const WARY_TIME := 5.0
## Beaten enemies who stay down are cleared away after this long, once you're this far off.
const STAY_DOWN_TIME := 45.0
const CLEAR_AWAY_DISTANCE := 25.0
## Aggressive people notice you within this range.
const AGGRO_RANGE := 10.0
## Townsfolk who fight back hit for this much.
const TOWN_DAMAGE := 6.0
## Assertive people remember a warning this long.
const WARNING_MEMORY := 30.0

## What townsfolk say.
const LINES := {
	"cowardly_hit": ["Aaah! Don't hurt me!", "Help! Help!", "Not the face!"],
	"assertive_warn": ["Hey! Cut it out!", "Do that again and see what happens.", "Watch it, pal!"],
	"assertive_flee": ["Fine! I'm leaving! Psycho.", "You're crazy! I'm going home."],
	"fed_up": ["That's IT! You asked for it!", "Right. Now I'm angry.", "Oh, you want a fight? FINE."],
	"defensive_hit": ["You want some?!", "Alright, let's go!", "Big mistake."],
	"give_up": ["Ugh... fine.", "Not worth it.", "My head..."],
	"story_hit": ["Watch it!", "Hey! Wrong guy!", "Easy there!", "Do you mind?"],
	"story_hit_ek": ["Watch it, rookie!", "Hit THEM, not me!", "Ow. Rookie mistake."],
	"aggro_drunk": ["Look at this drunk idiot!"],
	"aggro_corruption": ["I can smell the evil on you!"],
	"aggro_class_knight": ["Knights. I hate Knights."],
	"aggro_class_wizard": ["A Wizard? Get out of my town!"],
	"aggro_class_witch": ["Witch! Get away from here!"],
	"aggro_rags": ["Nice rags, peasant!"],
}
const RESOLVE_NAMES := ["Cowardly", "Assertive", "Defensive", "Aggressive"]

## Debug: show everyone's Resolve over their head.
static var show_resolve: bool = false
const ATTACK_RANGE := 1.7
const WINDUP := 0.4
## Getting up: the stand-up clip, from this second, at this speed.
const GET_UP_SKIP := 0.5
const GET_UP_SPEED := 4.0
## The punch clip reaches its target about this far in (seconds at normal speed).
const PUNCH_IMPACT := 0.6
## Blocking stops this much of a hit.
const BLOCK_REDUCTION := 0.8
const SPAR_FLOOR := 0.2  # Sparring stops at 20% Health.

var prompt: String = "Talk"
var reach: float = 2.5
## Someone who turned into an animal and still talks (Boris).
var talks_in_form: bool = false
## Throws magic instead of punches, in this colour (set attack_range too). Alpha 0 = punches.
var bolt_color: Color = Color(0, 0, 0, 0)
## The clip they play standing still ("flirt" for the Club's dancers).
var idle_clip: String = "idle"
var health: float = 100.0
var state: State = State.IDLE
var target: Node3D = null
var is_blocking: bool = false
var sparring: bool = false
## Under a Witch's Mind Control: follows her, does nothing else.
var controlled: bool = false

var _next_line: int = 0
## The body (Meshy character). Set look before adding the NPC to the tree (see Looks).
var model: CharacterModel
var look: Dictionary = {}
## Feet colour (boots) for the outfit.
var feet_color: Color = Color(0.22, 0.16, 0.1)
var _punch_time: float = 0.0
var _body: Node3D
var _collision: CollisionShape3D
var _ragdoll: Node3D
var _timer: float = 0.0
var _attack_cooldown: float = 1.0
var _windup: float = 0.0
var _block_time: float = 0.0
var _walk_cycle: float = 0.0
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _flee_from: Vector3
var _home: Vector3
var _hud_timer: float = 0.0
## Townsfolk fighting you (Defensive or Aggressive).
var _provoked: bool = false
var _gave_up: bool = false
var _warned_at: float = -1000.0
var _after_stumble: String = ""
var _scan_timer: float = 0.0
var _home_rotation: float = 0.0
var _resolve_label: Label3D
var _beaten: bool = false
var _hurry: bool = false
var _leave_on_arrival: bool = false
var _leave_timer: float = 0.0
var _shrugged_at: float = -100.0
var _flee_turn: float = 0.0
var _flee_heading: Vector3 = Vector3.ZERO
## Walking: blocked by a table or a corner. Sidestep for a moment; on a story walk, give up
## after a few seconds and hop to the spot.
var _stuck_time: float = 0.0
var _detour_time: float = 0.0
var _detour_side: float = 1.0
var _last_pos: Vector3
## Frenzy (Phase 28, a Witch's spell): seconds left of attacking whoever is nearest. They leave the
## caster alone until she hits them.
var _frenzy: float = 0.0
var _frenzy_at_player: bool = false
var _before_frenzy: Array = []  # [aggressive, attack_damage]
var _frenzy_glow: OmniLight3D
## Who scared them (a frenzied neighbour), to run from; null means you.
var _scared_by: Node3D
const FRENZY_DAMAGE := 14.0
## Frenzied (or killed while frenzied): their blood corrupts the sacrificial blade.
var frenzied_blood: bool = false
## Born that way: "spider" or "broodmother" (see Forms). Set before adding it to the tree.
var creature: String = ""
## The body it wears instead of a person's ("" = a person).
var form: String = ""
var attack_range: float = ATTACK_RANGE
## How far an aggressive one notices you.
var sight: float = 25.0
## Seconds left corrupted (fighting for the Witch), and turned to stone.
var _corrupted: float = 0.0
var _before_form: Dictionary = {}
var _form_node: Node3D
## You hit it, so beating it counts for you (HubQuests).
var _by_you := false
var _stone: float = 0.0
## Who you last hit: your minions go for them.
static var marked: NPC


func _ready() -> void:
	prompt = "Talk to " + display_name
	health = max_health
	_home = global_position
	_home_rotation = global_rotation.y
	add_to_group("npcs")
	if team != "town":
		add_to_group("fighters")
	_collision = CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.75
	_collision.shape = shape
	_collision.position.y = 0.875
	add_child(_collision)
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	model = CharacterModel.new()
	_body.add_child(model)
	_body.scale = Vector3.ONE * size
	model.set_look(look if not look.is_empty() else Looks.from_choice(Looks.random_choice()))
	model.set_region_color(CharacterModel.Region.CHEST, body_color)
	model.set_region_color(CharacterModel.Region.LEGS, legs_color)
	model.set_region_color(CharacterModel.Region.FEET, feet_color)
	if creature != "":
		set_form(creature)
	if team == "town":
		_resolve_label = Label3D.new()
		_resolve_label.text = RESOLVE_NAMES[resolve] + (" (%s)" % trigger if trigger != "" else "")
		_resolve_label.position.y = 2.05
		_resolve_label.pixel_size = 0.004
		_resolve_label.font_size = 40
		_resolve_label.outline_size = 8
		_resolve_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_resolve_label.visible = false
		add_child(_resolve_label)


# --- Talking -----------------------------------------------------------------------------------

func can_interact(_player: Node) -> bool:
	if state == State.IDLE and StoryDirector.is_asked(self):
		return true  # the story waits for them, so they always have time for you
	return state == State.IDLE and not controlled and not sparring and not _provoked and (form == "" or talks_in_form) and _frenzy <= 0.0


func interact(player: Node) -> void:
	if StoryDirector.answer(self):
		return  # the story was waiting for you to talk to them
	player.get_node("TalkUI").talk_to(self)


## The next one-liner (they cycle).
func next_one_liner() -> String:
	if one_liners.is_empty():
		return "..."
	var line := one_liners[_next_line % one_liners.size()]
	_next_line += 1
	return line


# --- Getting hit -------------------------------------------------------------------------------

func is_down() -> bool:
	return state == State.DOWN or state == State.DEAD


func take_hit(hit: Hit) -> void:
	if state == State.DEAD:
		return
	if story_person and not sparring and hit.source and hit.source.is_in_group("player"):
		_shrug_off(hit)
		return
	if hit.source and hit.source.is_in_group("player"):
		if team == "witch":
			return  # your own minion
		marked = self
		_by_you = true
	if hit.kind == "blade" and can_be_sacrificed():
		can_die = true  # the sacrificial blade kills anyone
	if state == State.DOWN:
		# Down, but not out: hits still hurt (and can finish off an enemy).
		if _ragdoll:
			Mannequin.push_ragdoll(_ragdoll, hit.push)
		if _leave_on_arrival:
			return
		health = maxf(0.0, health - hit.damage)
		_flash_hud_bar(hit)
		if health <= 0.0 and not _beaten:
			_beaten = true
			defeated.emit(self)
		if health <= 0.0 and can_die:
			state = State.DEAD
			remove_from_group("fighters")
			_timer = 20.0
		return
	var damage := hit.damage
	if is_blocking and _facing(hit.source) and not hit.knockdown:
		damage *= 1.0 - BLOCK_REDUCTION
	health = maxf(0.0, health - damage)
	if sparring and health <= max_health * SPAR_FLOOR:
		health = max_health * SPAR_FLOOR
		_flash_hud_bar(hit)
		_end_spar(true)
		return
	_flash_hud_bar(hit)
	# Leaving after losing a story fight: they stagger and keep going (they never fight again).
	if _leave_on_arrival:
		velocity += hit.push
		if health <= 0.0 or hit.knockdown:
			knock_down(hit.push)
		return
	# Hit by someone: fighters fight back, townsfolk run once they're up.
	if hit.source and team != "town":
		if target == null or not is_instance_valid(target):
			target = hit.source as Node3D
	if health <= 0.0 or hit.knockdown:
		knock_down(hit.push)
		return
	if _frenzy > 0.0:
		# Nothing stops them but being knocked down; they turn on whoever hit them.
		if hit.source is Node3D:
			target = hit.source
			_frenzy_at_player = _frenzy_at_player or hit.source.is_in_group("player")
		state = State.FIGHT
		return
	# Allies are tough: enemy hits don't stagger them, or a crowd would never let them swing.
	if team == "allies" and hit.kind == "enemy":
		return
	_windup = 0.0
	_punch_time = 0.0
	velocity += hit.push
	if team == "town" and not sparring:
		_react_to_hit(hit)
		return
	if not is_blocking:
		state = State.STUMBLE
		_timer = 0.45
		_flee_from = hit.source.global_position if hit.source is Node3D else global_position - hit.push


## How townsfolk react to being hit, by Resolve.
func _react_to_hit(hit: Hit) -> void:
	_flee_from = hit.source.global_position if hit.source is Node3D else global_position - hit.push
	var now := Time.get_ticks_msec() / 1000.0
	_after_stumble = "flee"
	_scared_by = hit.source as Node3D if hit.source is NPC else null
	if _gave_up and resolve == Resolve.COWARDLY:
		bark("cowardly_hit")
	elif _gave_up:
		# They walked off (or gave up after being knocked down) and you hit them again: now they
		# fight, until they're knocked down. Only the Cowardly run.
		_gave_up = false
		bark("fed_up")
		_provoke(hit.source as Node3D)
		_after_stumble = "fight"
	else:
		match resolve:
			Resolve.COWARDLY:
				bark("cowardly_hit")
			Resolve.ASSERTIVE:
				if now - _warned_at < WARNING_MEMORY:
					bark("assertive_flee")
					_after_stumble = "walk_off"  # only the Cowardly run
				else:
					_warned_at = now
					bark("assertive_warn")
					_after_stumble = "idle"
			Resolve.DEFENSIVE, Resolve.AGGRESSIVE:
				# They never run: they fight until they're knocked down.
				if not _provoked:
					bark("defensive_hit")
					_provoke(hit.source as Node3D)
				_after_stumble = "fight"
	if is_blocking:
		_end_stumble()
		return
	state = State.STUMBLE
	_timer = 0.45


func _end_stumble() -> void:
	match _after_stumble:
		"flee":
			_start_fleeing()
		"walk_off":
			calm_down()
			_gave_up = true
			state = State.WALK_HOME
		"idle":
			state = State.IDLE
		"fight":
			state = State.FIGHT if target else State.IDLE
		_:
			state = State.FIGHT if target else State.IDLE


## A townsperson starts fighting you.
func _provoke(who: Node3D) -> void:
	_provoked = true
	target = who
	attack_damage = TOWN_DAMAGE
	add_to_group("fighters")


## Stops fighting (you died, they ran, they gave up).
func calm_down() -> void:
	target = null
	aggressive = false
	is_blocking = false
	_windup = 0.0
	_punch_time = 0.0
	if _provoked:
		_provoked = false
		remove_from_group("fighters")


## A story person took a hit from you: a small flinch and a line, nothing else.
func _shrug_off(hit: Hit) -> void:
	velocity += hit.push * 0.25
	var now := Time.get_ticks_msec() / 1000.0
	if now - _shrugged_at > 2.0:
		_shrugged_at = now
		bark("story_hit_ek" if npc_id == "energy_knight" else "story_hit")


## Says one of its lines in the text box (if you're close enough to hear).
func bark(key: String) -> void:
	var lines: Array = LINES.get(key, [])
	var player := get_tree().get_first_node_in_group("player")
	if lines.is_empty() or player == null or not player.has_node("TalkUI"):
		return
	player.get_node("TalkUI").show_bubble(self, lines.pick_random())


## Ragdolls. Townsfolk and allies get up after a few seconds; enemies at 0 Health stay down.
func knock_down(push: Vector3) -> void:
	if form != "" and _form_down(push):
		return
	end_frenzy()
	if health <= 0.0 and not _beaten:
		_beaten = true
		defeated.emit(self)
	is_blocking = false
	_windup = 0.0
	_punch_time = 0.0
	_ragdoll = model.start_ragdoll(get_parent(), velocity, push)
	# Hits on the ragdoll land on this person.
	if _ragdoll:
		for part in _ragdoll.find_children("*", "RigidBody3D", true, false) + ([_ragdoll] if _ragdoll is RigidBody3D else []):
			part.set_meta("npc", self)
	_collision.disabled = true
	velocity = Vector3.ZERO
	if health <= 0.0 and can_die:
		state = State.DEAD
		remove_from_group("fighters")
		_timer = 20.0  # Then the body goes.
	else:
		state = State.DOWN
		_timer = KNOCKED_OUT_TIME


func _get_up() -> void:
	frenzied_blood = false
	var lie := Mannequin.ragdoll_position(_ragdoll)
	_ragdoll = null
	model.stop_ragdoll()
	# Stand where the hips landed, on the floor below.
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(lie + Vector3.UP * 0.5, lie + Vector3.DOWN * 3.0)
	q.exclude = [get_rid()]
	var floor_hit := space.intersect_ray(q)
	global_position = floor_hit.position if floor_hit else lie
	_collision.disabled = false
	# The stand-up clip starts lying on the back; played fast.
	model.play("stand_up", 0.0, GET_UP_SPEED, true)
	model.anim.seek(GET_UP_SKIP, true)
	state = State.GETTING_UP
	_timer = (model.clip_length("stand_up") - GET_UP_SKIP) / GET_UP_SPEED
	if team == "town" or health <= 0.0:
		health = maxf(health, max_health * 0.5)


func _after_getting_up() -> void:
	if _leave_on_arrival and not (_beaten and retreat_when_beaten):
		state = State.WALK_HOME
		return
	if _beaten and retreat_when_beaten:
		calm_down()
		remove_from_group("fighters")
		var player := get_tree().get_first_node_in_group("player") as Node3D
		var away := global_position - (player.global_position if player else global_position + Vector3.FORWARD)
		away.y = 0.0
		leave(global_position + away.normalized() * 40.0)
		return
	if team == "town":
		if _provoked or resolve != Resolve.COWARDLY:
			# Knocked down: only the cowards run. Everyone else gives up and walks off.
			calm_down()
			_gave_up = true
			bark("give_up")
			state = State.WALK_HOME
		else:
			_start_fleeing()
	elif target and is_instance_valid(target):
		state = State.FIGHT
	else:
		state = State.IDLE


func _player_farther_than(distance: float) -> bool:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	return player == null or global_position.distance_to(player.global_position) > distance


func _start_fleeing() -> void:
	var scary := _scared_by if is_instance_valid(_scared_by) else get_tree().get_first_node_in_group("player") as Node3D
	_flee_from = scary.global_position if scary else global_position
	state = State.FLEE
	_timer = FLEE_TIME
	_flee_turn = 0.0
	_stuck_time = 0.0


## Away from whoever scared them, bending round walls: tries straight away first, then ever
## wider angles either side. ZERO if every way is blocked (they're cornered).
func _flee_dir() -> Vector3:
	var away := global_position - _flee_from
	away.y = 0.0
	if away.length() < 0.01:
		away = -global_basis.z
	away = away.normalized()
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3.UP * 0.8
	for deg: float in [0.0, 35.0, -35.0, 70.0, -70.0, 105.0, -105.0]:
		var d := away.rotated(Vector3.UP, deg_to_rad(deg))
		var q := PhysicsRayQueryParameters3D.create(from, from + d * 2.5)
		q.exclude = [get_rid()]
		if space.intersect_ray(q).is_empty():
			return d
	return Vector3.ZERO


# --- Every frame -------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	# Someone leaving is gone after a while, wherever they got to.
	if _leave_on_arrival and state != State.DOWN and state != State.GETTING_UP:
		_leave_timer -= delta
		if _leave_timer <= 0.0:
			if _ragdoll:
				_ragdoll.queue_free()
			queue_free()
			return
	if _hud_timer > 0.0:
		_hud_timer -= delta
	if _frenzy > 0.0:
		_frenzy -= delta
		if _frenzy <= 0.0:
			end_frenzy()
			frenzied_blood = false
			state = State.WALK_HOME
	if _corrupted > 0.0:
		_corrupted -= delta
		if _corrupted <= 0.0:
			end_corruption()
	if _stone > 0.0 and not is_down():
		_stone -= delta
		velocity = Vector3.ZERO
		if _stone <= 0.0:
			_set_stone(false)
		return
	match state:
		State.DEAD:
			_timer -= delta
			if _timer <= 0.0:
				if _ragdoll:
					_ragdoll.queue_free()
				queue_free()
			return
		State.DOWN:
			_timer -= delta
			if _beaten and stay_down_when_beaten:
				if aggressive or target:
					calm_down()  # out cold: out of the fight for good
					remove_from_group("fighters")
				if _timer < -STAY_DOWN_TIME and _player_farther_than(CLEAR_AWAY_DISTANCE):
					if _ragdoll:
						_ragdoll.queue_free()
					queue_free()
				return
			if _timer <= 0.0:
				_get_up()
			return
		State.GETTING_UP:
			_timer -= delta
			if _timer <= 0.0:
				_after_getting_up()
			_move(Vector3.ZERO, delta)
			return
		State.STUMBLE:
			_timer -= delta
			_move(Vector3.ZERO, delta, 4.0)
			if _timer <= 0.0:
				_end_stumble()
			return
		State.FLEE:
			_timer -= delta
			_flee_turn -= delta
			if _flee_turn <= 0.0:
				_flee_turn = 0.3
				_flee_heading = _flee_dir()
			_move(_flee_heading * run_speed, delta)
			_check_stuck(delta)
			var player := get_tree().get_first_node_in_group("player") as Node3D
			var far := player == null or global_position.distance_to(player.global_position) >= FLEE_DISTANCE
			# Cornered (nowhere clear to run, or not moving): stop and watch instead of running on the spot.
			var cornered := _flee_heading == Vector3.ZERO or _stuck_time > 0.6
			if _timer <= 0.0 or far or cornered:
				_stuck_time = 0.0
				state = State.WARY
				_timer = WARY_TIME
			return
		State.WARY:
			# Stands and keeps an eye on you.
			_timer -= delta
			var p := get_tree().get_first_node_in_group("player") as Node3D
			if p:
				_face(p.global_position, delta)
			_move(Vector3.ZERO, delta)
			if _timer <= 0.0:
				state = State.WALK_HOME
			return
		State.WALK_HOME:
			if controlled:
				state = State.IDLE
				return
			var to_home := _home - global_position
			to_home.y = 0.0
			if to_home.length() < 0.4:
				_move(Vector3.ZERO, delta)
				if _leave_on_arrival:
					queue_free()
					return
				if _hurry:
					_hurry = false
					arrived.emit()
				global_rotation.y = lerp_angle(global_rotation.y, _home_rotation, clampf(delta * 6.0, 0.0, 1.0))
				if absf(angle_difference(global_rotation.y, _home_rotation)) < 0.05:
					state = State.IDLE
					health = max_health
			else:
				var dir := to_home.normalized()
				_check_stuck(delta)
				if _detour_time > 0.0:
					dir = (dir + dir.cross(Vector3.UP) * _detour_side * 1.5).normalized()
				_move(dir * (run_speed * 0.75 if _hurry else walk_speed), delta)
				if _leave_on_arrival and to_home.length() < 0.6:
					queue_free()
					return
				if _hurry and to_home.length() < 0.6:
					_hurry = false
					arrived.emit()
			return
	# IDLE or FIGHT.
	if _resolve_label:
		_resolve_label.visible = show_resolve
	if controlled:
		_follow(delta)
		return
	if team != "town" or _provoked or _frenzy > 0.0:
		_think(delta)
	elif resolve == Resolve.AGGRESSIVE and not _gave_up:
		_look_for_trouble(delta)
	if state == State.FIGHT:
		_fight(delta)
	elif team == "witch":
		_follow(delta)
	else:
		_move(Vector3.ZERO, delta)


## Moves with gravity, eases toward the wanted velocity, turns to face where it's going.
func _move(wanted: Vector3, delta: float, braking: float = 10.0) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	var flat := Vector3(velocity.x, 0, velocity.z)
	var rate := braking if wanted == Vector3.ZERO else 8.0
	flat = flat.lerp(wanted, clampf(rate * delta, 0.0, 1.0))
	velocity.x = flat.x
	velocity.z = flat.z
	move_and_slide()
	_step_up(wanted)
	if wanted.length() > 0.2:
		_face(global_position + wanted, delta)
	_animate_walk(flat.length(), delta)


func _check_stuck(delta: float) -> void:
	_detour_time -= delta
	var moved := global_position.distance_to(_last_pos)
	_last_pos = global_position
	if moved > 0.5 * walk_speed * delta:
		_stuck_time = maxf(0.0, _stuck_time - delta)
		return
	_stuck_time += delta
	if _stuck_time > 0.4 and _detour_time <= 0.0:
		_detour_time = 0.8
		_detour_side = -_detour_side
	if (_hurry or _leave_on_arrival) and _stuck_time > 5.0:
		_stuck_time = 0.0
		global_position = _home + Vector3.UP * 0.1


## Walking into a kerb or a stair: hop up onto it if there's room (up to 35 cm).
func _step_up(wanted: Vector3) -> void:
	if wanted.length() < 0.2 or not is_on_wall() or not is_on_floor():
		return
	var up := Vector3.UP * 0.35
	var ahead := wanted.normalized() * 0.25
	if test_move(global_transform, up) or test_move(global_transform.translated(up), ahead):
		return
	global_position += up + ahead


func _face(point: Vector3, delta: float) -> void:
	var to := point - global_position
	to.y = 0.0
	if to.length() < 0.01:
		return
	# People face -Z, like the player. World yaw: the City and the Coven are turned areas.
	var wanted := atan2(-to.x, -to.z)
	global_rotation.y = lerp_angle(global_rotation.y, wanted, clampf(delta * 10.0, 0.0, 1.0))


func _facing(other: Node) -> bool:
	if not other is Node3D:
		return false
	var to := ((other as Node3D).global_position - global_position)
	to.y = 0.0
	return (-global_basis.z).dot(to.normalized()) > 0.3


# --- Fighting ----------------------------------------------------------------------------------

## Picks who to fight.
func _think(delta: float) -> void:
	if team == "witch" and is_instance_valid(marked) and marked != target and not marked.is_down() and is_hostile_to(marked):
		target = marked
	if target and is_instance_valid(target) and not _is_out(target):
		state = State.FIGHT
		return
	target = null
	if _provoked:
		calm_down()
	if aggressive or sparring or _frenzy > 0.0:
		if slow_eyes and _frenzy <= 0.0:
			_scan_timer -= delta
			if _scan_timer > 0.0:
				state = State.IDLE
				return
			_scan_timer = randf_range(0.25, 0.4)
		target = _nearest_enemy()
	state = State.FIGHT if target else State.IDLE


## Aggressive townsfolk: pick a fight with you if something about you sets them off.
func _look_for_trouble(delta: float) -> void:
	_scan_timer -= delta
	if _scan_timer > 0.0:
		return
	_scan_timer = 0.5
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null or player.get("is_dead") or global_position.distance_to(player.global_position) > AGGRO_RANGE:
		return
	if triggered_by_player():
		bark("aggro_" + trigger)
		_provoke(player)
		state = State.FIGHT


## Does the player have what sets this person off?
func triggered_by_player() -> bool:
	match trigger:
		"drunk":
			return Consumption.drunk_level >= 4
		"corruption":
			return PlayerStats.get_stat("corruption") >= 10.0
		"class_knight":
			return GameState.player_class == GameState.PlayerClass.KNIGHT
		"class_wizard":
			return GameState.player_class == GameState.PlayerClass.WIZARD
		"class_witch":
			return GameState.player_class == GameState.PlayerClass.WITCH
		"rags":
			return Equipment.slots.get(ItemData.Slot.CHEST, "") == "rag_chestpiece"
	return false


func _nearest_enemy() -> Node3D:
	var best: Node3D = null
	var best_d := sight
	var candidates: Array = get_tree().get_nodes_in_group("fighters") + get_tree().get_nodes_in_group("player")
	if _frenzy > 0.0:
		candidates = get_tree().get_nodes_in_group("npcs") + get_tree().get_nodes_in_group("player")
	for c: Node3D in candidates:
		if c == self or _is_out(c) or not is_hostile_to(c):
			continue
		var d := global_position.distance_to(c.global_position)
		if d < best_d:
			best_d = d
			best = c
	return best


func is_hostile_to(other: Node) -> bool:
	if _frenzy > 0.0:
		return _frenzy_at_player if other.is_in_group("player") else (other is NPC and not (other as NPC).story_person)
	var other_team: String = "player" if other.is_in_group("player") else str(other.get("team"))
	if _provoked:
		return other_team == "player"
	if sparring:
		return other_team == "player"
	if team == "witch":
		if not other is NPC or other_team == "witch" or (other as NPC).story_person:
			return false
		return other_team in ["hostile", "templars"] or other == marked or (other as NPC)._provoked
	if feud != "" and other is NPC and (other as NPC).feud not in ["", feud]:
		return true
	match team:
		"templars":
			return other_team == "player" or other_team == "allies" or other_team == "witch"
		"allies":
			return other_team == "templars"
		"hostile":  # Phase 27: the witch in a fight, the Hospital guards
			return other_team == "player" or other_team == "witch"
	return false


func _is_out(other: Node) -> bool:
	if other.is_in_group("player"):
		return bool(other.get("is_dead"))
	return other is NPC and (other as NPC).is_down()


func _fight(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		state = State.IDLE
		return
	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	_face(target.global_position, delta)
	# Blocking: hold it for a moment.
	if _block_time > 0.0:
		_block_time -= delta
		is_blocking = _block_time > 0.0
		_move(Vector3.ZERO, delta)
		return
	if _windup > 0.0:
		_windup -= delta
		_move(Vector3.ZERO, delta)
		if _windup <= 0.0:
			_land_attack()
		return
	if dist > attack_range * 0.85:
		var way := to.normalized()
		_check_stuck(delta)  # someone in the way: step round them
		if _detour_time > 0.0:
			way = (way + way.cross(Vector3.UP) * _detour_side * 1.5).normalized()
		_move(way * run_speed * 0.8, delta)
	else:
		_move(Vector3.ZERO, delta)
		_attack_cooldown -= delta
		if _attack_cooldown <= 0.0 and not _too_high(target):
			_windup = WINDUP
			_punch_time = WINDUP + 0.5
			model.play("jab_right", 0.08, PUNCH_IMPACT / WINDUP, true)
			_attack_cooldown = randf_range(1.1, 1.9)


## Far above or below: out of reach, except for bolts and spit.
func _too_high(who: Node3D) -> bool:
	return absf(who.global_position.y - global_position.y) > 2.8 and bolt_color.a == 0.0 and not (form != "" and Forms.STATS[form].has("bolt"))


func _land_attack() -> void:
	if target == null or not is_instance_valid(target) or _is_out(target):
		return
	var to := target.global_position - global_position
	to.y = 0.0
	if to.length() > attack_range + 0.3 or not _facing(target) or _too_high(target):
		return
	if form != "":
		_form_attack(to)
		return
	var hit := Hit.make(attack_damage, to.normalized() * 2.5, self, "enemy")
	hit.nonlethal = sparring
	if bolt_color.a > 0.0:
		_bolt(target.global_position + Vector3.UP, bolt_color)
	target.call("take_hit", hit)


## Winding up a swing right now (a Knight can dodge it).
func is_winding_up() -> bool:
	return _windup > 0.0


## A Knight parried you: knocked off balance for a moment.
func stagger() -> void:
	if state != State.FIGHT:
		return
	_windup = 0.0
	_punch_time = 0.0
	_attack_cooldown = maxf(_attack_cooldown, 1.2)
	state = State.STUMBLE
	_timer = 0.9


## The player started an attack nearby: sometimes put the guard up.
## How often fighters block a punch they see coming (tests set it to 0 so punches always land).
static var block_chance: float = 0.3


func notice_attack(attacker: Node3D) -> void:
	if state != State.FIGHT or target != attacker or _windup > 0.0:
		return
	if global_position.distance_to(attacker.global_position) < 3.0 and randf() < block_chance:
		_block_time = 0.8
		is_blocking = true


# --- Story moves ------------------------------------------------------------------------------

## Walks (briskly) to a spot and stays there from now on; emits arrived. facing is a yaw in
## radians (NAN: face the way it walked).
func walk_to(point: Vector3, facing: float = NAN) -> void:
	calm_down()
	var to := point - global_position
	to.y = 0.0
	_home = point
	_home_rotation = facing if not is_nan(facing) else (atan2(-to.x, -to.z) if to.length() > 0.1 else global_rotation.y)
	_hurry = true
	if state != State.DOWN and state != State.DEAD and state != State.GETTING_UP:
		state = State.WALK_HOME


## Strolls (at walking pace) to a spot, e.g. a townsperson walking about the City.
func stroll_to(point: Vector3) -> void:
	if state != State.IDLE:
		return
	var to := point - global_position
	to.y = 0.0
	_home = point
	_home_rotation = atan2(-to.x, -to.z) if to.length() > 0.1 else global_rotation.y
	_hurry = false
	state = State.WALK_HOME


## Walks off to a spot and disappears there.
func leave(point: Vector3) -> void:
	calm_down()
	remove_from_group("fighters")
	_leave_timer = 15.0
	_home = point
	_leave_on_arrival = true
	_hurry = true
	state = State.WALK_HOME


## Puts it on a spot right away (story set-up).
func place_at(point: Vector3, facing: float = 0.0) -> void:
	global_position = point
	global_rotation.y = facing
	_home = point
	_home_rotation = facing


# --- Sparring ----------------------------------------------------------------------------------

## A friendly fight with the player. Ends when either of you drops to 20% Health.
func start_spar() -> void:
	sparring = true
	health = max_health
	target = get_tree().get_first_node_in_group("player")
	state = State.FIGHT
	_attack_cooldown = 1.0
	add_to_group("fighters")


## Ends a spar now, nobody wins (a lesson drill is over). Quietly: no "after the spar" talk.
func stop_spar() -> void:
	if sparring:
		_end_spar(false, true)


## Called by the player when they drop to 20% while sparring.
func player_lost_spar() -> void:
	_end_spar(false)


func _end_spar(player_won: bool, quiet: bool = false) -> void:
	if not sparring:
		return
	sparring = false
	target = null
	is_blocking = false
	_windup = 0.0
	_punch_time = 0.0
	state = State.IDLE
	if team == "town":
		remove_from_group("fighters")
	health = max_health
	PlayerStats.health = maxf(PlayerStats.health, PlayerStats.max_health * 0.5)  # Both patch up.
	if not quiet:
		spar_ended.emit(player_won)


# --- Animation ---------------------------------------------------------------------------------

## Picks the clip for what this person is doing.
func _animate_walk(speed: float, delta: float) -> void:
	if model == null or model.is_ragdoll():
		return
	if _punch_time > 0.0:
		_punch_time -= delta
		return
	match state:
		State.GETTING_UP:
			return
		State.STUMBLE:
			model.play("hit", 0.08, 1.6)
			return
	if is_blocking:
		model.hold("block", 0.6)
	elif speed > 3.0:
		model.play("run", 0.2, speed / 5.0)
	elif speed > 0.3:
		model.play("walk", 0.2, speed / 1.4)
	elif state == State.FIGHT:
		model.play("combat_idle")
	else:
		model.play(idle_clip)


## Plays a gesture once (e.g. "flirt" after a successful flirt), standing still. Bodies without
## the clip just stand.
func gesture(clip: String, speed: float = 1.4) -> void:
	if model == null or model.is_ragdoll() or not model.anim.has_animation(clip):
		return
	model.play(clip, 0.2, speed, true)
	_punch_time = model.clip_length(clip) / speed


## Shows this person's health bar at the top, only when you're the one hitting them.
func _flash_hud_bar(hit: Hit) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player and hit.source == player and player.has_node("HUD"):
		player.get_node("HUD").flash_enemy(display_name, health, max_health)


# --- The Witch's magic (Phase 28) ----------------------------------------------------------------

## Can the sacrificial blade kill them, or Frenzy take them? Not story people, friends or girls you
## can date.
func can_be_sacrificed() -> bool:
	return creature == "" and form == "" and not story_person and girl_type == null and not sparring and team != "allies"


func is_woman() -> bool:
	return creature == "" and String(look.get("body", "male")) == "female"


## Can Mind Control take them? Ordinary people on the street.
func can_be_controlled() -> bool:
	return can_be_sacrificed() and team == "town" and not is_down()


## Mind Control on or off: they follow you until you let them go.
func control(on: bool) -> void:
	if on:
		calm_down()
		state = State.IDLE
		add_to_group("controlled")
	else:
		remove_from_group("controlled")
	controlled = on


## Can Frenzy take them? Anyone the blade can kill, and every enemy: spiders, goblins, animals.
func can_be_frenzied() -> bool:
	return can_be_sacrificed() or is_prey()


## Spiders, boars, wolves and the like (not your own minions, not someone you corrupted).
func is_prey() -> bool:
	return creature != "" and team != "witch" and _corrupted <= 0.0


## Berserk for a while: attacks whoever is nearest.
func frenzy(seconds: float) -> void:
	if is_down() or not can_be_frenzied():
		return
	end_frenzy()
	_before_frenzy = [aggressive, attack_damage]
	calm_down()
	_frenzy = seconds
	frenzied_blood = true
	_frenzy_at_player = false
	attack_damage = maxf(FRENZY_DAMAGE, attack_damage)
	state = State.FIGHT if _ragdoll == null else state
	_frenzy_glow = OmniLight3D.new()
	_frenzy_glow.light_color = Color(1.0, 0.1, 0.15)
	_frenzy_glow.light_energy = 2.5
	_frenzy_glow.omni_range = 3.0
	_frenzy_glow.position.y = 1.6
	add_child(_frenzy_glow)


func is_frenzied() -> bool:
	return _frenzy > 0.0


func end_frenzy() -> void:
	_frenzy = 0.0
	if _before_frenzy.is_empty():
		return
	calm_down()
	aggressive = _before_frenzy[0]
	attack_damage = _before_frenzy[1]
	_before_frenzy = []
	if is_instance_valid(_frenzy_glow):
		_frenzy_glow.queue_free()


# --- Other bodies, Corruption and stone (Phase 29) -------------------------------------------------

## Wears a body from Forms, with its strength and reach.
func set_form(kind: String) -> void:
	var s: Dictionary = Forms.STATS[kind]
	form = kind
	if is_instance_valid(_form_node):
		_form_node.queue_free()
	_form_node = Forms.make(kind)
	add_child(_form_node)
	_body.visible = false
	max_health = s.health
	health = max_health
	attack_damage = s.damage
	run_speed = s.speed
	attack_range = s.reach


## Corruption: their true form comes out and fights for you, for a while.
func corrupt(seconds: float) -> void:
	if is_down() or not can_be_sacrificed():
		return
	end_frenzy()
	frenzied_blood = false
	_before_form = {"team": team, "aggressive": aggressive, "attack_damage": attack_damage, "run_speed": run_speed,
		"max_health": max_health, "can_die": can_die, "fighter": team != "town"}
	calm_down()
	var kind := Forms.true_form(self)
	set_form(kind)
	team = "witch"
	aggressive = true
	_corrupted = seconds
	state = State.IDLE
	if marked == self:
		marked = null
	add_to_group("fighters")


## Back to normal, none the wiser.
func end_corruption() -> void:
	_corrupted = 0.0
	if _before_form.is_empty():
		return
	var b := _before_form
	_before_form = {}
	calm_down()
	form = ""
	attack_range = ATTACK_RANGE
	if is_instance_valid(_form_node):
		_form_node.queue_free()
	_body.visible = true
	team = b.team
	aggressive = b.aggressive
	attack_damage = b.attack_damage
	run_speed = b.run_speed
	max_health = b.max_health
	health = max_health
	can_die = b.can_die
	if not b.fighter:
		remove_from_group("fighters")
	if state != State.DEAD:
		state = State.WALK_HOME if team == "town" else State.IDLE


func is_corrupted() -> bool:
	return _corrupted > 0.0


## Another body goes down. True: handled here (no ragdoll). A corrupted person who's beaten turns
## back and falls as themselves.
func _form_down(push: Vector3) -> bool:
	_set_stone(false)
	if health > 0.0:
		state = State.STUMBLE
		_timer = 0.6
		velocity += push
		return true
	if creature == "":
		end_corruption()
		return false
	if state == State.DEAD:
		return true
	_beaten = true
	state = State.DEAD
	_timer = 6.0
	target = null
	remove_from_group("fighters")
	_collision.set_deferred("disabled", true)
	if Forms.STATS[creature].has("water"):  # falls apart into a puddle
		create_tween().tween_property(_form_node, "scale", _form_node.scale * Vector3(1.7, 0.05, 1.7), 0.35).set_trans(Tween.TRANS_QUAD)
	else:
		_form_node.rotation.z = PI
		_form_node.position.y = 1.0 * _form_node.scale.y
	defeated.emit(self)
	if _by_you and team != "witch":
		HubQuests.beaten(creature, get_tree().get_first_node_in_group("player"))
	return true


## What each body does when it strikes.
func _form_attack(to: Vector3) -> void:
	var s: Dictionary = Forms.STATS[form]
	var hit := Hit.make(attack_damage, to.normalized() * float(s.get("push", 2.5)), self, "enemy")
	hit.knockdown = form == "leadhead" and target is NPC
	if s.has("water"):
		_splash(target.global_position + Vector3.UP, s.water)
	elif s.has("bolt"):
		_bolt(target.global_position + Vector3.UP, s.bolt)
	else:
		var lunge := create_tween()
		lunge.tween_property(_form_node, "position:z", -0.5, 0.08)
		lunge.tween_property(_form_node, "position:z", 0.0, 0.2)
	var who := target
	who.call("take_hit", hit)
	if form == "succubus" and who is NPC and is_instance_valid(who):
		(who as NPC).petrify(Forms.STONE_TIME)


## A big gulp of water, thrown.
func _splash(to: Vector3, size: float) -> void:
	for i in 5:
		var drop := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = (0.26 - i * 0.03) * size
		ball.height = ball.radius * 2.0
		ball.radial_segments = 8
		ball.rings = 5
		drop.mesh = ball
		drop.material_override = OrcKit.glow(Color(0.35, 0.78, 1.0), 0.4)
		get_parent().add_child(drop)
		drop.global_position = global_position + Vector3.UP * 1.3 * size
		var t := drop.create_tween()
		t.tween_property(drop, "global_position", to + Vector3(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3), randf_range(-0.3, 0.3)), 0.16 + i * 0.035)
		t.tween_property(drop, "scale", Vector3.ONE * 0.05, 0.12)
		t.tween_callback(drop.queue_free)


## A spit or a spell: a bright line for a moment.
func _bolt(to: Vector3, color: Color) -> void:
	var from := global_position + Vector3.UP * 1.0
	var line := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.1, 0.1, maxf(0.1, from.distance_to(to)))
	line.mesh = box
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	line.material_override = mat
	get_parent().add_child(line)
	line.global_position = (from + to) * 0.5
	if from.distance_to(to) > 0.1:
		line.look_at(to)
	get_tree().create_timer(0.15, false).timeout.connect(line.queue_free)


## Turned to stone: can't move or hit for a few seconds.
func petrify(seconds: float) -> void:
	if is_down():
		return
	_stone = seconds
	_windup = 0.0
	_set_stone(true)


func is_stone() -> bool:
	return _stone > 0.0


func _set_stone(on: bool) -> void:
	if not on:
		_stone = 0.0
	var grey: StandardMaterial3D = null
	if on:
		grey = StandardMaterial3D.new()
		grey.albedo_color = Color(0.5, 0.5, 0.52, 0.9)
		grey.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		m.material_overlay = grey
	if model and model.anim:
		model.anim.speed_scale = 0.0 if on else 1.0


## A minion with nobody to fight stays near you.
func _follow(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if p == null:
		_move(Vector3.ZERO, delta)
		return
	var to := p.global_position - global_position
	if to.length() > 30.0 and p.get("car") == null:
		global_position = p.global_position + p.global_basis.z * 2.5 + Vector3.UP * 0.3
		velocity = Vector3.ZERO
		return
	to.y = 0.0
	_move(to.normalized() * run_speed if to.length() > 4.0 else Vector3.ZERO, delta)
