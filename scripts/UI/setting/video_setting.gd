class_name VideoSetting
extends VBoxContainer

@onready var resolution_option: OptionButton = %ResolutionOption
@onready var screen_mode_option: OptionButton = %ScreenModeOption
@onready var framerate_limit_option: OptionButton = %FramerateLimitOption
@onready var v_sync_check: CheckButton = %VSyncCheck
@onready var brightness_slider: HSlider = %BrightnessSlider

func _ready() -> void:
	resolution_option.select(Global.resolution_index)
	screen_mode_option.select(Global.screen_mode_index)
	framerate_limit_option.select(Global.framerate_limit_index)
	v_sync_check.button_pressed = DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED
	brightness_slider.value = Global.brightness_value
	_update_display()

	resolution_option.item_selected.connect(_on_resolution_option_item_selected)
	screen_mode_option.item_selected.connect(_on_screen_mode_item_selected)
	framerate_limit_option.item_selected.connect(_on_framerate_option_item_selected)
	v_sync_check.toggled.connect(_on_vsync_check)
	brightness_slider.value_changed.connect(_on_brightness_slider_value_changed)

func _on_resolution_option_item_selected(index: int) -> void:
	AudioManager.play_click_sound()
	Global.resolution_index = index
	Global.apply_window_settings()

func _on_screen_mode_item_selected(index: int) -> void:
	AudioManager.play_click_sound()
	Global.screen_mode_index = index
	Global.apply_window_settings()
	_update_display()

func _on_vsync_check(pressed: bool) -> void:
	AudioManager.play_click_sound()
	Global.vsync_check_status = pressed
	Global.apply_vsync()

func _on_framerate_option_item_selected(index: int) -> void:
	AudioManager.play_click_sound()
	Global.framerate_limit_index = index
	Global.apply_framerate_limit()

func _on_brightness_slider_value_changed(value: float) -> void:
	Global.brightness_value = value
	BrightnessManager.set_brightness(value)
	_update_display()

func _update_display() -> void:
	%BrightnessValue.text = "%d%%" % roundi(Global.brightness_value * 100)
	# 全螢幕時一律用螢幕的大小
	resolution_option.disabled = Global.is_fullscreen()
	resolution_option.tooltip_text = "Only used in a window" if resolution_option.disabled else ""
