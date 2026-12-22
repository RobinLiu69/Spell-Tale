class_name AchievementItem
extends PanelContainer

func setup(id: String) -> void:
	var info: Dictionary = AchievementManager.achievements[id]
	%NameLabel.text = info["name"]
	%DescriptionLabel.text = info["description"]
	if not AchievementManager.is_unlocked(id):
		%NameLabel.theme_type_variation = &"StrongMuted"
		%Icon.self_modulate = Color(0.25, 0.28, 0.48)
