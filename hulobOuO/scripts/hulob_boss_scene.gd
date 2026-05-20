extends Node2D


func _ready() -> void:
	get_tree().paused = false
	var game_state := get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.call("set_input_locked", false)


func _exit_tree() -> void:
	var wind := get_node_or_null("BossRoomWind") as AudioStreamPlayer
	if wind != null:
		wind.stop()
