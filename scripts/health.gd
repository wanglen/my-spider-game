class_name Health
extends Node

signal health_changed(current: float, maximum: float)
signal died

@export var max_health: float = 100.0

var current: float
var is_dead: bool = false


func _ready() -> void:
	current = max_health
	health_changed.emit(current, max_health)


func take_damage(amount: float) -> void:
	if is_dead:
		return
	current = maxf(0.0, current - amount)
	health_changed.emit(current, max_health)
	if current <= 0.0:
		is_dead = true
		died.emit()


func heal(amount: float) -> void:
	if is_dead:
		return
	current = minf(max_health, current + amount)
	health_changed.emit(current, max_health)


func reset() -> void:
	is_dead = false
	current = max_health
	health_changed.emit(current, max_health)


func set_max_health(new_max: float, heal_difference: bool = true) -> void:
	var old_max := max_health
	max_health = new_max
	if heal_difference:
		current = minf(max_health, current + maxf(0.0, new_max - old_max))
	else:
		current = minf(current, max_health)
	health_changed.emit(current, max_health)
