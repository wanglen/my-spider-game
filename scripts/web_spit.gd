extends Area3D

@export var speed: float = 14.0
@export var damage: float = 18.0
@export var lifetime: float = 2.2

var _direction: Vector3 = Vector3.FORWARD
var _age: float = 0.0


func setup(origin: Vector3, direction: Vector3, spit_damage: float) -> void:
	global_position = origin
	_direction = direction.normalized()
	damage = spit_damage
	look_at(global_position + _direction, Vector3.UP)


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	monitoring = true


func _physics_process(delta: float) -> void:
	global_position += _direction * speed * delta
	_age += delta
	if _age >= lifetime:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		return
	if body.has_method("receive_damage"):
		body.receive_damage(damage)
	queue_free()
