class_name WaterCurtain
extends Area2D

@export var totem: Totem

# 擋下水以外的彈幕，每擋一次圖騰就扣 1 點生命。只在 host 上呼叫
func block(spell: Spell) -> void:
	if spell.is_projectile and spell.element != "water":
		spell.request_remove()
		take_hit()

func take_hit() -> void:
	totem.lose_health.rpc(1.0)
