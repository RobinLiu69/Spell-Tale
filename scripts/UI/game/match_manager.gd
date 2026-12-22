extends Node

const WIN_SCORE := 2
const ROUND_END_DELAY := 3.0

var result_ui: ResultUI
var game_scene_ref: Game
var is_round_over := false
var round_number := 1 # 這一場的第幾回合
var has_lost_first_round := false
var round_end_timer := Timer.new()

func _ready() -> void:
	round_end_timer.one_shot = true
	round_end_timer.wait_time = ROUND_END_DELAY
	round_end_timer.timeout.connect(_on_round_end_timer_timeout)
	add_child(round_end_timer)

# 法術的傷害都由 host 發出，所以勝負也由 host 判定，只在 host 上呼叫
func on_player_died(dead_player_pid: int) -> void:
	# 一回合只算一次，同時倒下時先倒下的算輸
	if is_round_over:
		return
	is_round_over = true

	if dead_player_pid == 1:
		Global.player_2_score += 1
	else:
		Global.player_1_score += 1

	var winner_pid: int = find_opponent_pid(dead_player_pid)
	print("winner: ", winner_pid," loser: ", dead_player_pid)
	rpc("sync_scores", Global.player_1_score, Global.player_2_score)
	rpc("sync_round_result", winner_pid)
	round_end_timer.start()

# 只有 host 會啟動這個計時器，接下來要做什麼由 host 決定，雙方才會同時進入下一回合
func _on_round_end_timer_timeout() -> void:
	if multiplayer.get_peers().is_empty() or not is_instance_valid(game_scene_ref):
		return
	if is_match_over():
		game_scene_ref.end_match.rpc()
	else:
		game_scene_ref.start_round.rpc()

@rpc("authority", "call_local")
func sync_scores(p1_score: int, p2_score: int):
	Global.player_1_score = p1_score
	Global.player_2_score = p2_score

@rpc("authority", "call_local")
func sync_round_result(winner_pid: int):
	if not is_instance_valid(game_scene_ref):
		return
	var is_winner := winner_pid == multiplayer.get_unique_id()
	if is_winner and game_scene_ref.is_local_player_unhurt():
		AchievementManager.unlock("untouched")
	if not is_winner and Global.player_1_score + Global.player_2_score == 1:
		has_lost_first_round = true
	if is_match_over():
		_unlock_match_achievements()
	game_scene_ref.end_round(is_winner)

# 分出勝負的當下就解鎖，對手馬上離開也不會漏掉
func _unlock_match_achievements() -> void:
	AchievementManager.unlock("first_combat")
	if is_match_won():
		AchievementManager.unlock("victory")
		if has_lost_first_round:
			AchievementManager.unlock("comeback")

# 倒數和回合之間不算在內
func is_fighting() -> bool:
	return is_instance_valid(game_scene_ref) and game_scene_ref.state in [Game.State.WAITING, Game.State.FIGHTING]

func get_my_score() -> int:
	return Global.player_1_score if multiplayer.is_server() else Global.player_2_score

func get_enemy_score() -> int:
	return Global.player_2_score if multiplayer.is_server() else Global.player_1_score

func is_match_over() -> bool:
	return Global.player_1_score == WIN_SCORE or Global.player_2_score == WIN_SCORE

func is_match_won() -> bool:
	return is_match_over() and get_my_score() > get_enemy_score()

func begin_round():
	round_end_timer.stop()
	round_number = Global.player_1_score + Global.player_2_score + 1
	is_round_over = false

func reset_match():
	round_end_timer.stop()
	Global.player_1_score = 0
	Global.player_2_score = 0
	round_number = 1
	is_round_over = false
	has_lost_first_round = false
	Global.revealed_spell_ids.clear()

func find_opponent_pid(pid: int) -> int:
	for peer in multiplayer.get_peers():
		if peer != pid:
			return peer
	
	return 1 if pid != 1 else -1
