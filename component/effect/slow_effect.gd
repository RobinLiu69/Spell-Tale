class_name SlowEffect
extends Effect

var multiplier := 1.0

# level 是移動速度倍率，例如 0.5 代表速度減半
func apply():
	multiplier = clamp(level, 0.05, 1.0)
	component.entity.speed_multiplier *= multiplier

func remove():
	component.entity.speed_multiplier /= multiplier
