extends Control

const ITEM := preload("res://scenes/ui/components/achievement_item.tscn")

func _ready() -> void:
	$LeaveAction.action = Callable(self, "_leave_achievement")
	for id in AchievementManager.achievements:
		var item: AchievementItem = ITEM.instantiate()
		item.setup(id)
		%Grid.add_child(item)
	%CountLabel.text = "%d of %d unlocked" % [Global.unlocked_achievements.size(), AchievementManager.achievements.size()]
	%BackButton.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_leave_achievement()

func _leave_achievement() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")
