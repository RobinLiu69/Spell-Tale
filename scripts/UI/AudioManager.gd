extends Node

const STOP_TIMEOUT := 1000 # 毫秒

var click_sound: AudioStreamPlayer
var bgm_player: AudioStreamPlayer
var battle_player: AudioStreamPlayer
var is_closing := false # 正在結束程式，不再播放任何聲音

func _ready():
	# button click
	click_sound = AudioStreamPlayer.new()
	click_sound.name = "ClickPlayer"
	click_sound.bus = "Effect"
	add_child(click_sound)
	click_sound.stream = preload("res://resources/sounds/buttons/button-305770.mp3")
	click_sound.volume_db = 0

	# menu BGM
	bgm_player = AudioStreamPlayer.new()
	bgm_player.name = "BGMPlayer"
	bgm_player.bus = "Music"
	bgm_player.autoplay = false
	bgm_player.volume_db = 0
	add_child(bgm_player)
	bgm_player.stream = preload("res://resources/sounds/music/jazz-bossa-nova-cooking-show-music-312826.mp3")
	bgm_player.stream.loop = true

	# battle BGM
	battle_player = AudioStreamPlayer.new()
	battle_player.name = "BattlePlayer"
	battle_player.bus = "Music"
	battle_player.autoplay = false
	battle_player.volume_db = 0
	add_child(battle_player)
	battle_player.stream = preload("res://resources/sounds/music/corsairs-studiokolomna-main-version-23542-02-33.mp3")
	battle_player.stream.loop = true
	
	
func play_click_sound():
	if not is_closing:
		click_sound.play()

func play_bgm() -> void:
	if battle_player.playing:
		battle_player.stop()
	if bgm_player.playing or is_closing:
		return
	bgm_player.play()

func play_battle_music() -> void:
	if bgm_player.playing:
		bgm_player.stop()
	if not is_closing:
		battle_player.play()

# 結束程式前停掉所有聲音，等音訊執行緒真的放掉聲音檔才返回；
# 還沒放掉就結束程式會回報資源仍在使用
func stop_all() -> void:
	is_closing = true
	var playbacks: Array[WeakRef] = []
	for player: AudioStreamPlayer in [click_sound, bgm_player, battle_player]:
		if player.playing:
			playbacks.append(weakref(player.get_stream_playback()))
			player.stop()
	var deadline := Time.get_ticks_msec() + STOP_TIMEOUT
	while Time.get_ticks_msec() < deadline and playbacks.any(func(playback): return playback.get_ref() != null):
		await get_tree().process_frame
