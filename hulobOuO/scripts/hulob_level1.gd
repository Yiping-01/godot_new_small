extends Node2D


func _ready() -> void:
	get_tree().paused = false
	var game_state := get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.call("set_input_locked", false)
	call_deferred("_show_area_title")


func _show_area_title() -> void:
	var ui := get_tree().get_first_node_in_group("game_ui")
	if ui != null and ui.has_method("show_area_title"):
		ui.show_area_title("深海入口", "")
