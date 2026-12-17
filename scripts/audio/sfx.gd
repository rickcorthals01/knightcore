class_name Sfx
extends RefCounted
## Plays the sounds in assets/audio. Sfx.play("punch") picks one of punch_1.wav, punch_2.wav... (whichever
## exist), a little higher or lower every time. A name without a file plays its stand-in, or nothing:
## drop the file in and it plays by itself.

const FOLDERS := ["fight", "voices", "items", "steps", "spells", "car", "walls", "hits"]
const MOST := 20
## name -> [the sound that stands in for it, how high (1 = as it is), how loud (dB)]
const STAND_INS := {
	"fist_swing": ["sword_swing", 1.35, -9.0],
	"sword_swing": ["", 1.0, 0.0],
	"parry": ["sword_block", 1.35, 1.0],
	"guard_break": ["sword_block", 0.65, 2.0],
	"heavy_hit": ["punch", 0.72, 3.0],
	"knockout": ["punch", 0.6, 3.0],
	"fist_block": ["punch", 1.3, -8.0],
	"warning": ["hurt_man", 0.65, -1.0],
	"warning_woman": ["hurt_woman", 0.75, -1.0],
	"growl": ["hurt_man", 0.42, 0.0],  # animals
	"crash": ["punch", 0.45, 4.0],
}

static var _files: Dictionary = {}
## What was asked for last (the tests look at this).
static var last: Array[String] = []


static func _find(sound: String) -> Array:
	if _files.has(sound):
		return _files[sound]
	var out := []
	for f: String in FOLDERS:
		for i in range(1, MOST + 1):
			var path := "res://assets/audio/%s/%s_%d.wav" % [f, sound, i]
			if ResourceLoader.exists(path):
				out.append(load(path))
	_files[sound] = out
	return out


static func has(sound: String) -> bool:
	return not _find(sound).is_empty() or (STAND_INS.has(sound) and String(STAND_INS[sound][0]) != "" and not _find(STAND_INS[sound][0]).is_empty())


## A sound that goes on and on (the engine, the wind), or null.
static func loop(sound: String) -> AudioStream:
	var from := _find(sound)
	if from.is_empty() or not from[0] is AudioStreamWAV:
		return null
	var s := (from[0] as AudioStreamWAV).duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	var frames := roundi(s.get_length() * s.mix_rate)
	s.loop_begin = 0
	s.loop_end = frames
	# Godot reads a little past the end when it goes round, and silence there gives a tick. So the start
	# comes again after the end. (Only works uncompressed: compress/mode=0 in the .import.)
	if s.format == AudioStreamWAV.FORMAT_16_BITS and not s.stereo:
		var extra := mini(64, frames / 2)
		s.data = s.data.slice(0, frames * 2) + s.data.slice(0, extra * 2)
		s.loop_begin = extra / 2
		s.loop_end = frames + extra / 2
	return s


## Somewhere in the world (at), or right at your ears (no at).
static func play(sound: String, at: Vector3 = Vector3.INF, pitch: float = 1.0, loud: float = 0.0) -> void:
	last.append(sound)
	if last.size() > 40:
		last.pop_front()
	var from := _find(sound)
	if from.is_empty() and STAND_INS.has(sound):
		var s: Array = STAND_INS[sound]
		from = _find(s[0])
		pitch *= float(s[1])
		loud += float(s[2])
	var tree := Engine.get_main_loop() as SceneTree
	if from.is_empty() or tree == null or tree.current_scene == null:
		return
	var stream: AudioStream = from.pick_random()
	pitch *= randf_range(0.93, 1.07)
	if at == Vector3.INF:
		var p := AudioStreamPlayer.new()
		p.stream = stream
		p.pitch_scale = pitch
		p.volume_db = loud
		tree.current_scene.add_child(p)
		p.finished.connect(p.queue_free)
		p.play()
	else:
		var p3 := AudioStreamPlayer3D.new()
		p3.stream = stream
		p3.pitch_scale = pitch
		p3.volume_db = loud
		p3.unit_size = 6.0
		p3.max_distance = 45.0
		tree.current_scene.add_child(p3)
		p3.global_position = at
		p3.finished.connect(p3.queue_free)
		p3.play()
