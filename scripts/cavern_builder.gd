extends Node3D

## Builds a dark cavern corridor + chamber with PBR rock surfaces and glow accents.

@export var rock_material: Material

const FLOOR_Y := 0.0
const WALL_H := 3.2
const THICK := 0.5


func _ready() -> void:
	if rock_material == null:
		rock_material = load("res://assets/materials/rock_wall.tres")
	_build_level()


func _build_level() -> void:
	# Spawn corridor (narrow) leading into a wider chamber.
	_box(Vector3(0, -0.15, 2), Vector3(4.0, 0.3, 14.0)) # floor corridor+chamber stretch
	_box(Vector3(0, WALL_H + 0.15, 2), Vector3(4.0, 0.3, 14.0)) # ceiling

	# Corridor walls
	_box(Vector3(-2.1, WALL_H * 0.5, -2), Vector3(THICK, WALL_H, 6.0))
	_box(Vector3(2.1, WALL_H * 0.5, -2), Vector3(THICK, WALL_H, 6.0))
	_box(Vector3(0, WALL_H * 0.5, -5.2), Vector3(4.5, WALL_H, THICK)) # back wall at spawn

	# Chamber (z ~ 4 to 10)
	_box(Vector3(-4.5, WALL_H * 0.5, 7), Vector3(THICK, WALL_H, 8.0))
	_box(Vector3(4.5, WALL_H * 0.5, 7), Vector3(THICK, WALL_H, 8.0))
	_box(Vector3(0, WALL_H * 0.5, 11.2), Vector3(9.5, WALL_H, THICK)) # far wall
	_box(Vector3(-3.3, WALL_H * 0.5, 3.2), Vector3(2.5, WALL_H, THICK)) # left choke
	_box(Vector3(3.3, WALL_H * 0.5, 3.2), Vector3(2.5, WALL_H, THICK)) # right choke

	# Chamber floor extension
	_box(Vector3(0, -0.15, 7), Vector3(9.0, 0.3, 8.5))
	_box(Vector3(0, WALL_H + 0.15, 7), Vector3(9.0, 0.3, 8.5))

	# Rock pillars / cover
	_box(Vector3(-2.2, 1.0, 6.5), Vector3(0.9, 2.0, 0.9))
	_box(Vector3(2.4, 0.8, 8.2), Vector3(1.1, 1.6, 1.1))
	_box(Vector3(0.2, 0.6, 9.5), Vector3(1.4, 1.2, 0.8))

	# Bioluminescent fungi accents
	_glow(Vector3(-1.6, 0.15, -1.0), Color(0.35, 0.95, 0.55), 2.5)
	_glow(Vector3(1.4, 0.12, 1.5), Color(0.3, 0.9, 0.7), 2.2)
	_glow(Vector3(-3.2, 0.2, 6.0), Color(0.4, 1.0, 0.5), 3.0)
	_glow(Vector3(3.0, 0.18, 7.5), Color(0.25, 0.85, 0.95), 2.8)
	_glow(Vector3(-1.0, 0.2, 9.8), Color(0.45, 0.95, 0.4), 3.2)
	_glow(Vector3(1.8, 1.5, 5.5), Color(1.0, 0.55, 0.2), 4.0) # warm torch-like

	# Decorative glow orbs (fungi)
	_fungus(Vector3(-1.6, 0.08, -1.0), Color(0.4, 1.0, 0.55))
	_fungus(Vector3(1.4, 0.08, 1.5), Color(0.35, 0.95, 0.8))
	_fungus(Vector3(-3.2, 0.08, 6.0), Color(0.5, 1.0, 0.45))
	_fungus(Vector3(3.0, 0.08, 7.5), Color(0.3, 0.9, 1.0))
	_fungus(Vector3(-1.0, 0.08, 9.8), Color(0.55, 1.0, 0.4))


func _box(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = rock_material
	body.add_child(mesh_instance)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	add_child(body)


func _glow(pos: Vector3, color: Color, energy: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = 5.5
	light.shadow_enabled = true
	add_child(light)


func _fungus(pos: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.08
	sphere.height = 0.16
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.5
	sphere.material = mat
	mi.mesh = sphere
	mi.position = pos
	add_child(mi)
