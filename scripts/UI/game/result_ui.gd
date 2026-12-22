extends Control
class_name ResultUI

const LEFT_INFO := "The room stays open, so they can come back or someone else can join."

@onready var result_panel: Control = %MatchResultPanel
@onready var rematch_button: Button = %RematchButton

var game_scene_ref: Game
var has_requested_rematch: bool = false
var has_received_rematch_request: bool = false
var has_opponent_left: bool = false

func _ready() -> void:
	MatchManager.result_ui = self
	$MatchResultPanel/Panel/Box/Buttons/RematchAction.action = Callable(self, "_on_RematchButton_pressed")
	$MatchResultPanel/Panel/Box/Buttons/QuitAction.action = Callable(self, "_on_ExitRoomButton_pressed")

func is_open() -> bool:
	return result_panel.visible

func show_match_result(is_winner: bool, my_score: int, enemy_score: int) -> void:
	_open_panel("Victory" if is_winner else "Defeat", "", "Rematch")
	%ScoreLabel.text = "%d - %d" % [my_score, enemy_score]
	%ScoreLabel.visible = true

# 只有 host 會看到，client 端會直接回到選單；title 是要一起公布的勝負，沒有就留空
func show_opponent_left(title: String) -> void:
	reset()
	has_opponent_left = true
	if title == "":
		_open_panel("Opponent left", LEFT_INFO, "Keep waiting")
	else:
		_open_panel(title, "Your opponent left. " + LEFT_INFO, "Keep waiting")

func close() -> void:
	result_panel.visible = false

func _open_panel(title: String, info: String, button_text: String) -> void:
	%ResultLabel.text = title
	%ScoreLabel.visible = false
	%InfoLabel.text = info
	rematch_button.text = button_text
	rematch_button.disabled = false
	result_panel.visible = true
	rematch_button.grab_focus()

func _on_RematchButton_pressed() -> void:
	if has_opponent_left:
		close()
		game_scene_ref.wait_for_opponent()
		return
	if has_requested_rematch:
		return
	has_requested_rematch = true
	rematch_button.disabled = true
	%InfoLabel.text = "Waiting for your opponent..."
	rpc("receive_rematch_request")
	_try_start_rematch()

# 一律由 host 判斷雙方是否都同意，避免兩邊同時按下時互相等待
func _try_start_rematch() -> void:
	if multiplayer.is_server() and has_requested_rematch and has_received_rematch_request:
		game_scene_ref.start_match.rpc()

func _on_ExitRoomButton_pressed() -> void:
	AudioManager.play_bgm()
	await game_scene_ref.exit_game()
	get_tree().change_scene_to_file("res://scenes/ui/modechoice.tscn")

@rpc("any_peer")
func receive_rematch_request() -> void:
	has_received_rematch_request = true
	if not has_requested_rematch:
		%InfoLabel.text = "Your opponent wants a rematch."
	_try_start_rematch()

# 新的一場開始時由 Game 呼叫
func reset() -> void:
	has_requested_rematch = false
	has_received_rematch_request = false
	has_opponent_left = false
	close()
