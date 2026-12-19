class_name FirstPersonArms
extends Node3D
## Your own arms in first person: your real body (your look and clothes) fixed to the camera, with
## everything but the arms hidden, so looking down shows nothing. It plays the body's clips:
## the guard, punches, the slash, the block, and drinking. Items sit in the real right hand.

## Where the body sits under the camera. The camera is a little behind the (hidden) head, so the
## raised fists are in view.
const OFFSET := Vector3(0.0, -1.5, -0.35)
## The guard your arms rest in: fists up.
const READY := "fist_guard"
## Blocking holds the block clip at this moment (forearms up in front of the face).
const BLOCK_AT := 1.2
## The filmed moves: the moment in the clip the blow lands (or the spell leaves your hand).
const CUTS := {"sword_right": 0.32, "sword_left": 0.42, "sword_heavy": 0.22, "fist_right": 0.3, "fist_left": 0.3, "cast": 0.32}

var model: CharacterModel
var right_hand: Node3D
var left_hand: Node3D
## The pose your arms rest in: READY, "sword_guard" (both hands) or "cast_guard" (an open palm).
var guard := READY:
	set(clip):
		if clip != guard:
			guard = clip
			if _action == "" and model:
				_rest_pose()

## A clip playing once (a punch, a drink); the arms go back to READY when it's done.
var _action: String = ""
var _action_left: float = 0.0
var _blocking: bool = false
## Seconds the sword has been drawn back for a heavy blow; -1: it isn't.
var _drawn: float = -1.0
## Clip -> when the hand is furthest out (the moment a punch or slash lands).
static var _impact: Dictionary = {}


func _ready() -> void:
	model = CharacterModel.new()
	add_child(model)
	model.position = OFFSET
	refresh()
	Equipment.equipment_changed.connect(refresh)
	GameState.appearance_changed.connect(refresh)


## Your look and clothes, as on the character screen.
func refresh() -> void:
	var old_skeleton := model.skeleton
	model.set_look(Looks.from_choice(GameState.appearance))
	model.wear(Equipment.slots, Equipment.dyes)
	model.set_arms_only(true)
	model.body_mesh().cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Hair and beard are not part of the arms.
	for piece in model.find_children("*", "MeshInstance3D", true, false):
		if piece != model.body_mesh() and not piece.is_in_group("garment"):
			(piece as MeshInstance3D).visible = false
	if right_hand == null or old_skeleton != model.skeleton:
		right_hand = _grip("mixamorig_RightHand", "RightGrip")
		left_hand = _grip("mixamorig_LeftHand", "LeftGrip")
	if _action == "":
		_rest_pose()


## A point in the closed fist that follows the hand, for things you hold. Its Y axis runs across
## the fist (little finger to thumb side), like the handle of a held bottle or sword.
func _grip(bone: String, grip_name: String) -> Node3D:
	return grip_on(model.skeleton, bone, grip_name)


## The same on anyone's skeleton (NPC.hold_sword).
static func grip_on(sk: Skeleton3D, bone: String, grip_name: String) -> Node3D:
	var attach := BoneAttachment3D.new()
	attach.bone_name = bone
	sk.add_child(attach)
	var grip := Node3D.new()
	grip.name = grip_name
	attach.add_child(grip)
	var side := bone.trim_suffix("Hand")
	var hand := sk.get_bone_global_rest(sk.find_bone(bone))
	var inv := hand.affine_inverse()
	var knuckles := inv * sk.get_bone_global_rest(sk.find_bone(side + "HandMiddle1")).origin
	var index := inv * sk.get_bone_global_rest(sk.find_bone(side + "HandIndex1")).origin
	var pinky := inv * sk.get_bone_global_rest(sk.find_bone(side + "HandPinky1")).origin
	var across := (index - pinky).normalized()
	var along := knuckles.normalized()
	var palm := along.cross(across).normalized()
	# Which way the palm faces differs per hand; the fingers curl towards it.
	if bone.contains("Right"):
		palm = -palm
	grip.basis = Basis(across.cross(palm).normalized(), across, palm)
	grip.position = knuckles * 0.85 + palm * 0.035
	return grip


func _process(delta: float) -> void:
	_tremble(delta)
	if _frozen > 0.0:
		_frozen -= delta
		if _frozen <= 0.0:
			model.anim.speed_scale = _thawed_speed
		return
	if _action == "":
		return
	_action_left -= delta
	if _action_left <= 0.0:
		_action = ""
		_rest_pose(0.15)


func _rest_pose(blend: float = 0.2) -> void:
	if _drawn >= 0.0:
		model.play("sword_charge", 0.08)
	elif _blocking and guard == "sword_guard":
		model.hold("sword_block", 0.0, blend)
	elif _blocking:
		model.hold("block", BLOCK_AT, blend)
	else:
		model.hold(guard, 0.0, blend)


## Raises or lowers the guard (when no punch is playing).
func set_blocking(on: bool) -> void:
	if on == _blocking:
		return
	_blocking = on
	if _action == "":
		_rest_pose(0.12)


## Draws the sword back for a heavy blow while you hold the button, or lets it down again.
func set_charging(on: bool) -> void:
	if on == (_drawn >= 0.0):
		return
	_drawn = 0.0 if on else -1.0
	if _action == "":
		_rest_pose(0.15)


## Fully drawn back, your arms shake a little with the effort: that's when it's ready.
func _tremble(delta: float) -> void:
	if _drawn < 0.0:
		model.position = OFFSET
		return
	_drawn += delta
	var much := 0.0022 * clampf((_drawn - 0.3) / 0.15, 0.0, 1.0)
	model.position = OFFSET + Vector3(sin(_drawn * 47.0), sin(_drawn * 61.0 + 1.0), 0.0) * much


func is_busy() -> bool:
	return _action != ""


## The tiny stop when you hit something: your hand sticks in it, then carries on.
var _frozen: float = 0.0
var _thawed_speed: float = 1.0


func freeze(seconds: float) -> void:
	if _frozen <= 0.0:
		_thawed_speed = model.anim.speed_scale
	_frozen = maxf(_frozen, seconds)
	model.anim.speed_scale = 0.0


## Your hand comes straight back: it hit a guard.
func bounce() -> void:
	_frozen = 0.0
	_action = ""
	_rest_pose(0.07)


## Plays a clip once (scaled to last `time` seconds), then goes back to the guard.
func act(clip: String, time: float) -> void:
	_frozen = 0.0
	_action = clip
	var length := model.clip_length(clip)
	_action_left = time
	model.play(clip, 0.12, length / maxf(time, 0.05), true)


## A punch or slash: plays the clip so the hand lands after `windup` seconds (await this), then
## pulls back to the guard over `recover` seconds.
func strike(clip: String, windup: float, recover: float) -> void:
	var at := impact_time(clip)
	_frozen = 0.0
	_action = clip
	_action_left = windup + recover
	model.play(clip, 0.05, at / windup, true)
	await get_tree().create_timer(windup, false).timeout


## When in the clip the striking hand is furthest out in front.
func impact_time(clip: String) -> float:
	if CUTS.has(clip):
		return CUTS[clip]
	if _impact.has(clip):
		return _impact[clip]
	var bone := model.skeleton.find_bone("mixamorig_LeftHand" if clip == "jab_left" else "mixamorig_RightHand")
	var chest := model.skeleton.find_bone("mixamorig_Spine2")
	var length := model.clip_length(clip)
	var best := length * 0.3
	var best_reach := -INF
	var was := model.current_clip
	model.anim.play(clip, 0.0)
	for i in 31:
		var t := length * i / 30.0
		model.anim.seek(t, true)
		var reach := (model.skeleton.get_bone_global_pose(bone).origin - model.skeleton.get_bone_global_pose(chest).origin).z
		if reach > best_reach:
			best_reach = reach
			best = t
	model.current_clip = ""
	if was != "":
		_rest_pose(0.0)
	_impact[clip] = best
	return best
