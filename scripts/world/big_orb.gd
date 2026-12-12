class_name BigOrb
extends Interactable
## The big orb in Wizard Guild's Orb Room. Wizards scroll it for dancers, goblin fights and the
## Outerrealm; for now it shows nothing usable (a placeholder). Looking into it sets the story flag
## "b12_orb_looked".


func _ready() -> void:
	prompt = "Look into the orb"
	reach = 3.0
	var mesh := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.9
	ball.height = 1.8
	mesh.mesh = ball
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.7, 1.0, 0.75)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.3, 0.5, 1.0)
	mat.emission_energy_multiplier = 0.8
	mesh.material_override = mat
	add_child(mesh)
	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.9
	col.shape = shape
	add_child(col)


func interact(player: Node) -> void:
	player.get_node("HUD").notify("Nothing yet")
	GameState.set_flag("b12_orb_looked")
