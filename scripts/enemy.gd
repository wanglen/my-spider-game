extends CharacterBody3D

@export var move_speed: float = 1.6
@export var aggro_range: float = 7.0
@export var attack_range: float = 0.9
@export var attack_damage: float = 12.0
@export var attack_cooldown: float = 1.1
@export var max_health: float = 60.0
@export var xp_reward: float = 35.0

@onready var health: Health = $Health
@onready var mesh: MeshInstance3D = $MeshInstance3D
@onready var attack_timer: Timer = $AttackTimer

var _player: Node3D
var _alive: bool = true


func _ready() -> void:
	add_to_group("enemies")
	health.max_health = max_health
	health.reset()
	health.died.connect(_on_died)
	attack_timer.wait_time = attack_cooldown
	attack_timer.one_shot = true
	_player = get_tree().get_first_node_in_group("player") as Node3D
	var base_mat := mesh.get_active_material(0)
	if base_mat:
		mesh.material_override = base_mat.duplicate()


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

	var to_player := _player.global_position - global_position
	to_player.y = 0.0
	var distance := to_player.length()

	if distance <= aggro_range and distance > 0.05:
		var dir := to_player.normalized()
		velocity.x = dir.x * move_speed
		velocity.z = dir.z * move_speed
		look_at(global_position + dir, Vector3.UP)
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed)
		velocity.z = move_toward(velocity.z, 0.0, move_speed)

	move_and_slide()

	if distance <= attack_range and attack_timer.is_stopped():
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
	var mat := mesh.get_active_material(0)
	if mat is StandardMaterial3D:
		var original: Color = mat.albedo_color
		mat.albedo_color = Color(1.0, 0.4, 0.4)
		var tween := create_tween()
		tween.tween_callback(func() -> void:
			if is_instance_valid(mat):
				mat.albedo_color = original
		).set_delay(0.12)


func _on_died() -> void:
	_alive = false
	remove_from_group("enemies")
	set_physics_process(false)
	if _player and is_instance_valid(_player) and _player.has_method("add_xp"):
		_player.add_xp(xp_reward)
	queue_free()
