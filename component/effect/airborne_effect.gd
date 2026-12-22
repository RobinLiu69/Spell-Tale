extends Effect
class_name AirborneEffect

func apply():
	var behavior_comp = component.entity.get_node_or_null("BehaviorComponent")
	if behavior_comp:
		behavior_comp.get_node("AirborneBehavior").effect_id = effect_id
		behavior_comp.change_behavior("FloatBehavior")

func remove():
	refresh_behavior()
