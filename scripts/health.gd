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
