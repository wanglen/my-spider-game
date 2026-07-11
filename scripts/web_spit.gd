extends Area3D

@export var speed: float = 16.0
@export var damage: float = 18.0
@export var lifetime: float = 2.2
@export var hit_radius: float = 0.35

var _direction: Vector3 = Vector3.FORWARD
var _age: float = 0.0
var _spent: bool = false


func setup(origin: Vector3, direction: Vector3, spit_damage: float) -> void:
	global_position = origin
	_direction = direction.normalized()
	damage = spit_damage
	if _direction.length_squared() > 0.001:
		look_at(global_position + _direction, Vector3.UP)


func _ready() -> void:
	monitoring = true
	monitorable = false


func _physics_process(delta: float) -> void:
	if _spent:
		return
	global_position += _direction * speed * delta
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	_check_hits()


func _check_hits() -> void:
	# Manual overlap: translating Area3D does not always emit body_entered reliably.
	for node in get_tree().get_nodes_in_group("enemies"):
		if not (node is Node3D):
			continue
		var enemy := node as Node3D
		var enemy_point := enemy.global_position + Vector3(0.0, 0.28, 0.0)
		if global_position.distance_to(enemy_point) <= hit_radius:
			_apply_hit(enemy)
			return


func _apply_hit(enemy: Node3D) -> void:
	if _spent:
		return
	_spent = true
	if enemy.has_method("receive_damage"):
		enemy.receive_damage(damage)
	queue_free()
