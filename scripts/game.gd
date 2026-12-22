class_name Game
extends Node2D

signal join_succeeded
signal join_failed(reason: String)

# LOBBY 是還在選開房或加入；WAITING 是房間開好了，正在等對手
enum State { LOBBY, WAITING, COUNTDOWN, FIGHTING, ROUND_OVER }

const MAX_PLAYERS := 2
const HOST_PORT_TRIES := 10
const AUTH_OK := 1
const AUTH_ROOM_FULL := 0
const VERSION := 2 # 連線的內容有改就加 1，版本不同的兩個人不能一起玩

const HOST_PID := 1
const DUMMY_PID := 2
const PARALLAX := 0.1
const PARALLAX_MARGIN := 80.0

@export var player_scene: PackedScene
@export var dummy_scene: PackedScene

@onready var multiplayer_scene = preload("res://scenes/ui/game/multiplayer.tscn")
@onready var esc_menu: EscMenu = $UI/EscMenu
@onready var result_scene: ResultUI = $UI/ResultUI
@onready var battle_UI_scene: BattleUI = $UI/Battle_UI
@onready var banner: Banner = $UI/Banner
@onready var room_panel: RoomPanel = $UI/RoomPanel
@onready var backdrop: Backdrop = $Sky/Backdrop
@onready var join_timer: Timer = $JoinTimer

var state := State.LOBBY
var peer = ENetMultiplayerPeer.new()
var players: Array[Player] = []
var local_player: Player = null
var countdown: Tween

var accepted_peers: Array[int] = [] # 只有 host 使用，已經佔用名額的 client
var is_joining := false

func _ready() -> void:
	randomize()
	Global.previous_scene_path = "res://scenes/ui/modechoice.tscn"
	SpellManager.spell_dict.clear()
	PlayerManager.players.clear()
	MatchManager.game_scene_ref = self
	MatchManager.reset_match()
	result_scene.game_scene_ref = self
	$MultiplayerSpawner.spawn_function = add_player
	_connect_multiplayer_signals()
	if Global.is_multiplayer_mode:
		var lobby: Multiplayer = multiplayer_scene.instantiate()
		lobby.game_scene_ref = self
		$UI.add_child(lobby)
	else:
		_start_training()

# 離開場景的任何路徑都要確實關閉連線
func _exit_tree() -> void:
	_close_connection()

func _process(_delta: float) -> void:
	if is_instance_valid(local_player):
		var can_act: bool = state in [State.WAITING, State.FIGHTING] and not local_player.health_component.is_dead
		local_player.input_locked = not can_act or esc_menu.visible or result_scene.is_open()

	# 背景跟著鏡頭移動一點點，看起來比較遠
	var camera := get_viewport().get_camera_2d()
	if camera:
		backdrop.position.x = roundf(-PARALLAX_MARGIN - camera.get_screen_center_position().x * PARALLAX)

func _input(event: InputEvent) -> void:
	if not (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		return
	if state != State.LOBBY and not result_scene.is_open() and get_tree().current_scene == self:
		get_viewport().set_input_as_handled()
		toggle_pause_menu()

func toggle_pause_menu() -> void:
	esc_menu.visible = not esc_menu.visible

# ---------- 單人訓練 ----------

func _start_training() -> void:
	# 不需要對外開 port
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	$MultiplayerSpawner.spawn(multiplayer.get_unique_id())
	local_player.mana_component.refill()

	var dummy: TrainingDummy = dummy_scene.instantiate()
	dummy.name = str(DUMMY_PID)
	dummy.position = $Level/DummyPoint.global_position
	add_child(dummy)
	players.append(dummy)
	dummy.recovered.connect(local_player.mana_component.refill)
	battle_UI_scene.show_enemy(dummy)

	state = State.FIGHTING
	AudioManager.play_battle_music()

# ---------- 連線 ----------

func _connect_multiplayer_signals() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	multiplayer.peer_authenticating.connect(_on_peer_authenticating)
	multiplayer.peer_authentication_failed.connect(_on_peer_authentication_failed)
	join_timer.timeout.connect(_on_connection_failed)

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
	wait_for_opponent()
	return true

# 房間開好或對手離開之後，host 可以在場上自由活動並等人加入
func wait_for_opponent() -> void:
	state = State.WAITING
	room_panel.show_room(Global.server_port)

# 結果由 join_succeeded / join_failed 通知
func join_room() -> void:
	cleanup_multiplayer()
	is_joining = true

	peer = ENetMultiplayerPeer.new()
	var result = peer.create_client(Global.multiplayer_IP, Global.server_port)
	if result != OK:
		print("Failed to create client: ", error_string(result))
		_fail_join("Can't reach this address.")
		return
	multiplayer.auth_callback = _on_auth_data
	multiplayer.multiplayer_peer = peer
	join_timer.start()

func cancel_join() -> void:
	is_joining = false
	join_timer.stop()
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

func _return_to_menu(reason: String) -> void:
	if not is_inside_tree():
		return
	cleanup_multiplayer()
	Notice.show_message(reason)
	AudioManager.play_bgm()
	get_tree().change_scene_to_file("res://scenes/ui/modechoice.tscn")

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
	multiplayer.send_auth(pid, PackedByteArray([AUTH_OK, VERSION]))
	multiplayer.complete_auth(pid)

func _on_auth_data(pid: int, data: PackedByteArray) -> void:
	if multiplayer.is_server():
		return
	# 正在處理封包，等這一輪結束再關閉連線
	if data.is_empty() or data[0] != AUTH_OK:
		_fail_join.call_deferred("The room is full.")
	elif data.size() < 2 or data[1] != VERSION:
		_fail_join.call_deferred("The host is playing another version of the game.")
	else:
		multiplayer.complete_auth(pid)

func _on_peer_authentication_failed(pid: int) -> void:
	accepted_peers.erase(pid)
	_fail_join.call_deferred("Can't join the room.")

func _on_peer_connected(pid: int) -> void:
	if not multiplayer.is_server():
		return
	print("peer " + str(pid) + " joined")
	$MultiplayerSpawner.spawn(pid)

func _on_peer_disconnected(pid: int) -> void:
	# client 端由 server_disconnected 處理
	if not multiplayer.is_server():
		return
	print("peer " + str(pid) + " left")
	accepted_peers.erase(pid)
	_remove_player(pid)
	if state == State.WAITING:
		return # 連上之後還沒開始對戰就離開，繼續等下一個人
	SpellManager.clear_all_spells()
	if countdown:
		countdown.kill()

	# 打到一半離開算對手棄權；已經分出勝負但還沒公布的，照樣公布結果
	var title := ""
	if not MatchManager.is_match_over():
		title = "Victory"
	elif not result_scene.is_open():
		title = "Victory" if MatchManager.is_match_won() else "Defeat"
	result_scene.show_opponent_left(title)
	state = State.WAITING
	MatchManager.reset_match()
	_reset_players()
	battle_UI_scene.hide_enemy()
	banner.clear()
	esc_menu.visible = false

func _on_server_disconnected() -> void:
	print("Disconnected from server")
	if is_joining:
		_fail_join.call_deferred("Can't join the room.")
	else:
		_return_to_menu.call_deferred("Lost the connection to the host.")

func _on_connected_to_server() -> void:
	is_joining = false
	join_timer.stop()
	_send_loadout(HOST_PID)
	join_succeeded.emit()

func _on_connection_failed() -> void:
	print("Connection to server failed")
	_fail_join.call_deferred("Can't find the room. Check the address and that you are on the same network.")

@rpc("authority")
func notify_clients_game_ending() -> void:
	print("Host is exiting")
	_return_to_menu.call_deferred("The host closed the room.")

# 雙方互相告知主元素、角色和帶的法術：client 連上時先送，host 收到後回覆並開始對戰
func _send_loadout(pid: int) -> void:
	receive_loadout.rpc_id(pid, Global.selected_element, Global.selected_character, [Global.spell_1, Global.spell_2, Global.spell_3])

@rpc("any_peer")
func receive_loadout(element: String, character: String, spells: Array) -> void:
	if multiplayer.is_server():
		if state != State.WAITING:
			return
		_send_loadout(multiplayer.get_remote_sender_id())
	Global.enemy_element = element
	Global.enemy_character = character
	Global.enemy_spells.assign(spells)
	if multiplayer.is_server():
		start_match.rpc()

# ---------- 玩家 ----------

func add_player(pid: int) -> Node2D:
	var player: Player = player_scene.instantiate()
	player.name = str(pid)
	player.position = _get_spawn_point(pid)
	players.append(player)
	if pid == multiplayer.get_unique_id():
		local_player = player
		# HUD 要讀玩家身上的元件，等它準備好再顯示
		player.ready.connect(battle_UI_scene.show_player.bind(player))
	return player

func _remove_player(pid: int) -> void:
	var player := get_node_or_null(str(pid))
	if player:
		players.erase(player)
		player.queue_free()

func _get_spawn_point(pid: int) -> Vector2:
	return $Level/SpwnPoint.global_position if pid == HOST_PID else $Level/SpwnPoint2.global_position

func _get_enemy() -> Player:
	for player in players:
		if player != local_player:
			return player
	return null

func _reset_players() -> void:
	for player in players:
		player.position = _get_spawn_point(player.get_multiplayer_authority())
		player.player_sprite.flip_h = player.position.x > 0 # 面向場中央
		player.reset_state()

func is_local_player_unhurt() -> bool:
	return not local_player.health_component.has_lost_health

# ---------- 對戰流程，一律由 host 發起 ----------

@rpc("authority", "call_local")
func start_match() -> void:
	room_panel.visible = false
	result_scene.reset()
	MatchManager.reset_match()
	for player in players:
		player.fireball_growth = 0
	var enemy := _get_enemy()
	enemy.set_character(Global.enemy_character)
	enemy.set_spells(Global.enemy_spells)
	battle_UI_scene.show_enemy(enemy)
	start_round()
	# 房主可能正開著選單等人
	if esc_menu.visible:
		esc_menu.update_texts()
		Notice.show_message("Your opponent is here!")

@rpc("authority", "call_local")
func start_round() -> void:
	state = State.COUNTDOWN
	MatchManager.begin_round()
	if multiplayer.is_server():
		SpellManager.clear_all_spells()
	_reset_players()
	battle_UI_scene.update_score()

	var subtitle := "Round %d" % MatchManager.round_number
	if countdown:
		countdown.kill()
	countdown = create_tween()
	for text in ["3", "2", "1"]:
		countdown.tween_callback(banner.show_text.bind(text, subtitle))
		countdown.tween_interval(1.0)
	countdown.tween_callback(_start_fighting)
	countdown.tween_interval(1.0)
	countdown.tween_callback(banner.clear)

func _start_fighting() -> void:
	state = State.FIGHTING
	banner.show_text("Fight!")

func end_round(is_winner: bool) -> void:
	state = State.ROUND_OVER
	# 剛開打就分出勝負時，別讓開場動畫把結果清掉
	if countdown:
		countdown.kill()
	battle_UI_scene.update_score()
	banner.show_text("Round won" if is_winner else "Round lost", "%d - %d" % [MatchManager.get_my_score(), MatchManager.get_enemy_score()])

@rpc("authority", "call_local")
func end_match() -> void:
	banner.clear()
	esc_menu.visible = false
	result_scene.show_match_result(MatchManager.is_match_won(), MatchManager.get_my_score(), MatchManager.get_enemy_score())
