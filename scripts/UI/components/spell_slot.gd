class_name SpellSlot
extends Button

# 配置畫面下方的欄位，顯示某個技能鍵會放哪一個法術
@export var action := ""

func _ready() -> void:
	%KeyCap.action = action
	%KeyCap.refresh()

func show_spell(spell_id: String) -> void:
	var is_empty := spell_id == ""
	disabled = is_empty
	focus_mode = Control.FOCUS_NONE if is_empty else Control.FOCUS_ALL
	tooltip_text = "" if is_empty else "Click to empty this slot"
	%Icon.visible = not is_empty
	%Icon.texture = null if is_empty else SpellRegistry.get_spell_icon(spell_id)
	%NameLabel.text = "Empty" if is_empty else SpellRegistry.get_spell_info(spell_id)["name"]
	%NameLabel.theme_type_variation = &"Muted" if is_empty else &""
