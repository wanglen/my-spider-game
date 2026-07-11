extends Node3D

## Color-manga hostile blob sprite (procedural cel-ink).

@export var pixel_size: float = 0.014
@export var y_offset: float = 0.32

var _sprite: AnimatedSprite3D
var _base_modulate: Color = Color.WHITE


func _ready() -> void:
	var frames := SpriteFrames.new()
	frames.add_animation("idle")
	frames.set_animation_speed("idle", 5.0)
	frames.set_animation_loop("idle", true)
	frames.add_frame("idle", MangaArt.enemy_texture(0))
	frames.add_frame("idle", MangaArt.enemy_texture(1))

	_sprite = AnimatedSprite3D.new()
	_sprite.name = "MangaSprite"
	_sprite.sprite_frames = frames
	_sprite.pixel_size = pixel_size
	_sprite.position = Vector3(0.0, y_offset, 0.0)
	_sprite.centered = true
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.shaded = false
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_sprite.alpha_scissor_threshold = 0.35
	_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_sprite)
	_sprite.play("idle")
	_base_modulate = _sprite.modulate


func flash_hit() -> void:
	if _sprite == null:
		return
	_sprite.modulate = Color(1.0, 0.35, 0.4, 1.0)
	var tween := create_tween()
	tween.tween_property(_sprite, "modulate", _base_modulate, 0.18)
