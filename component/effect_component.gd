extends Component
class_name EffectComponent

@export var entity: CharacterBody2D

var effect_registry := {
	"stun": preload("res://component/effect/stun_effect.gd"),
	"slow": preload("res://component/effect/slow_effect.gd"),
	"water_slow": preload("res://component/effect/water_slow_effect.gd"),
	"root": preload("res://component/effect/root_effect.gd"),
	"paralyze": preload("res://component/effect/paralyze_effect.gd"),
	"float": preload("res://component/effect/float_effect.gd"),
	"confusion": preload("res://component/effect/confusion_effect.gd"),
	"airborne": preload("res://component/effect/airborne_effect.gd"),
	"rampage": preload("res://component/effect/rampage_effect.gd"),
	"shock": preload("res://component/effect/shock_effect.gd"),
}

const STATUS_NAMES := {
	"stun": "Stunned",
	"slow": "Slowed",
	"water_slow": "Slowed",
	"root": "Rooted",
	"paralyze": "Paralyzed",
	"float": "Floating",
	"confusion": "Confused",
	"airborne": "Airborne",
	"rampage": "Rampage",
	"shock": "Shocked",
}

func request_effect(effect_name: String, duration: float, level: float):
	if is_multiplayer_authority():
		var pid = entity.get_multiplayer_authority()
		EffectManager.rpc_id(1, "request_add_effect", pid, effect_name, duration, level)

func apply_effect(effect_name: String, duration: float, level: float, effect_id: int, key := ""):
	if not effect_registry.has(effect_name):
		push_error("Effect not found in registry: " + effect_name)
		return

	var old := _find_by_key(key)
	if old:
		if old.effect_name == effect_name and is_equal_approx(old.level, level):
			old.refresh(effect_id, duration)
			return
		_detach(old)

	var effect = effect_registry[effect_name].new(duration, level)
	effect.effect_name = effect_name
	effect.key = key
	effect.name = "effect_%d" % effect_id
	effect.effect_id = effect_id
	effect.component = self
	add_child(effect)
	effect.apply()
	_update_status_label()

func _find_by_key(key: String) -> Effect:
	if key == "":
		return null
	for effect in get_children():
		if effect.key == key and not effect.is_removed:
			return effect
	return null

func find_effect(effect_name: String) -> Effect:
	for effect in get_children():
		if effect.effect_name == effect_name and not effect.is_removed:
			return effect
	return null

func has_effect(effect_name: String) -> bool:
	return find_effect(effect_name) != null

# 依目前還有效的緩速重算移動速度
func refresh_speed():
	var multiplier := 1.0
	for effect in get_children():
		if effect is SlowEffect and not effect.is_removed:
			multiplier *= effect.get_multiplier()
	entity.speed_multiplier = multiplier

func remove_effect(effect_id: int):
	var effect = get_node_or_null("effect_%d" % effect_id)
	if effect and not effect.is_removed:
		_detach(effect)
		_update_status_label()

func clear_effects():
	for effect in get_children():
		if not effect.is_removed:
			_detach(effect)
	_update_status_label()

func _detach(effect: Effect):
	effect.is_removed = true
	effect.remove()
	effect.queue_free()

# 在玩家頭上顯示目前中了哪些效果
func _update_status_label():
	var names: Array[String] = []
	for effect in get_children():
		var status: String = effect.get_status_name()
		if not effect.is_removed and not status in names:
			names.append(status)
	entity.status_label.text = ", ".join(names)

func update_component(delta):
	for effect in get_children():
		effect.update(delta)
		if effect.is_finished() and not effect.is_remove_requested:
			effect.is_remove_requested = true
			var pid = entity.get_multiplayer_authority()
			EffectManager.rpc_id(1, "request_remove_effect", pid, effect.effect_id)
