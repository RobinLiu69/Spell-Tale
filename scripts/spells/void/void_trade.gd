class_name VoidTrade
extends Spell

# 用生命值換暗魔力，代價寫在 spells.json 的 health_cost

const MANA_GAINED := 2

@onready var heart: Sprite2D = $Heart
@onready var orbs: Node2D = $Orbs

func _ready() -> void:
	visible = false

# 施法者自己確認過生命值才會施放，但送到 host 的途中可能又受了傷，所以由 host 再確認一次
func cast() -> bool:
	if multiplayer.is_server():
		var cost: float = SpellRegistry.get_spell_info("void_trade")["health_cost"]
		if source.health_component.health <= cost:
			request_remove()
			return false
		trade.rpc(cost)
	return true

@rpc("any_peer", "call_local")
func trade(cost: float) -> void:
	source.health_component.pay(cost)
	if source.is_multiplayer_authority():
		source.mana_component.gain_mana(element, MANA_GAINED)
	_animate()

# 胸口浮出一顆心，變成兩顆魔力再收回身上
func _animate() -> void:
	visible = true
	heart.scale = Vector2.ZERO
	orbs.scale = Vector2.ZERO
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(heart, "scale", Vector2.ONE, 0.25)
	tween.tween_callback(heart.hide)
	tween.tween_property(orbs, "scale", Vector2.ONE, 0.2)
	tween.tween_property(orbs, "scale", Vector2.ZERO, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(request_remove)
