class_name Attack

var damage := 0.0
var element := "" # 空字串代表無屬性
var knockback := 0.0
var crit_chance := 0.0
var effect := {} # {effect_name: [duration, level]}

func serialize() -> Dictionary:
	return {
		"damage": damage,
		"element": element,
		"knockback": knockback,
		"crit_chance": crit_chance,
		"effect": effect,
	}

# 這裡不用 Attack 當型別：腳本參照自己的話，關閉編輯器時會殘留而跳出警告
static func deserialize(data: Dictionary):
	var atk = new()
	atk.damage = data.damage
	atk.element = data.get("element", "")
	atk.knockback = data.knockback
	atk.crit_chance = data.crit_chance
	atk.effect = data.effect
	return atk
