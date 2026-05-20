extends Area2D
class_name HulobSceneTransition

@export_file("*.tscn") var target_scene := ""
@export var target_spawn_marker_name := ""
@export var require_interact := true
@export var transition_label := "Enter"
@export var loading_time := 0.18
@export var enabled := true

var triggered := false
var player_nearby: Node2D


func _game_state() -> Node:
	return get_node_or_null("/root/GameState")


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _unhandled_input(event: InputEvent) -> void:
	if not require_interact or triggered or player_nearby == null:
		return
	if not event.is_action_pressed("interact"):
		return
	var game_state := _game_state()
	if game_state != null and bool(game_state.get("input_locked")):
		return

	get_viewport().set_input_as_handled()
	triggered = true
	_load_target_scene()


func _on_body_entered(body: Node2D) -> void:
	if triggered or not enabled or not body.is_in_group("player"):
		return

	player_nearby = body
	if require_interact:
		var ui := get_tree().get_first_node_in_group("game_ui")
		if ui != null and ui.has_method("show_prompt"):
			ui.show_prompt("按 E 進入 " + transition_label)
		return

	triggered = true
	_load_target_scene()


func _on_body_exited(body: Node2D) -> void:
	if body != player_nearby:
		return

	player_nearby = null
	var ui := get_tree().get_first_node_in_group("game_ui")
	if ui != null and ui.has_method("hide_prompt"):
		ui.hide_prompt()


func _load_target_scene() -> void:
	if target_scene == "":
		triggered = false
		return

	var ui := get_tree().get_first_node_in_group("game_ui")
	if ui != null and ui.has_method("hide_prompt"):
		ui.hide_prompt()
	if ui != null and ui.has_method("close_all_windows"):
		ui.close_all_windows()

	var game_state := _game_state()
	if game_state != null:
		game_state.call("set_input_locked", true)

	if game_state != null:
		if target_spawn_marker_name != "":
			game_state.call("set_pending_spawn_marker", target_spawn_marker_name)
			game_state.call("save_continue_scene", target_scene, Vector2.ZERO, false, target_spawn_marker_name)
		else:
			game_state.call("save_continue_scene", target_scene)
		game_state.call("save_game")

	if game_state != null:
		game_state.call("set_input_locked", false)
	var loader := HulobLoadingTransition.new()
	get_tree().root.add_child(loader)
	await loader.load_scene(target_scene, maxf(loading_time, 0.45))
