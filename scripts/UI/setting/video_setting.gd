extends HBoxContainer
class_name VideoSetting

@onready var resolution_option: OptionButton = $Container/ResolutionOption
@onready var screen_mode_option: OptionButton = $Container/ScreenModeOption
@onready var button_effect: AudioStreamPlayer2D = $"../../../ButtonEffect"
@onready var select_effect: AudioStreamPlayer2D = $"../../../SelectEffect"
@onready var framerate_limit_option: OptionButton = $Container/FramerateLimitOption
@onready var v_sync_check: CheckButton = $"Container/V-SyncCheck"
@onready var brightness_slider: HSlider = $Container/BrightnessSlider



func _ready() -> void:
	resolution_option.connect("item_selected", Callable(self, "_on_resolution_option_item_selected"))
	screen_mode_option.connect("item_selected", Callable(self, "_on_screen_mode_item_selected"))
	framerate_limit_option.connect("item_selected",Callable(self,"_on_framerate_option_item_selected"))
	v_sync_check.button_pressed = DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED
	v_sync_check.connect("toggled", Callable(self, "_on_vsync_check"))
	brightness_slider.value = Global.brightness_value
	brightness_slider.connect("value_changed",Callable(self,"_on_brightness_slider_value_changed"))
	resolution_option.select(Global.resolution_index)
	screen_mode_option.select(Global.screen_mode_index)
	framerate_limit_option.select(Global.framerate_limit_index)
	
	
func _on_resolution_option_pressed() -> void:
	button_effect.play()

func _on_resolution_option_item_selected(index: int) -> void:
	select_effect.play()
	Global.resolution_index = index
	Global.apply_window_settings()

func _on_screen_mode_item_selected(index: int) -> void:
	select_effect.play()
	Global.screen_mode_index = index
	Global.apply_window_settings()

func _on_vsync_check(pressed: bool) -> void:
	button_effect.play()
	Global.vsync_check_status = pressed
	Global.apply_vsync()

func _on_framerate_option_item_selected(index: int) -> void:
	select_effect.play()
	Global.framerate_limit_index = index
	Global.apply_framerate_limit()

func _on_brightness_slider_value_changed(value: float) -> void:
	Global.brightness_value = value
	BrightnessManager.set_brightness(value)
