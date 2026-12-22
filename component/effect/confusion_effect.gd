class_name ConfusionEffect
extends Effect

# 左右操作顛倒，並停止回魔
func apply():
	component.entity.confusion_count += 1

func remove():
	component.entity.confusion_count -= 1
