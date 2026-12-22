class_name Setting
extends Control

@onready var video_setting: VideoSetting = %VideoSetting
@onready var audio_setting: AudioSetting = %AudioSetting
@onready var control_setting: ControlSetting = %ControlSetting

func _ready() -> void:
	$LeaveAction.action = Callable(self, "_leave_setting")
	$Panel/Box/Tabs/VideoAction.action = Callable(self, "_go_to_video_setting")
	$Panel/Box/Tabs/AudioAction.action = Callable(self, "_go_to_audio_setting")
	$Panel/Box/Tabs/ControlAction.action = Callable(self, "_go_to_control_setting")
	_show_setting("video")
	%VideoButton.grab_focus()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not control_setting.is_waiting_for_key():
		get_viewport().set_input_as_handled()
		_leave_setting()

func _is_opened_from_menu() -> bool:
	return Global.previous_scene_path == "res://scenes/main.tscn"

func _show_setting(category: String) -> void:
	video_setting.visible = (category == "video")
	audio_setting.visible = (category == "audio")
	control_setting.visible = (category == "control")

func _go_to_video_setting() -> void:
	_show_setting("video")

func _go_to_audio_setting() -> void:
	_show_setting("audio")

func _go_to_control_setting() -> void:
	_show_setting("control")

# 改動會立即套用，離開時存檔
func _leave_setting() -> void:
	Global.save_config()
	if _is_opened_from_menu():
		get_tree().change_scene_to_file("res://scenes/main.tscn")
	else:
		queue_free()
