class_name SwampLife
extends Node
## The Mud Swamps' rules (GDD §33.2): mud slows you down, deep water swallows you (some Health, and you're
## back where you last stood firm), crocodiles stay in their water, and frogs go silent near danger.

const SINKING_COSTS := 10.0
const CROC_SEES := 16.0
const DANGER := 30.0
## Animals that swim walk on this layer: an invisible floor just under the water.
const SWIM_LAYER := 1 << 8

var zone: MudSwamps
var last_firm := Vector3.ZERO
var sinking := false
var in_mud := false
var _who: Node3D
var _timer := 0.0


func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	_who = player
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.3
		_crocodiles(player)
		_frogs()
	var car := player.get("car") as Node3D
	var body := car if car else player
	var p := SwampLand.to_map(body.global_position)
	if not SwampLand.BOUNDS.has_point(p) or player.get("is_dead"):
		_mud(false)
		return
	var under := SwampLand.level(p, SwampLand.WATER).y - body.global_position.y
	if sinking:
		player.set("velocity", (player.get("velocity") as Vector3) * Vector3(0.6, 0.0, 0.6) + Vector3(0, -1.2, 0))
		return
	var low := body.global_position.y - SwampLand.spot(p).y < 0.6
	var above := -SwampLand.water_depth(p)
	var standing: bool = car != null or (player as CharacterBody3D).is_on_floor()
	_mud(car == null and low and above < 0.3)
	if standing and low and above > 0.1:
		last_firm = SwampLand.spot(p, 0.3)
	if under > SwampLand.SINK:
		_sink(player)


func _mud(on: bool) -> void:
	if on == in_mud or _who == null:
		return
	in_mud = on
	_who.set("wading", maxi(int(_who.get("wading")) + (1 if on else -1), 0))


func _sink(player: Node3D) -> void:
	sinking = true
	var hud := player.get_node_or_null("HUD")
	if hud:
		await hud.fade_out(0.9)
	if not is_instance_valid(player):
		return
	var back := last_firm if last_firm != Vector3.ZERO else SwampLand.spot(Vector2(230, 10), 0.3)
	var streamer := get_tree().get_first_node_in_group("region_streamer") as RegionStreamer
	if streamer:
		streamer._put(player, back, player.rotation.y)
	else:
		player.global_position = back
	var cost := minf(SINKING_COSTS, PlayerStats.health - 1.0)  # (it never kills you)
	if cost > 0.0:
		PlayerStats.take_damage(cost, true)
	sinking = false
	if hud:
		hud.notify("You sank.")
		await hud.fade_in(0.6)


## Crocodiles only go for you when you're in or right by the water, and never leave it.
func _crocodiles(player: Node3D) -> void:
	var p := SwampLand.to_map(player.global_position)
	var near_water := SwampLand._at(SwampLand.deep, p) < 3.5 and player.global_position.y < SwampLand.level(p, SwampLand.WATER + 1.6).y
	for g: Array in zone.crowd.groups:
		if not (g[0] as String).begins_with("crocs"):
			continue
		for n: Variant in zone.crowd.people.get(g[0], []):
			if not is_instance_valid(n) or (n as NPC).is_down():
				continue
			var croc := n as NPC
			var at := SwampLand.to_map(croc.global_position)
			var ashore := SwampLand.water_depth(at) < 0.3
			var wants := near_water and not ashore and croc.global_position.distance_to(player.global_position) < CROC_SEES
			if wants:
				croc.aggressive = true
				if croc.state == NPC.State.WALK_HOME:
					croc.state = NPC.State.IDLE  # (so it looks up)
			elif croc.aggressive or croc.state == NPC.State.FIGHT or ashore:
				croc.calm_down()
				croc._home = SwampLand.afloat(g[1], 0.1)
				if croc.state in [NPC.State.IDLE, NPC.State.FIGHT]:
					croc.state = NPC.State.WALK_HOME


func _frogs() -> void:
	var dangers: Array = get_tree().get_nodes_in_group("fighters").filter(func(n: Node) -> bool: return n is NPC and (n as NPC).team == "hostile" and not (n as NPC).is_down())
	for f: SwampCritter in zone.frogs:
		f.silent = dangers.any(func(n: NPC) -> bool: return n.global_position.distance_to(f.global_position) < DANGER)


func _exit_tree() -> void:
	_mud(false)
