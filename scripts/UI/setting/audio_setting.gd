class_name AudioSetting
extends VBoxContainer

func _ready() -> void:
	_setup_slider(%MasterVolumeBar, %MasterValue, "Master", "master_volume")
	_setup_slider(%MusicVolumeBar, %MusicValue, "Music", "music_volume")
	_setup_slider(%EffectVolumeBar, %EffectValue, "Effect", "effect_volume")

# property 是 Global 裡對應的音量設定
func _setup_slider(slider: HSlider, label: Label, bus: String, property: String) -> void:
	slider.value = Global.get(property)
	_apply_volume(slider.value, label, bus)
	slider.value_changed.connect(func(value: float) -> void:
		Global.set(property, value)
		_apply_volume(value, label, bus)
		if bus != "Music":
			AudioManager.play_click_sound()
	)

func _apply_volume(value: float, label: Label, bus: String) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), linear_to_db(value))
	label.text = "%d%%" % roundi(value * 100)
