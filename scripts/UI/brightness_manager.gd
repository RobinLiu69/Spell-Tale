extends CanvasLayer

const MAX_DARKNESS := 0.8 # 最暗時仍看得到畫面

@onready var filter: ColorRect = $BrightnessFilter

func _ready():
	set_brightness(Global.brightness_value)

# value: 0.0 最暗，1.0 原始亮度
func set_brightness(value: float) -> void:
	filter.color = Color(0, 0, 0, clamp(1.0 - value, 0.0, 1.0) * MAX_DARKNESS)
