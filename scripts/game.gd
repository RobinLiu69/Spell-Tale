class_name Game
extends Node2D

@export var player_scene: PackedScene
@onready var esc_menu: Control = $UI/EscMenu
@onready var multiplayer_scene = preload("res://scenes/ui/game/multiplayer.tscn")
@onready var modechoice_scene = preload("res://scenes/ui/modechoice.tscn")
@onready var result_scene = $UI/ResultUI
@onready var battle_UI_scene = $UI/Battle_UI
@onready var port_display: MarginContainer = $UI/PortDisplay
@onready var port: Label = $UI/PortDisplay/Port
@onready var port_in_game: Label = $UI/PortDisplayInGame/PortInGame
@onready var port_display_in_game: MarginContainer = $UI/PortDisplayInGame
@onready var count_down_label: Label = $UI/CountDownDisplay/CountDownLabel
@onready var count_down_display: MarginContainer = $UI/CountDownDisplay

var peer = ENetMultiplayerPeer.new()
var players: Array[Player] = []
var used_spawn_indices: Array[int] = []
const MAX_PLAYERS := 2
var local_player: Player = null

signal join_succeeded
signal join_failed(reason: String)

const JOIN_TIMEOUT := 8.0
const HOST_PORT_TRIES := 10
const AUTH_OK := 1
const AUTH_ROOM_FULL := 0

var accepted_peers: Array[int] = [] # 只有 host 使用，已經佔用名額的 client
var is_joining := false
var join_attempt := 0

func _ready() -> void:
	randomize()
	Global.menu_status = false
	MatchManager.reset_match()
	SpellManager.spell_dict.clear()
	Global.previous_scene_path = "res://scenes/ui/modechoice.tscn"
	$MultiplayerSpawner.spawn_function = add_player
	_connect_multiplayer_signals()
	if Global.is_multiplayer_mode:
		if $UI.has_node("Multiplayer"):
			return
		var multiplayer_screen = multiplayer_scene.instantiate()
		multiplayer_screen.game_scene_ref = self
		result_scene.game_scene_ref = self
		$UI.add_child(multiplayer_screen)
		MatchManager.game_scene_ref = self
	else:
		# 單人訓練不需要對外開 port
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		$MultiplayerSpawner.spawn(multiplayer.get_unique_id())
		show_setup_battle_UI(Global.is_multiplayer_mode)
		Global.multiplayer_ui_status = false

# 離開場景的任何路徑都要確實關閉連線
func _exit_tree() -> void:
	_close_connection()

func _connect_multiplayer_signals() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	multiplayer.peer_authenticating.connect(_on_peer_authenticating)
	multiplayer.peer_authentication_failed.connect(_on_peer_authentication_failed)

func port_manifest() -> void:
	port_display.visible = true
	port.text = "Room has been successfully created, Port is: " + str(Global.server_port)
	port_in_game.text = "Room port is: " + str(Global.server_port)
	await get_tree().create_timer(5).timeout
	port_display.visible = false

func _input(event) -> void:
	if event.is_action_pressed("ui_cancel") and get_tree().current_scene.name == "Game":
		toggle_pause_menu()

func toggle_pause_menu():
	esc_menu.visible = !Global.menu_status
	
	if Global.is_multiplayer_mode:
		port_display_in_game.visible = !Global.menu_status
	Global.menu_status = !Global.menu_status

func host_room() -> bool:
	cleanup_multiplayer()

	var result := ERR_CANT_CREATE
	for i in HOST_PORT_TRIES:
		peer = ENetMultiplayerPeer.new()
		Global.server_port = randi_range(10000,60000)
		result = peer.create_server(Global.server_port)
		if result == OK:
			break
	if result != OK:
		print("Failed to create server: ", error_string(result))
		return false

	multiplayer.auth_callback = _on_auth_data
	multiplayer.multiplayer_peer = peer
	$MultiplayerSpawner.spawn(multiplayer.get_unique_id())
	Global.multiplayer_ui_status = false
	result_scene.update_score_display(Global.player_1_score,Global.player_2_score)
	return true

# 結果由 join_succeeded / join_failed 通知
func join_room() -> void:
	cleanup_multiplayer()
	is_joining = true
	join_attempt += 1
	var attempt := join_attempt

	peer = ENetMultiplayerPeer.new()
	var result = peer.create_client(Global.multiplayer_IP, Global.server_port)
	if result != OK:
		print("Failed to create client: ", error_string(result))
		_fail_join("Can't reach this address!")
		return
	multiplayer.auth_callback = _on_auth_data
	multiplayer.multiplayer_peer = peer

	await get_tree().create_timer(JOIN_TIMEOUT).timeout
	if attempt == join_attempt:
		_fail_join("Can't find the room!")

func cancel_join() -> void:
	is_joining = false
	join_attempt += 1
	cleanup_multiplayer()

func _fail_join(reason: String) -> void:
	if not is_joining:
		return
	cancel_join()
	join_failed.emit(reason)

func exit_game():
	if multiplayer.is_server() and not multiplayer.get_peers().is_empty():
		rpc("notify_clients_game_ending")
		await get_tree().create_timer(0.1).timeout
	cleanup_multiplayer()

func _return_to_menu() -> void:
	if not is_inside_tree():
		return
	cleanup_multiplayer()
	get_tree().change_scene_to_packed(modechoice_scene)
	AudioManager.play_bgm()

# 沿用同一個 SceneMultiplayer，只換掉 peer；
# 若整個替換，場上的 Spawner / Synchronizer 會向錯的物件取消註冊而報錯
func _close_connection() -> void:
	multiplayer.auth_callback = Callable()
	if not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		if multiplayer.multiplayer_peer:
			multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()

func cleanup_multiplayer() -> void:
	_close_connection()
	accepted_peers.clear()
	used_spawn_indices.clear()
	for player in players:
		if is_instance_valid(player):
			player.queue_free()
	players.clear()
	local_player = null

# 加入前先確認名額，房滿的人不會進到 peer_connected
func _on_peer_authenticating(pid: int) -> void:
	if not multiplayer.is_server():
		return
	if accepted_peers.size() >= MAX_PLAYERS - 1:
		print("Room is full, rejecting peer ", pid)
		multiplayer.send_auth(pid, PackedByteArray([AUTH_ROOM_FULL]))
		return
	accepted_peers.append(pid)
	multiplayer.send_auth(pid, PackedByteArray([AUTH_OK]))
	multiplayer.complete_auth(pid)

func _on_auth_data(pid: int, data: PackedByteArray) -> void:
	if multiplayer.is_server():
		return
	if data.size() == 1 and data[0] == AUTH_OK:
		multiplayer.complete_auth(pid)
	else:
		# 正在處理封包，等這一輪結束再關閉連線
		_fail_join.call_deferred("The room is full!")

func _on_peer_authentication_failed(pid: int) -> void:
	accepted_peers.erase(pid)
	_fail_join.call_deferred("Can't join the room!")

func _on_peer_connected(pid):
	if not multiplayer.is_server():
		return
	print("peer " + str(pid) + " joined")
	$MultiplayerSpawner.spawn(pid)
	Global.achivement1_status = true
	if result_scene.auto_rematch_on_rejoin:
		print("Auto rematch triggered due to client rejoin.")
		result_scene.auto_rematch_on_rejoin = false
		result_scene.start_rematch_for_both.rpc()
	else:
		MatchManager.reset_match()
		reset_game_state()
		rpc("start_battle")

func _on_peer_disconnected(pid):
	# client 端由 server_disconnected 處理
	if not multiplayer.is_server():
		return
	print("delete player")
	accepted_peers.erase(pid)
	_del_player(pid)
	announce_host_win()

func _on_server_disconnected():
	print("Disconnected from server")
	if is_joining:
		_fail_join.call_deferred("Can't join the room!")
	else:
		_return_to_menu.call_deferred()

func _on_connected_to_server():
	is_joining = false
	join_attempt += 1
	Global.multiplayer_ui_status = false
	Global.achivement1_status = true
	print("Client sending element to host:", Global.selected_element)
	rpc_id(1, "send_selected_element_to_host", Global.selected_element)
	result_scene.update_score_display(Global.player_1_score,Global.player_2_score)
	join_succeeded.emit()

func _on_connection_failed():
	print("Connection to server failed")
	_fail_join.call_deferred("Can't find the room!")

func add_player(pid) -> Node2D:
	var player: Player = player_scene.instantiate()
	player.name = str(pid)

	var spawn_index := -1
	var level_children := $Level.get_child_count()
	for i in level_children:
		if not used_spawn_indices.has(i):
			spawn_index = i
			break
	if spawn_index == -1:
		spawn_index = 0
	used_spawn_indices.append(spawn_index)
	player.global_position = $Level.get_child(spawn_index).global_position

	if pid == multiplayer.get_unique_id():
		local_player = player
		$UI/EscMenu.player = player

	players.append(player)
	
	if player.has_node("HealthComponent"):
		var hc = player.get_node("HealthComponent")
		if pid == multiplayer.get_unique_id():
			if is_instance_valid(battle_UI_scene):
				hc.health_changed.connect(battle_UI_scene.update_player_health)
		else:
			if is_instance_valid(battle_UI_scene):
				hc.health_changed.connect(battle_UI_scene.update_enemy_health)	

	if player.has_node("ManaComponent"):
		var mc = player.get_node("ManaComponent")
		if pid == multiplayer.get_unique_id():
			Global.player_mana_component = mc
			if is_instance_valid(battle_UI_scene):
				mc.mana_changed.connect(battle_UI_scene.update_player_mana)
		else:
			Global.enemy_mana_component = mc
			
			
			if is_instance_valid(battle_UI_scene):
				battle_UI_scene.remote_player = player
				mc.mana_changed.connect(battle_UI_scene.update_enemy_mana)
	
	if pid == multiplayer.get_unique_id():
		rpc("receive_enemy_element", Global.selected_element)
	else:
		rpc_id(pid, "receive_enemy_element", Global.selected_element)

	return player

func show_countdown_ui(duration: int):
	count_down_display.visible = true
	count_down_label.text = "Battle Starts!"

func hide_countdown_ui():
	await get_tree().create_timer(3).timeout
	count_down_display.visible = false

func reset_game_state():
	used_spawn_indices.clear()

	for player in players:
		if not is_instance_valid(player):
			continue

		var spawn_index := -1
		for i in $Level.get_child_count():
			if not used_spawn_indices.has(i):
				spawn_index = i
				break
		if spawn_index == -1:
			spawn_index = 0
		used_spawn_indices.append(spawn_index)

		player.global_position = $Level.get_child(spawn_index).global_position

		if player.has_method("reset_state"):
			player.reset_state()  

	battle_UI_scene.reset_ui()
	for player in players:
		if player.has_node("HealthComponent"):
			var hc = player.get_node("HealthComponent")
			hc.reset()
			if int(player.name) == multiplayer.get_unique_id():
				battle_UI_scene.update_player_health(10.0)
			else:
				battle_UI_scene.update_enemy_health(10.0)
				
		if player.has_node("ManaComponent"):
			player.get_node("ManaComponent").reset()
			
func show_setup_battle_UI(multiplayer_status: bool):
	if is_instance_valid(battle_UI_scene):
		battle_UI_scene.visible = true
		battle_UI_scene.local_player = local_player
		if not multiplayer_status:
			battle_UI_scene.remote_player = null
			battle_UI_scene.hide_enemy_ui()
		battle_UI_scene.assign_player_roles()
		battle_UI_scene.init_player_ui()
		battle_UI_scene.connect_health_signals()
		battle_UI_scene.connect_mana_signals()

func announce_host_win():
	var winner = "Host"
	result_scene.visible = true
	result_scene.show_client_exit_result(winner)
	
	
	esc_menu.visible = false
	port_display_in_game.visible = false
	
	print("Host wins due to opponent disconnect")


func _del_player(pid):
	var player_node := get_node_or_null(str(pid))
	if player_node:
		if players.has(player_node):
			players.erase(player_node)
		player_node.queue_free()
	else:
		print("Player node ", pid, " 不存在或已被釋放")

	if esc_menu.player and str(esc_menu.player.name) == str(pid):
		esc_menu.player = null

@rpc("authority")
func notify_clients_game_ending():
	print("Host is exiting")
	Global.is_multiplayer_mode = false
	_return_to_menu.call_deferred()

@rpc("any_peer", "call_local")
func start_battle():
	show_countdown_ui(3)
	hide_countdown_ui()
	
	
@rpc("any_peer")
func receive_enemy_element(element: String) -> void:
	Global.enemy_element = element
	if is_instance_valid(battle_UI_scene):
		battle_UI_scene.init_enemy_ui()
	
		if Global.enemy_mana_component:
			element = Global.enemy_element
			var mana = Global.enemy_mana_component.current_mana.get(element, 0)
			battle_UI_scene.update_enemy_mana(Global.enemy_mana_component.current_mana)

@rpc("any_peer")
func send_selected_element_to_host(element: String) -> void:
	Global.enemy_element = element
	print("Host received client's element:", element)

	if is_instance_valid(battle_UI_scene):
		battle_UI_scene.init_enemy_ui()
		if Global.enemy_mana_component:
			var mana = Global.enemy_mana_component.current_mana.get(element, 0)
			battle_UI_scene.update_enemy_mana(Global.enemy_mana_component.current_mana)
