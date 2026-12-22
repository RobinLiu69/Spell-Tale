extends Behavior
class_name RootedBehavior

# 不能移動和跳躍，但仍可施法
func enter():
	component.entity.velocity.x = 0
	component.entity.acceleration = 0
	component.entity.disable_input = true

func update_behavior(delta):
	component.entity.velocity.x = 0
	component.entity.velocity.y += component.entity.get_gravity().y * delta

func exit():
	component.entity.disable_input = false
