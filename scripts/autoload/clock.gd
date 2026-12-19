extends Node
## The day/night cycle: 7 stages of 5 real minutes each, so a full day is 35 minutes (was 10 and 70 until 2026-12-16).
## Sunrise > Morning > Midday > Afternoon > Evening > Night > Midnight > (next day) Sunrise.
## The clock pauses whenever the game pauses (menus).

signal stage_changed(stage: int)
signal day_started(day: int)
## Time jumped forward (sleeping, blacking out). Buffs listen so their timers jump too.
signal time_skipped(seconds: float)
## Time jumped forward because you slept: buffs wait for you, most debuffs go (Buffs.sleep).
signal slept(seconds: float)

enum Stage { SUNRISE, MORNING, MIDDAY, AFTERNOON, EVENING, NIGHT, MIDNIGHT }

const STAGE_COUNT := 7
## Real seconds per stage.
const STAGE_LENGTH := 300.0
## Skipping a stage (blacking out) runs buff timers forward this much.
const SKIP_BUFF_TIME := 600.0
const STAGE_NAMES: Array[String] = ["Sunrise", "Morning", "Midday", "Afternoon", "Evening", "Night", "Midnight"]

var day: int = 1
## A new game starts on day 1 in the Morning.
var stage: Stage = Stage.MORNING
## Seconds spent in the current stage so far.
var stage_time: float = 0.0
## Debug only: makes the clock run faster (60 = a stage passes in 5 seconds). Doesn't affect buffs.
var speed: float = 1.0


func _process(delta: float) -> void:
	_run(delta * speed)


## Jumps time forward, and buff timers with it.
func skip(seconds: float) -> void:
	_run(seconds)
	time_skipped.emit(seconds)


## Jumps forward a number of whole stages (sleeping: 3, blacking out: 2).
func skip_stages(count: int, asleep: bool = false) -> void:
	_run(count * STAGE_LENGTH)
	(slept if asleep else time_skipped).emit(count * SKIP_BUFF_TIME)


## Seconds since the game began (days and stages), for things that wait a while.
func now() -> float:
	return ((day - 1) * STAGE_COUNT + int(stage)) * STAGE_LENGTH + stage_time


func stage_name(s: int = stage) -> String:
	return STAGE_NAMES[s]


## Where we are in the day, from 0.0 (start of Sunrise) to 7.0 (end of Midnight).
func day_position() -> float:
	return float(stage) + stage_time / STAGE_LENGTH


func is_night() -> bool:
	return stage == Stage.NIGHT or stage == Stage.MIDNIGHT


func is_daytime() -> bool:
	return stage == Stage.MORNING or stage == Stage.MIDDAY or stage == Stage.AFTERNOON


## Jumps straight to the start of a stage (debug and story scenes). Doesn't run buff timers.
func set_stage(new_stage: Stage) -> void:
	stage = new_stage
	stage_time = 0.0
	stage_changed.emit(stage)


func _run(seconds: float) -> void:
	stage_time += seconds
	while stage_time >= STAGE_LENGTH:
		stage_time -= STAGE_LENGTH
		if stage == Stage.MIDNIGHT:
			stage = Stage.SUNRISE
			day += 1
			day_started.emit(day)
		else:
			stage = (stage + 1) as Stage
		stage_changed.emit(stage)


func to_save_data() -> Dictionary:
	return {"day": day, "stage": stage, "stage_time": stage_time}


func from_save_data(data: Dictionary) -> void:
	day = int(data.get("day", 1))  # JSON stores numbers as floats.
	stage = int(data.get("stage", Stage.MORNING)) as Stage
	stage_time = float(data.get("stage_time", 0.0))
	stage_changed.emit(stage)
