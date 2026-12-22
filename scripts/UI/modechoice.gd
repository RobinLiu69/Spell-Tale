extends Control

func _ready() -> void:
	$LeaveAction.action = Callable(self, "_on_leave_pressed")
	$Modes/BattleAction.action = Callable(self, "_go_to_online_battle")
	$Modes/TrainingAction.action = Callable(self, "_go_to_training_room")
	%BattleButton.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_leave_pressed()

func _on_leave_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _go_to_online_battle() -> void:
	Global.is_multiplayer_mode = true
	get_tree().change_scene_to_file("res://scenes/ui/spellchoice.tscn")

func _go_to_training_room() -> void:
	Global.is_multiplayer_mode = false
	get_tree().change_scene_to_file("res://scenes/ui/spellchoice.tscn")
