class_name SkillSlot
extends Control

# 對戰畫面下方的技能格：按鍵、花費、冷卻，魔力不夠時變暗
@export var action := ""

const DENIED_COLOR := Color("e3553f")

var spell_name := ""
var cooldown := 0.0

func _ready() -> void:
	%KeyCap.action = action
	%KeyCap.refresh()

func show_spell(new_spell_name: String) -> void:
	spell_name = new_spell_name
	var info := SpellRegistry.get_spell_info(spell_name)
	cooldown = info["cooldown"]
	%Icon.texture = SpellRegistry.get_spell_icon(spell_name)
	%Cost.show_cost(info["mana_cost"])

# 火焰彈命中後累積的額外傷害
func show_bonus(amount: int) -> void:
	%Bonus.visible = amount > 0
	%Bonus.text = "+%d" % amount

func update_state(remaining: float, mana: ManaComponent) -> void:
	var has_mana := mana.has_enough_multi(SpellRegistry.get_spell_info(spell_name)["mana_cost"])
	%Icon.modulate = Color.WHITE if has_mana else Color(0.4, 0.42, 0.55)
	%Cost.show_available(mana.current_mana)
	%Shade.visible = remaining > 0.0
	%Seconds.visible = remaining > 0.0
	if remaining > 0.0:
		%Shade.anchor_top = 1.0 - remaining / cooldown
		%Seconds.text = str(ceili(remaining))

func flash_denied() -> void:
	modulate = DENIED_COLOR
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.25)
