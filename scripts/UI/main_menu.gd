extends Control

const LANTERN_SWING := 6.0 # 燈籠上下飄動的幅度

@onready var items: Array[Button] = [%PlayButton, %AchievementButton, %SettingButton, %QuitButton]
@onready var lantern: Control = %Lantern

var lantern_y := 0.0
var lantern_tween: Tween

func _ready() -> void:
	$Items/PlayAction.action = Callable(self, "_go_to_modechoice")
	$Items/AchievementAction.action = Callable(self, "_go_to_achievement")
	$Items/SettingAction.action = Callable(self, "_go_to_setting")
	$Items/QuitAction.action = Callable(self, "_quit_game")

	for item in items:
		item.mouse_entered.connect(item.grab_focus)
		item.focus_entered.connect(_move_lantern_to.bind(item))
	# 等容器排好位置再點燈
	await get_tree().process_frame
	items[0].grab_focus()

func _process(_delta: float) -> void:
	lantern.position.y = lantern_y + sin(Time.get_ticks_msec() / 500.0) * LANTERN_SWING

# 燈籠就是游標：照到哪一項，哪一項就是目前的選擇
func _move_lantern_to(item: Button) -> void:
	var target := item.global_position.y - global_position.y + (item.size.y - lantern.size.y) / 2.0
	if lantern_tween:
		lantern_tween.kill()
	if lantern_y == 0.0:
		lantern_y = target
		return
	lantern_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	lantern_tween.tween_property(self, "lantern_y", target, 0.18)

func _go_to_modechoice() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/modechoice.tscn")

func _go_to_setting() -> void:
	Global.previous_scene_path = get_tree().current_scene.scene_file_path
	get_tree().change_scene_to_file("res://scenes/ui/setting.tscn")

func _go_to_achievement() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/achievement.tscn")

func _quit_game() -> void:
	Global.quit_game()
