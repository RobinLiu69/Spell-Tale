class_name RampageEffect
extends Effect

const TINT := Color(1.0, 0.55, 0.45)

# 猴子的暴走衝擊，加成的部分在 Spell.deal_damage
func apply():
	component.entity.player_sprite.self_modulate = TINT

func remove():
	component.entity.player_sprite.self_modulate = Color.WHITE
