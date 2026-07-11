extends Node3D

## Wraps Quaternius CC0 spider (Poly Pizza) with scale/orientation for gameplay.

const SPIDER_GLB := preload("res://assets/models/spider_quaternius.glb")

@export var model_scale: float = 0.22
@export var y_offset: float = 0.0
@export var walk_anim_speed: float = 1.35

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


func _ready() -> void:
	_model = SPIDER_GLB.instantiate() as Node3D
	_model.name = "QuaterniusSpider"
	add_child(_model)
	_fit_model()
	_find_animation_player(_model)
	_resolve_clip_names()
	if _anim:
		_anim.animation_finished.connect(_on_animation_finished)
	_play_clip(_idle_name, 0.15)


func set_evolved_look(stage: int) -> void:
	_stage = stage
	var grow := 1.35 if stage >= 1 else 1.0
	scale = Vector3.ONE * grow
	if stage >= 1:
		_tint_meshes(Color(0.55, 0.25, 0.75))
	else:
		_tint_meshes(Color(1, 1, 1))


func set_moving(moving: bool, speed_ratio: float = 1.0) -> void:
	if _anim == null:
		return
	_moving = moving
	# During hop, don't fight the jump clip with walk/idle swaps.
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
	# Use only the launch of the jump clip, sped up — landing is driven by physics.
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
	# Hold mid-air pose lightly until physics lands; avoid playing jump's land keyframes.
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
	# Jump finish is handled by notify_landed(), not the clip end.


func _fit_model() -> void:
	_model.scale = Vector3.ONE * model_scale
	_model.position = Vector3(0.0, y_offset, 0.0)
	# Quaternius spider faces +Z; our body forward is -Z.
	_model.rotation_degrees = Vector3(0.0, 180.0, 0.0)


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


func _tint_meshes(modulate: Color) -> void:
	_tint_recursive(_model, modulate)


func _tint_recursive(node: Node, modulate: Color) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var mesh := mi.mesh
		if mesh:
			for si in mesh.get_surface_count():
				var base_mat := mi.get_active_material(si)
				if base_mat is StandardMaterial3D:
					var mat := (base_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					mat.albedo_color = mat.albedo_color * modulate
					mi.set_surface_override_material(si, mat)
				elif base_mat == null:
					var mat := StandardMaterial3D.new()
					mat.albedo_color = modulate
					mi.set_surface_override_material(si, mat)
	for child in node.get_children():
		_tint_recursive(child, modulate)
