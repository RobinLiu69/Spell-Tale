class_name SlowEffect
extends Effect

# level 是移動速度倍率，例如 0.7 代表緩速 30%
func apply():
	component.refresh_speed()

func remove():
	component.refresh_speed()

func get_multiplier() -> float:
	return clampf(level, 0.05, 1.0)
