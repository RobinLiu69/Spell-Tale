extends Control
class_name Multiplayer

const ERROR_COLOR := Color("ff9c8a")

@onready var address_input: LineEdit = %AddressInput
@onready var result: Label = %ResultLabel
@onready var host_result: Label = %HostResult
@onready var host_button: Button = %HostButton
@onready var submit_button: Button = %SubmitButton
@onready var cancel_button: Button = %CancelButton

var game_scene_ref: Game

func _ready() -> void:
	$LeaveAction.action = Callable(self, "_leave_multiplayer")
	$Panels/Host/Box/HostAction.action = Callable(self, "_host_room")
	$Panels/Join/Box/Buttons/SubmitAction.action = Callable(self, "_submit_IP_port")
	$Panels/Join/Box/Buttons/CancelAction.action = Callable(self, "_cancel_join_UI")
	address_input.text_submitted.connect(func(_text: String) -> void: _submit_IP_port())
	address_input.text_changed.connect(func(_text: String) -> void: _show_message(""))
	# 斷線後可以直接用同一個位址重連
	address_input.text = Global.last_join_address
	game_scene_ref.join_succeeded.connect(_on_join_succeeded)
	game_scene_ref.join_failed.connect(_on_join_failed)
	host_button.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if cancel_button.visible:
			_cancel_join_UI()
		else:
			_leave_multiplayer()

func _host_room() -> void:
	if not game_scene_ref.host_room():
		host_result.text = "Couldn't open a room. Try again."
		host_result.modulate = ERROR_COLOR
		return
	AudioManager.play_battle_music()
	queue_free()

func _leave_multiplayer() -> void:
	game_scene_ref.cancel_join()
	get_tree().change_scene_to_file("res://scenes/ui/modechoice.tscn")

func _submit_IP_port() -> void:
	if submit_button.disabled:
		return
	var user_input := address_input.text.strip_edges().rsplit(":", true, 1)
	var ip := user_input[0] if user_input.size() > 1 else "127.0.0.1"
	var port_text := user_input[-1]
	if address_input.text.strip_edges().is_empty():
		_show_error("Type the address first.")
	elif ip.is_empty():
		_show_error("The part before the colon is missing.")
	elif not port_text.is_valid_int() or int(port_text) < 1 or int(port_text) > 65535:
		_show_error("An address looks like 192.168.1.5:12345.")
	else:
		Global.last_join_address = address_input.text.strip_edges()
		Global.multiplayer_IP = ip
		Global.server_port = int(port_text)
		_set_connecting(true)
		_show_message("Connecting...")
		game_scene_ref.join_room()

func _set_connecting(is_connecting: bool) -> void:
	host_button.disabled = is_connecting
	submit_button.disabled = is_connecting
	address_input.editable = not is_connecting
	cancel_button.visible = is_connecting

func _on_join_succeeded() -> void:
	AudioManager.play_battle_music()
	queue_free()

func _on_join_failed(reason: String) -> void:
	_set_connecting(false)
	_show_error(reason)

func _cancel_join_UI() -> void:
	game_scene_ref.cancel_join()
	_set_connecting(false)
	_show_message("")

func _show_message(message: String) -> void:
	result.text = message
	result.modulate = Color.WHITE

func _show_error(message: String) -> void:
	result.text = message
	result.modulate = ERROR_COLOR
