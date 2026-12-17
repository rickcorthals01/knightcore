class_name Sleeping
extends RefCounted
## Going to sleep: the screen fades out, time skips 3 stages, and you wake up
## Well Rested: your buffs are still there and most debuffs are gone (Buffs.sleep).

const STAGES_SKIPPED := 3

static var _busy: bool = false


static func is_sleeping() -> bool:
	return _busy


static func sleep(player: Node) -> void:
	if _busy:
		return
	_busy = true
	var tree := player.get_tree()
	var hud: Node = player.get_node("HUD")
	tree.paused = true
	await hud.fade_out(0.8)
	EventBus.going_to_sleep.emit()  # Phase 4: Hangover and Fat checks happen here, before time moves.
	Clock.skip_stages(STAGES_SKIPPED, true)
	PlayerStats.refill()  # Sleeping restores Health, Energy and Mana.
	EventBus.woke_up.emit()
	await tree.create_timer(0.7, true).timeout
	tree.paused = false
	await hud.fade_in(1.2)
	_busy = false
