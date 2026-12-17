class_name GoblinLook
extends OrcLook
## The Goblin Forest's fires, smoke and lamps: OrcLook's, without the orcs' ash. (The trees come from
## ForestLook, and the road's forest sets the mood: see GoblinLand.depth.)


func _ready() -> void:
	pass


func _process(_delta: float) -> void:
	_flicker()


func _exit_tree() -> void:
	pass
