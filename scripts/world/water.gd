class_name Water
extends Area3D
## Water you can wade through (the City's moat, canals and ponds). Anyone in it with a `wading`
## counter (the player) is slowed down while they're in.


func _ready() -> void:
	collision_layer = 0
	monitorable = false
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)


func _on_enter(body: Node3D) -> void:
	if "wading" in body:
		body.wading += 1


func _on_exit(body: Node3D) -> void:
	if "wading" in body:
		body.wading = maxi(body.wading - 1, 0)
