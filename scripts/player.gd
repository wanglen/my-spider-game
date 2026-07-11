extends CharacterBody3D

signal died
signal health_changed(current: float, maximum: float)
signal leveled_up(new_level: int)
signal evolved(stage: int)

const WEB_SPIT_SCENE := preload("res://scenes/player/web_spit.tscn")

@export var move_speed: float = 2.6
@export var mouse_sensitivity: float = 0.0024
@export var turn_speed: float = 18.0
@export var jump_velocity: float = 4.8
@export var jump_forward_boost: float = 2.0
@export var jump_ungrounded_time: float = 0.16
@export var air_gravity: float = 10.5
@export var stick_gravity: float = 28.0
@export var stick_distance: float = 0.55
@export var hover_height: float = 0.12
@export var align_speed: float = 12.0
@export var wall_attach_range: float = 0.7
@export var bite_damage: float = 40.0
@export var bite_range: float = 2.2
@export var bite_cooldown: float = 0.35
@export var bite_aim_dot: float = 0.15
@export var web_spit_damage: float = 18.0
@export var web_spit_cooldown: float = 0.7
@export var camera_distance: float = 2.4
@export var min_pitch_deg: float = -55.0
@export var max_pitch_deg: float = 25.0

@onready var model: Node3D = $Model
@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var health: Health = $Health
@onready var hurt_overlay: ColorRect = $HUD/HurtOverlay
@onready var health_bar: ProgressBar = $HUD/HealthBar
@onready var xp_bar: ProgressBar = $HUD/XPBar
@onready var level_label: Label = $HUD/LevelLabel
@onready var message_label: Label = $HUD/MessageLabel
@onready var crosshair: Label = $HUD/Crosshair

var _yaw: float = 0.0
var _pitch: float = deg_to_rad(-18.0)
var _bite_timer: float = 0.0
var _spit_timer: float = 0.0
var _paused: bool = false
var _base_model_scale: Vector3 = Vector3.ONE

var _surface_normal: Vector3 = Vector3.UP
var _grounded: bool = false
var _was_grounded: bool = false
var _jump_cooldown: float = 0.0
var _in_jump: bool = false

var level: int = 1
var xp: float = 0.0
var xp_to_next: float = 40.0
var evolution_stage: int = 0
var can_web_spit: bool = false


func _ready() -> void:
	add_to_group("player")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_base_model_scale = model.scale
	floor_max_angle = deg_to_rad(179.0)
	floor_snap_length = 0.15
	_surface_normal = Vector3.UP
	global_transform.basis = _basis_from_normal(Vector3.UP, Vector3.FORWARD)
	# Camera stays world-oriented while the body crawls walls/ceilings.
	camera_pivot.top_level = true
	spring_arm.spring_length = camera_distance
	spring_arm.collision_mask = 1
	_update_camera_rig()
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)
	_on_health_changed(health.current, health.max_health)
	_update_xp_ui()
	message_label.text = ""
	if model.has_method("set_evolved_look"):
		model.set_evolved_look(0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_toggle_pause()
		return

	if _paused or health.is_dead:
		return

	if event.is_action_pressed("attack"):
		_try_bite()
		return
	if can_web_spit and event.is_action_pressed("secondary_attack"):
		_try_web_spit()
		return
	if event.is_action_pressed("jump"):
		_try_jump()
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw -= event.relative.x * mouse_sensitivity
		_pitch = clampf(
			_pitch - event.relative.y * mouse_sensitivity,
			deg_to_rad(min_pitch_deg),
			deg_to_rad(max_pitch_deg)
		)


func _physics_process(delta: float) -> void:
	if _paused or health.is_dead:
		return

	_bite_timer = maxf(0.0, _bite_timer - delta)
	_spit_timer = maxf(0.0, _spit_timer - delta)
	_jump_cooldown = maxf(0.0, _jump_cooldown - delta)

	_update_surface(delta)

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := _camera_move_on_surface(input_dir)

	if _grounded and _jump_cooldown <= 0.0:
		# Stick into the surface so we can walk on walls/ceilings.
		var into_surface := -_surface_normal * stick_gravity * delta
		velocity += into_surface
		# Kill outward velocity so we don't bounce off.
		var outward := velocity.dot(_surface_normal)
		if outward > 0.0:
			velocity -= _surface_normal * outward
	else:
		velocity += Vector3.DOWN * air_gravity * delta

	if direction.length_squared() > 0.001:
		var target_vel := direction * move_speed
		# Preserve stick/jump component along normal.
		var normal_speed := velocity.dot(_surface_normal)
		velocity = target_vel + _surface_normal * normal_speed
	else:
		# Dampen along surface plane only.
		var normal_speed := velocity.dot(_surface_normal)
		var planar := velocity - _surface_normal * normal_speed
		planar = planar.move_toward(Vector3.ZERO, move_speed * 4.0 * delta)
		velocity = planar + _surface_normal * normal_speed

	# Always face where the crosshair is aiming (on the current surface).
	var aim_dir := _aim_direction_on_surface()
	if aim_dir.length_squared() > 0.001:
		_face_direction(aim_dir, delta)

	up_direction = _surface_normal
	move_and_slide()
	_update_camera_rig()

	# Landing: end hop as soon as we stick again (one continuous motion).
	if _in_jump and _grounded and _jump_cooldown <= 0.0:
		_in_jump = false
		if model.has_method("notify_landed"):
			model.notify_landed(_moving_now())

	_was_grounded = _grounded

	var planar_speed := (velocity - _surface_normal * velocity.dot(_surface_normal)).length()
	if model.has_method("set_moving"):
		model.set_moving(_grounded and planar_speed > 0.15, planar_speed / maxf(move_speed, 0.001))


func _moving_now() -> bool:
	var planar_speed := (velocity - _surface_normal * velocity.dot(_surface_normal)).length()
	return planar_speed > 0.15


func _try_jump() -> void:
	if not _grounded or _jump_cooldown > 0.0 or _in_jump:
		return
	_jump_cooldown = jump_ungrounded_time
	_grounded = false
	_in_jump = true

	# Keep current planar motion and add a short pounce along aim + off the surface.
	var normal_speed := maxf(velocity.dot(_surface_normal), 0.0)
	var planar := velocity - _surface_normal * velocity.dot(_surface_normal)
	var aim := _aim_direction_on_surface()
	if aim.length_squared() < 0.001:
		aim = -global_transform.basis.z
		aim = (aim - _surface_normal * aim.dot(_surface_normal)).normalized()
	velocity = planar + aim * jump_forward_boost + _surface_normal * (jump_velocity + normal_speed * 0.25)

	if model.has_method("play_jump"):
		model.play_jump()


func _update_surface(delta: float) -> void:
	if _jump_cooldown > 0.0:
		_grounded = false
		return

	var space := get_world_3d().direct_space_state
	var exclude: Array[RID] = [get_rid()]

	# Primary: stick ray opposite current body up.
	var down := -_surface_normal
	var origin := global_position + _surface_normal * 0.2
	var hit := _ray(space, origin, origin + down * stick_distance, exclude)

	# If airborne / leaving floor, also probe around for nearby walls to attach.
	if hit.is_empty():
		hit = _probe_nearby_surface(space, exclude)

	if hit.is_empty():
		_grounded = false
		# Ease back toward world-up while falling.
		_surface_normal = _surface_normal.slerp(Vector3.UP, clampf(2.0 * delta, 0.0, 1.0)).normalized()
		_align_body(_surface_normal, delta)
		return

	_grounded = true
	var normal: Vector3 = hit.normal
	if normal.length_squared() < 0.001:
		normal = _surface_normal
	_surface_normal = _surface_normal.slerp(normal.normalized(), clampf(align_speed * delta, 0.0, 1.0)).normalized()
	# Keep a tiny hover so collision doesn't jitter.
	var target_pos: Vector3 = hit.position + hit.normal * hover_height
	global_position = global_position.lerp(target_pos, clampf(18.0 * delta, 0.0, 1.0))
	_align_body(_surface_normal, delta)


func _probe_nearby_surface(space: PhysicsDirectSpaceState3D, exclude: Array[RID]) -> Dictionary:
	var dirs: Array[Vector3] = [
		-_surface_normal,
		Vector3.DOWN,
		Vector3.UP,
		Vector3.LEFT,
		Vector3.RIGHT,
		Vector3.FORWARD,
		Vector3.BACK,
		-global_transform.basis.z,
		global_transform.basis.z,
		global_transform.basis.x,
		-global_transform.basis.x,
	]
	var best: Dictionary = {}
	var best_dist := wall_attach_range
	for dir in dirs:
		if dir.length_squared() < 0.001:
			continue
		var ndir := dir.normalized()
		var origin := global_position + _surface_normal * 0.05
		var hit := _ray(space, origin, origin + ndir * wall_attach_range, exclude)
		if hit.is_empty():
			continue
		var dist: float = origin.distance_to(hit.position)
		if dist < best_dist:
			best_dist = dist
			best = hit
	return best


func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, exclude: Array[RID]) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = 1
	query.exclude = exclude
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return space.intersect_ray(query)


func _align_body(normal: Vector3, delta: float) -> void:
	var prefer_forward := -global_transform.basis.z
	var target := _basis_from_normal(normal, prefer_forward).orthonormalized()
	_slerp_basis(target, clampf(align_speed * delta, 0.0, 1.0))


func _face_direction(direction: Vector3, delta: float) -> void:
	var prefer := direction.normalized()
	var target := _basis_from_normal(_surface_normal, prefer).orthonormalized()
	_slerp_basis(target, clampf(turn_speed * delta, 0.0, 1.0))


func _slerp_basis(target: Basis, weight: float) -> void:
	var from_q := global_transform.basis.get_rotation_quaternion()
	var to_q := target.get_rotation_quaternion()
	global_transform.basis = Basis(from_q.slerp(to_q, weight)).orthonormalized()


func _basis_from_normal(normal: Vector3, prefer_forward: Vector3) -> Basis:
	var up := normal.normalized()
	var forward := prefer_forward - up * prefer_forward.dot(up)
	if forward.length_squared() < 0.0001:
		forward = Vector3.FORWARD - up * Vector3.FORWARD.dot(up)
		if forward.length_squared() < 0.0001:
			forward = Vector3.RIGHT - up * Vector3.RIGHT.dot(up)
	forward = forward.normalized()
	# Right-handed: X = forward × up, Z = X × up (= -forward when aligned).
	var right := forward.cross(up).normalized()
	var back := right.cross(up).normalized()
	return Basis(right, up, back).orthonormalized()


func _camera_move_on_surface(input_dir: Vector2) -> Vector3:
	if input_dir.length_squared() < 0.001:
		return Vector3.ZERO
	var cam_f := -camera.global_transform.basis.z
	var cam_r := camera.global_transform.basis.x
	cam_f = cam_f - _surface_normal * cam_f.dot(_surface_normal)
	cam_r = cam_r - _surface_normal * cam_r.dot(_surface_normal)
	if cam_f.length_squared() < 0.0001:
		cam_f = -global_transform.basis.z
		cam_f = cam_f - _surface_normal * cam_f.dot(_surface_normal)
	if cam_r.length_squared() < 0.0001:
		cam_r = global_transform.basis.x
		cam_r = cam_r - _surface_normal * cam_r.dot(_surface_normal)
	cam_f = cam_f.normalized()
	cam_r = cam_r.normalized()
	return (cam_r * input_dir.x + cam_f * -input_dir.y).normalized()


func _update_camera_rig() -> void:
	camera_pivot.global_position = global_position + _surface_normal * 0.35
	# Orbit around world up so wall crawling stays readable.
	camera_pivot.global_basis = Basis(Vector3.UP, _yaw)
	spring_arm.rotation.x = _pitch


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

	if level >= 2 and evolution_stage < 1:
		_evolve(1)


func _evolve(stage: int) -> void:
	evolution_stage = stage
	can_web_spit = true
	bite_range = maxf(bite_range, 2.4)
	move_speed += 0.25
	web_spit_damage = 18.0 + float(stage) * 4.0

	var grow := 1.0 + 0.35 * float(stage)
	model.scale = _base_model_scale * grow
	if collision_shape.shape is CapsuleShape3D:
		var cap := (collision_shape.shape as CapsuleShape3D).duplicate() as CapsuleShape3D
		cap.radius *= grow
		cap.height *= grow
		collision_shape.shape = cap
		collision_shape.position.y = cap.height * 0.5
	spring_arm.spring_length = camera_distance * grow
	if model.has_method("set_evolved_look"):
		model.set_evolved_look(stage)

	evolved.emit(stage)
	_flash_level_message("Evolution! Web Spit unlocked (RMB)")


func _aim_direction_on_surface() -> Vector3:
	# Project camera look (crosshair) onto the walkable surface plane.
	var look := -camera.global_transform.basis.z
	var planar := look - _surface_normal * look.dot(_surface_normal)
	if planar.length_squared() < 0.0001:
		# Looking almost straight along the surface normal — keep current facing.
		planar = -global_transform.basis.z
		planar = planar - _surface_normal * planar.dot(_surface_normal)
	if planar.length_squared() < 0.0001:
		return Vector3.ZERO
	return planar.normalized()


func _aim_origin() -> Vector3:
	return global_position + _surface_normal * 0.18


func _aim_forward() -> Vector3:
	# Prefer true camera ray for attacks; fall back to body facing.
	var forward := -camera.global_transform.basis.z
	if forward.length_squared() < 0.001:
		forward = -global_transform.basis.z
	return forward.normalized()


func _try_bite() -> void:
	if _bite_timer > 0.0:
		return
	_bite_timer = bite_cooldown

	var target := _find_bite_target()
	if target == null:
		_flash_level_message("Miss — get closer and face the enemy")
		return

	target.receive_damage(bite_damage)
	_flash_crosshair()
	if model.has_method("play_attack"):
		model.play_attack()
	var hp_left := "?"
	if target.has_node("Health"):
		var h: Health = target.get_node("Health")
		hp_left = str(int(h.current))
	_flash_level_message("Bite hit! Enemy HP %s" % hp_left)


func _find_bite_target() -> Node3D:
	var space := get_world_3d().direct_space_state
	var origin := _aim_origin()
	var forward := _aim_forward()
	var query := PhysicsRayQueryParameters3D.create(origin, origin + forward * bite_range)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.collision_mask = 4
	query.exclude = [get_rid()]
	var hit := space.intersect_ray(query)
	if hit and hit.collider and hit.collider.has_method("receive_damage"):
		return hit.collider

	var best: Node3D = null
	var best_score := -999.0
	var face := -global_transform.basis.z
	face = face - _surface_normal * face.dot(_surface_normal)
	if face.length_squared() > 0.001:
		face = face.normalized()
	else:
		face = Vector3(forward.x, 0.0, forward.z).normalized()

	for node in get_tree().get_nodes_in_group("enemies"):
		if not (node is Node3D):
			continue
		var enemy := node as Node3D
		var aim_point: Vector3 = enemy.global_position + Vector3(0.0, 0.25, 0.0)
		var to := aim_point - origin
		var dist := to.length()
		if dist > bite_range or dist < 0.01:
			continue
		var to_flat := to - _surface_normal * to.dot(_surface_normal)
		if to_flat.length_squared() < 0.001:
			continue
		to_flat = to_flat.normalized()
		var facing := face.dot(to_flat)
		if facing < bite_aim_dot:
			continue
		var score := facing * 2.0 - dist * 0.1
		if score > best_score:
			best_score = score
			best = enemy
	return best


func _try_web_spit() -> void:
	if _spit_timer > 0.0:
		return
	_spit_timer = web_spit_cooldown
	var spit := WEB_SPIT_SCENE.instantiate()
	get_tree().current_scene.add_child(spit)
	var origin := _aim_origin() - global_transform.basis.z * 0.25
	var dir := _aim_forward()
	var face := -global_transform.basis.z
	if absf(dir.dot(_surface_normal)) > 0.85:
		dir = (face - _surface_normal * 0.1).normalized()
	if spit.has_method("setup"):
		spit.setup(origin, dir, web_spit_damage)
	_flash_crosshair()
	_flash_level_message("Web spit!")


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
