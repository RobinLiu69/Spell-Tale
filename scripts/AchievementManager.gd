extends Node

var achievements: Dictionary = {}

func _ready() -> void:
	var file := FileAccess.open("res://data/achievements.json", FileAccess.READ)
	if file:
		achievements = JSON.parse_string(file.get_as_text())
		file.close()
	else:
		push_error("Failed to load res://data/achievements.json")

func is_unlocked(id: String) -> bool:
	return id in Global.unlocked_achievements

func unlock(id: String) -> void:
	if is_unlocked(id) or not achievements.has(id):
		return
	Global.unlocked_achievements.append(id)
	Global.save_config()
	Notice.show_message("Achievement unlocked: %s" % achievements[id]["name"], preload("res://resources/images/ui_assets/trophy.png"))

func record_cast(spell_name: String) -> void:
	if spell_name in Global.cast_spells:
		return
	Global.cast_spells.append(spell_name)
	for id in SpellRegistry.get_spell_list():
		if not id in Global.cast_spells:
			return
	unlock("full_spellbook")
