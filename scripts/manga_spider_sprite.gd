extends Node3D

## Color-manga billboard spider with the same animation hooks as spider_model.gd.

@export var pixel_size: float = 0.012
@export var y_offset: float = 0.22

var _sprite: AnimatedSprite3D
var _stage: int = 0
var _moving: bool = false
var _attacking: bool = false
var _jumping: bool = false
var _frames_base: SpriteFrames
var _frames_evolved: SpriteFrames


func _ready() -> void:
	_frames_base = _build_frames(false)
	_frames_evolved = _build_frames(true)
	_sprite = AnimatedSprite3D.new()
	_sprite.name = "MangaSprite"
	_sprite.sprite_frames = _frames_base
	_sprite.pixel_size = pixel_size
	_sprite.position = Vector3(0.0, y_offset, 0.0)
	_sprite.centered = true
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.shaded = false
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_sprite.alpha_scissor_threshold = 0.4
	# Face body forward (-Z), matching Quaternius orientation convention.
	_sprite.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	add_child(_sprite)
	_sprite.play("idle")


func set_evolved_look(stage: int) -> void:
	_stage = stage
	var grow := 1.35 if stage >= 1 else 1.0
	scale = Vector3.ONE * grow
	if _sprite == null:
		return
	var anim := _sprite.animation
	_sprite.sprite_frames = _frames_evolved if stage >= 1 else _frames_base
	if _sprite.sprite_frames.has_animation(anim):
		_sprite.play(anim)
	else:
		_sprite.play("idle")


func set_moving(moving: bool, speed_ratio: float = 1.0) -> void:
	_moving = moving
	if _sprite == null or _attacking or _jumping:
		return
	if moving:
		_play("walk")
		_sprite.speed_scale = clampf(speed_ratio, 0.7, 1.6)
	else:
		_play("idle")
		_sprite.speed_scale = 1.0


func play_attack() -> void:
	if _sprite == null:
		return
	_attacking = true
	_jumping = false
	_play("attack")
	_sprite.speed_scale = 1.35
	get_tree().create_timer(0.35).timeout.connect(_on_attack_done, CONNECT_ONE_SHOT)


func play_jump() -> void:
	if _sprite == null:
		return
	_jumping = true
	_attacking = false
	_play("jump")
	_sprite.speed_scale = 1.0
	_pulse_scale(Vector3(1.12, 0.82, 1.12), Vector3(0.92, 1.12, 0.92), 0.2)


func notify_landed(moving: bool = false) -> void:
	_jumping = false
	_moving = moving
	_pulse_scale(Vector3(1.16, 0.84, 1.16), Vector3.ONE, 0.14)
	if _sprite == null:
		return
	if moving:
		_play("walk")
		_sprite.speed_scale = 1.2
	else:
		_play("idle")
		_sprite.speed_scale = 1.0


func _on_attack_done() -> void:
	_attacking = false
	if _jumping:
		return
	if _moving:
		_play("walk")
	else:
		_play("idle")
	_sprite.speed_scale = 1.0


func _play(anim_name: String) -> void:
	if _sprite.animation == anim_name and _sprite.is_playing():
		return
	_sprite.play(anim_name)


func _pulse_scale(squash: Vector3, stretch: Vector3, duration: float) -> void:
	if _sprite == null:
		return
	var base := Vector3.ONE
	var tween := create_tween()
	tween.tween_property(_sprite, "scale", base * squash, duration * 0.35)
	tween.tween_property(_sprite, "scale", base * stretch, duration * 0.35)
	tween.tween_property(_sprite, "scale", base, duration * 0.3)


func _build_frames(evolved: bool) -> SpriteFrames:
	var frames := SpriteFrames.new()
	_add_anim(frames, "idle", "idle", 2, 4.0, true, evolved)
	_add_anim(frames, "walk", "walk", 4, 8.0, true, evolved)
	_add_anim(frames, "attack", "attack", 2, 8.0, false, evolved)
	_add_anim(frames, "jump", "jump", 1, 1.0, false, evolved)
	return frames


func _add_anim(
	frames: SpriteFrames,
	anim_name: String,
	pose: String,
	count: int,
	fps: float,
	loop: bool,
	evolved: bool
) -> void:
	if frames.has_animation(anim_name):
		frames.remove_animation(anim_name)
	frames.add_animation(anim_name)
	frames.set_animation_speed(anim_name, fps)
	frames.set_animation_loop(anim_name, loop)
	for i in count:
		frames.add_frame(anim_name, MangaArt.spider_texture(pose, i, evolved))
