class_name HitchWizard
extends RoadEvent
## A wizard who wants a lift. He talks the whole way and pays with an apple. He could have teleported.

## Where he stands so that, sitting (the clip puts him 0.4 m back), he's in the passenger seat; and how big,
## so his head stays under the roof.
const SEAT := Vector3(-0.56, 0.28, -0.11)
const SEAT_SIZE := 0.78
const TALK_EVERY := 11.0
## Said on the way, one by one (first time, second time, later). DRAFT lines.
const CHAT := [
	["I could teleport, you know. But nobody talks to you in there.", "Last time I teleported, my left shoe went to Tuesday.",
		"Is this your car, or just your car now?", "I was married once. She's a lake.", "Hear that rattle? That's your engine asking for help.",
		"I don't trust horses. They know what they are.", "People say I talk too much. Then they get out. While driving."],
	["Gerald gets carsick. Don't brake.", "He was a tax collector. He's happier now.", "We take turns with the window.",
		"Gerald thinks you're too fast. I think you're too slow.", "You can't teleport fruit. Bruises.", "He says your singing is nice. You weren't singing."],
	["Same road, same car, same me. I love this.", "Gerald's on holiday. In a pie. Don't ask.", "I told the other wizards about you. They're jealous.",
		"One day I'll drive. It's forbidden. Still.", "Story one of eleven. There was a moss."],
]
## Said when you pass these, once a trip.
const ABOUT := {
	"tower": "That tower has no stairs. The builder was a wizard.",
	"gas": "Petrol. Old lizards, you know. Very old magic.",
	"monks": "Those monks shout at the sky. The sky shouts back.",
	"well": "There's a well down there. I fell in once. Best year of my life.",
}

var wizard: NPC
var riding: Car
var _greeted := false
var _line := 0
var _wait := 4.0
var _hp := 0.0
var _left_alone := 0.0
var _side := 1.0
var _swapped := 0
var _said: Dictionary = {}
## You wrecked the car with him in it: seconds until he's gone (-1 = you didn't).
var _leaving := -1.0


func build() -> void:
	GameState.set_flag("hitch_answer", "")
	GameState.set_flag("hitch_gives", false)
	GameState.set_flag("hitch_to", "the City" if way > 0 else "Smalltowne")
	wizard = People.named("ignatius", "Ignatius", {"body": 0, "hair": 0, "beard": 1, "beard_color": 4, "face": 2}, Color(0.2, 0.3, 0.55), Color(0.16, 0.22, 0.42), "res://data/dialogue/road.dialogue")
	People._wizard_hat(wizard, Color(0.2, 0.3, 0.55))
	put_person(wizard, 0.0, 5.0, -30.0, 1.0)
	lantern(spot(0.6, 5.8), Color(0.6, 0.45, 1.0))
	_cue()


func _cue() -> void:
	var cue: String = ["hitch_first", "hitch_second", "hitch_again"][mini(visit, 2)]
	wizard.dialogue_cue = cue if player.car else "hitch_on_foot"


func keeps_going() -> bool:
	return riding != null and is_instance_valid(riding)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(wizard):
		riding = null
		over = true
		return
	if riding:
		_ride(delta)
		return
	if over:
		return
	if not talking():
		_cue()
		if str(GameState.get_flag("hitch_answer", "")) == "yes":
			GameState.set_flag("hitch_answer", "")
			if player.car:
				_get_in(player.car)
				return
	if not _greeted and distance() < 32.0:
		_greeted = true
		say(wizard, ["Yoo-hoo! Going my way? Any way?", "My friend! With the car!", "There's my driver!"][mini(visit, 2)])


func _hat(on: bool) -> void:  # there's no room for it in the car
	for c in wizard.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).visible = on


func _get_in(car: Car) -> void:
	riding = car
	met = true
	_hp = car.health
	wizard.remove_from_group("car_talk")
	wizard.set_physics_process(false)
	wizard.velocity = Vector3.ZERO
	wizard._collision.disabled = true
	wizard.reparent(car, false)
	wizard.position = SEAT
	wizard.rotation = Vector3(0, PI, 0)  # people look along -z, the car along +z
	_hat(false)
	wizard._body.scale = Vector3.ONE * SEAT_SIZE
	wizard.model.play("sit", 0.2)


## From the seat out of the car, next to it.
func _get_out() -> void:
	var car := riding
	riding = null
	over = true
	var out := car.global_transform * Vector3(-2.2, 0.2, 0.2)
	wizard.reparent(self, false)
	wizard.rotation = Vector3.ZERO
	wizard.place_at(out, facing(out, car.global_position))
	wizard._collision.disabled = false
	wizard.set_physics_process(true)
	_hat(true)
	wizard._body.scale = Vector3.ONE * wizard.size
	wizard.model.play("idle", 0.2)


func _ride(delta: float) -> void:
	if not is_instance_valid(riding):
		riding = null
		over = true
		return
	s = RoadPath.s_at(riding.global_position)  # he is wherever the car is
	if _leaving >= 0.0:
		_leaving -= delta
		if _leaving <= 0.0:
			_vanish()
		return
	if riding.is_broken() and not talking():
		_leaving = 4.5  # long enough to read it
		say(wizard, "Fine! NOW I'll teleport. But no reward for you!")
		return
	if player.car != riding:
		_left_alone += delta
		if player.global_position.distance_to(riding.global_position) > 90.0 or _left_alone > 120.0:
			_vanish()
		return
	_left_alone = 0.0
	if talking():
		return
	var at := riding.global_position
	if City.distance_to(at) < 60.0 if way > 0 else RoadRegion.in_town(at):
		if absf(riding.speed()) < 1.0:
			_arrive()
		elif not _said.has("here"):
			_said["here"] = true
			say(wizard, "Here's fine! Anywhere you stop is fine!")
		return
	if riding.health < _hp - 1.0:
		_hp = riding.health
		_wait = TALK_EVERY
		say(wizard, ["Was that a person?", "You're supposed to go round those.", "I felt that in my beard."].pick_random())
		return
	_hp = riding.health
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = TALK_EVERY
	var lines: Array = CHAT[mini(visit, 2)]
	var place := _passing()
	if place != "":
		say(wizard, ABOUT[place])
	elif _line < lines.size():
		say(wizard, lines[_line])
		_line += 1


## What you're driving past, if he hasn't said anything about it yet.
func _passing() -> String:
	var at := {"tower": RoadRegion.tower_s(), "gas": RoadEvents.gas_s(), "monks": RoadRegion.monks_s(), "well": ManaRoad.FROM_S}
	for place: String in at:
		if absf(s - float(at[place])) < 130.0 and not _said.has(place):
			_said[place] = true
			return place
	return ""


func _arrive() -> void:
	_get_out()
	GameState.set_flag("hitch_rides", int(GameState.get_flag("hitch_rides", 0)) + 1)
	var cue := "hitch_there"
	if GameState.get_flag("hitch_apple"):
		cue = "hitch_there_gerald" if Inventory.has("apple") else "hitch_there_eaten"
	await (player.get_node("TalkUI") as TalkUI).talk_to(wizard, cue)
	if GameState.get_flag("hitch_gives"):
		GameState.set_flag("hitch_gives", false)
		GameState.set_flag("hitch_apple")
		Inventory.add("apple")
		tell("Got Apple")
	_vanish()


## He could have done this all along.
func _vanish() -> void:
	riding = null
	over = true
	if is_instance_valid(wizard):
		puff(wizard.global_position)
		wizard.queue_free()


func puff(at: Vector3) -> void:
	Sfx.play("poof", at + Vector3.UP)
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 18
	p.lifetime = 0.8
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 2.0
	p.gravity = Vector3(0, 0.6, 0)
	var m := QuadMesh.new()
	m.size = Vector2.ONE * 0.55
	p.mesh = m
	var mat := OrcLook.puff_material().duplicate() as StandardMaterial3D
	mat.albedo_color = Color(0.75, 0.6, 1.0, 0.7)
	p.material_override = mat
	get_parent().add_child(p)
	p.global_position = at + Vector3.UP
	p.emitting = true
	p.finished.connect(p.queue_free)


## He jumps. He's a wizard, so he lands across the road.
func hear_horn(car: Car) -> void:
	if riding:
		if _wait < TALK_EVERY - 2.0:
			_wait = TALK_EVERY
			say(wizard, "Ooh! Again!")
		return
	if over or talking() or _swapped >= 3 or car.global_position.distance_to(wizard.global_position) > 40.0:
		return
	_side = -_side
	puff(wizard.global_position)
	var p := spot(0.0, 5.0 * _side)
	wizard.place_at(p, facing(p, car.global_position))
	puff(p)
	say(wizard, ["AH! I teleported! I hate that!", "AH! Stop doing that!", "AH! My shoes are still over there!"][_swapped])
	_swapped += 1
