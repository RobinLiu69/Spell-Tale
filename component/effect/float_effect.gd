class_name FloatEffect
extends Effect

const RISE_SPEED := 50.0

func apply():
	component.entity.velocity.y = -RISE_SPEED

# 在 behavior 之後更新，所以會蓋過重力和跳躍
func update(delta):
	component.entity.velocity.y = -RISE_SPEED
