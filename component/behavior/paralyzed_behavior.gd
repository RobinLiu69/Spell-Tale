extends Behavior
class_name ParalyzedBehavior

# 不能移動也不能施法，仍受重力影響
func enter():
	component.entity.velocity.x = 0
	component.entity.acceleration = 0
	component.entity.disable_input = true
	component.entity.disable_skill = true

func update_behavior(delta):
	component.entity.velocity.x = 0
	component.entity.velocity.y += component.entity.get_gravity().y * delta

func exit():
	component.entity.disable_input = false
	component.entity.disable_skill = false
