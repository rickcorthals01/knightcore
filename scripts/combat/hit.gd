class_name Hit
extends RefCounted
## One hit: how much damage, which way it pushes, and who did it.
## Anything that can be hit has take_hit(hit: Hit).

var damage: float = 0.0
## Direction and strength of the push (metres per second added to the target).
var push: Vector3 = Vector3.ZERO
var source: Node = null
## Always knocks the target down (ragdoll), whatever its health. Fireball blasts do this.
var knockdown: bool = false
## Sparring: can't take anyone below 20% Health.
var nonlethal: bool = false
## "fist", "sword", "fire" or "enemy".
var kind: String = ""
## A heavy blow (yours or theirs): breaks a guard, and fists hardly stop it.
var heavy: bool = false
## Thrown or shot: blocking or parrying it does nothing to whoever sent it.
var ranged: bool = false
## What came of it: stopped by a guard or thick hide, broke the guard, or finished someone who saw stars.
var blocked: bool = false
var broke_guard: bool = false
var finisher: bool = false


static func make(damage_: float, push_: Vector3, source_: Node, kind_: String) -> Hit:
	var h := Hit.new()
	h.damage = damage_
	h.push = push_
	h.source = source_
	h.kind = kind_
	return h


## What a hit on this collider lands on: a ragdoll part counts as the person it belongs to
## (so you can keep hitting someone who's down), anything else is itself.
static func target_of(collider: Object) -> Object:
	if collider and collider.has_meta("npc"):
		var n: Object = collider.get_meta("npc")
		return n if is_instance_valid(n) else null
	return collider
