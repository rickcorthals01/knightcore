class_name WizardSpells
extends Node
## The Wizard's spells (Phase 26, from Archibald's lessons), cast like weapons from the spell book's
## cycle: Teleport (a blue shot tags a loose thing, a red shot sends it there), Divination (peek at
## someone: stats, bag and a thought), the Fire Stream (hold to pour fire) and Transfigure (an apple
## becomes a chicken). A child of PlayerCombat.

const RANGE := 40.0
const TELEPORT_MANA := 10.0
const DIVINATION_MANA := 20.0
const FLAMES_MANA_PER_SECOND := 15.0
const FLAMES_REACH := 6.0
const FLAMES_DAMAGE_PER_TICK := 6.0
const FLAMES_TICK := 0.2
const TRANSFIGURE_MANA := 30.0
const TAG_COLOR := Color(0.3, 0.55, 1.0)
const SEND_COLOR := Color(1.0, 0.25, 0.2)
const DIVINATION_TIME := 8.0

## Lessons listen to these.
signal teleported(thing: Node3D)
signal divined(who: Node)
signal flamed(target: Node)
signal transfigured(chicken: Node3D)

var combat: PlayerCombat
## What the blue shot tagged (Teleport), waiting for the red shot.
var tagged: Node3D
var flaming := false
var _tick := 0.0
var _flame_mesh: MeshInstance3D
var _panel: PanelContainer
var _panel_text: Label
var _panel_timer := 0.0

const THOUGHTS := [
	"Did I leave the oven on?", "I could really go for a MagicBurger.", "Why is that guy staring at me?",
	"Pigeons are definitely spies.", "I should call my mum.", "If I stand very still, nobody will talk to me.",
	"Is it lunch yet? It feels like lunch.", "I wonder if horses dream. Well. Did.",
]
const PERSON_THOUGHTS := {
	"wizard": "Where did I put my reading glasses? Oh. My face.",
	"skeenus": "That scroll did fall off a cart. Off MY cart. After I pushed it.",
	"roberto": "Does Archibald like me? I think Archibald likes me.",
	"tessa": "...He's kind of cute. NO. Hmp.",
	"pym": "Bro.",
	"rosie": "Ducks! Where are all the ducks?",
	"templar": "Subaru. Subaru. Subaru.",
	"energy_knight": "STAY. ENERGIZED.",
	"king": "Who are all these people?",
}
const BAGS := {
	"templars": ["Subaru keys", "A Templar badge", "Car air freshener"],
	"allies": ["Energy drink", "Sword polish", "A crumpled letter"],
	"town": ["Bread", "3 silver", "A love letter", "Pocket fluff", "A rubber duck"],
}


func _ready() -> void:
	_build_panel()


# --- Casting -----------------------------------------------------------------------------------------

## Left click with a spell in hand.
func cast(kind: String) -> void:
	match kind:
		"teleport":
			_teleport()
		"divination":
			_divine()
		"transfigure":
			_transfigure()


func _ray() -> Dictionary:
	var cam := combat._camera
	var from := cam.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from - cam.global_basis.z * RANGE)
	q.collision_mask = 1 | Mannequin.RAGDOLL_LAYER
	q.exclude = [combat._player.get_rid()]
	return combat._player.get_world_3d().direct_space_state.intersect_ray(q)


func _end_point(ray: Dictionary) -> Vector3:
	var cam := combat._camera
	return ray.position if ray else cam.global_position - cam.global_basis.z * RANGE


## The loose thing a collider belongs to (it or a parent in "teleportable"), or null.
static func teleportable_of(o: Object) -> Node3D:
	var n := o as Node
	while n != null:
		if n.is_in_group("teleportable") and n is Node3D:
			return n
		n = n.get_parent()
	return null


func _hud() -> Node:
	return combat._player.get_node("HUD")


## Blue shot: tag a loose thing. Red shot (with something tagged): send it where you hit.
func _teleport() -> void:
	if not PlayerStats.use_mana(TELEPORT_MANA):
		_hud().notify("No Mana")
		return
	var ray := _ray()
	var end := _end_point(ray)
	var muzzle := combat._camera.global_position - combat._camera.global_basis.z * 0.5 - combat._camera.global_basis.y * 0.1
	if tagged == null or not is_instance_valid(tagged):
		combat._streak_color(muzzle, end, TAG_COLOR)
		var thing := teleportable_of(ray.collider) if ray else null
		if thing:
			tagged = thing
			_hud().notify("Tagged")
		return
	combat._streak_color(muzzle, end, SEND_COLOR)
	if not ray:
		return
	var to: Vector3 = ray.position + ray.normal * 0.4
	if tagged is RigidBody3D:
		(tagged as RigidBody3D).linear_velocity = Vector3.ZERO
	tagged.global_position = to
	_poof(to)
	teleported.emit(tagged)
	tagged = null


## Peek at someone: their stats, what's in their bag, and what they're thinking.
func _divine() -> void:
	var ray := _ray()
	var who: Object = Hit.target_of(ray.collider) if ray else null
	if not who is NPC:
		_hud().notify("Nobody there")
		return
	if not PlayerStats.use_mana(DIVINATION_MANA):
		_hud().notify("No Mana")
		return
	var n := who as NPC
	_panel_text.text = divination_text(n)
	_panel.visible = true
	_panel_timer = DIVINATION_TIME
	divined.emit(n)


static func divination_text(n: NPC) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(n.npc_id + n.name)
	var pool: Array = BAGS.get(n.team, BAGS.town)
	var bag := [pool[rng.randi() % pool.size()], pool[rng.randi() % pool.size()]]
	if bag[0] == bag[1]:
		bag.resize(1)
	var thought: String = PERSON_THOUGHTS.get(n.npc_id, THOUGHTS[rng.randi() % THOUGHTS.size()])
	return "%s\nHealth %d/%d   Strength %d\nBag: %s\nThinking: \"%s\"" % [n.display_name, roundi(n.health), roundi(n.max_health),
		roundi(n.attack_damage), ", ".join(bag), thought]


## An apple becomes a chicken.
func _transfigure() -> void:
	var ray := _ray()
	var thing: Node = teleportable_of(ray.collider) if ray else null
	if not thing is Apple:
		_hud().notify("Not an apple")
		return
	if not PlayerStats.use_mana(TRANSFIGURE_MANA):
		_hud().notify("No Mana")
		return
	var at := (thing as Node3D).global_position
	var chicken := Chicken.new()
	thing.get_parent().add_child(chicken)
	chicken.global_position = at
	thing.queue_free()
	_poof(at)
	transfigured.emit(chicken)


## A white puff where something appears.
func _poof(at: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 0.4
	m.height = 0.8
	mi.mesh = m
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1, 1, 1, 0.7)
	mi.material_override = mat
	combat._player.get_parent().add_child(mi)
	mi.global_position = at
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3.ONE * 2.0, 0.4)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.4)
	tw.chain().tween_callback(mi.queue_free)


# --- The Fire Stream (hold left click) ---------------------------------------------------------------

func start_flames() -> void:
	if PlayerStats.mana <= 0.0:
		_hud().notify("No Mana")
		return
	flaming = true
	_tick = 0.0
	if _flame_mesh == null:
		_flame_mesh = MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.05
		cone.bottom_radius = 1.3
		cone.height = FLAMES_REACH
		_flame_mesh.mesh = cone
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(1.0, 0.42, 0.08, 0.35)
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_flame_mesh.material_override = mat
		var core := MeshInstance3D.new()  # a hot yellow core inside
		var inner := CylinderMesh.new()
		inner.top_radius = 0.03
		inner.bottom_radius = 0.35
		inner.height = FLAMES_REACH * 0.8
		core.mesh = inner
		var hot := StandardMaterial3D.new()
		hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hot.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		hot.albedo_color = Color(1.0, 0.85, 0.3, 0.5)
		core.material_override = hot
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		core.position.y = FLAMES_REACH * 0.1
		_flame_mesh.add_child(core)
		_flame_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		combat._camera.add_child(_flame_mesh)
		# Lies along the view, narrow end at your hands.
		_flame_mesh.rotation.x = PI * 0.5
		_flame_mesh.position = Vector3(0.1, -0.25, -FLAMES_REACH * 0.5 - 0.3)
	_flame_mesh.visible = true


func stop_flames() -> void:
	flaming = false
	if _flame_mesh:
		_flame_mesh.visible = false


func _process(delta: float) -> void:
	if _panel_timer > 0.0:
		_panel_timer -= delta
		if _panel_timer <= 0.0:
			_panel.visible = false
	if not flaming:
		return
	if combat.weapon != "flames" or not combat._can_fight():
		stop_flames()
		return
	if not PlayerStats.use_mana(FLAMES_MANA_PER_SECOND * delta):
		PlayerStats.mana = 0.0
		stop_flames()
		_hud().notify("No Mana")
		return
	_flame_mesh.scale = Vector3(randf_range(0.9, 1.1), 1.0, randf_range(0.9, 1.1))
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = FLAMES_TICK
	_burn()


## Everything in the cone in front of you takes a little fire damage.
func _burn() -> void:
	var cam := combat._camera
	var fwd := -cam.global_basis.z
	var shape := SphereShape3D.new()
	shape.radius = FLAMES_REACH * 0.55
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, cam.global_position + fwd * FLAMES_REACH * 0.5)
	q.collision_mask = 1 | Mannequin.RAGDOLL_LAYER
	q.exclude = [combat._player.get_rid()]
	var done := {}
	for r: Dictionary in combat._player.get_world_3d().direct_space_state.intersect_shape(q, 32):
		var target: Object = Hit.target_of(r.collider)
		if target == null or done.has(target) or not target.has_method("take_hit") or target == combat._player:
			continue
		var to := (target as Node3D).global_position + Vector3.UP - cam.global_position
		if to.length() > FLAMES_REACH + 0.5 or fwd.dot(to.normalized()) < 0.6:
			continue
		done[target] = true
		var hit := Hit.make(FLAMES_DAMAGE_PER_TICK * PlayerStats.spell_damage_multiplier, fwd * 0.5, combat._player, "fire")
		hit.nonlethal = target is NPC and (target as NPC).sparring
		target.call("take_hit", hit)
		flamed.emit(target)


# --- The Divination window ---------------------------------------------------------------------------

func _build_panel() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UIStyle.panel_style())
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.offset_left = -360
	_panel.offset_right = -20
	_panel.offset_top = 180
	_panel.visible = false
	layer.add_child(_panel)
	_panel_text = UIStyle.label("", 14, UIStyle.TEXT)
	_panel_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel.add_child(_panel_text)


func divination_shown() -> String:
	return _panel_text.text if _panel.visible else ""
