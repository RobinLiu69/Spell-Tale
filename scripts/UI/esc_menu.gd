class_name EscMenu
extends Control

@onready var setting_scene = preload("res://scenes/ui/setting.tscn")

func _ready() -> void:
	$Panel/Box/ContinueAction.action = Callable(self, "_continue_pressed")
	$Panel/Box/ChangeSpellsAction.action = Callable(self, "_change_spells")
	$Panel/Box/SettingAction.action = Callable(self, "_setting_pressed")
	$Panel/Box/LeaveAction.action = Callable(self, "_leave_menu")
	visibility_changed.connect(_on_visibility_changed)
	%ChangeSpellsButton.visible = not Global.is_multiplayer_mode

func _on_visibility_changed() -> void:
	if visible and is_inside_tree():
		update_texts()
		%ContinueButton.grab_focus()

func update_texts() -> void:
	var is_waiting: bool = owner.state == Game.State.WAITING
	%HintLabel.visible = Global.is_multiplayer_mode and not is_waiting
	if not Global.is_multiplayer_mode:
		%LeaveButton.text = "Leave training"
	elif is_waiting:
		%LeaveButton.text = "Close the room"
	else:
		%LeaveButton.text = "Leave the duel"

func _continue_pressed() -> void:
	owner.toggle_pause_menu()

func _change_spells() -> void:
	AudioManager.play_bgm()
	get_tree().change_scene_to_file("res://scenes/ui/spellchoice.tscn")

func _setting_pressed() -> void:
	var setting_screen = setting_scene.instantiate()
	# 關掉設定後讓鍵盤操作回到選單
	setting_screen.tree_exited.connect(_on_visibility_changed)
	owner.get_node("UI").add_child(setting_screen)

func _leave_menu() -> void:
	if Global.is_multiplayer_mode:
		await owner.exit_game()
	get_tree().change_scene_to_file("res://scenes/ui/modechoice.tscn")
	AudioManager.play_bgm()
