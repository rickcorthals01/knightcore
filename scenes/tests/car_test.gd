extends Node
## Automated test for the car (Phase 10), in Smalltowne: keys, getting in and out, driving,
## braking and reversing, steering, fuel and the pumps, the fuel can, crashes, breaking down,
## Globby's repairs, running people over, stealing, the drive-through and headlights.
##   godot --headless --path . --fixed-fps 60 res://scenes/tests/car_test.tscn
## Prints PASS/FAIL per check and exits with the number of failures.

var _fails := 0
var _town: Node3D
var _player: CharacterBody3D
var _car: Car


func _ready() -> void:
	GameState.set_flag("made_character", true)
	GameState.set_flag("has_car_keys", false)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.day = 2
	_stage(Clock.Stage.MIDDAY)
	RoadEvents.enabled = false
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(_town)
	_player = _town.get_node("Player")
	_car = _town.get_node("StarterCar")
	await _frames(90)
	await _parked()
	await _keys_and_seat()
	await _driving()
	await _fuel()
	await _crashes()
	await _people()
	await _stealing()
	await _drive_through()
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


func _parked() -> void:
	# Smalltowne's cars (the City's wait, frozen, up the road until it loads).
	var cars := get_tree().get_nodes_in_group("cars").filter(func(c: Car) -> bool: return not String(c.name).begins_with("City"))
	_check("4 parked cars in Smalltowne (got %d)" % cars.size(), cars.size() == 4)
	var bad := cars.filter(func(c: Car) -> bool: return c.global_basis.y.y < 0.95 or c.linear_velocity.length() > 0.2 or c.global_position.y < -0.2 or c.global_position.y > 0.6)
	_check("they sit still on their wheels (%s)" % ", ".join(bad.map(func(c: Car) -> String: return c.name)), bad.is_empty())
	_check("your car is parked by the Tavern", _car.global_position.distance_to(Vector3(22, 0, 12.25)) < 1.5)
	_check("the other three are anyone's (stealable)", cars.filter(func(c: Car) -> bool: return c.keys_flag == "").size() == 3)


func _keys_and_seat() -> void:
	await _stand_by(_car)
	_car.can_interact(_player)
	_check("no keys: your car is locked", _car.prompt == "Locked")
	_car.interact(_player)
	_check("  and you stay outside", _player.car == null)
	GameState.set_flag("has_car_keys", true)
	_car.can_interact(_player)
	_check("with the keys: Drive", _car.prompt == "Drive")
	_car.interact(_player)
	await _frames(5)
	_check("you're in the driver's seat", _player.car == _car and _player.get_parent() == _car.seat)
	var cam: Camera3D = get_viewport().get_camera_3d()
	var eye := _car.to_local(cam.global_position)
	_check("the view is from inside the car (%s)" % eye.snapped(Vector3.ONE * 0.01), absf(eye.x) < 0.8 and eye.y > 0.9 and eye.y < 1.4 and absf(eye.z) < 1.0)
	var look := _car.global_basis.inverse() * -cam.global_basis.z
	_check("looking out of the windscreen", look.z > 0.9)
	_check("can't punch while driving", not _player.combat._can_fight())


func _driving() -> void:
	var start := _road(225, 20.0)
	_car.place(start, _yaw(225))
	await _frames(20)
	var fuel0 := _car.fuel
	await _hold(["move_forward"], 3.0)
	var v := _car.speed()
	_check("accelerates (%.1f m/s after 3 s)" % v, v > 9.0)
	var used := fuel0 - _car.fuel
	_check("uses fuel: a full tank is about 10 min (%.4f in 3 s)" % used, used > 0.003 and used < 0.0055)
	# Top speed: from a running start, so it fits on the road.
	_car.place(_road(225, 15.0), _yaw(225))
	await _frames(5)
	_car.linear_velocity = Smalltowne_dir(225) * 18.0
	_car._prev_velocity = _car.linear_velocity
	Input.action_press("move_forward")
	await _seconds(2.5)
	v = _car.speed()
	_check("top speed of a heavy old car (%.1f m/s)" % v, v > 18.0 and v <= Car.MAX_SPEED + 1.0)
	Input.action_release("move_forward")
	Input.action_press("move_back")
	var stop_time := 0.0
	while _car.speed() > 0.5 and stop_time < 8.0:
		await get_tree().physics_frame
		stop_time += 1.0 / 60.0
	_check("brakes hard: stops from top speed in under 3.5 s (%.1f s)" % stop_time, stop_time > 0.8 and stop_time < 3.5)
	_check("  braking isn't a crash (health %.0f)" % _car.health, _car.health == 100.0)
	await _seconds(2.0)
	Input.action_release("move_back")
	_check("then reverses (%.1f m/s)" % _car.speed(), _car.speed() < -1.5)
	# Steering.
	_car.place(_road(225, 20.0), _yaw(225))
	await _frames(20)
	await _hold(["move_forward"], 1.5)
	var yaw0 := _car.global_rotation.y
	await _hold(["move_forward", "move_left"], 1.5)
	var turned := rad_to_deg(angle_difference(yaw0, _car.global_rotation.y))
	_check("steers left (%.0f°)" % turned, turned > 20.0)
	_check("stays on its wheels", _car.global_basis.y.y > 0.9)
	_car.repair()  # the turn may end in the park hedge
	# Handbrake.
	_car.place(_road(225, 20.0), _yaw(225))
	await _frames(10)
	await _hold(["move_forward"], 2.5)
	var before := _car.speed()
	await _hold(["jump"], 1.0)
	_check("handbrake slows you (%.1f -> %.1f)" % [before, _car.speed()], _car.speed() < before - 3.0)


func _fuel() -> void:
	_car.place(_road(225, 20.0), _yaw(225))
	_car.fuel = 0.0
	await _frames(10)
	await _hold(["move_forward"], 2.0)
	_check("out of fuel: won't go (%.1f m/s)" % _car.speed(), _car.speed() < 1.0)
	# Get out.
	_player.exit_car()
	await _frames(5)
	_check("you get out beside the car", _player.car == null and _player.get_parent() == _town \
		and _player.global_position.distance_to(_car.global_position) < 3.0 and not _player.get_node("CollisionShape3D").disabled)
	_car.can_interact(_player)
	_check("no refuelling from the car itself", _car.prompt == "Drive")
	# The pump: park by it and fill up.
	var pump: FuelPump = _town.find_children("Pump*", "FuelPump", true, false)[0]
	var gas: Node3D = _town.get_node("NorthWestRoad/GasStation")
	_town.get_node("BlueCar").place(gas.to_global(Vector3(-6, 0.2, 7)), 0.0)  # out of the way
	_car.place(pump.global_position + gas.global_basis.x * 2.4 + Vector3.UP * 0.1, gas.global_rotation.y)
	await _frames(30)
	PlayerStats.money = 100
	var price := _car.refuel_price()
	pump.interact(_player)
	_check("refuel at the pump: full (%.2f), paid %d silver" % [_car.fuel, price], _car.fuel > 0.99 and PlayerStats.money == 100 - price and price <= 30)
	# Too far from the pump: no fuel.
	_car.fuel = 0.5
	_car.place(pump.global_position + gas.global_basis.x * 7.0 + Vector3.UP * 0.1, gas.global_rotation.y)
	await _frames(30)
	pump.interact(_player)
	_check("  a car parked away from the pump isn't filled", _car.fuel < 0.6)
	_car.fuel = 1.0
	pump.interact(_player)
	_check("  a full tank costs nothing more", PlayerStats.money == 100 - price)
	var shop := _town.get_node("NorthWestRoad/GasStation/GasShop").find_children("*", "ShopCounter", true, false)
	_check("the gas station shop sells crisps, smokes, beer", shop.size() == 1 \
		and (shop[0] as ShopCounter).shop.stock == ["crisps", "silk_road_smokes", "beer"])


func _crashes() -> void:
	_car.interact(_player)
	await _frames(3)
	# Into the front of MysticalEast at about 50 km/h.
	_car.place(Vector3(-19, 0.3, -2.0), -PI * 0.5)
	await _frames(15)
	_car.linear_velocity = Vector3(-14, 0, 0)
	_car._prev_velocity = _car.linear_velocity
	Input.action_press("move_forward")
	await _seconds(1.5)
	Input.action_release("move_forward")
	_check("crashing dents it (health %.0f)" % _car.health, _car.health < 95.0 and _car.health > 0.0)
	_car.take_damage(1000.0)
	_check("enough damage: broken down", _car.is_broken())
	_car.place(_road(225, 20.0), _yaw(225))
	await _frames(10)
	await _hold(["move_forward"], 2.0)
	_check("  won't drive (%.1f m/s)" % _car.speed(), _car.speed() < 1.0)
	_check("  smokes", _car._smoke.emitting)
	# Globby's patches it up.
	_player.exit_car()
	var bay: RepairBay = _town.get_node("NorthWestRoad/Globbys/RepairBay")
	_car.place(bay.global_position + bay.global_basis.z * 5.0 + Vector3.UP * 0.3, bay.global_rotation.y)
	await _frames(20)
	PlayerStats.money = 100
	bay.interact(_player)
	_check("Globby's repairs it for %d silver" % Car.FULL_REPAIR_PRICE, _car.health == 100.0 and PlayerStats.money == 100 - Car.FULL_REPAIR_PRICE)
	_check("  no more smoke", (await _frames(2)) == null and not _car._smoke.emitting)


func _people() -> void:
	var npc: NPC = null
	for n: NPC in get_tree().get_nodes_in_group("npcs"):
		if n.npc_id.begins_with("townsperson"):
			npc = n
			break
	npc.global_position = _road(225, 45.0) + Vector3.UP * 0.1
	npc.velocity = Vector3.ZERO
	_car.interact(_player)
	await _frames(3)
	_car.place(_road(225, 25.0), _yaw(225))
	await _frames(10)
	_car.linear_velocity = Smalltowne_dir(225) * 12.0
	_car._prev_velocity = _car.linear_velocity
	Input.action_press("move_forward")
	await _seconds(2.5)
	Input.action_release("move_forward")
	_check("running someone over knocks them down", npc.state == NPC.State.DOWN or npc.state == NPC.State.GETTING_UP or npc.is_down())
	_check("  townsfolk survive", npc.state != NPC.State.DEAD)
	_check("  the car drives on through (%.1f m/s)" % _car.speed(), _car.speed() > 6.0)
	_check("  barely a scratch on the car (%.0f)" % _car.health, _car.health > 90.0)


func _stealing() -> void:
	_player.exit_car()
	var red: Car = _town.get_node("RedCar")
	await _stand_by(red)
	red.can_interact(_player)
	_check("someone else's car: Steal", red.prompt == "Steal")
	red.interact(_player)
	await _frames(10)
	_check("  breaking in takes a moment", _player.car == null)
	await _seconds(Car.STEAL_TIME + 0.3)
	_check("  then you're driving it", _player.car == red and red.stolen)
	_player.exit_car()
	red.can_interact(_player)
	_check("  it's yours now: Drive", red.prompt == "Drive")


func _drive_through() -> void:
	await _stand_by(_car)
	_car.interact(_player)
	await _frames(3)
	_car.place(Vector3(-10.25, 0.3, -30.5), 0.0)  # in the lane, heading south past the window
	await _frames(30)
	_check("stopped at the window: 'Order'", _car.inside_prompt() == "Order")
	_check("  E opens MagicBurger", _car.use_from_inside(_player) and _player.get_node("ShopUI").visible \
		and _player.get_node("ShopUI")._shop.venue == "magicburger")
	var ui := _player.get_node("ShopUI")
	var rows := func() -> Array: return ui._rows.get_children().filter(func(r: Node) -> bool: return not r.is_queued_for_deletion()).map(func(r: Node) -> String: return (r.get_child(0).get_child(1) as Label).text)
	_check("  it sells the Car Burger", "Car Burger" in rows.call())
	PlayerStats.money = 25
	_check("  10 silver", ui.buy("car_burger") and PlayerStats.money == 15 and Inventory.count("car_burger") == 1)
	ui.close()
	ui.open(ui_shop())
	_check("  at the counter inside: no Car Burger", rows.call() == ["Magic Burger"])
	_player.get_node("ShopUI").close()
	get_tree().paused = false
	await _frames(3)
	await _car_burger()
	_car.place(_road(225, 20.0), _yaw(225))
	await _frames(10)
	_check("away from the window: E gets you out", not _car.use_from_inside(_player))
	_stage(Clock.Stage.NIGHT)
	await _frames(3)
	_check("headlights on at night", _car._lights.all(func(l: SpotLight3D) -> bool: return l.visible))
	_stage(Clock.Stage.MIDDAY)
	await _frames(3)
	_check("  off in the day", _car._lights.all(func(l: SpotLight3D) -> bool: return not l.visible))
	_player.exit_car()


## Drives flat out without and with the burger, on the long straight out of town.
func _car_burger() -> void:
	var plain := _car.top_speed()
	QuickSlots.slots[0] = "car_burger"
	var press := InputEventAction.new()
	press.action = "quick_slot_1"
	press.pressed = true
	Input.parse_input_event(press)
	await _seconds(2.5)
	_check("  you eat it while driving", Buffs.has("car_burger") and Inventory.count("car_burger") == 0)
	_check("  the car is 50%% faster (%.0f -> %.0f m/s)" % [plain, _car.top_speed()], is_equal_approx(_car.top_speed(), plain * 1.5))
	Buffs.advance(61.0)
	_check("  for 1 minute", is_equal_approx(_car.top_speed(), plain))
	var went: Array[float] = []
	for burger: bool in [false, true]:
		if burger:
			Buffs.add("car_burger")
		_car.place(_road(225, 20.0), _yaw(225))
		await _frames(10)
		await _hold(["move_forward"], 2.5)
		went.append(_car.speed())
	_check("  you feel it on the road (%.1f -> %.1f m/s)" % [went[0], went[1]], went[1] > went[0] * 1.2)
	Buffs.remove_all("car_burger")
	await _in_the_seat()


func ui_shop() -> ShopData:
	return load("res://data/shops/magicburger.tres")


# --- Helpers ------------------------------------------------------------------------------------

func _stand_by(c: Car) -> void:
	if _player.car:
		_player.exit_car()
	_player.global_position = c.global_transform * Vector3(1.6, 0.3, 0)
	_player.velocity = Vector3.ZERO
	await _frames(3)


static func Smalltowne_dir(a: float) -> Vector3:
	var r := deg_to_rad(a)
	return Vector3(sin(r), 0, -cos(r))


func _road(a: float, r: float) -> Vector3:
	return Smalltowne_dir(a) * r + Vector3.UP * 0.3


## The car's yaw so its front (+Z) points along compass angle a.
func _yaw(a: float) -> float:
	var d := Smalltowne_dir(a)
	return atan2(d.x, d.z)


func _stage(s: Clock.Stage) -> void:
	Clock.stage = s
	Clock.stage_time = Clock.STAGE_LENGTH * 0.5


func _hold(actions: Array, seconds: float) -> void:
	for a: String in actions:
		Input.action_press(a)
	await _seconds(seconds)
	for a: String in actions:
		Input.action_release(a)


func _seconds(s: float) -> void:
	for i in int(s * 60.0):
		await get_tree().physics_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(label: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		_fails += 1


## Beer, a burger and a smoke at the wheel: you see your hand, and it's gone again after.
func _in_the_seat() -> void:
	var arms: Node3D = _player._arms
	_check("  your hands are on the wheel (out of sight)", _player.car != null and not arms.visible)
	for id: String in ["beer", "magic_burger", "silk_road_smokes"]:
		Inventory.add(id)
		var had := Inventory.count(id)
		QuickSlots.slots[1] = id
		_player.use_quick_slot(1)
		await _seconds(0.5)
		var seen := arms.visible
		await _seconds(Database.get_item(id).use_time + 0.3)
		_check("  %s in the car" % id, seen and not arms.visible and Inventory.count(id) == had - 1 and Buffs.has(Database.get_item(id).buff_id))
	# The 11th beer at full speed: you black out, and the car has stopped.
	while Buffs.count("beer") < Consumption.VOMIT_BEER - 1:
		Buffs.add("beer")
	Inventory.add("beer")
	QuickSlots.slots[1] = "beer"
	_car.place(_road(225, 20.0), _yaw(225))
	await _hold(["move_forward"], 2.0)
	var fast := _car.speed()
	_player.use_quick_slot(1)
	for i in 1200:
		await _frames(1)
		if not _player.is_using_item:
			break
	_check("  the 11th beer at %.0f m/s: blacked out, the car stopped (%.1f), still in it" % [fast, _car.speed()], fast > 5.0 and absf(_car.speed()) < 1.0 and _player.car == _car and not _player.is_using_item)
	Buffs.remove_all("hangover")
	_stage(Clock.Stage.MIDDAY)
	await _frames(5)
