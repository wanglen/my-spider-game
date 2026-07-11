extends CharacterBody3D

signal died
signal health_changed(current: float, maximum: float)
signal leveled_up(new_level: int)
signal evolved(stage: int)

const WEB_SPIT_SCENE := preload("res://scenes/player/web_spit.tscn")

@export var move_speed: float = 2.2
@export var mouse_sensitivity: float = 0.0022
@export var bite_damage: float = 25.0
@export var bite_range: float = 0.85
@export var bite_cooldown: float = 0.45
@export var web_spit_damage: float = 18.0
@export var web_spit_cooldown: float = 0.7

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var health: Health = $Health
@onready var bite_ray: RayCast3D = $Head/BiteRay
@onready var hurt_overlay: ColorRect = $HUD/HurtOverlay
@onready var health_bar: ProgressBar = $HUD/HealthBar
@onready var xp_bar: ProgressBar = $HUD/XPBar
@onready var level_label: Label = $HUD/LevelLabel
@onready var message_label: Label = $HUD/MessageLabel
@onready var crosshair: Label = $HUD/Crosshair

var _pitch: float = 0.0
var _bite_timer: float = 0.0
var _spit_timer: float = 0.0
var _bob_time: float = 0.0
var _paused: bool = false
var _base_camera_pos: Vector3
var _base_head_y: float = 0.2

var level: int = 1
var xp: float = 0.0
var xp_to_next: float = 40.0
var evolution_stage: int = 0
var can_web_spit: bool = false


func _ready() -> void:
	add_to_group("player")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_base_camera_pos = camera.position
	_base_head_y = head.position.y
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)
	_on_health_changed(health.current, health.max_health)
	_update_xp_ui()
	message_label.text = ""
	bite_ray.target_position = Vector3(0, 0, -bite_range)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_toggle_pause()
		return

	if _paused:
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		_pitch = clampf(_pitch - event.relative.y * mouse_sensitivity, deg_to_rad(-75.0), deg_to_rad(75.0))
		head.rotation.x = _pitch


func _physics_process(delta: float) -> void:
	if _paused or health.is_dead:
		return

	_bite_timer = maxf(0.0, _bite_timer - delta)
	_spit_timer = maxf(0.0, _spit_timer - delta)

	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		velocity.y = 0.0

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
		_bob_time += delta * 10.0
		camera.position = _base_camera_pos + Vector3(0.0, sin(_bob_time) * 0.012, 0.0)
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed)
		velocity.z = move_toward(velocity.z, 0.0, move_speed)
		camera.position = camera.position.lerp(_base_camera_pos, delta * 8.0)

	move_and_slide()

	if Input.is_action_just_pressed("attack"):
		_try_bite()
	if can_web_spit and Input.is_action_just_pressed("secondary_attack"):
		_try_web_spit()


func add_xp(amount: float) -> void:
	if health.is_dead or amount <= 0.0:
		return
	xp += amount
	while xp >= xp_to_next:
		xp -= xp_to_next
		_level_up()
	_update_xp_ui()


func _level_up() -> void:
	level += 1
	xp_to_next = 35.0 + float(level) * 20.0
	bite_damage += 6.0
	health.set_max_health(health.max_health + 20.0, true)
	move_speed += 0.12
	leveled_up.emit(level)
	_flash_level_message("Level %d — stronger bite & vitality" % level)
	_update_xp_ui()

	# First evolution unlocks at level 2.
	if level >= 2 and evolution_stage < 1:
		_evolve(1)


func _evolve(stage: int) -> void:
	evolution_stage = stage
	can_web_spit = true
	bite_range = 1.05
	bite_ray.target_position = Vector3(0, 0, -bite_range)
	move_speed += 0.25
	web_spit_damage = 18.0 + float(stage) * 4.0

	# Grow slightly: taller camera / collision = bigger spider.
	var grow := 1.0 + 0.35 * float(stage)
	head.position.y = _base_head_y * grow
	_base_camera_pos.y *= grow
	camera.position = _base_camera_pos
	if collision_shape.shape is CapsuleShape3D:
		var cap := (collision_shape.shape as CapsuleShape3D).duplicate() as CapsuleShape3D
		cap.radius *= grow
		cap.height *= grow
		collision_shape.shape = cap
		collision_shape.position.y = cap.height * 0.5

	evolved.emit(stage)
	_flash_level_message("Evolution! Web Spit unlocked (RMB)")


func _try_bite() -> void:
	if _bite_timer > 0.0:
		return
	_bite_timer = bite_cooldown
	bite_ray.force_raycast_update()
	if bite_ray.is_colliding():
		var collider := bite_ray.get_collider()
		if collider and collider.has_method("receive_damage"):
			collider.receive_damage(bite_damage)
			_flash_crosshair()


func _try_web_spit() -> void:
	if _spit_timer > 0.0:
		return
	_spit_timer = web_spit_cooldown
	var spit := WEB_SPIT_SCENE.instantiate()
	get_tree().current_scene.add_child(spit)
	var origin := camera.global_position - camera.global_transform.basis.z * 0.15
	var dir := -camera.global_transform.basis.z
	if spit.has_method("setup"):
		spit.setup(origin, dir, web_spit_damage)
	_flash_crosshair()


func _flash_crosshair() -> void:
	crosshair.modulate = Color(1.0, 0.35, 0.35)
	var tween := create_tween()
	tween.tween_property(crosshair, "modulate", Color.WHITE, 0.2)


func _flash_level_message(text: String) -> void:
	message_label.text = text
	var tween := create_tween()
	tween.tween_interval(2.0)
	tween.tween_callback(func() -> void:
		if not _paused and not health.is_dead:
			message_label.text = ""
	)


func take_hit(amount: float) -> void:
	health.take_damage(amount)
	_flash_hurt()


func _flash_hurt() -> void:
	hurt_overlay.color.a = 0.45
	var tween := create_tween()
	tween.tween_property(hurt_overlay, "color:a", 0.0, 0.35)


func _on_health_changed(current: float, maximum: float) -> void:
	health_bar.max_value = maximum
	health_bar.value = current
	health_changed.emit(current, maximum)


func _update_xp_ui() -> void:
	xp_bar.max_value = xp_to_next
	xp_bar.value = xp
	var evo := " · Evolved" if evolution_stage > 0 else ""
	level_label.text = "Lv %d%s" % [level, evo]


func _on_died() -> void:
	message_label.text = "You died — press R to restart"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	died.emit()


func _toggle_pause() -> void:
	if health.is_dead:
		return
	_paused = not _paused
	if _paused:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		message_label.text = "Paused — Esc to resume"
		set_physics_process(false)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		message_label.text = ""
		set_physics_process(true)


func _process(_delta: float) -> void:
	if health.is_dead and Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()
