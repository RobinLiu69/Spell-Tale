class_name Backdrop
extends TextureRect

# 所有畫面共用的背景：同一張圖依畫面調成不同時段，越接近決鬥天色越暗
@export_range(0.0, 3.0) var hour := 0.0

const FADE_TIME := 0.8

func _ready() -> void:
	_show_hour(Global.sky_hour)
	create_tween().tween_method(_show_hour, Global.sky_hour, hour, FADE_TIME)
	Global.sky_hour = hour

func _show_hour(value: float) -> void:
	(material as ShaderMaterial).set_shader_parameter("hour", value)
