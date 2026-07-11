extends Node3D

## Quaternius spider with Option D shonen skin sprites mapped as albedo + unshaded cel.

const SPIDER_GLB := preload("res://assets/models/spider_quaternius.glb")
const ANIME_SHADER := preload("res://shaders/anime_toon.gdshader")
const OUTLINE_SHADER := preload("res://shaders/anime_outline.gdshader")

@export var model_scale: float = 0.22
@export var y_offset: float = 0.0
@export var walk_anim_speed: float = 1.35
@export var outline_width: float = 3.6

var _model: Node3D
var _stage: int = 0
var _anim: AnimationPlayer
var _idle_name: String = ""
var _walk_name: String = ""
var _attack_name: String = ""
var _jump_name: String = ""
var _moving: bool = false
var _attacking: bool = false
var _jumping: bool = false
var _anime_mats: Array[Dictionary] = []
var _skin_tex: Texture2D


func _ready() -> void:
	_skin_tex = MangaArt.spider_skin_texture()
	_model = SPIDER_GLB.instantiate() as Node3D
	_model.name = "QuaterniusSpider"
	add_child(_model)
	_fit_model()
	_apply_anime_skin()
	_find_animation_player(_model)
	_resolve_clip_names()
	if _anim:
		_anim.animation_finished.connect(_on_animation_finished)
	_play_clip(_idle_name, 0.15)


func set_evolved_look(stage: int) -> void:
	_stage = stage
	var grow := 1.4 if stage >= 1 else 1.0
	scale = Vector3.ONE * grow
	if stage >= 1:
		_apply_stage_look(
			Color(0.95, 0.7, 1.05),
			Color(0.06, 0.015, 0.12),
			Color(0.16, 0.05, 0.26),
			Color(0.58, 0.24, 0.7),
			Color(0.78, 0.48, 0.88),
			Color(0.65, 0.22, 0.7),
			0.9
		)
	else:
		_apply_stage_look(
			Color(1, 1, 1),
			Color(0.07, 0.02, 0.12),
			Color(0.18, 0.06, 0.28),
			Color(0.55, 0.22, 0.65),
			Color(0.75, 0.45, 0.85),
			Color(0.7, 0.25, 0.75),
			0.55
		)


func set_moving(moving: bool, speed_ratio: float = 1.0) -> void:
	if _anim == null:
		return
	_moving = moving
	if _attacking or _jumping:
		return
	if moving and _walk_name != "":
		if _anim.current_animation != _walk_name or not _anim.is_playing():
			_play_clip(_walk_name, 0.12)
		_anim.speed_scale = walk_anim_speed * clampf(speed_ratio, 0.6, 1.6)
	elif _idle_name != "":
		if _anim.current_animation != _idle_name or not _anim.is_playing():
			_play_clip(_idle_name, 0.18)
		_anim.speed_scale = 1.0


func play_attack() -> void:
	if _anim == null or _attack_name == "":
		return
	_attacking = true
	_jumping = false
	_play_clip(_attack_name, 0.05)
	_anim.speed_scale = 1.25


func play_jump() -> void:
	if _anim == null:
		return
	_jumping = true
	_attacking = false
	if _jump_name != "":
		_play_clip(_jump_name, 0.04)
		_anim.speed_scale = 2.0
		var jump_anim := _anim.get_animation(_jump_name)
		if jump_anim:
			var cut: float = minf(0.38, jump_anim.length * 0.55)
			_anim.seek(0.0, true)
			get_tree().create_timer(cut / maxf(_anim.speed_scale, 0.01)).timeout.connect(_on_jump_launch_done, CONNECT_ONE_SHOT)
	_pulse_scale(Vector3(1.12, 0.78, 1.12), Vector3(0.92, 1.12, 0.92), 0.2)


func notify_landed(moving: bool = false) -> void:
	_jumping = false
	_moving = moving
	_pulse_scale(Vector3(1.18, 0.82, 1.18), Vector3.ONE, 0.14)
	if _anim == null:
		return
	if moving and _walk_name != "":
		_play_clip(_walk_name, 0.08)
		_anim.speed_scale = walk_anim_speed
	elif _idle_name != "":
		_play_clip(_idle_name, 0.08)
		_anim.speed_scale = 1.0


func _pulse_scale(squash: Vector3, stretch: Vector3, duration: float) -> void:
	if _model == null:
		return
	var base := Vector3.ONE * model_scale
	var tween := create_tween()
	tween.tween_property(_model, "scale", base * squash, duration * 0.35)
	tween.tween_property(_model, "scale", base * stretch, duration * 0.35)
	tween.tween_property(_model, "scale", base, duration * 0.3)


func _on_jump_launch_done() -> void:
	if not _jumping or _anim == null:
		return
	_anim.speed_scale = 0.05


func _on_animation_finished(anim_name: StringName) -> void:
	var finished := String(anim_name)
	if finished == _attack_name:
		_attacking = false
		if _moving and _walk_name != "":
			_play_clip(_walk_name, 0.1)
			_anim.speed_scale = walk_anim_speed
		elif _idle_name != "":
			_play_clip(_idle_name, 0.1)
			_anim.speed_scale = 1.0


func _fit_model() -> void:
	_model.scale = Vector3.ONE * model_scale
	_model.position = Vector3(0.0, y_offset, 0.0)
	_model.rotation_degrees = Vector3(0.0, 180.0, 0.0)


func _apply_anime_skin() -> void:
	_anime_mats.clear()
	_skin_recursive(_model)
	set_evolved_look(0)


func _skin_recursive(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var mesh := mi.mesh
		if mesh:
			for si in mesh.get_surface_count():
				var base_mat := mi.get_active_material(si)
				var entry := _make_anime_material(base_mat)
				mi.set_surface_override_material(si, entry["mat"])
				_anime_mats.append(entry)
	for child in node.get_children():
		_skin_recursive(child)


func _make_anime_material(base_mat: Material) -> Dictionary:
	var src_color := Color(0.22, 0.1, 0.28, 1.0)
	if base_mat is StandardMaterial3D:
		src_color = (base_mat as StandardMaterial3D).albedo_color
	elif base_mat is ORMMaterial3D:
		src_color = (base_mat as ORMMaterial3D).albedo_color

	var is_accent := src_color.r > 0.4 and src_color.r > src_color.g * 1.6

	var mat := ShaderMaterial.new()
	mat.shader = ANIME_SHADER
	if is_accent:
		mat.set_shader_parameter("albedo_color", Color(1.0, 0.25, 0.12))
		mat.set_shader_parameter("use_albedo_texture", false)
		mat.set_shader_parameter("shadow_color", Color(0.35, 0.04, 0.06))
		mat.set_shader_parameter("mid_color", Color(0.7, 0.15, 0.1))
		mat.set_shader_parameter("lit_color", Color(0.95, 0.4, 0.18))
		mat.set_shader_parameter("highlight_color", Color(1.0, 0.75, 0.45))
		mat.set_shader_parameter("hatch_strength", 0.1)
		mat.set_shader_parameter("emission_strength", 0.85)
		mat.set_shader_parameter("emission_color", Color(1.0, 0.3, 0.08))
		mat.set_shader_parameter("rim_color", Color(0.9, 0.35, 0.15))
	else:
		mat.set_shader_parameter("albedo_color", Color(1, 1, 1))
		mat.set_shader_parameter("use_albedo_texture", true)
		mat.set_shader_parameter("albedo_texture", _skin_tex)
		mat.set_shader_parameter("shadow_color", Color(0.07, 0.02, 0.12))
		mat.set_shader_parameter("mid_color", Color(0.18, 0.06, 0.28))
		mat.set_shader_parameter("lit_color", Color(0.55, 0.22, 0.65))
		mat.set_shader_parameter("highlight_color", Color(0.75, 0.45, 0.85))
		mat.set_shader_parameter("hatch_strength", 0.55)
		mat.set_shader_parameter("emission_strength", 0.0)
		mat.set_shader_parameter("emission_color", Color(0.5, 0.15, 0.6))
		mat.set_shader_parameter("rim_color", Color(0.7, 0.25, 0.75))

	mat.set_shader_parameter("shade_threshold", 0.42)
	mat.set_shader_parameter("mid_threshold", 0.1)
	mat.set_shader_parameter("shade_softness", 0.04)
	mat.set_shader_parameter("rim_amount", 0.55)
	mat.set_shader_parameter("rim_threshold", 0.55)
	mat.set_shader_parameter("specular_intensity", 0.45)
	mat.set_shader_parameter("hatch_scale", 26.0)
	mat.set_shader_parameter("light_gain", 0.55)
	mat.set_shader_parameter("ambient_floor", 0.08)

	var outline := ShaderMaterial.new()
	outline.shader = OUTLINE_SHADER
	outline.set_shader_parameter("outline_width", outline_width)
	outline.set_shader_parameter("outline_color", Color(0.02, 0.01, 0.05, 1.0))
	mat.next_pass = outline

	return {"mat": mat, "is_accent": is_accent}


func _apply_stage_look(
	tint: Color,
	shadow: Color,
	mid: Color,
	lit: Color,
	highlight: Color,
	rim: Color,
	emission_mul: float
) -> void:
	for entry in _anime_mats:
		var mat: ShaderMaterial = entry["mat"]
		var is_accent: bool = entry.get("is_accent", false)
		if mat == null:
			continue
		if is_accent:
			mat.set_shader_parameter("emission_strength", 0.85 * emission_mul)
		else:
			mat.set_shader_parameter("albedo_color", tint)
			mat.set_shader_parameter("albedo_texture", _skin_tex)
			mat.set_shader_parameter("use_albedo_texture", true)
			mat.set_shader_parameter("shadow_color", shadow)
			mat.set_shader_parameter("mid_color", mid)
			mat.set_shader_parameter("lit_color", lit)
			mat.set_shader_parameter("highlight_color", highlight)
			mat.set_shader_parameter("rim_color", rim)
			mat.set_shader_parameter("emission_strength", 0.0)
			mat.set_shader_parameter("hatch_strength", 0.6 if _stage >= 1 else 0.55)
		mat.set_shader_parameter("rim_amount", 0.7 if _stage >= 1 else 0.55)
		mat.set_shader_parameter("light_gain", 0.6 if _stage >= 1 else 0.55)


func _find_animation_player(node: Node) -> void:
	if node is AnimationPlayer:
		_anim = node as AnimationPlayer
		return
	for child in node.get_children():
		_find_animation_player(child)
		if _anim:
			return


func _resolve_clip_names() -> void:
	if _anim == null:
		return
	for name in _anim.get_animation_list():
		var lower := String(name).to_lower()
		if _idle_name == "" and lower.contains("idle"):
			_idle_name = String(name)
		elif _walk_name == "" and (lower.contains("walk") or lower.contains("run")):
			_walk_name = String(name)
		elif _attack_name == "" and lower.contains("attack"):
			_attack_name = String(name)
		elif _jump_name == "" and lower.contains("jump"):
			_jump_name = String(name)
	if _walk_name != "" and _anim.has_animation(_walk_name):
		var walk := _anim.get_animation(_walk_name)
		walk.loop_mode = Animation.LOOP_LINEAR
	if _idle_name != "" and _anim.has_animation(_idle_name):
		var idle := _anim.get_animation(_idle_name)
		idle.loop_mode = Animation.LOOP_LINEAR


func _play_clip(clip_name: String, blend: float) -> void:
	if _anim == null or clip_name == "":
		return
	if _anim.current_animation == clip_name and _anim.is_playing():
		return
	_anim.play(clip_name, blend)
