extends Node3D

## Builds a larger dungeon of stone halls with bold shonen toon materials.

@export var rock_material: Material

const WALL_H := 3.6
const THICK := 0.55
const DOOR_W := 3.0

const ENV_TOON := preload("res://shaders/anime_env_toon.gdshader")
const OUTLINE := preload("res://shaders/anime_outline.gdshader")

var _floor_mat: ShaderMaterial
var _wall_mat: ShaderMaterial
var _trim_mat: ShaderMaterial
var _ceiling_mat: ShaderMaterial


func _ready() -> void:
	if rock_material == null:
		rock_material = load("res://assets/materials/rock_wall.tres")
	_prepare_materials()
	_build_dungeon()


func _prepare_materials() -> void:
	var src := rock_material as StandardMaterial3D
	var albedo_tex: Texture2D = src.albedo_texture if src else null

	_floor_mat = _make_env_mat(
		albedo_tex,
		Color(0.55, 0.4, 0.34),
		Color(0.14, 0.06, 0.16),
		Color(0.36, 0.22, 0.24),
		Color(0.85, 0.62, 0.45),
		Color(1.0, 0.82, 0.62),
		Vector2(4.0, 4.0),
		0.45,
		14.0,
		1.6
	)
	_wall_mat = _make_env_mat(
		albedo_tex,
		Color(0.7, 0.58, 0.5),
		Color(0.18, 0.08, 0.24),
		Color(0.42, 0.28, 0.34),
		Color(0.95, 0.75, 0.58),
		Color(1.0, 0.9, 0.75),
		Vector2(1.8, 1.8),
		0.42,
		18.0,
		2.0
	)
	_ceiling_mat = _make_env_mat(
		albedo_tex,
		Color(0.4, 0.32, 0.38),
		Color(0.1, 0.04, 0.14),
		Color(0.28, 0.16, 0.28),
		Color(0.55, 0.4, 0.48),
		Color(0.7, 0.55, 0.65),
		Vector2(2.2, 2.2),
		0.5,
		16.0,
		1.8
	)
	_trim_mat = _make_env_mat(
		albedo_tex,
		Color(0.32, 0.24, 0.28),
		Color(0.08, 0.03, 0.12),
		Color(0.22, 0.12, 0.2),
		Color(0.55, 0.38, 0.4),
		Color(0.75, 0.55, 0.5),
		Vector2(1.2, 1.2),
		0.55,
		22.0,
		2.4
	)


func _make_env_mat(
	albedo_tex: Texture2D,
	albedo: Color,
	shadow: Color,
	mid: Color,
	lit: Color,
	highlight: Color,
	uv_scale: Vector2,
	hatch: float,
	hatch_scale: float,
	outline_w: float
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = ENV_TOON
	mat.set_shader_parameter("albedo_color", albedo)
	mat.set_shader_parameter("use_albedo_texture", albedo_tex != null)
	if albedo_tex:
		mat.set_shader_parameter("albedo_texture", albedo_tex)
	mat.set_shader_parameter("uv_scale", uv_scale)
	mat.set_shader_parameter("shadow_color", shadow)
	mat.set_shader_parameter("mid_color", mid)
	mat.set_shader_parameter("lit_color", lit)
	mat.set_shader_parameter("highlight_color", highlight)
	mat.set_shader_parameter("shade_threshold", 0.4)
	mat.set_shader_parameter("mid_threshold", 0.12)
	mat.set_shader_parameter("shade_softness", 0.045)
	mat.set_shader_parameter("rim_amount", 0.35)
	mat.set_shader_parameter("rim_threshold", 0.62)
	mat.set_shader_parameter("rim_color", Color(0.85, 0.4, 0.75))
	mat.set_shader_parameter("specular_intensity", 0.22)
	mat.set_shader_parameter("hatch_strength", hatch)
	mat.set_shader_parameter("hatch_scale", hatch_scale)
	mat.set_shader_parameter("light_gain", 0.65)
	mat.set_shader_parameter("ambient_floor", 0.12)
	mat.set_shader_parameter("saturation_boost", 0.25)

	var outline := ShaderMaterial.new()
	outline.shader = OUTLINE
	outline.set_shader_parameter("outline_width", outline_w)
	outline.set_shader_parameter("outline_color", Color(0.03, 0.015, 0.06, 1.0))
	mat.next_pass = outline
	return mat


func _build_dungeon() -> void:
	# 1) Start hall (spawn)
	_room_shell(Vector3(0, 0, -2), Vector3(8, WALL_H, 8), {
		"n": true, "s": false, "e": false, "w": false
	})
	_pillar(Vector3(-2.4, 0, -0.5), 0.35)
	_pillar(Vector3(2.4, 0, -0.5), 0.35)
	_torch(Vector3(-3.5, 1.7, -4.5))
	_torch(Vector3(3.5, 1.7, -4.5))
	_torch(Vector3(-3.5, 1.7, 0.5))
	_torch(Vector3(3.5, 1.7, 0.5))
	_bright_fill(Vector3(0, 2.5, -4.5), 9.0, 6.5)
	_bright_fill(Vector3(0, 2.3, -1.5), 6.0, 5.5)
	_bright_fill(Vector3(-2.8, 2.0, -3.0), 4.5, 5.0)
	_bright_fill(Vector3(2.8, 2.0, -3.0), 4.5, 5.0)

	# 2) Corridor to hub
	_corridor_z(0.0, 2.5, 7.0, 3.2)
	_torch(Vector3(-1.45, 1.7, 4.0))
	_torch(Vector3(1.45, 1.7, 7.0))

	# 3) Central hub
	_room_shell(Vector3(0, 0, 16), Vector3(18, WALL_H, 14), {
		"n": true, "s": true, "e": true, "w": true
	})
	_pillar(Vector3(-5, 0, 12), 0.45)
	_pillar(Vector3(5, 0, 12), 0.45)
	_pillar(Vector3(-5, 0, 20), 0.45)
	_pillar(Vector3(5, 0, 20), 0.45)
	_pillar(Vector3(0, 0, 16), 0.55)
	_torch(Vector3(-8.2, 1.85, 11))
	_torch(Vector3(8.2, 1.85, 11))
	_torch(Vector3(-8.2, 1.85, 21))
	_torch(Vector3(8.2, 1.85, 21))

	# 4) West wing
	_corridor_x(-9.5, 16.0, -10.0, 3.2)
	_room_shell(Vector3(-20, 0, 16), Vector3(11, WALL_H, 11), {
		"n": false, "s": false, "e": true, "w": false
	})
	_pillar(Vector3(-17.5, 0, 13.5), 0.35)
	_pillar(Vector3(-22.5, 0, 18.5), 0.35)
	_torch(Vector3(-15.2, 1.7, 16))
	_torch(Vector3(-24.5, 1.7, 12.5))
	_torch(Vector3(-24.5, 1.7, 19.5))
	_box(Vector3(-18.5, 0.4, 13.8), Vector3(1.4, 0.8, 1.1), _trim_mat)
	_box(Vector3(-21.8, 0.5, 18.2), Vector3(1.6, 1.0, 1.2), _trim_mat)
	_box(Vector3(-19.0, 0.35, 17.0), Vector3(1.0, 0.7, 0.9), _trim_mat)

	# 5) East wing
	_corridor_x(9.5, 16.0, 10.0, 3.2)
	_room_shell(Vector3(20, 0, 16), Vector3(11, WALL_H, 11), {
		"n": false, "s": false, "e": false, "w": true
	})
	_pillar(Vector3(17.5, 0, 13.5), 0.35)
	_pillar(Vector3(22.5, 0, 18.5), 0.35)
	_torch(Vector3(15.2, 1.7, 16))
	_torch(Vector3(24.5, 1.7, 12.5))
	_torch(Vector3(24.5, 1.7, 19.5))
	_box(Vector3(18.2, 0.4, 18.5), Vector3(1.3, 0.8, 1.0), _trim_mat)
	_box(Vector3(22.0, 0.3, 13.5), Vector3(1.1, 0.6, 1.3), _trim_mat)

	# 6) Far corridor + end chamber
	_corridor_z(0.0, 23.5, 9.0, 3.4)
	_torch(Vector3(-1.5, 1.7, 26))
	_torch(Vector3(1.5, 1.7, 30))
	_room_shell(Vector3(0, 0, 37), Vector3(15, WALL_H + 0.3, 13), {
		"n": false, "s": true, "e": false, "w": false
	})
	_pillar(Vector3(-4.8, 0, 33.5), 0.5)
	_pillar(Vector3(4.8, 0, 33.5), 0.5)
	_pillar(Vector3(-4.8, 0, 40.5), 0.5)
	_pillar(Vector3(4.8, 0, 40.5), 0.5)
	_torch(Vector3(-6.8, 2.0, 32.5))
	_torch(Vector3(6.8, 2.0, 32.5))
	_torch(Vector3(-6.8, 2.0, 41.5))
	_torch(Vector3(6.8, 2.0, 41.5))
	_box(Vector3(0, 0.28, 40.5), Vector3(5.5, 0.55, 4.0), _trim_mat)
	_box(Vector3(0, 0.75, 41.2), Vector3(2.6, 0.4, 1.8), _trim_mat)

	# 7) Southeast annex off hub
	_corridor_z(6.0, 9.5, 5.5, 2.8)
	_room_shell(Vector3(6.0, 0, 5.0), Vector3(8, WALL_H, 6), {
		"n": true, "s": false, "e": false, "w": false
	})
	_torch(Vector3(6.0, 1.65, 3.2))
	_torch(Vector3(3.2, 1.65, 5.0))
	_box(Vector3(7.5, 0.35, 5.5), Vector3(1.2, 0.7, 1.0), _trim_mat)


func _room_shell(center: Vector3, size: Vector3, doors: Dictionary) -> void:
	var half := size * 0.5
	_box(center + Vector3(0, -0.2, 0), Vector3(size.x + THICK, 0.4, size.z + THICK), _floor_mat)
	_box(center + Vector3(0, size.y + 0.15, 0), Vector3(size.x + THICK, 0.35, size.z + THICK), _ceiling_mat)

	_wall_ns(center + Vector3(0, 0, -half.z), size.x, size.y, bool(doors.get("s", false)))
	_wall_ns(center + Vector3(0, 0, half.z), size.x, size.y, bool(doors.get("n", false)))
	_wall_ew(center + Vector3(-half.x, 0, 0), size.z, size.y, bool(doors.get("w", false)))
	_wall_ew(center + Vector3(half.x, 0, 0), size.z, size.y, bool(doors.get("e", false)))


func _wall_ns(center: Vector3, width: float, height: float, has_door: bool) -> void:
	if not has_door:
		_box(center + Vector3(0, height * 0.5, 0), Vector3(width, height, THICK), _wall_mat)
		return
	var side := (width - DOOR_W) * 0.5
	_box(center + Vector3(-(DOOR_W * 0.5 + side * 0.5), height * 0.5, 0), Vector3(side, height, THICK), _wall_mat)
	_box(center + Vector3(DOOR_W * 0.5 + side * 0.5, height * 0.5, 0), Vector3(side, height, THICK), _wall_mat)
	_box(center + Vector3(0, height - 0.35, 0), Vector3(DOOR_W + 0.2, 0.7, THICK), _trim_mat)


func _wall_ew(center: Vector3, depth: float, height: float, has_door: bool) -> void:
	if not has_door:
		_box(center + Vector3(0, height * 0.5, 0), Vector3(THICK, height, depth), _wall_mat)
		return
	var side := (depth - DOOR_W) * 0.5
	_box(center + Vector3(0, height * 0.5, -(DOOR_W * 0.5 + side * 0.5)), Vector3(THICK, height, side), _wall_mat)
	_box(center + Vector3(0, height * 0.5, DOOR_W * 0.5 + side * 0.5), Vector3(THICK, height, side), _wall_mat)
	_box(center + Vector3(0, height - 0.35, 0), Vector3(THICK, 0.7, DOOR_W + 0.2), _trim_mat)


func _corridor_z(x: float, z_start: float, length: float, width: float) -> void:
	var z_mid := z_start + length * 0.5
	_box(Vector3(x, -0.2, z_mid), Vector3(width, 0.4, length), _floor_mat)
	_box(Vector3(x, WALL_H + 0.15, z_mid), Vector3(width, 0.35, length), _ceiling_mat)
	_box(Vector3(x - width * 0.5, WALL_H * 0.5, z_mid), Vector3(THICK, WALL_H, length), _wall_mat)
	_box(Vector3(x + width * 0.5, WALL_H * 0.5, z_mid), Vector3(THICK, WALL_H, length), _wall_mat)


func _corridor_x(x_start: float, z: float, length: float, width: float) -> void:
	var dir := 1.0 if length >= 0.0 else -1.0
	var abs_len := absf(length)
	var x_mid := x_start + dir * abs_len * 0.5
	_box(Vector3(x_mid, -0.2, z), Vector3(abs_len, 0.4, width), _floor_mat)
	_box(Vector3(x_mid, WALL_H + 0.15, z), Vector3(abs_len, 0.35, width), _ceiling_mat)
	_box(Vector3(x_mid, WALL_H * 0.5, z - width * 0.5), Vector3(abs_len, WALL_H, THICK), _wall_mat)
	_box(Vector3(x_mid, WALL_H * 0.5, z + width * 0.5), Vector3(abs_len, WALL_H, THICK), _wall_mat)


func _pillar(pos: Vector3, radius: float) -> void:
	_box(pos + Vector3(0, WALL_H * 0.5, 0), Vector3(radius * 2.0, WALL_H, radius * 2.0), _trim_mat)


func _torch(pos: Vector3) -> void:
	_box(pos + Vector3(0, -0.15, 0), Vector3(0.12, 0.35, 0.12), _trim_mat)
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0, 0.15, 0)
	# Slight magenta-warm torch for shonen palette cohesion.
	light.light_color = Color(1.0, 0.55, 0.35)
	light.light_energy = 3.0
	light.omni_range = 7.2
	light.omni_attenuation = 1.15
	light.shadow_enabled = false
	add_child(light)
	var flame := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.09
	sphere.height = 0.2
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.45, 0.12)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.4, 0.15)
	mat.emission_energy_multiplier = 4.0
	sphere.material = mat
	flame.mesh = sphere
	flame.position = pos + Vector3(0, 0.12, 0)
	add_child(flame)


func _bright_fill(pos: Vector3, energy: float, range_m: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = Color(1.0, 0.96, 0.9)
	light.light_energy = energy
	light.omni_range = range_m
	light.omni_attenuation = 0.3
	light.shadow_enabled = false
	add_child(light)


func _box(pos: Vector3, size: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = mat
	body.add_child(mesh_instance)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	add_child(body)
