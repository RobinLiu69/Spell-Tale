extends Control
class_name Multiplayer


@onready var topic: Label = $UI/MarginContainer/VBoxContainer/HBoxContainer/JoinUI/VBoxContainer/Topic
@onready var result: Label = $UI/MarginContainer/VBoxContainer/HBoxContainer/JoinUI/VBoxContainer/Result
@onready var margin_container: MarginContainer = $UI/MarginContainer
@onready var join_friend_button: Button = $MainScreen/BackgroundTexture/VBoxContainer/HBoxContainer/JoinFriendButton
@onready var seperate_button: Button = $MainScreen/BackgroundTexture/VBoxContainer/HBoxContainer/SeperateButton
#@onready var result_host: Label = $MainScreen/BackgroundTexture/VBoxContainer/ResultHost 似乎沒用到且會報錯，先註解。(Anemois)

@onready var host_button: Button = $MainScreen/BackgroundTexture/VBoxContainer/HBoxContainer/HostButton
@onready var submit_button: Button = $UI/MarginContainer/VBoxContainer/HBoxContainer/JoinUI/VBoxContainer/SubmitButton

var game_scene_ref
var message_id := 0

func _ready() -> void:
	$MainScreen/BackgroundTexture/VBoxContainer/LeaveAction.action = Callable(self,"_leave_multiplayer")
	$MainScreen/BackgroundTexture/VBoxContainer/HBoxContainer/HostAction.action = Callable(self,"_host_room")
	$MainScreen/BackgroundTexture/VBoxContainer/HBoxContainer/JoinFriendAction.action = Callable(self,"_join_friend_room")
	$UI/MarginContainer/VBoxContainer/HBoxContainer/JoinUI/VBoxContainer/CancelAction.action = Callable(self,"_cancel_join_UI")
	$UI/MarginContainer/VBoxContainer/HBoxContainer/JoinUI/VBoxContainer/SubmitAction.action = Callable(self,"_submit_IP_port")
	if game_scene_ref:
		game_scene_ref.join_succeeded.connect(_on_join_succeeded)
		game_scene_ref.join_failed.connect(_on_join_failed)

func _host_room() -> void:
	if game_scene_ref:
		if not game_scene_ref.host_room():
			host_button.text = "Failed, try again"
			return
		game_scene_ref.port_manifest()
		game_scene_ref.show_setup_battle_UI(Global.is_multiplayer_mode)
		AudioManager.play_battle_music()
		queue_free()
	
	

func _join_friend_room() -> void:
	margin_container.visible = true
	join_friend_button.visible = false
	seperate_button.visible = true
	
	

func _leave_multiplayer() -> void:
	if game_scene_ref:
		game_scene_ref.cancel_join()
	get_tree().change_scene_to_file("res://scenes/ui/modechoice.tscn")
	Global.is_multiplayer_mode = ! Global.is_multiplayer_mode
	print(Global.is_multiplayer_mode)
	
	
func _submit_IP_port() -> void:
	var user_input : PackedStringArray = $UI/MarginContainer/VBoxContainer/HBoxContainer/JoinUI/VBoxContainer/IPInput.text.strip_edges().rsplit(":", true, 1)
	var ip := user_input[0] if user_input.size() > 1 else "127.0.0.1"
	var port_text := user_input[-1]
	if ip.is_empty():
		_show_join_error("Invalid IP, can't join the room!")
	elif not port_text.is_valid_int() or int(port_text) < 1 or int(port_text) > 65535:
		_show_join_error("Invalid Port, can't join the room!")
	elif game_scene_ref:
		Global.multiplayer_IP = ip
		Global.server_port = int(port_text)
		_show_message("Connecting...")
		submit_button.disabled = true
		host_button.disabled = true
		game_scene_ref.join_room()

func _on_join_succeeded() -> void:
	game_scene_ref.show_setup_battle_UI(Global.is_multiplayer_mode)
	AudioManager.play_battle_music()
	queue_free()

func _on_join_failed(reason: String) -> void:
	submit_button.disabled = false
	host_button.disabled = false
	_show_join_error(reason)

func _show_message(message: String) -> void:
	message_id += 1
	result.text = message
	result.visible = true
	topic.visible = false

func _show_topic() -> void:
	message_id += 1
	result.visible = false
	topic.visible = true

func _show_join_error(message: String) -> void:
	_show_message(message)
	var id := message_id
	await get_tree().create_timer(5.0).timeout
	if id == message_id:
		_show_topic()

func _cancel_join_UI() -> void:
	if game_scene_ref:
		game_scene_ref.cancel_join()
	submit_button.disabled = false
	host_button.disabled = false
	_show_topic()
	margin_container.visible = false
	join_friend_button.visible = true
	seperate_button.visible = false
