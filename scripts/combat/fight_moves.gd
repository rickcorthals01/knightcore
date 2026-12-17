class_name FightMoves
extends RefCounted
## How one enemy fights (GDD §40.5-40.7): wait for his turn, warn, strike, and then he's open for a moment.
## NPC runs tick() while it's fighting. What each kind does is in STYLES.

enum Step { READY, WARN, RUSH, HOP, OPEN }

## Seconds of warning before it lands, and how long he's open after (longer when he misses).
const WARN := {"quick": 0.5, "heavy": 0.9, "leap": 1.2, "charge": 1.2, "bolt": 0.9}
const OPEN := {"quick": 0.5, "heavy": 1.0, "leap": 1.2, "charge": 1.2, "bolt": 0.8}
const MISSED := 0.35
const POWER := {"quick": 1.0, "heavy": 2.0, "leap": 1.5, "charge": 1.5, "bolt": 1.0}
## The next swing in a row comes sooner.
const FOLLOW := {"quick": 0.36, "heavy": 0.75}
## Where the others wait.
const RING := 4.0
const NOTICE := 9.0

## attacks: one of these rows each time. guard: how often he blocks (1 = 3 in 10). tough: punches don't stop
## his swing. boss: counts for two. back: jumps away after a swing. stuck: a miss costs him extra. armour: hits
## from the front do half. prowl: keeps his distance until he attacks.
const STYLES := {
	"person": {"attacks": [["quick"]], "guard": 1.0},
	"templar": {"attacks": [["quick"], ["quick"], ["quick"], ["heavy"]], "guard": 2.2},
	"captain": {"attacks": [["quick", "quick", "heavy"]], "guard": 1.4},
	"goblin": {"attacks": [["quick"]], "guard": 0.4, "back": true},
	"orc": {"attacks": [["heavy"]], "guard": 0.0, "tough": true, "stuck": 1.0},
	"thug": {"attacks": [["quick", "quick"]], "guard": 0.6},
	"boxer": {"attacks": [["quick"], ["quick", "quick"], ["heavy"]], "guard": 1.0},
	"boss": {"attacks": [["quick"], ["quick", "quick"], ["heavy"]], "guard": 1.0, "boss": true, "tough": true},
	"caster": {"attacks": [["bolt"]], "guard": 0.0, "boss": true},
	"beast": {"attacks": [["quick"]], "guard": 0.0},
	"big_beast": {"attacks": [["heavy"]], "guard": 0.0, "tough": true},
	"brood": {"attacks": [["heavy"], ["quick"]], "guard": 0.0, "tough": true, "boss": true},
	"wolf": {"attacks": [["leap"]], "guard": 0.0, "prowl": true},
	"boar": {"attacks": [["charge"]], "guard": 0.0},
	"tusker": {"attacks": [["charge"]], "guard": 0.0, "tough": true, "armour": true, "boss": true},
	"spit": {"attacks": [["bolt"]], "guard": 0.0},
}
const STYLE_OF := {"templar": "templar", "goblin": "goblin", "orc": "orc", "squat_thug": "thug", "mildred": "caster",
	"morwen": "boss", "loverboy": "boss", "hospital_guard": "boxer",
	"wolf": "wolf", "boar": "boar", "white_boar": "boar", "tusker": "tusker", "broodmother": "brood",
	"crocodile": "big_beast", "demon": "big_beast", "leadhead": "big_beast",
	"puddle": "spit", "elemental": "spit", "big_elemental": "spit", "slug": "spit", "succubus": "spit"}

const LEAP_SPEED := 10.5
const LEAP_TIME := 0.5
const CHARGE_SPEED := 12.5
const CHARGE_TIME := 1.25
const CRASH_STUN := 2.5

var n: NPC
var step := Step.READY
var attack := ""
## A swing from the last warning landed on someone (the tests look at this).
var hits := 0
var swings := 0

var _time := 0.0
var _warn := 0.5
var _rest: Array = []  # the swings still to come in this row
var _dir := Vector3.FORWARD
var _hit_someone := false
var _side := 1.0
var _left := false
var _glinted := false
var _tween: Tween


func _init(who: NPC) -> void:
	n = who
	_side = 1.0 if randf() < 0.5 else -1.0


func style_name() -> String:
	if n.fight_style != "":
		return n.fight_style
	if n.form != "":
		return STYLE_OF.get(n.form, "beast")
	return STYLE_OF.get(n.npc_id, "person")


func style() -> Dictionary:
	return STYLES[style_name()]


func is_warning() -> bool:
	return step == Step.WARN


func is_busy() -> bool:
	return step != Step.READY


func is_open() -> bool:
	return step == Step.OPEN


## The last part of a warning, when he no longer turns with you.
func is_committed() -> bool:
	return step == Step.RUSH or (step == Step.WARN and _time < _commit())


## Stops whatever he was doing.
func cancel() -> void:
	if step == Step.RUSH:
		_end_rush()
	step = Step.READY
	attack = ""
	_rest.clear()
	_pose_form(0.0, 0.1)


func tick(delta: float) -> void:
	n.next_attack -= delta
	var t := n.target
	var to := t.global_position - n.global_position
	to.y = 0.0
	var dist := to.length()
	match step:
		Step.WARN:
			_time -= delta
			if _time > _commit():
				n._face(t.global_position, delta)
			if not _glinted and _time <= _warn * 0.55 and attack != "quick":
				_glinted = true
				Fights.glint(n, n.weapon_point(), attack != "heavy")
			n._move(Vector3.ZERO, delta)
			if _time <= 0.0:
				_strike(to)
		Step.RUSH:
			_rush(delta)
		Step.HOP:
			_time -= delta
			n.velocity.x = _dir.x * 7.5
			n.velocity.z = _dir.z * 7.5
			_slide(delta)
			n._face(t.global_position, delta)
			if _time <= 0.0:
				_open(0.65)
		Step.OPEN:
			_time -= delta
			n._move(Vector3.ZERO, delta)
			if _time <= 0.0:
				step = Step.READY
				Fights.done(n)
				n.next_attack = maxf(n.next_attack, randf_range(0.7, 1.5))
		_:
			_ready_up(to, dist, delta)


## How long before the blow he stops turning: step aside then and it misses.
func _commit() -> float:
	return 0.35 if attack in ["leap", "charge"] else (0.25 if attack == "heavy" else 0.12)


# --- Before the attack ---------------------------------------------------------------------------

func _ready_up(to: Vector3, dist: float, delta: float) -> void:
	var t := n.target
	n._face(t.global_position, delta)
	var mine := t.is_in_group("player")
	var ranged := n.attack_range > 5.0
	if mine and dist < maxf(NOTICE, n.attack_range + 2.0) and not Fights.ask(n):
		_wait(to, dist, delta, n.attack_range * 0.8 if ranged else RING)
		return
	var what := _what(dist, mine)
	var reach := n.attack_range * 0.85
	if what == "leap":
		reach = 4.4
	elif what == "charge":
		reach = 9.0
	if dist > reach:
		_walk(to.normalized(), n.run_speed * 0.8, delta)
		return
	if what == "leap" and dist < 2.6 and n.next_attack > 0.0:  # a wolf backs off first
		_sidle(to, -0.8, delta)
		return
	if style().get("prowl", false) and mine and n.next_attack > 0.0:
		_sidle(to, 0.0, delta)
		return
	n._move(Vector3.ZERO, delta)
	if n.next_attack > 0.0 or n._too_high(t):
		return
	var behind := mine and Fights.behind(n)
	var warn: float = WARN[what] + (Fights.BEHIND if behind else 0.0)
	var row: Array = _choice_row if mine and not _choice_row.is_empty() and _choice_row[0] == what else [what]
	var longer := 0.0
	for next: String in row.slice(1):
		longer += FOLLOW[next]
	if mine and not Fights.book(warn, longer):
		return
	_rest = row.slice(1)
	_begin(what, warn)
	if behind:
		t.call("warned_of", n)
		n.grunt(true)


## What he'd do from here. Against others than you, everyone keeps to simple swings.
func _what(dist: float, mine: bool) -> String:
	var first: String = style().attacks[0][0]
	if not mine:
		return "heavy" if first == "heavy" else "quick"
	if first == "charge" and dist < 3.0:
		return "quick"  # too close to run: a jab with the tusks
	if _choice_row.is_empty():
		_choice_row = style().attacks.pick_random()
	return _choice_row[0]


## The row of swings he picked; kept until he uses it, so he doesn't change his mind every frame.
var _choice_row: Array = []


func _walk(way: Vector3, speed: float, delta: float) -> void:
	n._check_stuck(delta)  # someone in the way: step round them
	if n._detour_time > 0.0:
		way = (way + way.cross(Vector3.UP) * n._detour_side * 1.5).normalized()
	n._move(way * speed, delta)


## Round you with his face to you; towards: closer (+) or back (-).
func _sidle(to: Vector3, towards: float, delta: float) -> void:
	var way := (to.normalized() * towards + to.normalized().cross(Vector3.UP) * _side).normalized()
	for o: Node in n.get_tree().get_nodes_in_group("fighters"):  # keep apart
		if o != n and o is NPC:
			var away := n.global_position - (o as Node3D).global_position
			away.y = 0.0
			if away.length() < 1.6 and away.length() > 0.01:
				way += away.normalized() * 0.8
	var was := n.global_position
	n.facing_kept = true
	n._move(way.normalized() * 1.9, delta)
	n.facing_kept = false
	if n.global_position.distance_to(was) < 0.3 * delta:
		_stuck += delta
		if _stuck > 0.3:
			_side = -_side
			_stuck = 0.0
	else:
		_stuck = 0.0
	if randf() < delta * 0.12:
		_side = -_side


var _stuck := 0.0


## Not his turn: stands off, circles, shouts now and then.
func _wait(to: Vector3, dist: float, delta: float, ring: float) -> void:
	if dist > ring + 1.5:
		_walk(to.normalized(), n.run_speed * 0.8, delta)
		return
	_sidle(to, clampf((dist - ring) * 0.8, -1.2, 1.2), delta)
	if randf() < delta * 0.07:
		Sfx.play("taunt", n.global_position + Vector3.UP, n.voice_pitch())


# --- The attack ----------------------------------------------------------------------------------

func _begin(what: String, warn: float) -> void:
	step = Step.WARN
	attack = what
	_choice_row = []
	_warn = warn
	_time = warn
	_glinted = false
	_hit_someone = false
	swings += 1
	Fights.keep(n)
	if n.form == "":
		n._punch_time = warn + 0.45
		if what == "heavy":
			n.model.play("slash", 0.12, n.heavy_impact() / warn, true)
		elif what == "bolt":
			n.model.play("cast" if n.model.anim.has_animation("cast") else "jab_right", 0.1, 0.32 / warn if n.model.anim.has_animation("cast") else NPC.PUNCH_IMPACT / warn, true)
		elif n.sword:  # (the filmed sword clips are for your own arms: they have no legs)
			n.model.play("slash", 0.1, n.heavy_impact() / warn, true)
		else:
			n.model.play("jab_left" if _left else "jab_right", 0.08, NPC.PUNCH_IMPACT / warn, true)
			_left = not _left
	else:
		_pose_form(1.0 if what == "quick" else 1.7, warn * 0.6)
	if what != "quick":
		n.grunt()


## Animals show it with their whole body: they lean back and down.
func _pose_form(much: float, seconds: float) -> void:
	var f := n._form_node
	if n.form == "" or not is_instance_valid(f) or not f.is_inside_tree():
		return
	if _tween:
		_tween.kill()
	_tween = f.create_tween().set_parallel()
	var low := attack == "leap"
	_tween.tween_property(f, "position", Vector3(0.0, 0.0, 0.22 * much), seconds)
	_tween.tween_property(f, "rotation:x", (-0.1 if low or attack == "charge" else 0.2) * much, seconds)
	_tween.tween_property(f, "scale:y", n.form_height * (0.75 if low and much > 0.0 else 1.0), seconds)


func _strike(to: Vector3) -> void:
	Fights.keep(n)
	if attack in ["leap", "charge"]:
		_dir = -n.global_basis.z
		_dir.y = 0.0
		_dir = _dir.normalized()
		_time = LEAP_TIME if attack == "leap" else CHARGE_TIME
		step = Step.RUSH
		if n.target is CollisionObject3D:
			n.add_collision_exception_with(n.target)
		_pose_form(0.0, 0.08)
		if attack == "leap":
			n.velocity.y = 2.6
		return
	var landed := n._land_attack(POWER[attack], attack)
	if step != Step.WARN:
		hits += 1
		return  # you parried it: he sees stars now
	if landed:
		hits += 1
		_hit_someone = true
	if n.form != "":
		_pose_form(0.0, 0.2)
	if not _rest.is_empty():
		var next: String = _rest.pop_front()
		if to.length() < n.attack_range + 1.6:
			if to.length() > n.attack_range * 0.8:
				n.velocity += to.normalized() * 3.5  # a step after you
			_begin(next, FOLLOW[next])
			return
	_rest.clear()
	if style().get("back", false):
		step = Step.HOP
		_time = 0.28
		_dir = -to.normalized() if to.length() > 0.05 else n.global_basis.z
		n._punch_time = 0.0
		if n.is_on_floor():
			n.velocity.y = 2.2
		return
	var rest: float = OPEN[attack]
	if not landed and attack != "bolt":
		rest += MISSED + float(style().get("stuck", 0.0))
		if style().has("stuck"):  # his weapon sits in the ground
			n._punch_time = rest
			n.hold_low()
			Sfx.play("crash", n.global_position, 1.3, -6.0)
	_open(rest)


func _open(seconds: float) -> void:
	step = Step.OPEN
	_time = seconds


## A wolf's jump or a boar's run: straight on, whoever stands there.
func _rush(delta: float) -> void:
	_time -= delta
	var speed := LEAP_SPEED if attack == "leap" else CHARGE_SPEED
	n.velocity.x = _dir.x * speed
	n.velocity.z = _dir.z * speed
	var crashed := _slide(delta)
	var t := n.target
	var to := t.global_position - n.global_position
	if not _hit_someone and Vector2(to.x, to.z).length() < (1.15 if attack == "leap" else 1.3) + n.width() and absf(to.y) < 1.8:
		_hit_someone = true
		hits += 1
		n.hit_target(POWER[attack], attack, _dir * (4.0 if attack == "leap" else 8.0) + Vector3.UP * 1.5)
		if step != Step.RUSH:
			return  # parried
		if attack == "leap":
			_time = minf(_time, 0.08)
	if crashed and attack == "charge":
		_end_rush()
		step = Step.READY
		n.velocity = -_dir * 3.0
		Sfx.play("crash", n.global_position)
		Fights.done(n)
		n.stun(CRASH_STUN)
		return
	if _time <= 0.0:
		_end_rush()
		_open(float(OPEN[attack]) + (0.0 if _hit_someone else MISSED))


func _end_rush() -> void:
	if is_instance_valid(n.target) and n.target is CollisionObject3D:
		n.remove_collision_exception_with(n.target)
	n.velocity.x *= 0.3
	n.velocity.z *= 0.3


## Moves on its own speed. True: ran into something solid.
func _slide(delta: float) -> bool:
	if not n.is_on_floor():
		n.velocity.y -= n._gravity * delta
	var way := Vector3(n.velocity.x, 0, n.velocity.z)
	n.move_and_slide()
	var was := n.global_position
	n._step_up(way)
	if n.global_position != was:
		return false
	for i in n.get_slide_collision_count():
		var c := n.get_slide_collision(i)
		if absf(c.get_normal().y) < 0.6 and c.get_normal().dot(way.normalized()) < -0.55 and not c.get_collider() is CharacterBody3D:
			return true
	return false
