class_name ConfusionEffect
extends Effect

# 不能施法，也不會獲得魔力
func apply():
	component.entity.confusion_count += 1

func remove():
	component.entity.confusion_count -= 1
