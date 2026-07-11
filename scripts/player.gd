extends CharacterBody3D

signal died
signal health_changed(current: float, maximum: float)

@export var move_speed: float = 2.2
@export var mouse_sensitivity: float = 0.0022
@export var bite_damage: float = 25.0
@export var bite_range: float = 0.85
@export var bite_cooldown: float = 0.45

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var health: Health = $Health
@onready var bite_ray: RayCast3D = $Head/BiteRay
@onready var hurt_overlay: ColorRect = $HUD/HurtOverlay
@onready var health_bar: ProgressBar = $HUD/HealthBar
@onready var message_label: Label = $HUD/MessageLabel
@onready var crosshair: Label = $HUD/Crosshair

var _pitch: float = 0.0
var _bite_timer: float = 0.0
var _bob_time: float = 0.0
var _paused: bool = false
var _base_camera_pos: Vector3


func _ready() -> void:
	add_to_group("player")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_base_camera_pos = camera.position
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)
	_on_health_changed(health.current, health.max_health)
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


func _flash_crosshair() -> void:
	crosshair.modulate = Color(1.0, 0.35, 0.35)
	var tween := create_tween()
	tween.tween_property(crosshair, "modulate", Color.WHITE, 0.2)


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


func _on_died() -> void:
	message_label.text = "You died — press R to restart"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	died.emit()


func _toggle_pause() -> void:
	if health.is_dead:
		return
	_paused = not _paused
	get_tree().paused = false  # we pause locally for simpler control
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
