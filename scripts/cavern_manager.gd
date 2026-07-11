extends Node3D

@onready var message_label: Label = $CanvasLayer/MessageLabel
@onready var subtitle_label: Label = $CanvasLayer/SubtitleLabel

var _won: bool = false


func _ready() -> void:
	subtitle_label.text = "Kill foes for XP · evolve at Lv 2 · WASD · LMB bite · RMB web spit (after evolution)"
	message_label.text = ""
	# Give enemies a frame to spawn into the group.
	await get_tree().process_frame
	_check_win()


func _process(_delta: float) -> void:
	if _won:
		if Input.is_action_just_pressed("restart"):
			get_tree().reload_current_scene()
		return
	_check_win()


func _check_win() -> void:
	if _won:
		return
	var enemies := get_tree().get_nodes_in_group("enemies")
	if enemies.is_empty():
		_won = true
		message_label.text = "Chamber cleared — press R to play again"
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var player := get_tree().get_first_node_in_group("player")
		if player and player.has_method("set_physics_process"):
			player.set_physics_process(false)
