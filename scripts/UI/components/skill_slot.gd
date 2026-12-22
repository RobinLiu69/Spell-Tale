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
	%Cost.show_cost(info)

# 火焰彈命中後累積的額外傷害
func show_bonus(amount: int) -> void:
	%Bonus.visible = amount > 0
	%Bonus.text = "+%d" % amount

func update_state(player: Player) -> void:
	var remaining: float = player.cooldown_component.get_remaining(spell_name)
	var is_sealed := spell_name in player.sealed_spells
	%Icon.modulate = Color.WHITE if player.spell_con_component.can_afford(spell_name) and not is_sealed else Color(0.4, 0.42, 0.55)
	%Lock.visible = is_sealed
	%Cost.show_available(player)
	%Shade.visible = remaining > 0.0 and not is_sealed
	%Seconds.visible = %Shade.visible
	if remaining > 0.0:
		%Shade.anchor_top = 1.0 - remaining / cooldown
		%Seconds.text = str(ceili(remaining))

func flash_denied() -> void:
	modulate = DENIED_COLOR
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.25)
