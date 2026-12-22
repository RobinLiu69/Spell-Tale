class_name WaterSlowEffect
extends SlowEffect

# 水造成的緩速：海獺的親水性會把它轉成一樣多的加速
func get_multiplier() -> float:
	var multiplier := super()
	return 2.0 - multiplier if component.entity.passive_component.is_hydrophilic() else multiplier

func get_status_name() -> String:
	return "Swift" if get_multiplier() > 1.0 else super()
