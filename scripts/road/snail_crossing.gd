class_name SnailCrossing
extends RoadEvent
## A giant snail crosses the road, very slowly, and someone has brought a picnic. Wait for it and he shares
## his beer. Next time it got 20 metres further.

const WAIT := 12.0  # seconds near it before he counts you as one of his

var snail: RoadSnail
var barnaby: NPC
var _greeted := false
var _waited := 0.0
var _cheered := false


func build() -> void:
	GameState.set_flag("snail_beer", false)
	snail = RoadSnail.new()
	snail.event = self
	snail.dir = -float(way)  # from the picnic's side to the other
	snail.u = -2.6 * snail.dir
	add_child(snail)
	parked_car(-18.5, 5.4, Color(0.55, 0.16, 0.12), 0.06)
	barnaby = People.named("barnaby", "Barnaby", {"body": 0, "hair": 1, "hair_color": 4, "beard": 1, "beard_color": 4, "face": 1}, Color(0.75, 0.3, 0.25), Color(0.4, 0.36, 0.28), "res://data/dialogue/road.dialogue")
	barnaby.idle_clip = "sit"
	put_person(barnaby, -10.0, 5.1, 0.0, 0.0)
	barnaby.dialogue_cue = ["snail_first", "snail_second", "snail_again"][mini(visit, 2)]
	_picnic()
	lantern(spot(-14.0, 4.6), Color(1.0, 0.75, 0.3))


func _picnic() -> void:
	var f := RoadPath.forward(s)
	var yaw := atan2(f.x, f.z)
	var k := OrcKit.new(self, "Picnic")
	# The blanket, a basket, two bottles and what he sits on.
	k.put(spot(-12.6, 5.3), yaw)
	k.box(Vector3(0, 0.03, 0), Vector3(2.0, 0.03, 2.4), "red")
	for i in 3:
		k.box(Vector3(0, 0.05, -0.8 + i * 0.8), Vector3(2.0, 0.012, 0.2), "sack")
	k.box(Vector3(0.4, 0.2, 0.5), Vector3(0.5, 0.3, 0.35), "straw")
	k.log_(Vector3(-0.3, 0.05, 0.2), Vector3(-0.3, 0.3, 0.2), 0.05, "yellow")
	k.log_(Vector3(-0.5, 0.05, -0.2), Vector3(-0.5, 0.3, -0.2), 0.05, "yellow")
	k.put(barnaby.global_transform * Vector3(-0.23, 0, 0.4), barnaby.global_rotation.y)  # the clip sits him back there
	k.log_(Vector3(-0.4, 0.27, 0), Vector3(0.4, 0.27, 0), 0.27, "dark", -1.0, 9)
	if visit > 0:  # he's brought his tent
		k.put(spot(-6.5, 7.4), yaw)
		for x: float in [-1.0, 1.0]:
			k.sheet(Vector3(x * 1.1, 0, -1.4), Vector3(x * 1.1, 0, 1.4), Vector3(0, 1.6, 1.4), Vector3(0, 1.6, -1.4), "blue")
		k.log_(Vector3(0, 0, -1.4), Vector3(0, 1.75, -1.4), 0.04, "wood")
		k.log_(Vector3(0, 0, 1.4), Vector3(0, 1.75, 1.4), 0.04, "wood")
	if visit > 1:  # and founded a village
		var post := spot(-14.8, 6.0)
		k.put(post, yaw)
		k.log_(Vector3.ZERO, Vector3(0, 1.5, 0), 0.06, "dark")
		k.box(Vector3(0, 1.35, 0), Vector3(1.5, 0.6, 0.06), "wood")
		for z: float in [-1.0, 1.0]:
			var l := Label3D.new()
			l.text = "SNAILVILLE\npop. 1"
			l.font_size = 48
			l.pixel_size = 0.0038
			l.modulate = Color(0.12, 0.08, 0.05)
			l.outline_size = 0
			add_child(l)
			l.global_transform = Transform3D(Basis(Vector3.UP, yaw + (0.0 if z > 0.0 else PI)), post + Vector3.UP * 1.35 + f * z * 0.04)
	k.done()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(barnaby):
		return
	var near := distance() < 32.0
	if near and not snail.is_over:
		_waited += delta
	if not _greeted and near:
		_greeted = true
		say(barnaby, ["Don't rush her! She's nearly halfway!", "You again! She's made twenty metres!", "Welcome to Snailville!"][mini(visit, 2)])
	if snail.is_over and not _cheered:
		_cheered = true
		over = true
		if near and _waited > WAIT:
			barnaby.dialogue_cue = "snail_done"
			say(barnaby, "SHE DID IT! Come here! Beer!")
	if barnaby.dialogue_cue == "snail_done" and GameState.get_flag("snail_beer") and not talking():
		barnaby.dialogue_cue = "snail_after"
		Inventory.add("beer")
		tell("Got Beer")


func hear_horn(car: Car) -> void:
	if snail.is_over or car.global_position.distance_to(snail.global_position) > 45.0:
		return
	snail.hiding = 8.0
	say(barnaby, "Now she's shy! That's eight more seconds!")


func remember() -> void:
	GameState.set_flag("road_snail_s", s + 20.0)
	GameState.set_flag("snail_waited", _waited > WAIT)
