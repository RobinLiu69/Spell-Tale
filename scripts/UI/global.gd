extends Node

#unknown (probably can be deleted)
var previous_scene_path: String = ""

#key binds
const BINDABLE_ACTIONS = ["left", "right", "jump", "special_1","special_2","special_3","pause"]

const DEFAULT_KEYBINDINGS := {
	"left": "A",
	"right": "D",
	"jump": "Space",
	"special_1": "Q", 
	"special_2": "W",
	"special_3": "E",
	"pause": "Escape"
}
var keybindings := DEFAULT_KEYBINDINGS.duplicate()

#achievement
var unlocked_achievements: Array[String] = []
var cast_spells: Array[String] = [] # 曾經施放過的法術

#multiplayer
var is_multiplayer_mode: bool = true
var multiplayer_IP: String = "" 
var server_port: int = 1
var last_join_address: String = "" # 上次加入的房間

#setting-audio
var master_volume: float = 0.5
var music_volume: float = 0.5
var effect_volume: float = 0.5

#setting-video
var resolution_index: int = 2
var screen_mode_index: int = 1
var framerate_limit_index: int = 5
var vsync_check_status: bool = true
var brightness_value: float = 1.0

const CONFIG_VERSION := 1
const RESOLUTIONS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]
const FRAMERATE_LIMITS: Array[int] = [30, 60, 144, 165, 240, 0] # 0 = 無限制


#spell
var spell_1: String = "fireball"
var spell_2: String = "fire_aura"
var spell_3: String = "fire_totem"


#element
var selected_element: String = "fire"
var enemy_element: String = "null"
var enemy_spells: Array[String] = ["", "", ""] # 對手放過之後才會顯示在畫面上

#character
var selected_character: String = ""
var enemy_character: String = ""

#player score
var player_1_score:int = 0
var player_2_score:int = 0

#pid
var revealed_spell_ids:Array[String] = []

#misc
var fullscreen_status = false
var sky_hour: float = 0.0 # 目前背景的時段，換場景時從這裡漸變

func _ready():
	get_tree().auto_accept_quit = false
	load_config()
	apply_keybindings()
	AudioServer.set_bus_volume_db(0, linear_to_db(master_volume))
	
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()

# 主選單的 Quit 和視窗的關閉按鈕都走這裡
func quit_game() -> void:
	save_config()
	await AudioManager.stop_all()
	# 剛切換掉的音樂也需要一點時間釋放
	await get_tree().create_timer(0.1).timeout
	get_tree().quit()

func save_config():
	var config = {
		"version": CONFIG_VERSION,

		"master_volume": master_volume,
		"music_volume": music_volume,
		"effect_volume": effect_volume,

		"resolution_index": resolution_index,
		"screen_mode_index": screen_mode_index,
		"framerate_limit_index": framerate_limit_index,
		"vsync_check_status": vsync_check_status,
		"brightness_value": brightness_value,

		"keybindings": keybindings,

		"spell_1": spell_1,
		"spell_2": spell_2,
		"spell_3": spell_3,

		"selected_character": selected_character,

		"selected_element": selected_element,

		"unlocked_achievements": unlocked_achievements,
		"cast_spells": cast_spells,

		"fullscreen_status": fullscreen_status
	}

	var file = FileAccess.open("user://config.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(config, "\t"))
	file.close()
	
func load_config():
	if not FileAccess.file_exists("user://config.json"):
		return
	
	var file = FileAccess.open("user://config.json", FileAccess.READ)

	var content = file.get_as_text()
	file.close()

	var data = JSON.parse_string(content)
	if typeof(data) != TYPE_DICTIONARY:
		print("Config file is not a dictionary")
		return

	master_volume = data.get("master_volume", master_volume)
	music_volume = data.get("music_volume", music_volume)
	effect_volume = data.get("effect_volume", effect_volume)

	# 舊版設定檔的影像設定從未套用過，和實際視窗狀態不符，所以略過
	if int(data.get("version", 0)) >= 1:
		resolution_index = clampi(int(data.get("resolution_index", resolution_index)), 0, RESOLUTIONS.size() - 1)
		screen_mode_index = clampi(int(data.get("screen_mode_index", screen_mode_index)), 0, 3)
		framerate_limit_index = clampi(int(data.get("framerate_limit_index", framerate_limit_index)), 0, FRAMERATE_LIMITS.size() - 1)
		vsync_check_status = data.get("vsync_check_status", vsync_check_status)
		brightness_value = data.get("brightness_value", brightness_value)
		apply_window_settings()
		apply_framerate_limit()
		apply_vsync()

	var saved_keybindings = data.get("keybindings", {})
	for action in keybindings:
		if saved_keybindings.has(action):
			keybindings[action] = saved_keybindings[action]

	spell_1 = data.get("spell_1", spell_1)
	spell_2 = data.get("spell_2", spell_2)
	spell_3 = data.get("spell_3", spell_3)

	selected_character = data.get("selected_character", selected_character)

	selected_element = data.get("selected_element", selected_element)

	unlocked_achievements.assign(data.get("unlocked_achievements", []))
	cast_spells.assign(data.get("cast_spells", []))

	fullscreen_status = data.get("fullscreen_status", fullscreen_status)
	
func is_fullscreen() -> bool:
	return screen_mode_index == 0 or screen_mode_index == 3

func apply_window_settings() -> void:
	var is_borderless := screen_mode_index == 2 or screen_mode_index == 3
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if is_fullscreen() else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, is_borderless)
	if is_fullscreen():
		return

	DisplayServer.window_set_size(RESOLUTIONS[resolution_index])
	var free_space := DisplayServer.screen_get_size() - DisplayServer.window_get_size()
	DisplayServer.window_set_position(DisplayServer.screen_get_position() + free_space / 2)

func apply_framerate_limit() -> void:
	Engine.max_fps = FRAMERATE_LIMITS[framerate_limit_index]

func apply_vsync() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync_check_status else DisplayServer.VSYNC_DISABLED)

func apply_keybindings():
	for action in BINDABLE_ACTIONS:
			InputMap.action_erase_events(action)

	for action in keybindings:
		var ev = InputEventKey.new()
		ev.keycode = OS.find_keycode_from_string(keybindings[action])
		InputMap.action_add_event(action, ev)
