class_name SpellCard
extends Button

var spell_id := ""

func setup(id: String) -> void:
	spell_id = id
	var info := SpellRegistry.get_spell_info(id)
	%Icon.texture = SpellRegistry.get_spell_icon(id)
	%NameLabel.text = info["name"]
	%Cost.show_cost(info["mana_cost"])

# slot_action 是所在欄位的按鍵動作，空字串代表沒有選
func set_slot(slot_action: String) -> void:
	set_pressed_no_signal(slot_action != "")
	%KeyCap.visible = slot_action != ""
	%KeyCap.action = slot_action
	%KeyCap.refresh()
