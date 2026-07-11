extends CharacterBody3D

@export var move_speed: float = 1.35
@export var aggro_range: float = 7.0
@export var attack_range: float = 1.15
@export var stop_distance: float = 0.95
@export var attack_damage: float = 8.0
@export var attack_cooldown: float = 1.35
@export var max_health: float = 40.0
@export var xp_reward: float = 35.0

@onready var health: Health = $Health
@onready var mesh: MeshInstance3D = $MeshInstance3D
@onready var attack_timer: Timer = $AttackTimer

var _player: Node3D
var _alive: bool = true
var _base_albedo: Color = Color(0.62, 0.28, 0.9, 1)


func _ready() -> void:
	add_to_group("enemies")
	health.max_health = max_health
	health.reset()
	health.died.connect(_on_died)
	attack_timer.wait_time = attack_cooldown
	attack_timer.one_shot = true
	_player = get_tree().get_first_node_in_group("player") as Node3D
	var mat := mesh.get_active_material(0)
	if mat is ShaderMaterial:
		mesh.material_override = (mat as ShaderMaterial).duplicate()
		var tint: Variant = mesh.material_override.get_shader_parameter("albedo_color")
		if tint is Color:
			_base_albedo = tint


func _physics_process(delta: float) -> void:
	if not _alive:
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
		return

	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		velocity.y = 0.0

	var to_player_3d := _player.global_position - global_position
	var distance_3d := to_player_3d.length()
	var to_player_flat := Vector3(to_player_3d.x, 0.0, to_player_3d.z)
	var distance_flat := to_player_flat.length()

	if distance_3d <= aggro_range and distance_flat > 0.05:
		var dir := to_player_flat.normalized()
		if distance_flat > stop_distance:
			velocity.x = dir.x * move_speed
			velocity.z = dir.z * move_speed
		else:
			velocity.x = move_toward(velocity.x, 0.0, move_speed * 2.0)
			velocity.z = move_toward(velocity.z, 0.0, move_speed * 2.0)
		look_at(global_position + dir, Vector3.UP)
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed)
		velocity.z = move_toward(velocity.z, 0.0, move_speed)

	move_and_slide()

	if distance_3d <= attack_range and distance_3d >= 0.2 and attack_timer.is_stopped():
		_attack_player()


func _attack_player() -> void:
	attack_timer.start()
	if _player and _player.has_method("take_hit"):
		_player.take_hit(attack_damage)


func receive_damage(amount: float) -> void:
	if not _alive:
		return
	health.take_damage(amount)
	_flash_hit()


func _flash_hit() -> void:
	var mat := mesh.material_override
	if mat is ShaderMaterial:
		var sm := mat as ShaderMaterial
		sm.set_shader_parameter("albedo_color", Color(1.0, 0.35, 0.4, 1.0))
		var tween := create_tween()
		tween.tween_callback(func() -> void:
			if is_instance_valid(sm):
				sm.set_shader_parameter("albedo_color", _base_albedo)
		).set_delay(0.18)


func _on_died() -> void:
	_alive = false
	remove_from_group("enemies")
	set_physics_process(false)
	if _player and is_instance_valid(_player) and _player.has_method("add_xp"):
		_player.add_xp(xp_reward)
	queue_free()
