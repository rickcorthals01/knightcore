extends Node
## The music (docs/SOUND.md): the tune of the place you're in, and the car radio's. The player has one.
## It fades away in a fight and when you're down, and the radio goes before the place's own tune.
## (Used with preload, so it has no class_name.)

const FOLDER := "res://assets/audio/music/%s.ogg"
const LOUD := -11.0  # dB, under the footsteps and fights
const RADIO_LOUD := -7.0
## What the small speaker takes away, given back.
const RADIO_GAIN := -3.4
const RADIO_UNDER := -13.0  # while a line is on the radio
const FADE := 2.5  # seconds
## Smalltowne's tune is full this far from the fountain, and gone at the second.
const TOWN_NEAR := 110.0
const TOWN_FAR := 165.0
## What the radio plays. Only one so far, on every station.
const RADIO_TRACK := "smalltowne"

var player: Player
var _place := AudioStreamPlayer.new()
var _radio := AudioStreamPlayer.new()
var _place_level := 0.0
var _radio_level := 0.0
var _wobble := 0.0


func _ready() -> void:
	name = "Music"
	player = get_parent() as Player
	_buses()
	_place.bus = "Music"
	_radio.bus = "Radio"
	_place.stream = _track("smalltowne")
	_radio.stream = _track(RADIO_TRACK)
	add_child(_place)
	add_child(_radio)


static func _track(track: String) -> AudioStream:
	var path := FOLDER % track
	if not ResourceLoader.exists(path):
		return null
	var s := (load(path) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	s.loop = true
	return s


## The radio has to sound like a radio, not like the place's own music: one small old speaker. No bass, no
## top, honky in the middle, mono and a bit overdriven.
static func _buses() -> void:
	if AudioServer.get_bus_index("Music") < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Music")
	if AudioServer.get_bus_index("Radio") < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, "Radio")
		AudioServer.set_bus_send(i, "Music")
		var mono := AudioEffectStereoEnhance.new()
		mono.pan_pullout = 0.0
		var low := AudioEffectHighPassFilter.new()
		low.cutoff_hz = 480.0
		low.db = AudioEffectFilter.FILTER_12DB
		var drive := AudioEffectDistortion.new()
		drive.mode = AudioEffectDistortion.MODE_OVERDRIVE
		drive.drive = 0.6
		drive.pre_gain = 20.0
		drive.keep_hf_hz = 3000.0
		var honk := AudioEffectBandPassFilter.new()
		honk.cutoff_hz = 1250.0
		honk.resonance = 0.2
		var high := AudioEffectLowPassFilter.new()
		high.cutoff_hz = 2900.0
		high.db = AudioEffectFilter.FILTER_24DB
		var level := AudioEffectAmplify.new()
		level.volume_db = RADIO_GAIN
		for e: AudioEffect in [mono, low, drive, honk, high, level]:
			AudioServer.add_bus_effect(i, e)
	GameSettings.apply_music()


## How loud the place's tune should be, 0 to 1.
func place_wanted() -> float:
	if player.is_dead or player.radio.is_on() or _fighting():
		return 0.0
	if player.get_tree().get_first_node_in_group("region_streamer") == null:
		return 0.0  # the test rooms
	var at := player.global_position
	if at.y < -5.0:
		return 0.0
	return 1.0 - smoothstep(TOWN_NEAR, TOWN_FAR, Vector2(at.x, at.z).length())


func radio_wanted() -> float:
	return 1.0 if player.radio.is_on() and not player.is_dead and not _fighting() else 0.0


func _fighting() -> bool:
	for n: Node in get_tree().get_nodes_in_group("fighters"):
		if n is NPC and (n as NPC).state == NPC.State.FIGHT and (n as NPC).target == player:
			return true
	return false


func _process(delta: float) -> void:
	_place_level = move_toward(_place_level, place_wanted(), delta / (0.4 if player.radio.is_on() else FADE))  # (never two tunes at once)
	_radio_level = move_toward(_radio_level, radio_wanted(), delta / 0.5)
	_play_at(_place, _place_level, LOUD, delta)
	_wobble += delta
	_radio.pitch_scale = 1.0 + 0.0035 * sin(_wobble * 4.1) + 0.0025 * sin(_wobble * 1.3)  # an old radio isn't steady
	_play_at(_radio, _radio_level, RADIO_UNDER if player.radio.shown() != "" else RADIO_LOUD, delta)


func _play_at(p: AudioStreamPlayer, level: float, loud: float, delta: float) -> void:
	if p.stream == null:
		return
	if level <= 0.0:
		if p.playing:
			p.stop()
		return
	var want := loud + linear_to_db(level)
	if not p.playing:
		p.volume_db = want
		p.play()
	p.volume_db = move_toward(p.volume_db, want, delta * 60.0)
